-- The other end of cloud.gd. Run once on an empty Supabase project.
-- Forgotten password: update muck.player set pass = extensions.crypt('a new one', extensions.gen_salt('bf', 10)) where lower(name) = 'their name';
create extension if not exists pgcrypto with schema extensions;
create schema if not exists muck;
revoke all on schema muck from public, anon, authenticated;

create table muck.player (id uuid primary key default gen_random_uuid(), name text not null, pass text not null, made timestamptz not null default now());
create unique index player_name on muck.player (lower(name));
create table muck.pass (hash bytea primary key, player uuid not null references muck.player on delete cascade, seen timestamptz not null default now());
create index pass_player on muck.pass (player);
create table muck.save (player uuid not null references muck.player on delete cascade, slot text not null check (slot in ('muck','endless','me')), rev bigint not null default 1, body text not null check (length(body) <= 2000000), note text not null default '' check (length(note) <= 120), at timestamptz not null default now(), old text, primary key (player, slot));
create table muck.try (kind text not null, who text not null, at timestamptz not null default now());
create index try_who on muck.try (kind, who, at);
alter table muck.player enable row level security; alter table muck.pass enable row level security; alter table muck.save enable row level security; alter table muck.try enable row level security;

create function muck.caller() returns text language sql stable set search_path = '' as $$
  select encode(extensions.digest(coalesce(h ->> 'cf-connecting-ip', h ->> 'x-real-ip', 'none'), 'sha256'), 'hex') from (select coalesce(nullif(current_setting('request.headers', true), ''), '{}')::json h) q $$;
create function muck.tries(k text, w text, t interval) returns bigint language sql stable set search_path = '' as $$ select count(*) from muck.try where kind = k and who = w and at > now() - t $$;
create function muck.token(p uuid) returns text language plpgsql set search_path = '' as $$
declare t text := encode(extensions.gen_random_bytes(32), 'hex');
begin
  insert into muck.pass (hash, player) values (extensions.digest(t, 'sha256'), p);
  delete from muck.pass where player = p and hash not in (select hash from muck.pass where player = p order by seen desc limit 12);
  return t;
end $$;
create function muck.me(t text) returns uuid language sql set search_path = '' as $$ update muck.pass set seen = now() where hash = extensions.digest(coalesce(t, ''), 'sha256') returning player $$;

create function public.muck_join(name text, pass text) returns json language plpgsql security definer set search_path = '' as $$
declare n text := btrim(coalesce(name, '')); w text := muck.caller(); p uuid;
begin
  if n !~ '^[[:alnum:]][[:alnum:] _.''-]{1,23}$' then return json_build_object('error', 'name'); end if;
  if length(coalesce(pass, '')) < 6 or octet_length(pass) > 72 then return json_build_object('error', 'pass'); end if;
  delete from muck.try where at < now() - interval '1 day';
  if muck.tries('join', w, '1 day') >= 10 or (select count(*) from muck.player) >= 5000 then return json_build_object('error', 'wait'); end if;
  insert into muck.player (name, pass) values (n, extensions.crypt(pass, extensions.gen_salt('bf', 10))) on conflict do nothing returning id into p;
  if p is null then return json_build_object('error', 'taken'); end if;
  insert into muck.try (kind, who) values ('join', w);
  return json_build_object('token', muck.token(p), 'name', n);
end $$;

create function public.muck_enter(name text, pass text) returns json language plpgsql security definer set search_path = '' as $$
declare n text := lower(btrim(coalesce(name, ''))); w text := muck.caller(); r muck.player;
begin
  if muck.tries('name', left(n, 40), '15 minutes') >= 10 or muck.tries('from', w, '15 minutes') >= 30 then return json_build_object('error', 'wait'); end if;
  select * into r from muck.player q where lower(q.name) = n;
  if r.id is null or r.pass <> extensions.crypt(coalesce(muck_enter.pass, ''), r.pass) then
    insert into muck.try (kind, who) values ('name', left(n, 40)), ('from', w);
    return json_build_object('error', 'wrong');
  end if;
  return json_build_object('token', muck.token(r.id), 'name', r.name);
end $$;

create function public.muck_look(token text) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := muck.me(token);
begin
  if p is null then return json_build_object('error', 'out'); end if;
  return json_build_object('saves', coalesce((select json_object_agg(slot, json_build_object('rev', rev, 'note', note, 'ago', floor(extract(epoch from now() - at)))) from muck.save where player = p), '{}'::json));
end $$;

create function public.muck_get(token text, slot text) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := muck.me(token);
begin
  if p is null then return json_build_object('error', 'out'); end if;
  return coalesce((select json_build_object('rev', s.rev, 'body', s.body, 'note', s.note) from muck.save s where s.player = p and s.slot = muck_get.slot), json_build_object('rev', 0, 'body', '', 'note', ''));
end $$;

create function public.muck_put(token text, slot text, body text, note text, base bigint) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := muck.me(token); r bigint;
begin
  if p is null then return json_build_object('error', 'out'); end if;
  if muck_put.slot not in ('muck', 'endless', 'me') or length(coalesce(muck_put.body, '')) > 2000000 then return json_build_object('error', 'big'); end if;
  if base = 0 then
    insert into muck.save (player, slot, body, note) values (p, muck_put.slot, coalesce(muck_put.body, ''), left(coalesce(muck_put.note, ''), 120)) on conflict do nothing returning rev into r;
  else
    update muck.save s set old = case when s.body <> '' then s.body else s.old end, body = coalesce(muck_put.body, ''), note = left(coalesce(muck_put.note, ''), 120), rev = s.rev + 1, at = now() where s.player = p and s.slot = muck_put.slot and s.rev = base returning s.rev into r;
  end if;
  if r is null then return json_build_object('error', 'newer'); end if;
  return json_build_object('rev', r);
end $$;

create function public.muck_leave(token text) returns json language plpgsql security definer set search_path = '' as $$
begin delete from muck.pass where hash = extensions.digest(coalesce(token, ''), 'sha256'); return '{}'::json; end $$;

revoke all on all functions in schema muck from public, anon, authenticated;
revoke all on function public.muck_join(text, text), public.muck_enter(text, text), public.muck_look(text), public.muck_get(text, text), public.muck_put(text, text, text, text, bigint), public.muck_leave(text) from public, authenticated;
grant execute on function public.muck_join(text, text), public.muck_enter(text, text), public.muck_look(text), public.muck_get(text, text), public.muck_put(text, text, text, text, bigint), public.muck_leave(text) to anon;

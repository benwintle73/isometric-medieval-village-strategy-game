class_name Cloud extends Node
## A name and a password, and the villages follow you from phone to tablet to computer.
## The other end is tools/cloud.sql. The game plays the same with nobody logged in, or no internet.
signal done
const URL := "https://ngeoopvrasxognyckrux.supabase.co/rest/v1/rpc/"
const KEY := "sb_publishable_ZizaAtFKvaQsltpN6fOGWg_zUaSEfVE"      # made to be public: it opens nothing without a login
const MINE := "user://cloud.cfg"
const WRONG := {"wrong": "That name and password do not match.", "taken": "Somebody has that name already.", "pass": "The password needs at least 6 letters or numbers.", "name": "Use a name of 2 to 24 letters or numbers.", "wait": "Too many tries. Have a cup of tea and try again in 15 minutes.", "net": "No answer. Is the internet on?"}
var main          # the Main node
var url := URL
var name_ := ""
var token := ""
var revs := {}          # what this device last had in common with the other end: slot -> number
var seen := {}          # and what was in it: slot -> hash
var busy := false
var again := false
var last := -99.0
var clash := {}
var cb_: JavaScriptObject

func _init(m) -> void: main = m
func _ready() -> void:
	if OS.has_environment("MUCK_CLOUD"): url = OS.get_environment("MUCK_CLOUD")
	if OS.has_feature("web"): var u = JavaScriptBridge.eval("window.muckCloud || ''", true); if u: url = str(u)
	var c := ConfigFile.new()
	if c.load(MINE) == OK: name_ = c.get_value("me", "name", ""); token = c.get_value("me", "token", ""); revs = c.get_value("me", "revs", {}); seen = c.get_value("me", "seen", {})
func able() -> bool: return OS.has_feature("web") or OS.has_environment("MUCK_CLOUD")
func on() -> bool: return token != ""
func keep() -> void: var c := ConfigFile.new(); c.set_value("me", "name", name_); c.set_value("me", "token", token); c.set_value("me", "revs", revs); c.set_value("me", "seen", seen); c.save(MINE)

func ask(what: String, d: Dictionary) -> Dictionary:
	var h := HTTPRequest.new(); h.timeout = 15.0; h.accept_gzip = false;      # a browser has already unzipped it, and twice is once too many
	add_child(h)
	if h.request(url + what, ["Content-Type: application/json", "apikey: " + KEY], HTTPClient.METHOD_POST, JSON.stringify(d)) != OK: h.queue_free(); await get_tree().process_frame; return {"error": "net"}
	var r: Array = await h.request_completed; h.queue_free()
	var got = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else null
	return got if got is Dictionary else {"error": "net"}

# ------------------------------------------------------------------ in and out

## The form is a real web page form, so the phone's keyboard and saved passwords work
func form() -> void:
	if not OS.has_feature("web"): return
	if cb_ == null: cb_ = JavaScriptBridge.create_callback(func(a: Array): _typed(str(a[0]), str(a[1]), a[2] == true))
	JavaScriptBridge.get_interface("window").muckLogin(cb_)
func _typed(n: String, p: String, fresh: bool) -> void:
	var e := await enter(n, p, fresh); JavaScriptBridge.get_interface("window").muckLoginSay(e)
func enter(n: String, p: String, fresh: bool) -> String:
	var r := await ask("muck_join" if fresh else "muck_enter", {"name": n, "pass": p})
	if r.has("error") or not r.has("token"): return WRONG.get(r.get("error", "net"), WRONG.net)
	name_ = r.name; token = r.token; revs = {}; seen = {}; keep(); sync.call_deferred(); main.hud.cloud_mark(); return ""
func leave() -> void:
	var t := token; token = ""; name_ = ""; revs = {}; seen = {}; keep(); main.hud.cloud_mark(); ask("muck_leave", {"token": t})

# ------------------------------------------------------------------ keeping in step

func _file(k: String) -> String: return main.SAVE if k == "muck" else main.SAVE2
func _raw(k: String) -> PackedByteArray: return FileAccess.get_file_as_bytes(_file(k)) if FileAccess.file_exists(_file(k)) else PackedByteArray()
func _hash(b: PackedByteArray) -> String: return "" if b.is_empty() else _md5(b)
func _md5(b: PackedByteArray) -> String: var c := HashingContext.new(); c.start(HashingContext.HASH_MD5); c.update(b); return c.finish().hex_encode()
func playing() -> String: return "" if main.screen != "play" or main.sim == null else ("endless" if main.sim.long else "muck")
func about(b: PackedByteArray, live := false) -> String:
	if b.is_empty(): return ""
	if live and main.sim: return _say(main.sim)      # it is on the screen. No need to build it all again to count heads
	var s := Sim.new(); var size := D.S; var d = bytes_to_var(b.slice(4)); var fine: bool = d is Dictionary and s.restore(d); D.S = size      # reading one in sets the size of the map
	if not fine: return "A village"
	return _say(s)
static func _say(s: Sim) -> String: return (Almanac.when(s.time) if s.long else s.m().name) + ", %d people" % s.folk().size()

func nudge() -> void: if on() and Time.get_ticks_msec() * 0.001 - last > 60.0: sync()
func sync() -> void:
	if not on(): return
	if busy: again = true; return
	busy = true; last = Time.get_ticks_msec() * 0.001; await _sync(); busy = false; main.hud.cloud_mark(); done.emit()
	if again: again = false; sync()
func _sync() -> void:
	var r := await ask("muck_look", {"token": token})
	if r.get("error", "") == "out": token = ""; revs = {}; seen = {}; keep(); return
	if not r.has("saves"): return
	await _medals(int(r.saves.get("me", {}).get("rev", 0)))
	for k in ["muck", "endless"]:
		var there: Dictionary = r.saves.get(k, {}); var rev := int(there.get("rev", 0)); var b := _raw(k); var same: bool = _hash(b) == seen.get(k, "")
		if rev == int(revs.get(k, 0)):
			if not same: await _put(k, b)
		elif there.get("note", "") == "" and not same and not b.is_empty(): revs[k] = rev; await _put(k, b)      # finished over there, and something new here
		elif playing() != k and (same or b.is_empty()): await _fetch(k)
		elif clash.is_empty(): clash = {"k": k, "rev": rev, "here": about(b), "there": there.get("note", ""), "ago": int(there.get("ago", 0))}; main.hud.which(clash)
## How far the campaign has got: the furthest of all devices
func _medals(rev: int) -> void:
	if rev != int(revs.get("me", 0)):
		var g := await ask("muck_get", {"token": token, "slot": "me"}); if g.has("error"): return
		revs.me = int(g.rev); seen.me = str(g.body); var two := str(g.body).split("|", true, 1); var n := clampi(int(two[0]), 0, D.M.size() - 1); if n > main.unlocked: main.unlocked = n; main.prefs()
		var there = JSON.parse_string(two[1]) if two.size() > 1 else null; if there is Dictionary: Ledger.join(there)
		keep()
	var v := str(main.unlocked) + ("|" + JSON.stringify(Ledger.load_()) if Ledger.load_().m.size() else ""); if v == seen.get("me", "0"): return
	var r := await ask("muck_put", {"token": token, "slot": "me", "body": v, "note": "", "base": int(revs.get("me", 0))})
	if r.has("rev"): revs.me = int(r.rev); seen.me = v; keep()
func _put(k: String, b: PackedByteArray) -> void:
	if b.size() and main.whole(_file(k)).is_empty(): return      # cut short: do not put that over a good one
	var body := "" if b.is_empty() else Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_GZIP))
	var r := await ask("muck_put", {"token": token, "slot": k, "body": body, "note": about(b, playing() == k), "base": int(revs.get(k, 0))})
	if r.has("rev"): revs[k] = int(r.rev); seen[k] = _hash(b); keep()
	elif r.get("error", "") == "newer": again = true
func _fetch(k: String) -> void:
	var r := await ask("muck_get", {"token": token, "slot": k}); if not r.has("body"): return
	var b := PackedByteArray()
	if r.body != "":
		b = Marshalls.base64_to_raw(r.body).decompress_dynamic(40000000, FileAccess.COMPRESSION_GZIP)
		if about(b) in ["", "A village"]: return      # torn, or from a newer game than this one: leave everything alone
	if FileAccess.file_exists(_file(k)): DirAccess.copy_absolute(_file(k), _file(k) + ".by")
	if b.is_empty():
		for n in ["", ".old"]: if FileAccess.file_exists(_file(k) + n): DirAccess.remove_absolute(_file(k) + n)
	else:
		var f := FileAccess.open(_file(k) + ".new", FileAccess.WRITE)
		if f == null: return
		f.store_buffer(b); var fine := f.get_error() == OK; f.close()
		if not fine: return
		DirAccess.rename_absolute(_file(k) + ".new", _file(k))
	revs[k] = int(r.rev); seen[k] = _hash(b); keep()
	if main.screen == "title" and main.hud.modal == null: main.hud.title(main._has_save())
## They have said which of two villages to keep. The other is put by, here and at the other end.
func choose(here: bool) -> void:
	var c := clash; clash = {}; if c.is_empty(): return
	while busy: await done
	busy = true
	if here: revs[c.k] = c.rev; if playing() == c.k: main.save()
	if here: await _put(c.k, _raw(c.k))
	else:
		var was := playing(); await _fetch(c.k)
		if was == c.k: main.title.call_deferred() if not FileAccess.file_exists(_file(c.k)) else main.ui.call_deferred("continue" if c.k == "muck" else "forever")
	busy = false; done.emit(); main.hud.cloud_mark(); sync()

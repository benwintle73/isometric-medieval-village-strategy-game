class_name Ledger
## What has been done in the campaign, kept apart from the villages so that nothing done to a village can lose it.
## {"v": 1, "m": {"101": {"s": stars, "g": hardest won, "d": fewest days, "n": times won}}, "a": {medals}, "old": how many were open to begin with}
## s is 1 for winning, 2 for the extra, 4 for doing it well, and only ever gains.
const FILE := "user://campaign.json"
const V := 1
static var book := {}
const TITLES := [[0, "Nobody in Particular"], [6, "Peasant-in-Chief"], [15, "Reeve"], [28, "Bailiff"], [45, "Sheriff"], [65, "Baron"], [90, "Viscount"], [120, "Earl"], [150, "Duke"], [180, "Regent of Everything"]]
## Medals: [name, icon, how it is come by]. The tests are in _earned
const MEDALS := {
	"first": ["Still Here", "hut", "Win any mission"],
	"chapter1": ["Humble Beginner", "coop", "Finish Chapter I"],
	"chapter2": ["Growing Boy", "bakery", "Finish Chapter II"],
	"chapter3": ["Trouble Baker", "tower", "Finish Chapter III"],
	"chapter4": ["Good Neighbour", "market", "Finish Chapter IV"],
	"chapter5": ["Afternoon Light", "church", "Finish Chapter V"],
	"chapter6": ["The Crown", "crown", "Finish Chapter VI"],
	"full": ["Show-off", "king", "Three stars in one go"],
	"ten": ["Constellation", "istar", "Hold 30 stars"],
	"hard": ["Glutton for It", "tower", "Win a mission on Hard"],
	"brutal": ["What Is Wrong With You", "igiant", "Win a mission on Brutal"],
	"spotless": ["Nobody Died", "church", "Win ten missions with nobody buried"],
	"quick": ["In a Hurry", "teapot", "Win a mission with half the time left"],
	"soft": ["A Kind Heart", "iheart", "Win with everybody very happy"],
	"miser": ["Tight Fist", "market", "Win with 2000 gold in the box"],
	"again": ["Old Haunts", "hut", "Win the same mission on three difficulties"]}

static func load_() -> Dictionary:
	if book.size(): return book
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if not d is Dictionary and FileAccess.file_exists(FILE + ".old"): d = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".old"))
	book = _up(d if d is Dictionary else {}); return book
## A book from an older game, made good. One step for each version there has been
static func _up(d: Dictionary) -> Dictionary:
	var o := {"v": V, "m": {}, "a": {}, "old": int(d.get("old", -1))}
	for k in d.get("m", {}): var x: Dictionary = d.m[k]; o.m[str(k)] = {"s": int(x.get("s", 0)), "g": int(x.get("g", 0)), "d": int(x.get("d", 999)), "n": int(x.get("n", 0)), "w": int(x.get("w", 0))}
	for k in d.get("a", {}): o.a[k] = int(d.a[k])
	if d.has("clean"): o["clean"] = int(d.clean)
	return o
static func keep() -> void:
	var f := FileAccess.open(FILE + ".new", FileAccess.WRITE); if f == null: return
	f.store_string(JSON.stringify(book)); var fine := f.get_error() == OK; f.close(); if not fine: return
	if FileAccess.file_exists(FILE): DirAccess.copy_absolute(FILE, FILE + ".old")
	DirAccess.rename_absolute(FILE + ".new", FILE)
## Whoever had got on with the old letters does not start from nothing
static func welcome(unlocked: int) -> void:
	load_(); if book.old < 0 or unlocked + 1 > book.old and book.m.is_empty(): book.old = mini(10, unlocked + 1) if unlocked > 0 else 0; keep()
static func of(n: int) -> Dictionary: return load_().m.get(str(n), {})
static func won(n: int) -> bool: return of(n).size() > 0
static func stars(n: int) -> int: return count(of(n).get("s", 0))
static func count(bits: int) -> int: return (bits & 1) + (bits >> 1 & 1) + (bits >> 2 & 1)
static func total() -> int: return load_().m.values().reduce(func(a, x): return a + count(x.s), 0)
static func open(n: int) -> bool:
	if not Quest.has(n): return false
	return n == Quest.FIRST or won(n) or won(n - 1) or Quest.number(n) <= load_().old or OS.has_environment("MUCK_ALL")
## The furthest on that can be played
static func next() -> int:
	var at := Quest.FIRST
	for i in Quest.ALL: if open(Quest.FIRST + i): at = Quest.FIRST + i; if not won(at): return at
	return at
static func chapter(c: int) -> Array:      # how many won, how many stars
	var w := 0; var s := 0
	for i in Quest.EACH: var n := Quest.FIRST + c * Quest.EACH + i; w += int(won(n)); s += stars(n)
	return [w, s]
static func title() -> String:
	var t := ""; for q in TITLES: if total() >= q[0]: t = q[1]
	return t
## Write a win down. Returns what is new: {"stars": this time, "more": stars gained, "medals": [...], "title": "" or a new one}
static func win(s: Sim) -> Dictionary:
	load_(); var bits := Quest.stars(s); var k := str(s.mission); var had: Dictionary = book.m.get(k, {"s": 0, "g": -1, "d": 999, "n": 0, "w": 0}); var was := title(); var before := count(had.s)
	var days := s.day() - int(s.m().get("from", 0)) + 1
	book.m[k] = {"s": had.s | bits, "g": maxi(had.g, s.hard), "d": mini(had.d, days), "n": had.n + 1, "w": had.w | 1 << s.hard}
	if s.died == 0: book["clean"] = book.get("clean", 0) + 1
	var new_: Array = []
	for a in MEDALS: if not book.a.has(a) and _earned(s, a, bits, days): book.a[a] = 1; new_.append(a)
	keep(); return {"stars": bits, "more": count(book.m[k].s) - before, "medals": new_, "title": title() if title() != was else ""}
static func _earned(s: Sim, a: String, bits: int, days: int) -> bool:
	if a.begins_with("chapter"): return chapter(int(a.substr(7)) - 1)[0] == Quest.EACH
	match a:
		"first": return true
		"full": return bits == 7
		"ten": return total() >= 30
		"hard": return s.hard >= 2
		"brutal": return s.hard >= 3
		"spotless": return book.get("clean", 0) >= 10
		"quick": return s.m().has("by") and days * 2 <= s.m().by
		"soft": return Long.mood(s) >= 80
		"miser": return s.gold >= 2000
		"again": return count(of(s.mission).w & 7) + (of(s.mission).w >> 3 & 1) >= 3
	return false
## The best of two books, for somebody who plays on two devices
static func join(o: Dictionary) -> bool:
	load_(); var was := JSON.stringify(book); o = _up(o)
	for k in o.m:
		var x: Dictionary = o.m[k]; var y: Dictionary = book.m.get(k, x)
		book.m[k] = {"s": x.s | y.s, "g": maxi(x.g, y.g), "d": mini(x.d, y.d), "n": maxi(x.n, y.n), "w": x.w | y.w}
	for k in o.a: book.a[k] = 1
	book.old = maxi(book.old, o.old); if o.has("clean"): book["clean"] = maxi(book.get("clean", 0), o.clean)
	if JSON.stringify(book) != was: keep(); return true
	return false

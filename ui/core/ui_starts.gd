class_name UiStarts
extends RefCounted
## Pick your ground (docs/ui/pick-your-ground.md; World's call: docs/world/pick-a-kind.md). The menu's side of it: the switch, the job that looks at the
## planet, and the choice. It reads the planet through World's job and writes nothing into the sim; the pick reaches the match only as setup.arena.
## Off (data/biomes/starts.json missing or `enabled` false, or no sim/world/starts.gd) every screen is as it was.

const DATA := "res://data/biomes/starts.json"
const WORLD := "res://sim/world/starts.gd"
const SURPRISE := "surprise"
const KEPT := "surprise_ground"   # UiPrefs: {"n": the deal's next match, "kind": the ground Surprise me last gave}, so the next sitting goes on from it
const KEPT_ROUND := 40            # the filed count goes round: World's deal walks every earlier match, so it must not grow without end
## The kinds in the menu's order, as World's page names them. A planet that has no fair start of one does not offer it.
const KINDS: Array = ["lava field", "rift", "folded range", "worn range", "old high ground", "old sea bed", "beds"]
const STEP_UNITS := 200   # a frame's share of the look at the planet: about 4 ms (a unit is about 20 us, World's page)

static var on_override := -1               # a check's: 1 on, 0 off, -1 the data's
static var job_override := Callable()      # a check's stand-in for WorldStarts.job(setup)
static var baked_override := Callable()    # ... and for WorldStarts.baked(setup)
static var _on := -1

var choice: String = SURPRISE
var gone: String = ""        # a picked kind the planet turned out not to have (the line says so until the next pick)
var kinds: Array = []        # the kinds found so far; all the planet has, once done
var done := false            # the job has finished: the kinds are known
var job: Object = null
var _key := ""
var _n: Dictionary = {}      # a planet -> how many matches have started on it (New match adds one, Rematch sends the last start again)
var _peek_of := ""
var _peeked: Dictionary = {}
var _peeked_n := 0
var _last: Dictionary = {}   # a planet -> the kind of ground its last match started on
var _first_of := ""
var _first: Dictionary = {}


static func on() -> bool:
	if on_override >= 0:
		return on_override == 1
	if _on < 0:
		_on = 0
		if ResourceLoader.exists(WORLD) and FileAccess.file_exists(DATA):
			var d = JSON.parse_string(FileAccess.get_file_as_string(DATA))
			if d is Dictionary and bool((d as Dictionary).get("enabled", false)):
				_on = 1
	return _on == 1


static func slug(c: String) -> String:
	return c.replace(" ", "_")


## A choice's name ("Surprise me", "Folded range").
static func label(c: String) -> String:
	return UiData.t("prompt.start_" + slug(c))


## The line under the tiles for the lit choice.
static func about(c: String) -> String:
	return UiData.t("prompt.start_about_" + slug(c))


## Ask about a planet: the same planet again keeps what is known, another one is looked at from the start.
func want(setup: Dictionary) -> void:
	var key: String = JSON.stringify(setup)
	if key == _key:
		return
	_key = key
	done = false
	kinds = []
	job = null
	if setup.is_empty():
		return
	if job_override.is_valid():
		job = job_override.call(setup.duplicate(true))
	else:
		job = load(WORLD).call("job", setup.duplicate(true))
	if job != null and job.get("done") == true:
		_ended()   # a planet whose starts are all worked out ahead: every frame is full from the first moment, and there is no look


func _ended() -> void:
	var have: Array = Array(job.call("kinds"))
	kinds = KINDS.filter(func(k): return have.has(k))
	done = true
	if KINDS.has(choice) and not kinds.has(choice):
		gone = choice
		choice = SURPRISE


## One frame's share. True when what the sheet shows has changed: a kind has been found, or the look has ended.
func step(units: int = STEP_UNITS) -> bool:
	if done or job == null:
		return false
	if bool(job.call("step", units)):
		_ended()
		return true
	var have: Array = Array(job.call("kindsSoFar")) if job.has_method("kindsSoFar") else []
	var now: Array = KINDS.filter(func(k): return have.has(k))
	var changed: bool = now != kinds
	kinds = now
	return changed


## Every choice has its place from the start, whatever the planet turns out to have.
func tiles() -> Array:
	var out: Array = [SURPRISE]
	out.append_array(KINDS)
	return out


## "found" (it can be picked), "pending" (still looking) or "absent" (looked: the planet has none).
func state(c: String) -> String:
	if c == SURPRISE or kinds.has(c):
		return "found"
	return "absent" if done else "pending"


func pick(c: String) -> void:
	choice = c
	gone = ""


## The deal's next match on this planet, and the ground last given: this sitting's own, else what the last one filed.
func _dealt() -> int:
	return int(_n[_key]) if _n.has(_key) else maxi(int(_kept().get("n", 0)), 0) % KEPT_ROUND


func _last_kind() -> String:
	return str(_last[_key]) if _last.has(_key) else str(_kept().get("kind", ""))


static func _kept() -> Dictionary:
	var v = UiPrefs.get_value(KEPT, {})
	return v if v is Dictionary else {}


## What the next Start would get, without counting it: {kind, arena}, or {} when the job has none. opts: {first, two, mode}. Asked of the job once per answer. On
## Surprise me, a card that deals the ground just played gives way to the next: a new kind each match.
func peek(opts: Dictionary) -> Dictionary:
	if not done:
		return {}
	var n: int = _dealt()
	var of: String = "%s|%s|%d|%s" % [_key, choice, n, str(opts)]
	if of != _peek_of:
		_peek_of = of
		_peeked_n = n
		var out: Dictionary = _ask(n, opts)
		if choice == SURPRISE and str(out.get("kind", "-")) == _last_kind():
			var after: Dictionary = _ask(n + 1, opts)
			if not after.is_empty():
				out = after
				_peeked_n = n + 1
		_peeked = out
	return _peeked


## Surprise me never waits. The first fight, and any fight asked for before the look has ended, take World's answer worked out ahead (data/biomes/starts-baked.json).
## {} for a picked kind, for a later fight once the look is done, or a planet the file has no start for (the match then starts as it does without a pick).
## World's start for match `n`. A first match asks for a spot that also passes the first fight's own rule, and not every
## kind has one (on planet 7 only the folded range does). The pick wins then: asked again without that rule.
func _ask(n: int, opts: Dictionary) -> Dictionary:
	var out = job.call("start", choice, n, opts)
	if (not (out is Dictionary) or (out as Dictionary).is_empty()) and bool(opts.get("first", false)):
		var later: Dictionary = opts.duplicate()
		later["first"] = false
		out = job.call("start", choice, n, later)
	return out if out is Dictionary else {}


func first_start(setup: Dictionary, opts: Dictionary) -> Dictionary:
	if choice != SURPRISE or setup.is_empty() or (done and not bool(opts.get("first", false))):
		return {}
	var of: String = JSON.stringify(setup)
	if of != _first_of:
		_first_of = of
		var out = {}
		if baked_override.is_valid():
			out = baked_override.call(setup.duplicate(true))
		elif not job_override.is_valid():
			out = load(WORLD).call("baked", setup.duplicate(true))
		_first = out if out is Dictionary else {}
	return _first


## What the next Start would get, not counted: the first fight's ready answer where it serves, else the job's ({} while it is still looking).
func next(setup: Dictionary, opts: Dictionary) -> Dictionary:
	var got: Dictionary = first_start(setup, opts)
	return got if not got.is_empty() else peek(opts)


## The match's start: the same, and one more match counted on this planet.
func start(opts: Dictionary, setup: Dictionary = {}) -> Dictionary:
	var ready: Dictionary = first_start(setup, opts)
	var got: Dictionary = ready if not ready.is_empty() else peek(opts)
	if not got.is_empty():
		_n[_key] = (_dealt() if not ready.is_empty() else _peeked_n) + 1
		_last[_key] = str(got.get("kind", ""))
		if choice == SURPRISE:
			UiPrefs.set_value(KEPT, {"n": int(_n[_key]) % KEPT_ROUND, "kind": str(_last[_key])})
	return got

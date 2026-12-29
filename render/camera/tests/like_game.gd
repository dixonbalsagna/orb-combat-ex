extends RefCounted
## The camera as the game builds it, for a check that has no game around it (docs/camera/pending/like-game). Every new check takes its camera from here:
##   const LikeGame := preload("res://render/camera/tests/like_game.gd")
##   var r: SplitRig = LikeGame.rig(S, 1280.0, 720.0)
## The lines are main.gd's own, RenderTileGround.on first: headless it starts false, and "x and RenderTileGround.on" then took the curve, and with it the height
## tilt, out of three checks (29 December). like_game_check fails when main.gd sets something here it doesn't know, or sets it differently.

const LINES: Array = [   # what main.gd sets before a match, as it's written there, spaces and remarks aside
	'swing_view = CamPlaces.piece("swingView") and RenderTileGround.on',
	'peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on',
	'curve = split_rig.curve and RenderTileGround.on',
	'launch_director = CamPlaces.piece("launchDirector")',
	'close_brawl = CamPlaces.piece("closeBrawl")',
	'readable = CamPlaces.piece("readable")',
	'split_share = float(CamPlaces.data().get("splitShare", 0.0))',
	'follow_through = CamPlaces.piece("followThrough")',
	'flight_reveal = CamPlaces.piece("flightReveal")',
	'flat_mode = String(args.get("flat", CamPlaces.flat_mode()))',
]
## ... and what it sets while it runs: by a stick, from a player's settings, or for a match over a network. A check that wants one sets it itself.
const LATER: Array = ["pitch_deg", "solo_split", "reduced_motion", "world_turning", "test_human_slot", "net_seat"]

static var _said: Dictionary = {}


## A camera with the game's settings, reset on S. reduced: Reduce flashing, on by default in the game. What it is, is printed once for each different one.
static func rig(S: SimState, vw: float, vh: float, reduced: bool = true) -> SplitRig:
	RenderTileGround.on = true
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView") and RenderTileGround.on
	r.peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on
	r.curve = r.curve and RenderTileGround.on
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = reduced
	r.reset(S, vw, vh)
	say(r)
	return r


## The line to look for in a log before a figure counts.
static func say(r: SplitRig) -> void:
	var t: String = "CAMERA like the game's: globe ground %s, curve %s, height tilt %s, swing %s, peak launch %s, launch director %s, close brawl %s, readable %s, follow-through %s, flight reveal %s, split share %.2f, flat '%s', Reduce flashing %s; pile-calm %s, whole-body %s, finish-room %s, calm-brawl %s, pile-wider %.2f, lens-floor %s, near-ground %s" % [
		str(RenderTileGround.on), str(r.curve), str(r.height_tilt), str(r.swing_view), str(r.peak_launch), str(r.launch_director), str(r.close_brawl), str(r.readable), str(r.follow_through), str(r.flight_reveal), r.split_share, r.flat_mode, str(r.flash_reduced),
		str(r.pile_calm), str(r.whole_body), str(r.finish_room), str(r.calm_brawl), r.pile_wider, str(r.lens_floor), str(r.near_ground)]
	if not _said.has(t):
		_said[t] = true
		print(t)


## What main.gd's text sets on its camera that this file doesn't, or sets otherwise; and what this file has that main.gd doesn't.
static func strange(text: String) -> Array:
	var out: Array = []
	var seen: Array = []
	for l in text.split("\n"):
		var t: String = l.strip_edges()
		if not t.begins_with("split_rig.") or not t.contains(" = "):
			continue
		t = t.trim_prefix("split_rig.").split("   #")[0].strip_edges()
		if t.split(" = ")[0] in LATER:
			continue
		seen.append(t)
		if not t in LINES:
			out.append("main.gd: " + t)
	for t in LINES:
		if not t in seen:
			out.append("only here: " + t)
	return out

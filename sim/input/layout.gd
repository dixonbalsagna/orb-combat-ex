class_name SimLayout
extends RefCounted
## The layout layer for keyboards and pads (docs/controls/input-scheme.md, intent-v2.md): physical controls in, one
## intent v2 per fixed tick out. A preset from data/input/layouts.json says which control is which action; this class
## resolves tap against hold, the power layer and the transform chord in tick time, so the sim receives resolved
## requests and held states and never sees a device. It also writes today's dash and charge next to the v2 fields,
## because fighter.gd still reads them until I3, and leaves `stance` unset (a v2 slot's stance is derived from the held
## guard, dodge and sprint by SimAct).
##
## Engine-agnostic: no Input, no Node, no clock. The host feeds press, release, axis and analog as events arrive and
## calls build() once per fixed tick and consumed() when SimCore.step took the input (it does not on a hit-stop tick), so
## a press waits through a freeze as the old keyboard edges did.
##
## Rules (input-scheme.md section 3):
##  - a tap fires on press, with no delay: dodge, guard (and its perfect-block edge), light, heavy, signature, context,
##    mode and the power press all report on the tick they land;
##  - a hold adds behaviour on top: a dodge held for holdStart ticks is a sprint, power held for holdStart ticks is the
##    channel (charge), a power tap released before that is powerTap, and a layer press (power held plus a face button)
##    is a special or the signature and voids the pending tap;
##  - two triggers down within chordWindow ticks are the transform chord: no sprint, charge or tap comes from them, and
##    transform is sent once they have been held transformConfirm ticks. A single transform control does the same alone;
##  - mode is momentary by default (docs/controls/agency-input.md): held, the attacks are the energy ones; the mode style
##    "toggle" keeps the old latch (an accessibility setting) and "hybrid" (touch) latches on a tap and is momentary on a hold;
##  - the stances (docs/controls/lunge-control.md A2): the four shoulder controls (guard LB 1, mode RB 2, power RT 4, dodge LT 8) are
##    the stance buttons, and the layout reports ONE number, `stanceMask`, resolved by SimStance: RT dominates, a pending
##    transform chord changes no stance, and until hybrids are enabled a held pair reports only its newest bit. **A stance is
##    exclusive**: while a newer stance button is the reported one, the older button's own fields go neutral (guard false, mode 0,
##    sprint false); RT's edges (powerPress, powerTap, the burst from a guard) and the dodge edge always report; letting go of the
##    newer button hands the stance back with no new edge. A stance button released keeps the mask for releaseGrace ticks (a
##    flutter does not flicker the stance); an optional one-shot arms a stance for the next blow;
##  - sigHeld and contextHeld are levels like lightHeld and heavyHeld (B and A held, on any layer for the signature);
##  - lightHeld and heavyHeld are levels: true while a light or a heavy button is down (a Simple attack control with a hold
##    gesture reads as light until holdStart, then as heavy), so the sim can tell a tap from a hold and see its release;
##  - escape is no button (rulings-2026-12-19 section 8.1: getting away is holding dodge and flying off). No shipped pad or key preset binds it; the record has no escape field and no control sends one;
##  - a press of an attack button within debounce ticks of its own release is the same press (worn pad contacts);
##  - a preset whose attack control has a hold gesture (the Simple layouts): THE HOLD IS THE WIND-UP (brawl second pass section 2,
##    docs/controls/windup-read.md). One button carries the three strengths and the blow goes when it is let go, at the weight the
##    hold has reached, counted in LIVE ticks (the steps the sim took: `consumed()` is called only for those, so a hit freeze does not
##    count): under read.simpleMediumStart (12) the light (an `light` edge), from 12 the medium (a `heavy` edge), from
##    read.simpleHeavyStart (28) the heavy (a `signature` edge, B's cell). While it is held the level says which weight it has
##    reached: lightHeld, then heavyHeld, then sigHeld;
##  - the HOLD STYLES (docs/controls/hold-toggles.md): Guard, Dodge (the manoeuvre stance), Power (the charging stance) and Transform each have
##    an accessibility style, "hold" (the default, as above) or "toggle". A toggled control's press is "start" and its next press is "stop": the
##    layout feeds its own press and release to the same code a held button reaches, at the tick of each press, so the intent is the held one
##    (the sim reads no new input). Transform's toggle starts the half-second count on one press and sends when it is up; a second press before
##    that cancels it (and does nothing else);
##  - the RIGHT-HAND ATTACKS (switches.rightStick, off; docs/controls/right-hand-attacks.md): a preset that carries a `strike` binding (the pad's right
##    stick, the keyboard's arrow keys, a strike key, a D-pad mirror) gets the strike reader (SimStrikeRead), the no-claw law (SimStrikeLaw) and the
##    left hand's brace and vanish (SimLeftHand), all in the intent's second word. The stance mask this build is the strike's layer; the guard or the
##    dodge press cancels a charge; the face buttons are inert while the stick is out; LB and LT together are read by SimLeftHand (the old vanish) and send nothing. All of it is
##    written on ACTIONS, so it is the same for a swapped pad (SimSwap) and for every device;
##  - the slow buttons (Y, B, A) have two accessibility settings, layout only: a LATCHED CHARGE (a press starts the wind-up and its level
##    stays on; the next press of that button lets it go and sends no edge) and CHARGES OFF (the slow buttons report held only on the
##    press tick, so every press is a tap). Neither applies to the Simple layouts, whose holds are weights.

## The held-attack bridge: true while the director starts an exchange the moment it gets a request. Encounter's queue
## (I2 later) turns it off, and a light then fires on press and the hold upgrades it.
const ATTACK_BRIDGE: bool = true

var preset_id: String = ""
var slot_flags: Dictionary = {}
var tick: int = 0

var _single: Dictionary = {}        # control -> Array of {action, layer, gesture}
var _chords: Array = []             # [{controls, action, active, since, sent}]
var _keys_move: Array = []          # four controls, up left down right, for a keyboard
var _stick_control: String = ""     # the pad stick's control id
var _hold_attack: Dictionary = {}   # control -> true when the preset gives it a hold gesture
var _transform_single: Dictionary = {}   # control -> true

var _down: Dictionary = {}          # control -> bool
var _as: Dictionary = {}            # control -> "base" or "layer": how the press was taken
var _press_tick: Dictionary = {}    # control -> tick of the press
var _held: Dictionary = {}          # base action -> controls holding it
var _aedge: Dictionary = {}         # action -> true: reported since the last consumed step
var _special_edge: int = 0
var _stick: Vector2 = Vector2.ZERO  # the pad stick, x right and y up
var _analog_down: Dictionary = {}   # trigger control -> bool (digital, with hysteresis)

var _dodge_t0: int = 0
var _power_t0: int = 0
var _power_voided: bool = false     # a layer press fired during this power hold
var _chorded: Dictionary = {}       # control -> true while its press is part of a chord
var _lunge_until: int = -1
var _lunge_seen: bool = false
var _tf_t0: Dictionary = {}         # single transform control -> press tick
var _tf_sent: Dictionary = {}
var _atk: Dictionary = {}           # hold-attack control -> {t0, fired}
var sprint_override: bool = false   # a host-side gesture held a sprint (the touch stick's outer ring)
var _mode: int = 0
var _mode_t: int = -1000
var _auto_mode: bool = false
var _let_go: bool = false     # the brake button came off since the last step taken (the intent's brakeLetGo, one tick)
var send: int = -2            # SimSkid.sendOf this slot's fighter, told by the host each tick: the send's number, -1 not sent; -2 never told
var _tog_send: Dictionary = {}     # brake control toggled on -> the send that was running then (-1 none), read at the first build that sees it
var _mode_t0: int = 0
var _mode_latch: int = 0            # the latched mode of the toggle and hybrid styles
var _edge_t0: int = -1              # the layout tick the oldest unconsumed edge was pressed at, -1 for none (the `waited` field)
var _stance_since: Dictionary = {}  # stance bit -> tick it went on (the newest wins)
var _stance_off_t: Dictionary = {}  # stance bit -> tick it went off (the release grace)
var _stance_on: int = 0             # the stance bits that were on at the last build
var _stance_press_t: Dictionary = {}   # stance bit -> tick of its press (a tap arms a one-shot)
var _armed: Dictionary = {}         # stance bit -> tick it was armed (the one-shot)
var _last_mask: int = 0
## The right-hand attacks (switches.rightStick, off). `rs_on` is true only for a preset that carries a strike control while the switch is on.
var rs_on: bool = false
var swapped: bool = false           # the left-handed swap (SimSwap): the preset was mirrored; the law takes the swapped side's lockouts
var strike_style: String = "hold"   # "hold" or "toggle" (accessibility): a push starts the charge, the NEXT push throws it
var mirror_dpad: bool = false       # the D-pad mirror of the strike stick (a setting; the hub turns it on for a pad with no right stick)
var _strike: SimStrikeRead
var _law: SimStrikeLaw
var _left: SimLeftHand
## The target actions (switches.targetActions, off; docs/controls/target-actions.md): previous target, next target, partner and call. A press of a control a preset binds to one is an edge of the action,
## held in `_tedge` until a step takes it and read by the hub as `target_edges` after build(). Nothing in the layout or the code that reads it knows which control it was: the binding is data.
const TARGET_ACTIONS: Array = ["target_prev", "target_next", "target_partner", "target_call", "target_nearest", "target_auto"]   # the first five are the record's commands 1 to 5 in this order; the last flips a setting the hub holds
const TAUNT_ACTIONS: Array = ["taunt_1", "taunt_2", "taunt_3"]   # SimIntent.taunt 1, 2 and 3
const VIEW_ACTION: String = "partner_view"   # D-pad Up. A tap and a short hold, told apart at the hold line (hold_start): the camera's (switches.partnerView, never on the record) and, with the rings on, the ring's (on the record)
var view_events: Array = []        # "tap" and "hold" not yet taken (take_view)
var _view_t0: Dictionary = {}      # the control carrying the view press -> the tick it went down, or -1 once its hold is sent
var _click_chord: Array = []       # [a, b]: two clicks that together are target_auto (switches.targetClicks); a single action on either waits chordWindow ticks for the other
var _click_wait: Dictionary = {}   # click control -> the tick it went down, its own action not yet sent
var _brace_click: String = ""      # the click the brace button gave up to the clicks: it is the brace again when the brace's flick read is off (brace style "press")
var _target_single: Dictionary = {}    # control -> its target action (one control each)
var _target_chords: Array = []         # [{controls, action}]: a target action on two controls held together (the D-pad mirror's stand-in: Back and a direction); live only while the mirror is on
var _target_mods: Dictionary = {}      # the first control of a target chord (Back) -> true: held, it keeps the D-pad's strike from firing while the mirror is on
var target_mod_used: bool = false      # a target chord fired since its modifier (Back) went down: the host's hints toggle on Back waits for this to be false when it comes up (docs/controls/target-actions.md)
var _push_last: Vector2 = Vector2.ZERO # the move stick's last push beyond the dead zone, and when (the claw rule: a press of a target action keeps it)
var _push_tick: int = -1000
var _target_keep_until: int = -1       # build count up to which a kept push stands (switches.targetActions; data `target.keepStickTicks`)
var _tedge: Dictionary = {}            # action -> true: pressed since the last consumed step
var target_edges: Array = []           # the target actions pressed, as of the last build() (TARGET_ACTIONS order); [] while the switch is off
var _strike_control: String = ""    # the pad's strike stick
var _strike_keys: Array = []        # four controls, up left down right: the keyboard's arrow keys
var _mirror_keys: Array = []        # four controls, up left down right: the pad's D-pad mirror
var _strike_key: String = ""        # one control: strike toward the direction held on the movement keys or the left stick (the shared keyboard; a pad's L3 if the player binds it)
var _brace_key: String = ""         # one control: a brace read in the direction held at the press (timing-free; Accessibility's rule 5)
var brace_flick: bool = true        # the flick read of the brace (assist brace_style "press" turns it off, leaving the button)
var _brace_t0: int = -1000          # tick of the brace button's press, while its direction is still being taken
var _brace_was: bool = false
var _brace_peak: Vector2 = Vector2.ZERO
var _brace_pending: bool = false    # a brace read (from the flick or the button) waits for a step to take it
var _rs: Vector2 = Vector2.ZERO     # the pad's strike stick, x right and y up
var dodge_held: bool = false        # switches.dodgeHeld: the intent's dodgeHeld says the dodge control is physically down
var inert_knock: bool = false       # switches.inertKnock: a right-stick push on an inert layer (RT held, LB + RB) is told, once (docs/controls/inert-knock.md)
var _prev_strike_phase: int = 0     # the strike reader's phase last build (for the inert push's edge)
var dash_handover: bool = false     # switches.dashHandover: the dash is on from LT's press tick and only while it is held, no free lunge after a release (docs/controls/dash-handover.md)
var chord_pick: bool = false        # switches.chordPick: two attack edges on one tick are one blow, the biggest, and the smaller is told (docs/controls/chord-pick.md)
var _chord_dropped: Array = []      # [{k, why, t}]: the attack presses a chord let go of, joined to the strike law's list by take_dropped
var stall_keep: bool = false        # switches.stallKeep: keep the strike stick's furthest point between two builds (see _note_peak)
var _peak_rs: Vector2 = Vector2.ZERO    # the strike vector at its furthest, as the events reported it, since the last build
var _peak_pressed: bool = false         # a strike key was down at some moment since the last build
var in_struggle: bool = false       # the host says this slot's fighter is in a struggle (a beam clash, a finisher): the stick does nothing and the faces are free
var struggle_push: bool = false     # ... and that this player's push mode is the stick (struggle.pushMode, playable-build.md section 3): the stick is read as a strike stick in the struggle, a flick toward is his surge, away his let-go
var _push_prev: bool = false        # the last build was a stick-push struggle (its first tick lets go of a charge in hand)
var _b_hold_prev: bool = false      # B was held in the energy layer on the last build (E131: the stick is inert while it is)
var _inert_masks: Array = []        # the stance masks on which the strike stick does nothing (pure 4a: the power layer, and the lay), from data
var _brace_dir: int = 0             # a brace read waiting for a step to take it
## One-shot (accessibility, and touch Full by default): a TAP on a stance button arms that stance for the next blow, which clears it
## (or oneshot_ticks without one); a hold is momentary as usual; a tap on an armed button cancels it.
var stance_oneshot: bool = false
var _up_tick: Dictionary = {}       # control -> tick of its last release (the debounce)
var _last_as: Dictionary = {}       # control -> "base" or "layer": how its last press was taken
## "hold" (momentary, the default), "toggle" (the old latch) or "hybrid" (a tap latches, a hold is momentary: touch).
var mode_style: String = "hold"

# numbers, from data
var hold_start: int
var simple_medium_start: int = 12
var simple_heavy_start: int = 28
var live: int = 0                  # the live steps the sim took (consumed() calls): the clock a hit freeze stops
var sent: bool = false             # the host says this fighter is sent (launched): on a Simple slot Guard held is then the air brake's bit
var latch_charge: bool = false     # the slow buttons: a press latches the charge, the next press lets it go
var charges_off: bool = false      # the slow buttons never report held beyond the press tick
## Per action ("guard", "dodge", "power", "transform"): "hold" (the default) or "toggle". See the header and docs/controls/hold-toggles.md.
var hold_styles: Dictionary = {}
var _phys: Dictionary = {}         # control -> bool: the finger or key is down, whatever the layout feeds the code below (a toggled control stays "down" after it)
var _tog_action: Dictionary = {}   # control -> the toggleable action ("guard", "dodge", "power") it carries on its own, from the preset
var _tog_down: Dictionary = {}     # control -> true while a toggle holds it down
var guard_down: bool = false       # the host says so each tick: a fresh guard press is wanted (Pile-On): own blow has the guard down (DirHorde.guardDown) or a last hit holds them (DirFinish.holding)
var _tf_latch: Dictionary = {}     # single transform control -> true while a toggled transform counts without the finger
var _swallow: Dictionary = {}      # control -> true: its press cancelled a toggled transform, so its release does nothing
var _wound: Dictionary = {}        # action -> true for an edge the Simple attack made on its release: the blow is already wound, its level is off
# The left stick of an attack press: a hit-stop takes no intent, so the press waits, and the record that carries it holds the stick as it was at the press.
var _attack_new: bool = false      # an attack edge since the last build
var _other_new: bool = false       # a guard or dodge edge since the last build (a newer press takes the newer direction)
var _dir_held: bool = false        # a press is waiting to be taken: _press_dir is its stick
var _press_dir: Vector2 = Vector2.ZERO
var _latched: Dictionary = {}      # action -> true while its charge is latched on
var _latch_ctl: Dictionary = {}    # action -> the control that latched it
var _latch_swallow: Dictionary = {}   # control -> true: its press let a latch go, so its release does nothing
var transform_confirm: int
var chord_window: int
var lunge_ticks: int
var mode_cooldown: int
var debounce_ticks: int
var release_grace: int
var oneshot_ticks: int
var deadzone: float
var full_at: float
var quant: float
var trig_on: float
var trig_off: float


func _init(p_preset: Dictionary = {}) -> void:
	hold_start = SimInputData.ti(["tapHold", "holdStart"], 12)
	simple_medium_start = SimInputData.ti(["read", "simpleMediumStart"], 12)
	simple_heavy_start = SimInputData.ti(["read", "simpleHeavyStart"], 28)
	transform_confirm = SimInputData.ti(["tapHold", "transformConfirm"], 30)
	chord_window = SimInputData.ti(["tapHold", "chordWindow"], 6)
	lunge_ticks = SimInputData.ti(["dodge", "lungeTicks"], 12)
	mode_cooldown = SimInputData.ti(["mode", "toggleCooldown"], 12)
	debounce_ticks = SimInputData.ti(["read", "debounce"], 2)
	release_grace = SimInputData.ti(["stance", "releaseGrace"], 2)
	oneshot_ticks = SimInputData.ti(["stance", "oneshotTicks"], 90)
	mode_style = str(SimInputData.t(["mode", "style"], "hold"))
	deadzone = SimInputData.tf(["stick", "deadzone"], 0.2)
	full_at = SimInputData.tf(["stick", "fullAt"], 0.9)
	quant = float(SimInputData.ti(["stick", "quant"], 16))
	stall_keep = SimInputData.stall_keep_on()
	dodge_held = SimInputData.dodge_held_on()
	chord_pick = SimInputData.chord_pick_on()
	dash_handover = SimInputData.dash_handover_on()
	inert_knock = SimInputData.inert_knock_on()
	trig_on = SimInputData.tf(["stick", "triggerOn"], 0.35)
	trig_off = SimInputData.tf(["stick", "triggerOff"], 0.25)
	if not p_preset.is_empty():
		set_preset(p_preset)


## Take a preset (a dictionary from layouts.json) and index its bindings. Everything held is let go.
func set_preset(p: Dictionary) -> void:
	release_all()
	preset_id = str(p.get("id", ""))
	slot_flags = p.get("slot", {})
	_auto_mode = bool(slot_flags.get("autoMode", false))
	_mode = -1 if _auto_mode else 0
	_mode_latch = 0
	_single.clear()
	_chords.clear()
	_keys_move.clear()
	_stick_control = ""
	_hold_attack.clear()
	_transform_single.clear()
	_tog_action.clear()
	_target_single.clear()
	_target_chords.clear()
	_target_mods.clear()
	_click_chord = []
	_brace_click = str(p.get("braceClick", ""))
	_strike_control = ""
	_strike_keys = []
	_mirror_keys = []
	_strike_key = ""
	_brace_key = ""
	swapped = str(p.get("hand", "standard")) == "swapped"   # a swapped preset takes the swapped thumb's lockouts (SimSwap, strike.swapLockout)
	var own: Dictionary = {}   # control -> the actions it carries (any layer, any gesture)
	for b in p.get("bindings", []):
		if b["controls"].size() == 1:
			var oc: String = str(b["controls"][0])
			if not own.has(oc):
				own[oc] = []
			own[oc].append(b)
	for oc in own:
		if own[oc].size() == 1:
			var ob: Dictionary = own[oc][0]
			var oa: String = str(ob["action"])
			if (oa == "guard" or oa == "dodge" or oa == "power") and ob.get("layer", null) == null and ob.get("gesture", null) == null:
				_tog_action[oc] = oa
	for b in p.get("bindings", []):
		var controls: Array = b["controls"]
		var action: String = str(b["action"])
		var layer = b.get("layer", null)
		var gesture = b.get("gesture", null)
		if action == "move":
			if b.has("axis") and controls.size() == 4:
				_keys_move = controls.duplicate()
			elif controls.size() == 1:
				_stick_control = str(controls[0])
			continue
		if action == "pause" or action == "hints":
			continue   # the host's, not the sim's
		if TARGET_ACTIONS.has(action) or TAUNT_ACTIONS.has(action) or action == VIEW_ACTION:
			if action == "target_auto" and controls.size() == 2:
				_click_chord = controls.duplicate()
				continue
			if controls.size() == 1:
				_target_single[str(controls[0])] = action   # a press of this control is the action's edge (never a stance, a blow or a move)
			elif controls.size() == 2:
				_target_chords.append({"controls": controls.duplicate(), "action": action})   # a modifier held and a control pressed: live only while the D-pad mirror has the D-pad
				_target_mods[str(controls[0])] = true
			continue
		if action == "strike":
			if b.has("axis") and controls.size() == 4:
				_strike_keys = controls.duplicate()
			elif controls.size() == 1:
				_strike_control = str(controls[0])
			continue
		if action == "strike_mirror":
			_mirror_keys = controls.duplicate()
			continue
		if action == "strike_key":
			_strike_key = str(controls[0])
			continue
		if action == "brace_key":
			_brace_key = str(controls[0])
			continue
		if controls.size() > 1:
			_chords.append({"controls": controls.duplicate(), "action": action, "active": false, "since": 0, "sent": false, "latch": false})
			continue
		var c: String = str(controls[0])
		if not _single.has(c):
			_single[c] = []
		_single[c].append({"action": action, "layer": layer, "gesture": gesture})
		if gesture == "hold" and action == "upgrade_heavy":
			_hold_attack[c] = true
		if action == "transform" and layer == null:
			_transform_single[c] = true
	_build_right_hand()


## Whether a control is bound in this preset (the hub uses it to see which device is talking).
func has_control(c: String) -> bool:
	if _single.has(c) or c == _stick_control or _keys_move.has(c) or _target_live(c) or _target_mods.has(c):
		return true
	if _target_chord_on():
		for tc in _target_chords:
			if tc["controls"].has(c):
				return true
	if _click_chord.has(c) and c != _brace_ctl():
		return true
	if rs_on and (c == _strike_control or c == _strike_key or c == _brace_ctl() or _strike_keys.has(c) or _mirror_keys.has(c)):
		return true
	for ch in _chords:
		if ch["controls"].has(c):
			return true
	return false


## A target action pressed from a pad: the thumb has left the move stick for the D-pad, so the stick's last push stands for target.keepStickTicks builds (the claw rule, for every grip; a keyboard has no thumb to move).
func _target_kept(c: String) -> void:
	if c.begins_with("pad:") and _stick_control != "":
		_target_keep_until = tick + SimInputData.ti(["target", "keepStickTicks"], 6)


## A control that carries a target action now. The D-pad mirror of the strike stick keeps its priority (a setting; docs/controls/target-actions.md): while it is on, the D-pad is the strike stick and carries no target action.
func _target_live(c: String) -> bool:
	return _target_single.has(c) and c != _brace_ctl() and not (rs_on and mirror_dpad and _mirror_keys.has(c))


## The brace button's control: the preset's, or the click it gave up to the target clicks while the brace's flick read is off.
func _brace_ctl() -> String:
	if _brace_key != "":
		return _brace_key
	return "" if brace_flick else _brace_click


## A stick's click is a target control. The strike stick's click is nothing while that stick is out: a hard flick clicks it, and a surprise target is what Orb asked to be rid of.
func _click_is_flick(c: String) -> bool:
	if not rs_on or (c != "pad:l3" and c != "pad:r3"):
		return false
	var own: String = "pad:r3" if _strike_control == "pad:rs" else ("pad:l3" if _strike_control == "pad:ls" else "")
	return c == own and _rs.length() > SimInputData.tf(["target", "clickStickMax"], 0.35)


## A press of a target control: its action's edge, or, for a click that is half of the both-click chord, a short wait for the other.
func _target_press(c: String) -> void:
	if _click_is_flick(c):
		return
	if _click_chord.has(c) and c != _brace_ctl():
		var other: String = str(_click_chord[0] if c == str(_click_chord[1]) else _click_chord[1])
		if _down.get(other, false) and _press_tick.has(other) and tick - int(_press_tick[other]) <= chord_window and (_click_wait.has(other) or not _target_live(other)):
			_click_wait.erase(other)
			_tedge["target_auto"] = true
		elif _target_live(c):
			_click_wait[c] = tick
		return
	if _target_live(c):
		_action_down(c, str(_target_single[c]))
		if c != "pad:l3" and c != "pad:r3":
			_target_kept(c)   # a click never takes the thumb off its stick: only a button away from it keeps the push


## One of the targets, taunts or the view press went down on a control: an edge, or, for the view, the start of its tap or hold.
func _action_down(c: String, action: String) -> void:
	if action == VIEW_ACTION:
		_view_t0[c] = tick
	else:
		_tedge[action] = true


## Up let go short of the hold line ("tap") or reaching it ("hold"): the camera's event while the partner view is on, and the ring's edge, kept for the record until a step takes it, while the rings are on.
func _view(kind: String) -> void:
	if SimInputData.partner_view_on():
		view_events.append(kind)
	if SimInputData.rings_on():
		_tedge["ring_" + kind] = true


## The view presses of this pad or keyboard since the last call ("tap", "hold"). They are the camera's: never in the record.
func take_view() -> Array:
	var out: Array = view_events
	view_events = []
	return out


## A waiting click sends its own action: the other never came, or it was let go.
func _click_send(c: String) -> void:
	_click_wait.erase(c)
	if _target_live(c):
		_tedge[str(_target_single[c])] = true


## The mirror has the D-pad: a pad that strikes on the D-pad (a setting; docs/controls/target-actions.md) gives the four actions to a chord instead, the pad's Back button held and a direction.
func _target_chord_on() -> bool:
	return rs_on and mirror_dpad and not _target_chords.is_empty()


func _target_mod_down() -> bool:
	if not _target_chord_on():
		return false
	for m in _target_mods:
		if _down.get(m, false):
			return true
	return false


## Let go of everything: no stuck hold, no pending edge.
func release_all() -> void:
	_down.clear()
	_as.clear()
	_press_tick.clear()
	_held.clear()
	_aedge.clear()
	_tedge.clear()
	_click_wait.clear()
	_view_t0.clear()
	view_events.clear()
	target_edges = []
	target_mod_used = false
	_target_keep_until = -1
	_push_last = Vector2.ZERO
	_push_tick = -1000
	_special_edge = 0
	_let_go = false
	_tog_send.clear()
	_stick = Vector2.ZERO
	_rs = Vector2.ZERO
	_peak_rs = Vector2.ZERO
	_peak_pressed = false
	_analog_down.clear()
	_power_voided = false
	_chorded.clear()
	_lunge_until = -1
	_lunge_seen = false
	_tf_t0.clear()
	_tf_sent.clear()
	_atk.clear()
	_wound.clear()
	_attack_new = false
	_other_new = false
	_dir_held = false
	_latched.clear()
	_latch_ctl.clear()
	_latch_swallow.clear()
	_edge_t0 = -1
	_up_tick.clear()
	_last_as.clear()
	_phys.clear()
	_tog_down.clear()
	_tf_latch.clear()
	_swallow.clear()
	_stance_since.clear()
	_stance_off_t.clear()
	_stance_on = 0
	_stance_press_t.clear()
	_armed.clear()
	_last_mask = 0
	_mode_latch = 0
	if not _auto_mode:
		_mode = 0
	_right_hand_reset()
	for ch in _chords:
		ch["active"] = false
		ch["sent"] = false
		ch["latch"] = false


## The sensitivity of the triggers (the accessibility setting): they are down at `on` and up 0.1 below it.
func set_trigger_threshold(on: float) -> void:
	trig_on = clampf(on, 0.2, 0.6)
	trig_off = maxf(0.05, trig_on - 0.1)


## Whether the two slow-button settings are in force: never on a Simple preset, whose attack hold is a weight, not a charge.
func _latch_on() -> bool:
	return latch_charge and not charges_off and _hold_attack.is_empty()


func _charges_off_on() -> bool:
	return charges_off and _hold_attack.is_empty()


## Latched charge (accessibility): on a slow button (Y, B, A) a press starts the wind-up and its level stays on after the finger
## leaves; the next press of that button lets it go (a release, no new edge). Turning it off lets any latched charge go.
func set_latch_charge(on: bool) -> void:
	if on == latch_charge:
		return
	latch_charge = on
	_latched.clear()
	_latch_ctl.clear()
	_latch_swallow.clear()
	for a in ["heavy", "signature", "context"]:
		for c in _held.get(a, []).duplicate():
			if not _down.get(c, false):
				_hold_del(a, c)


## Charges off (accessibility): the slow buttons report held only on their press tick, so every press is a tap and never a charge.
func set_charges_off(on: bool) -> void:
	if on == charges_off:
		return
	charges_off = on
	_latched.clear()
	_latch_ctl.clear()
	_latch_swallow.clear()


## The host's word, each tick, that this slot's fighter is sent (launched). It reads sim state and changes only the intent the layout builds,
## which is recorded: a replay carries the bit it made (SimStance.air_brake_mask, switches.airBrakeGuard and airBrakeOverCharge).
func set_sent(on: bool) -> void:
	sent = on


## Switch the one-shot stance arming on or off. Switching it off disarms.
func set_stance_oneshot(on: bool) -> void:
	if on == stance_oneshot:
		return
	stance_oneshot = on
	_armed.clear()


## Read-only, for the HUD (nothing here is in the intent, the replay or the hash). The share of the one-shot window an armed stance
## has left: 1.0 on the tick it was armed, running down to 0.0 on the last tick before it lapses; 0.0 when `bit` is not armed.
func armed_share(bit: int) -> float:
	if not _armed.has(bit) or oneshot_ticks <= 0:
		return 0.0
	return clampf(float(oneshot_ticks - (tick - int(_armed[bit]))) / float(oneshot_ticks), 0.0, 1.0)


## The armed stance bits (LB 1, RB 2, RT 4, LT 8), a set; 0 when none is armed. Only the newest one is the stance (the mask is exclusive).
func armed_bits() -> int:
	var m: int = 0
	for b in _armed.keys():
		m |= int(b)
	return m


## The armed stance that was armed last (the one the mask reports), 0 when none.
func armed_newest() -> int:
	return SimStance.newest_of(armed_bits(), _armed)


## Whether the energy stance is latched on (the toggle and hybrid styles: a tap latches, the next tap puts it away).
func energy_latched() -> bool:
	return _mode_latch == 1 and mode_style != "hold"


## Change how the mode control works ("hold", "toggle" or "hybrid"). The same style again changes nothing.
func set_mode_style(s: String) -> void:
	if s == mode_style:
		return
	mode_style = s
	_mode_latch = 0
	if not _auto_mode:
		_mode = 0


## Whether a control is an attack button (light, heavy or signature, on any layer), the ones the debounce covers.
func _is_attack(c: String) -> bool:
	for b in _single.get(c, []):
		var a: String = str(b["action"])
		if a == "light" or a == "heavy" or a == "signature" or a == "context":
			return true
	return false


func _is_down(action: String) -> bool:
	return _held.get(action, []).size() > 0


func _hold_add(action: String, c: String) -> void:
	if not _held.has(action):
		_held[action] = []
	if not _held[action].has(c):
		_held[action].append(c)


func _hold_del(action: String, c: String) -> void:
	if _held.has(action):
		_held[action].erase(c)


## A control went down. Returns true if this preset uses it. The finger's own state is `_phys`; what the code below sees (`_down`, the holds)
## is the finger's under the "hold" style, and the toggle's under "toggle": the press that starts a toggled hold goes in as a press, the next
## press as the release (docs/controls/hold-toggles.md). A press that cancels a toggled transform goes in as nothing.
func press(c: String) -> bool:
	var r: bool = _press(c)
	_note_peak()
	return r


func _press(c: String) -> bool:
	if not has_control(c):
		return false
	if _phys.get(c, false):
		return true   # a repeat
	_phys[c] = true
	if _tf_cancel(c):
		return true
	if _tog_on(c):
		if _tog_down.get(c, false):
			if guard_down and _tog_action[c] == "guard":   # their own blow or last hit: this press is a fresh guard press, and the toggle stays on
				_aedge["guardPress"] = true
				_other_new = true
				_stance_press_t[SimStance.DEFENSIVE] = tick
				return true
			_tog_down.erase(c)
			_finger_release(c)   # the stop press: the release a held button would have made now
			return true
		_tog_down[c] = true
		_tog_send.erase(c)
	return _real_press(c)


## A control went up. A toggled control that is on stays down: the finger's release changes nothing.
func release(c: String) -> void:
	_release(c)
	_note_peak()


func _release(c: String) -> void:
	if not _phys.get(c, false):
		return
	_phys[c] = false
	if _swallow.get(c, false):
		_swallow.erase(c)
		return
	if _tog_down.get(c, false):
		return
	_finger_release(c)


## The control of the air brake and the skid: the dodge control (LT, Space, Period), or Guard on a Simple slot.
func _brake_action() -> String:
	return "guard" if _auto_mode else "dodge"


## A transformation's button: on a chord now, or was until the other finger came off (it stays one until it is pressed again).
func _part_of_chord(c: String) -> bool:
	return _in_chord(c) or bool(_chorded.get(c, false))


## The player's own finger (or, on a toggle, the second press) lets a control go. If it was the brake's button, and no other brake button is still held, this is the skid's let-go (docs/controls/brake-let-go.md).
## Every other way a hold ends (release_all for a lost pad or lost focus, a transformation's chord, a change of hold style) goes through _real_release alone and is never one.
func _finger_release(c: String) -> void:
	var act: String = _brake_action()
	var was: bool = _held.get(act, []).has(c) and not _part_of_chord(c)
	_real_release(c)
	if was and not _is_down(act) and SimInputData.skid_signals_on():
		_let_go = true


func _real_press(c: String) -> bool:
	if not has_control(c):
		return false
	if _down.get(c, false):
		return true   # a repeat
	if debounce_ticks > 0 and tick - int(_up_tick.get(c, -1000)) <= debounce_ticks and _last_as.get(c, "") == "base" and not _is_down("power") and _is_attack(c):
		_down[c] = true   # contact bounce: the same press, no new edge
		_as[c] = "base"
		for b in _single[c]:
			if b["layer"] == null and b["gesture"] == null and (str(b["action"]) == "light" or str(b["action"]) == "heavy" or str(b["action"]) == "context"):
				_hold_add(str(b["action"]), c)   # the level goes on without a gap
		return true
	_down[c] = true
	_press_tick[c] = tick
	_chorded.erase(c)
	_target_press(c)
	if _target_chord_on():
		for tc in _target_chords:
			if tc["controls"].has(c) and _down.get(str(tc["controls"][0]), false) and _down.get(str(tc["controls"][1]), false) and str(tc["controls"][1]) == c:
				_action_down(c, str(tc["action"]))
				target_mod_used = true
				_target_kept(c)
	if _single.has(c):
		var power_layer: bool = _is_down("power") or _armed.has(SimStance.CHARGING)   # the layer IS the charging stance, held or armed
		var took_layer: bool = false
		if power_layer:
			var dropped: bool = false
			for b in _single[c]:
				if b["layer"] == "power":
					var act: String = str(b["action"])
					if SimInputData.specials_off() and (act == "special1" or act == "special2" or act == "special3" or act == "special_auto"):
						dropped = true   # the specials are off: this press is the plain blow of its base binding, and it drops the charge (docs/design/pad-first-press.md)
						continue
					took_layer = true
					_layer_press(act, c)
			if dropped and not took_layer:
				_held.erase("power")
		if took_layer:
			_as[c] = "layer"
		else:
			_as[c] = "base"
		_last_as[c] = _as[c]
		if not took_layer:
			for b in _single[c]:
				if b["layer"] == null and b["gesture"] == null:
					if _hold_attack.has(c) and str(b["action"]) == "light":
						continue   # a hold-attack control fires its light on release (or a heavy at holdStart)
					_base_press(str(b["action"]), c)
			if _hold_attack.has(c):
				_atk[c] = {"t0": live, "fired": false}
	_check_chords(c)
	return true


func _real_release(c: String) -> void:
	if not _down.get(c, false):
		return
	_down[c] = false
	if _click_wait.has(c):
		_click_send(c)   # a quick click: no wait left to make
	if _view_t0.has(c):
		if int(_view_t0[c]) >= 0:
			_view("tap")   # let go short of the hold line
		_view_t0.erase(c)
	if _target_mods.has(c):
		target_mod_used = false
	_up_tick[c] = tick
	if _as.get(c, "") == "base" and _single.has(c):
		for b in _single[c]:
			if b["layer"] == null and b["gesture"] == null:
				_base_release(str(b["action"]), c)
		if _atk.has(c):
			# The Simple attack: the hold was the wind-up, and the blow goes now at the weight it reached, in live ticks.
			# The edge carries its level OFF (`_wound`): the hold was the wind-up and it is over, which is how the director tells this
			# blow from a press of the same cell (Y's `signature` edge always has its level on, on the tick of its press).
			var held: int = live - int(_atk[c]["t0"])
			if held >= simple_heavy_start:
				_aedge["signature"] = true
				_wound["signature"] = true
			elif held >= simple_medium_start:
				_aedge["heavy"] = true
				_wound["heavy"] = true
			else:
				_aedge["light"] = true
				_wound["light"] = true
			_attack_new = true
			_atk.erase(c)
	elif _as.get(c, "") == "layer" and _single.has(c):
		for b in _single[c]:
			if b["layer"] == "power" and str(b["action"]) == "signature":
				_hold_del("signature", c)   # the ultimate's hold ends with the button
	_as.erase(c)
	if _tf_t0.has(c) and not _tf_sent.get(c, false) and _transform_toggle():
		_tf_latch[c] = true   # a toggled transform: the count goes on without the finger
	else:
		_tf_t0.erase(c)
		_tf_sent.erase(c)
	for ch in _chords:
		if ch["controls"].has(c) and ch["active"] and not ch["latch"]:
			ch["active"] = false
			ch["sent"] = false
	_chorded.erase(c)


## An analog trigger or a similar 0 to 1 control, made digital with hysteresis (stick.triggerOn and triggerOff).
func analog(c: String, v: float) -> void:
	var on: bool = _analog_down.get(c, false)
	if not on and v >= trig_on:
		_analog_down[c] = true
		press(c)
	elif on and v <= trig_off:
		_analog_down[c] = false
		release(c)


## The pad stick, x right and y up, each -1 to 1 as the device reports it.
func axis(c: String, x: float, y: float) -> void:
	if c == _stick_control:
		_stick = Vector2(x, y)
	elif rs_on and c == _strike_control:
		_rs = Vector2(x, y)
	_note_peak()


## No input lost in a stall (switches.stallKeep). Every event that can change the strike stick calls this: it keeps the furthest point the events reported (the strike vector as the layout sees it: the
## pad stick, the D-pad mirror, the arrow keys, a strike key) and whether a strike key was down, since the last build. The build reads it once, so a flick that rose and fell between two steps
## (a page that hitched, the steps after it reading one snapshot) is still a flick. Only events count: a stick held still across builds has no event, so its live value is read as it always was.
func _note_peak() -> void:
	if not stall_keep or not rs_on or _strike == null:
		return
	var sv: Array = _strike_vector()
	var v: Vector2 = sv[0]
	if _strike.deflection(v.x, v.y) > _strike.deflection(_peak_rs.x, _peak_rs.y):
		_peak_rs = v
	if sv[1]:
		_peak_pressed = true


## This build's strike vector, or the furthest point the events reported since the last build when that was past the request line and the stick is back under the release line now: a flick that
## came and went. A stick that is still out, or only wobbling, is read as it is.
func _take_peak(sv: Array) -> Array:
	var v: Vector2 = sv[0]
	var pressed: bool = sv[1]
	if _strike.deflection(_peak_rs.x, _peak_rs.y) >= _strike.on_at and _strike.deflection(v.x, v.y) < _strike.off_at:
		v = _peak_rs
	if _peak_pressed:
		pressed = true
	return [v, pressed]


## The build has read it: what comes next is what the next events report.
func _reset_peak() -> void:
	_peak_rs = Vector2.ZERO
	_peak_pressed = false


func _layer_press(action: String, c: String) -> void:
	_power_voided = true
	match action:
		"special1":
			_special_edge = 1
			_attack_new = true
		"special2":
			_special_edge = 2
			_attack_new = true
		"special3":
			_special_edge = 3
			_attack_new = true
		"special_auto":
			_special_edge = 7
			_attack_new = true
		"signature":
			_aedge["signature"] = true
			_attack_new = true
			_hold_add("signature", c)   # B held in the charging stance (the ultimate's hold): sigHeld


func _base_press(action: String, c: String) -> void:
	match action:
		"guard":
			_hold_add("guard", c)
			_aedge["guardPress"] = true
			_other_new = true
			_stance_press_t[SimStance.DEFENSIVE] = tick
		"dodge":
			_hold_add("dodge", c)
			_aedge["dodge"] = true
			_other_new = true
			_dodge_t0 = tick
			_stance_press_t[SimStance.MANOEUVRE] = tick
		"power":
			_hold_add("power", c)
			_aedge["powerPress"] = true
			_power_t0 = tick
			_power_voided = false
			_stance_press_t[SimStance.CHARGING] = tick
		"transform":
			_tf_t0[c] = tick
		"mode":
			_hold_add("mode", c)
			_aedge["mode"] = true
			_mode_t0 = tick
			_stance_press_t[SimStance.ENERGY] = tick
		"light":
			_hold_add(action, c)
			_aedge[action] = true
			_attack_new = true
		"heavy", "signature", "context":   # the slow buttons Y, B and A (sigHeld and contextHeld are their levels)
			if _latch_on() and _latched.get(action, false):
				# The press that lets a latched charge go: the level falls and no edge is sent (the director reads a release).
				_latched[action] = false
				_hold_del(action, str(_latch_ctl.get(action, c)))
				_latch_swallow[c] = true
				return
			if not _charges_off_on():   # charges off: on for the press tick only (the edge), so a press is always a tap
				_hold_add(action, c)
			_aedge[action] = true
			_attack_new = true


func _base_release(action: String, c: String) -> void:
	match action:
		"guard":
			_hold_del(action, c)
			_oneshot_tap(SimStance.DEFENSIVE, c)
		"dodge":
			_hold_del(action, c)
			_oneshot_tap(SimStance.MANOEUVRE, c)
		"light":
			_hold_del(action, c)
		"heavy", "signature", "context":
			if _latch_swallow.get(c, false):
				_latch_swallow.erase(c)   # the press that let a latched charge go: its release does nothing
				return
			if _latch_on():
				_latched[action] = true   # the charge stays on after the finger leaves, until this button is pressed again
				_latch_ctl[action] = c
				return
			_hold_del(action, c)
		"mode":
			_hold_del("mode", c)
			if mode_style == "hybrid" and tick - _mode_t0 < hold_start:
				_mode_latch = 1 - _mode_latch   # a tap latches; a hold gave the mode back on release
			if mode_style == "hold":   # the toggle and the hybrid latch ARE the arming for energy; the one-shot is not stacked on them
				_oneshot_tap(SimStance.ENERGY, c)
		"power":
			_hold_del("power", c)
			if not _is_down("power") and not _power_voided and not _chorded.get(c, false) and tick - _power_t0 < hold_start:
				_aedge["powerTap"] = true
			_oneshot_tap(SimStance.CHARGING, c)


## A stance button was let go: if one-shot is on and it was a tap (not part of the transform chord), it arms the stance for the next
## blow, or cancels it if it was already armed.
func _oneshot_tap(bit: int, c: String) -> void:
	if not stance_oneshot or _chorded.get(c, false):
		return
	if tick - int(_stance_press_t.get(bit, -1000)) >= hold_start:
		return
	if _armed.has(bit):
		_armed.erase(bit)
	else:
		_armed[bit] = tick


## The hold styles (docs/controls/hold-toggles.md). "toggle" for an action makes its control's press start the hold and its next press stop it.
func _tog_on(c: String) -> bool:
	return _tog_action.has(c) and str(hold_styles.get(_tog_action[c], "hold")) == "toggle"


func _transform_toggle() -> bool:
	return str(hold_styles.get("transform", "hold")) == "toggle"


## Change one action's style ("guard", "dodge", "power" or "transform"; "hold" or "toggle"). The same style again changes nothing. Leaving
## the toggle lets the toggled holds go (a finger still on a control keeps it down until it lifts); changing Transform's cancels a count.
func set_hold_style(action: String, style: String) -> void:
	style = "toggle" if style == "toggle" else "hold"
	if str(hold_styles.get(action, "hold")) == style:
		return
	hold_styles[action] = style
	if action == "transform":
		_tf_cancel_all()
		return
	for c in _tog_action.keys():
		if _tog_action[c] == action and _tog_down.get(c, false):
			_tog_down.erase(c)
			if not _phys.get(c, false):
				_real_release(c)


## Let go of every toggled hold and cancel a toggled transform that is counting (a finger still on a control keeps it until it lifts). The host
## may call it when the fighter is knocked out or launched; nothing in the input layer calls it (a held finger is not let go by a hit either).
func let_go_toggles() -> void:
	for c in _tog_down.keys():
		_tog_down.erase(c)
		if not _phys.get(c, false):
			_real_release(c)
	_tf_cancel_all()


func _tf_cancel_all() -> void:
	for c in _tf_latch.keys():
		_tf_t0.erase(c)
	_tf_latch.clear()
	for ch in _chords:
		if ch["latch"]:
			_chord_cancel(ch)


## A press that cancels a toggled transform that is counting (a single control, or either control of the chord). The press does nothing else.
func _tf_cancel(c: String) -> bool:
	if _tf_latch.get(c, false):
		_tf_latch.erase(c)
		_tf_t0.erase(c)
		_swallow[c] = true
		return true
	for ch in _chords:
		if ch["latch"] and ch["active"] and not ch["sent"] and ch["controls"].has(c):
			_chord_cancel(ch)
			_swallow[c] = true
			return true
	return false


## End a toggled transform chord's count with nothing sent: the toggled holds of its controls go, a finger still down keeps its control.
func _chord_cancel(ch: Dictionary) -> void:
	ch["active"] = false
	ch["sent"] = false
	ch["latch"] = false
	for k in ch["controls"]:
		if _tog_down.get(k, false):
			_tog_down.erase(k)
			_real_release(k)
	for k in ch["controls"]:
		_chorded.erase(k)


## A toggled transform chord was sent: the toggled holds of its controls are part of it and go with it; the chord ends once no control is down
## (a finger still holding one ends it with the release, as a held transform does).
func _chord_done(ch: Dictionary) -> void:
	ch["latch"] = false
	for k in ch["controls"]:
		if _tog_down.get(k, false):
			_tog_down.erase(k)
			_real_release(k)
	for k in ch["controls"]:
		if _down.get(k, false):
			return
	ch["active"] = false
	ch["sent"] = false


func _check_chords(c: String) -> void:
	for ch in _chords:
		if not ch["controls"].has(c):
			continue
		var all_down := true
		var lo: int = 1 << 30
		var hi: int = -(1 << 30)
		for k in ch["controls"]:
			if not _down.get(k, false):
				all_down = false
				break
			var pt: int = int(_press_tick.get(k, tick))
			lo = mini(lo, pt)
			hi = maxi(hi, pt)
		if all_down and hi - lo <= chord_window and not ch["active"]:
			ch["active"] = true
			ch["since"] = tick
			ch["sent"] = false
			ch["latch"] = _transform_toggle()   # a toggled transform: it counts on after the fingers leave, until it is sent or cancelled
			for k in ch["controls"]:
				_chorded[k] = true


## The stance bits of a pending or held transform chord: its two controls are left out of the stance, whatever they are bound to.
func _chord_stance_bits() -> int:
	var m: int = 0
	for ch in _chords:
		if ch["action"] == "transform" and ch["active"]:
			for k in ch["controls"]:
				for pair in [["guard", 1], ["mode", 2], ["power", 4], ["dodge", 8]]:
					if _held.get(pair[0], []).has(k):
						m |= int(pair[1])
	return m


func _chord_active_on(action: String) -> bool:
	for ch in _chords:
		if ch["active"]:
			for k in ch["controls"]:
				if _held.get(action, []).has(k):
					return true
	return false


func _axis_value(a: float) -> float:
	var m: float = absf(a)
	if m <= deadzone:
		return 0.0
	var s: float = clampf((m - deadzone) / (full_at - deadzone), 0.0, 1.0)
	s = roundf(s * quant) / quant
	return s if a > 0.0 else -s


## One fixed tick: advance the clock and return the intent v2 for it.
func build() -> SimIntent:
	if _edge_t0 < 0 and (not _aedge.is_empty() or _special_edge != 0):
		_edge_t0 = tick   # pressed since the last build: it waits from here
	tick += 1
	for c in _click_wait.keys():
		if tick - int(_click_wait[c]) > chord_window:
			_click_send(c)
	for c in _view_t0:
		if int(_view_t0[c]) >= 0 and tick - int(_view_t0[c]) >= hold_start:
			_view("hold")
			_view_t0[c] = -1   # sent: its release is nothing
	var i := SimIntent.new()
	# Move: a pad stick through the dead zone and the per-axis gate; keys as +-1, as the keyboard always was.
	if _stick_control != "":
		var st: Vector2 = _stick
		if _axis_value(st.x) != 0.0 or _axis_value(st.y) != 0.0:
			_push_last = st
			_push_tick = tick
		elif tick <= _target_keep_until and tick - _push_tick <= 2 * maxi(1, SimInputData.ti(["target", "keepStickTicks"], 6)):
			st = _push_last   # the thumb left the stick for the D-pad: the last push stands a few ticks (the claw rule)
		i.mx = _axis_value(st.x)
		i.my = _axis_value(st.y)
	elif _keys_move.size() == 4:
		i.my = (1.0 if _down.get(_keys_move[0], false) else 0.0) - (1.0 if _down.get(_keys_move[2], false) else 0.0)
		i.mx = (1.0 if _down.get(_keys_move[3], false) else 0.0) - (1.0 if _down.get(_keys_move[1], false) else 0.0)
	# The transform: a chord counted from when both were down, or a single control held.
	var tf: bool = false
	for ch in _chords:
		if ch["action"] == "transform" and ch["active"] and not ch["sent"] and tick - int(ch["since"]) >= transform_confirm:
			ch["sent"] = true
			tf = true
			if ch["latch"]:
				_chord_done(ch)
	var done: Array = []
	for c in _tf_t0:
		if (_down.get(c, false) or _tf_latch.get(c, false)) and not _tf_sent.get(c, false) and tick - int(_tf_t0[c]) >= transform_confirm:
			_tf_sent[c] = true
			tf = true
			if _tf_latch.get(c, false):
				done.append(c)
	for c in done:   # a toggled transform that was sent with no finger on it is finished
		_tf_latch.erase(c)
		_tf_t0.erase(c)
		_tf_sent.erase(c)
	i.transform = tf
	# Guard: held, and its press edge for the perfect block.
	i.guard = _is_down("guard")
	i.guardPress = _aedge.has("guardPress")
	# Dodge: the edge on press, a free lunge (today's dash) for lungeTicks, a sprint once held holdStart ticks.
	var chord_dodge: bool = _chord_active_on("dodge")
	i.dodge = _aedge.has("dodge")
	if i.dodge and not _lunge_seen:
		_lunge_seen = true
		_lunge_until = tick + lunge_ticks
	var sprinting: bool = (_is_down("dodge") and tick - _dodge_t0 >= hold_start and not chord_dodge) or sprint_override
	i.sprint = sprinting
	# Power: held, its press, the tap on release, and the channel once held holdStart ticks.
	var chord_power: bool = _chord_active_on("power")
	i.power = _is_down("power") and not chord_power
	i.powerPress = _aedge.has("powerPress")
	i.powerTap = _aedge.has("powerTap")
	var channel: bool = _is_down("power") and tick - _power_t0 >= hold_start and not chord_power and not _power_voided
	# Attacks, the layer and the rest: edges as they landed.
	i.light = _aedge.has("light")
	i.heavy = _aedge.has("heavy")
	i.sig = _aedge.has("signature")
	i.context = _aedge.has("context")
	i.sigHeld = _is_down("signature") or (_aedge.has("signature") and not _wound.has("signature"))        # B held (the signature's held reading), on any layer
	i.contextHeld = _is_down("context") or _aedge.has("context")        # A held (the channel, the zip tackle)

	i.special = _special_edge
	# The attack levels: a press shorter than a tick still counts for its tick; a hold-gesture control reads as light until
	# holdStart and as heavy from then on (the upgrade).
	var l_held: bool = _is_down("light") or (_aedge.has("light") and not _wound.has("light"))
	var h_held: bool = _is_down("heavy") or (_aedge.has("heavy") and not _wound.has("heavy"))
	for c in _atk:
		# The Simple attack's level is the weight the hold has reached (live ticks): light, then medium (heavyHeld), then heavy (sigHeld).
		var hl: int = live - int(_atk[c]["t0"])
		if hl >= simple_heavy_start:
			h_held = false
			l_held = false
			i.sigHeld = true
		elif hl >= simple_medium_start:
			h_held = true
			l_held = false
		else:
			l_held = true
	i.lightHeld = l_held
	i.heavyHeld = h_held
	# Mode, sent every tick; -1 when the layout leaves it to the director. Momentary by default: energy while the control is
	# down (a press shorter than a tick still counts for its tick); "toggle" latches with a cooldown; "hybrid" latches on a tap.
	if _auto_mode:
		i.mode = -1
	elif mode_style == "toggle":
		if _aedge.has("mode") and tick - _mode_t >= mode_cooldown:
			_mode = 1 - _mode
			_mode_t = tick
		i.mode = _mode
	else:
		i.mode = 1 if (_is_down("mode") or _aedge.has("mode")) else _mode_latch
	# The stances (SimStance): which stance buttons are on, which went on last, and the one number the layout reports.
	var mode_on: bool = (i.mode == 1)
	var on_now: int = (1 if (_is_down("guard") or _aedge.has("guardPress")) else 0) | (2 if mode_on else 0) | (4 if (_is_down("power") or _aedge.has("powerPress")) else 0) | (8 if (_is_down("dodge") or _aedge.has("dodge") or sprint_override) else 0)
	for b in SimStance.BITS:
		if on_now & b != 0:
			if _stance_on & b == 0:
				_stance_since[b] = tick
		elif _stance_on & b != 0:
			_stance_off_t[b] = tick
	_stance_on = on_now
	var for_mask: int = on_now
	var since: Dictionary = _stance_since.duplicate()
	if release_grace > 0:
		for b in SimStance.BITS:   # a button let go a moment ago still holds the mask, so a flutter does not flicker the stance
			if on_now & b == 0 and _last_mask & b != 0 and tick - int(_stance_off_t.get(b, -1000)) < release_grace:
				for_mask |= b
	for b in _armed.keys():   # a one-shot: armed by a tap, cleared by the next blow or by oneshot_ticks
		if tick - int(_armed[b]) > oneshot_ticks:
			_armed.erase(b)
		else:
			for_mask |= int(b)
			since[b] = maxi(int(since.get(b, -1000000)), int(_armed[b]))
	for_mask &= ~_chord_stance_bits()   # a pending transform chord changes no stance
	var mask: int = SimStance.resolve(for_mask, SimStance.newest_of(for_mask, since), SimStance.hybrids())
	i.stanceMask = mask
	if SimInputData.signature_rt_only() and (mask & SimStance.CHARGING) == 0 and (mask != 0 or i.mode == 1) and not (SimInputData.driver_on_rb() and ((mask & SimStance.ENERGY) != 0 or i.mode == 1)) and not (SimInputData.flight_strike_b() and (mask & SimStance.MANOEUVRE) != 0 and (for_mask & (SimStance.DEFENSIVE | SimStance.ENERGY)) == 0 and i.mode != 1):
		# The signature is RT + B only: with any other stance held, B is the heavy of that stance (its edge and its level), so a guard or a dodge never fires a beam by accident.
		if i.sig:
			i.sig = false
			i.heavy = true
		if i.sigHeld:
			i.sigHeld = false
			i.heavyHeld = true
	# Exclusive: a stance button that is not the reported stance reports nothing of its own (its edges to RT's burst, and the dodge
	# edge, always report).
	i.guard = i.guard and (mask & SimStance.DEFENSIVE) != 0
	i.guardPress = i.guardPress and (mask & SimStance.DEFENSIVE) != 0
	sprinting = sprinting and (mask & SimStance.MANOEUVRE) != 0
	i.sprint = sprinting
	i.stanceMask = SimStance.air_brake_mask(mask, sent, _auto_mode, on_now | for_mask)   # sent: the brake's button held is the brake's bit, over RT and, on a Simple slot, from Guard
	i.brakeLetGo = _let_go
	for c in _held.get(_brake_action(), []):
		if _tog_down.get(c, false) and not _tog_send.has(c):
			_tog_send[c] = send
	i.brakeHeld = SimInputData.skid_signals_on() and _is_down(_brake_action())   # the finger on the brake's button (or its toggle on), whatever else is held
	if not _auto_mode:
		i.mode = 1 if ((mode_on or _armed.has(SimStance.ENERGY)) and (mask & SimStance.ENERGY) != 0) else 0   # an armed one-shot energy stance makes the next blow energy
	if rs_on:
		_right_hand(i, mask)
	if chord_pick:
		_pick_chord(i)
	if not _armed.is_empty() and (i.light or i.heavy or i.sig or i.context or i.special != 0):
		_armed.clear()
	_last_mask = mask
	# How long the oldest edge waited: 0 on a live tick (pressed since the last build, taken by this one); one more for each build a
	# freeze held it. An edge this build made itself (a hold reaching holdStart) waits 0.
	if _edge_t0 < 0 and (not _aedge.is_empty() or _special_edge != 0):
		_edge_t0 = tick - 1
	i.waited = clampi(tick - 1 - _edge_t0, 0, 15) if _edge_t0 >= 0 else 0
	# Today's fields, until I3: a lunge or a sprint is the dash, the channel is the charge.
	if dash_handover:
		# Game Design's ruling (2026-11-08, c): LT's high speed is on from the press tick, only while LT is held (the dodge edge is the first tick), and ends when it is let go of: a tap is the slip, not a 12-tick lunge.
		i.dash = sprinting or ((_is_down("dodge") or i.dodge) and not chord_dodge and (mask & SimStance.MANOEUVRE) != 0)
	else:
		i.dash = sprinting or tick <= _lunge_until
	i.charge = channel
	i.stance = -1.0
	target_edges = []
	for a in TARGET_ACTIONS:
		if _tedge.has(a):
			target_edges.append(a)
	if SimInputData.right_stick_on() and not target_edges.is_empty() and target_edges[0] != "target_auto":   # the command rides the second word, which is the right stick's: with it off the record is what it always was
		i.targetCmd = TARGET_ACTIONS.find(target_edges[0]) + SimIntent.TARGET_PREV   # two on one tick: the first in TARGET_ACTIONS order (auto is last and is no command)
	if i.targetCmd == 0 and SimInputData.rings_on():   # a target command wins the field; a hold wins over a tap still waiting
		if _tedge.has("ring_hold"):
			i.targetCmd = SimIntent.RING_LOCK
		elif _tedge.has("ring_tap"):
			i.targetCmd = SimIntent.RING_TAP
	for k in range(TAUNT_ACTIONS.size()):   # a taunt is no attack: it takes no armed stance and no waited count; two on one tick are the first
		if _tedge.has(TAUNT_ACTIONS[k]):
			i.taunt = k + 1
			break
	# Last, so everything above read the live stick: the first record of a press keeps its stick until the sim takes it.
	if _attack_new or (_dir_held and _other_new):
		_press_dir = Vector2(i.mx, i.my)
		_dir_held = true
	elif _dir_held:
		i.mx = _press_dir.x
		i.my = _press_dir.y
	_attack_new = false
	_other_new = false
	return i


## The quick read's pre-read of the strike stick, for the pose and nothing else (never in the intent, never in the hash): {"dir": 1 up, 2 down, 3 left,
## 4 right, "depth": 0 to 1 toward the request} while the stick leans before its request starts; {} otherwise, or with the quick read off. Render-only.
func strike_pre() -> Dictionary:
	if _strike == null or not SimInputData.quick_on() or _strike.pre_dir == SimStrikeRead.NONE:
		return {}
	return {"dir": _strike.pre_dir, "depth": _strike.pre_depth}


## Make the readers the preset asks for. The right-hand attacks need the switch AND a strike control in the preset (a Simple preset has none, so Simple
## keeps its own grammar). Called by set_preset.
func _build_right_hand() -> void:
	rs_on = SimInputData.right_stick_on() and (_strike_control != "" or not _strike_keys.is_empty() or _strike_key != "" or _brace_key != "")
	if rs_on:
		_strike = SimStrikeRead.new()
		_strike.toggle = (strike_style == "toggle")
		_law = SimStrikeLaw.new(swapped)
		_left = SimLeftHand.new()
		_inert_masks = []
		for m in SimInputData.t(["strike", "inertMasks"], [SimStance.HYBRID_WARD, SimStance.CHARGING]):
			_inert_masks.append(int(m))
	else:
		_strike = null
		_law = null
		_left = null
	_brace_dir = 0
	_brace_pending = false
	brace_flick = true


## The left-handed swap (SimSwap) was turned on or off for this pad: the law takes that side's lockouts. The preset itself is swapped by the hub.
func set_swapped(on: bool) -> void:
	if on == swapped:
		return
	swapped = on
	if rs_on:
		_law = SimStrikeLaw.new(swapped)


func set_strike_style(style: String) -> void:
	if style == strike_style:
		return
	strike_style = style
	if _strike != null:
		_strike.toggle = (style == "toggle")


func set_mirror_dpad(on: bool) -> void:
	if on != mirror_dpad:
		_peak_rs = Vector2.ZERO   # a peak the D-pad mirror made belongs to the setting it was made under (switches.stallKeep)
		_peak_pressed = false
	mirror_dpad = on


## The brace's assist (hub `set_brace_style`): "flick" (the default) reads a flick from rest with LB down, "press" turns that read off and leaves the brace
## BUTTON (timing-free: the direction is the one held at the press). A tremor thumb then never sets a read by accident.
func set_brace_flick(on: bool) -> void:
	brace_flick = on
	if _left != null:
		_left.flick_on = on


## The host's word each tick that this slot's fighter is in a struggle (a beam clash, the finisher's contest). GD's ruling: in a struggle the stick does
## nothing (the surges are face presses on a pulse, and a sweep alongside them would pair the stick and a button in one beat). The layout makes it so:
## a started strike is cancelled, the stick is ignored until it rests, and the faces are free at once (no wait, no queue). Only a preset with a strike control reads it.
## `push` is the host's second word, true when this player's push mode is the stick (the director's DirBeam.pushModeOf): then the stick is NOT inert in the struggle. It reads as in
## any strike (a flick is a request edge with its direction; it has to come back under the release line before the next counts), and the director takes the edge as the push
## (toward) or the let-go (away); the faces are still free and the director gives them no meaning (docs/controls/push-stick.md).
func set_struggle(on: bool, push: bool = false) -> void:
	in_struggle = on
	struggle_push = on and push


func _right_hand_reset() -> void:
	_rs = Vector2.ZERO
	_b_hold_prev = false
	in_struggle = false
	struggle_push = false
	_push_prev = false
	_brace_pending = false
	_brace_t0 = -1000
	_brace_was = false
	_brace_dir = 0
	if _strike != null:
		_strike.reset()
	if _law != null:
		_law.reset()
	if _left != null:
		_left.reset()


## The brace BUTTON (timing-free): pressed, it takes the direction held on the left stick or the movement keys over `settle` ticks (the strongest push in the window)
## and sets the read then; with no direction held it sets the read with direction 0 (the director picks). No LB, no flick speed, no second press.
func _brace_button(lv: Vector2, tick: int) -> void:
	var bc: String = _brace_ctl()
	if bc == "":
		return
	var d: bool = _down.get(bc, false)
	if d and not _brace_was:
		_brace_t0 = tick
		_brace_peak = lv
	_brace_was = d
	if _brace_t0 < 0:
		return
	if lv.length() > _brace_peak.length():
		_brace_peak = lv
	if tick >= _brace_t0 + _left.settle:
		_brace_pending = true
		_brace_dir = SimStrikeRead.quadrant(_brace_peak.x, _brace_peak.y) if _brace_peak.length() >= _left.off_at else 0
		_brace_t0 = -1000


## A digital direction from four controls (up, left, down, right) as held.
func _dir_of(keys: Array) -> Vector2:
	if keys.size() != 4:
		return Vector2.ZERO
	return Vector2((1.0 if _down.get(keys[3], false) else 0.0) - (1.0 if _down.get(keys[1], false) else 0.0), (1.0 if _down.get(keys[0], false) else 0.0) - (1.0 if _down.get(keys[2], false) else 0.0))


## The strike stick this build: a vector (x right, y up) and whether a strike KEY is down (a press with no push). The pad's stick wins; then the D-pad
## mirror (when it is on), the arrow keys, and the strike key with the movement keys it is held with.
func _strike_vector() -> Array:
	var v: Vector2 = Vector2.ZERO
	var pressed: bool = false
	if _strike_control != "":
		v = _rs
	if _strike.deflection(v.x, v.y) <= 0.0 and mirror_dpad and not _mirror_keys.is_empty() and not _target_mod_down():
		v = _dir_of(_mirror_keys)   # (with the target modifier held, the D-pad's directions are the four actions, not a strike)
	if _strike.deflection(v.x, v.y) <= 0.0 and not _strike_keys.is_empty():
		v = _dir_of(_strike_keys)
	if _strike_key != "" and _down.get(_strike_key, false):
		pressed = true
		if _keys_move.size() == 4:
			v = _dir_of(_keys_move)
		elif _stick_control != "":
			v = _stick   # a pad: the strike button takes its direction from the left stick (Accessibility's one-stick form)
	return [v, pressed]


## The face presses the strike law let go of since the last call, [{k, why, t}], and the list starts again (docs/controls/refusals.md). [] when the right-hand switch is off.
## A push on a layer where the stick is inert goes to the reader's IGNORED phase (RT held: the charge owns the stick; LB + RB): nothing started and nothing said. With switches.inertKnock the push is told once, on the
## build the reader goes IGNORED: the refusal "charging" (RT) or "warding" (LB + RB), through the same dropped list the hub knocks from. A struggle's flick, a stick-push struggle and the Driver's bank are not told here.
func _note_inert(mask: int, push_live: bool, in_struggle: bool) -> void:
	var now: int = _strike.phase
	if now == SimStrikeRead.IGNORED and _prev_strike_phase != SimStrikeRead.IGNORED and not push_live and not in_struggle and _inert_masks.has(mask):
		_chord_dropped.append({"k": "stick", "why": "charging" if mask == SimStance.CHARGING else "warding", "t": tick})
	_prev_strike_phase = now


func take_dropped() -> Array:
	var d: Array = []
	if _law != null:
		d = _law.dropped
		_law.dropped = []
	if not _chord_dropped.is_empty():
		d = d + _chord_dropped
		_chord_dropped = []
	return d


## Two attack edges on one tick (B with X or Y; X with Y) used to reach the director together, and SimControl takes one attack a tick: the light, then the heavy, then the signature, so a B pressed with an X was
## dropped with no word (14 of Orb's presses). With switches.chordPick the biggest press goes (signature over heavy over light) and each smaller one is let go of and told: the code "chord" in take_dropped, so the hub
## knocks the pad once and UI can say "One at a time". The held fields are not touched. Resolved here, before the intent is recorded, so a replay carries the pick.
func _pick_chord(i: SimIntent) -> void:
	var n: int = (1 if i.light else 0) + (1 if i.heavy else 0) + (1 if i.sig else 0)
	if n < 2:
		return
	if i.sig:
		if i.heavy:
			i.heavy = false
			_chord_dropped.append({"k": "heavy", "why": "chord", "t": tick})
		if i.light:
			i.light = false
			_chord_dropped.append({"k": "light", "why": "chord", "t": tick})
	elif i.heavy and i.light:
		i.light = false
		_chord_dropped.append({"k": "light", "why": "chord", "t": tick})


## The right hand and the left hand's upgrades for one build (switches.rightStick). The order matters, and is the law: the left hand's guard or dodge
## cancels a charge first; the faces are filtered by what the strike was BEFORE this build's step (so a face press on the crossing tick wins, K1); then
## the strike steps with the law's floor (R after a face press) and the layer is this build's stance mask (K6).
## Whether a control that is the dodge (LT, or a key) is physically down: the finger's own state, so a toggled dodge that is on with the finger up reads false, and a tap that came and went between two builds reads false.
func _dodge_phys_down() -> bool:
	for c in _held.get("dodge", []):
		if _phys.get(c, false) and not _in_chord(c):
			return true
	return false


## Whether a transform chord is on this control (counting, latched or sent, until the fingers are off): the chord owns its controls, so they are not a dodge held, whether the fingers are still on them (a hold) or not (a toggle).
func _in_chord(c: String) -> bool:
	for ch in _chords:
		if ch["active"] and ch["controls"].has(c):
			return true
	return false


func _right_hand(i: SimIntent, mask: int) -> void:
	if dodge_held:
		i.dodgeHeld = _dodge_phys_down()
	var digital: bool = (_stick_control == "")
	var lv: Vector2 = Vector2(i.mx, i.my) if digital else _stick
	var push_live: bool = in_struggle and struggle_push
	if (in_struggle and not push_live) or push_live != _push_prev:
		# The stick does nothing in a struggle; in a stick-push struggle that is only its first and its last tick: a charge in hand is let go at either edge (a held thumb must come back to rest
		# before a flick counts, and a flick never carries a strike out of the struggle into the fight).
		if _strike.phase == SimStrikeRead.ACTIVE:
			_strike.cancel_now(tick)
		if _strike.phase == SimStrikeRead.SPENT or _strike.phase == SimStrikeRead.CROSSED:
			_strike.phase = SimStrikeRead.IGNORED if _strike.down else SimStrikeRead.IDLE
	if in_struggle:
		_law.free_faces()
	_push_prev = push_live
	if _aedge.has("guardPress") or _aedge.has("dodge"):
		if _strike.cancel_now(tick):
			_law.note_stick_end(tick)
	_left.step(lv.x, lv.y, digital, _is_down("guard"), _is_down("dodge"), _aedge.has("guardPress"), _aedge.has("dodge"), tick)
	if _left.brace:
		_brace_pending = true
		_brace_dir = _left.brace_dir
	_brace_button(lv, tick)
	var busy: bool = _strike.phase == SimStrikeRead.ACTIVE or (_strike.phase == SimStrikeRead.SPENT and _strike.down)
	_law.filter(i, tick, busy)
	var was_down: bool = _strike.down
	var sv: Array = _strike_vector()
	if stall_keep:
		sv = _take_peak(sv)
		_reset_peak()
	# E131: while B is held in the energy layer (the Driver's bank) the stick is inert, so no grip can bank a Driver and draw a beam together; the release
	# counts as a face event (R from it). The stick strikes first and B is stripped by the law above (one charge at a time).
	var b_hold: bool = (mask & SimStance.ENERGY) != 0 and i.sigHeld
	if _b_hold_prev and not b_hold:
		_law.note_hold_release(tick)
	_b_hold_prev = b_hold
	# A stick-push struggle reads the stick whatever the layer or a held B (nothing else counts there) and with no reverse lockout (the faces mean nothing in it).
	_strike.step(sv[0].x, sv[0].y, mask, tick, live, 0 if push_live else _law.floor_tick(), sv[1], (in_struggle and not push_live) or (not push_live and (_inert_masks.has(mask) or b_hold)))
	if inert_knock:
		_note_inert(mask, push_live, in_struggle)
	if was_down and not _strike.down:
		_law.note_stick_end(tick)   # the thumb left the stick: the faces are free L later (a throw, a cancel or a toggled charge's rest alike)
	if _strike.is_active():
		_law.strip_levels(i)   # nothing about a charge is changed by a face button, from the tick it starts
	if _strike.is_active() or _strike.has_edges():
		i.rsHeld = _strike.is_active()
		i.rsStart = _strike.start
		i.rsRelease = _strike.release
		i.rsCancel = _strike.cancel
		i.rsDir = _strike.dir
		i.rsLevel = _strike.level
		i.rsMask = _strike.layer
		i.rsAim = _strike.aim
		i.rsLag = _strike.pending_lag(tick)
	if _brace_pending:
		i.brace = true
		i.braceDir = _brace_dir


## The transform's hold progress, 0 to 1: the chord counted from when both triggers went down, or a single transform
## control held, whichever is further along. 0 when none is held. Read-only, for UI's Transform ring.
func transform_hold() -> float:
	var best: float = 0.0
	for ch in _chords:
		if ch["action"] == "transform" and ch["active"]:
			best = maxf(best, clampf(float(tick - int(ch["since"])) / float(transform_confirm), 0.0, 1.0))
	for c in _tf_t0:
		if _down.get(c, false) or _tf_latch.get(c, false):
			best = maxf(best, clampf(float(tick - int(_tf_t0[c])) / float(transform_confirm), 0.0, 1.0))
	return best


## A pausing set piece froze the sim: whatever was pressed meanwhile is dropped (call each frozen tick, or once when it
## ends) so a pile of presses is not released at once.
func drop_edges() -> void:
	_clear_edges()
	_view_t0.clear()
	view_events.clear()
	_click_wait.clear()   # a click waiting for the other goes with the pause (not in _clear_edges: a step taken must not drop it)
	if stall_keep and rs_on and _strike != null:
		_reset_peak()   # what was kept during a pause is not carried out of it
	if rs_on:
		_law.reset()
		if _strike.phase != SimStrikeRead.IDLE:
			_strike.reset()
			_strike.down = true
			_strike.phase = SimStrikeRead.SPENT   # a stick still out after a pause fires nothing: it must rest first


## The pause ended: edges are dropped and every hold is read again as if it began now, so a sprint, a channel or the
## transform count starts fresh from what is still held, and nothing that was only pressed during the pause fires.
func resume() -> void:
	drop_edges()
	for c in _down:
		if _down[c]:
			_press_tick[c] = tick
	_dodge_t0 = tick
	_power_t0 = tick
	for c in _tf_t0:
		_tf_t0[c] = tick
	for ch in _chords:
		if ch["active"]:
			ch["since"] = tick
	for c in _atk:
		_atk[c]["t0"] = live


## The host's word, each tick: SimSkid.sendOf this slot's fighter. A throw switches off a brake toggle that was on before it, with no
## let-go, so the first press after it digs and the second lets go (GD, 23 December). One toggled on during this send stays.
func set_send(n: int) -> void:
	send = n
	if n < 0 or not SimInputData.skid_signals_on():
		return
	for c in _tog_send.keys():
		if int(_tog_send[c]) != n and _tog_down.get(c, false):
			_tog_down.erase(c)
			_tog_send.erase(c)
			_stance_press_t[SimStance.DEFENSIVE if _brake_action() == "guard" else SimStance.MANOEUVRE] = -1000   # not a tap: arms nothing
			_real_release(str(c))   # not _finger_release: the throw did it, so it is no let-go


## A pause, a lost window or an unplugged pad lets every button go. For a thrown fighter the brake's button is read again from the finger when the game goes on (SimInputHub, docs/controls/brake-let-go.md):
## brake_holds says what was held, before the release_all, and take_up_brake holds one again, with no press edge, if the finger is still on it or it was a toggle that was on.
func brake_holds() -> Array:
	var out: Array = []
	for c in _held.get(_brake_action(), []):
		if not _part_of_chord(c):
			out.append({"c": c, "toggled": bool(_tog_down.get(c, false)), "send": int(_tog_send.get(c, send))})
	return out


func take_up_brake(c: String, finger: bool, toggled: bool, began: int) -> void:
	var act: String = _brake_action()
	toggled = toggled and _tog_on(c)   # the style may have gone back to "hold" in the settings
	var bound: bool = false   # a remap during the pause may have moved the control to something else
	for b in _single.get(c, []):
		bound = bound or (b["layer"] == null and b["gesture"] == null and str(b["action"]) == act)
	if _down.get(c, false) or not bound or not (finger or toggled):
		return
	_down[c] = true
	_as[c] = "base"
	_last_as[c] = "base"
	_press_tick[c] = tick
	_hold_add(act, c)
	_phys[c] = finger
	_analog_down[c] = finger   # a trigger still pulled sends no new press
	if toggled:
		_tog_down[c] = true
		_tog_send[c] = began   # the same toggle as before the pause
	_dodge_t0 = tick
	_stance_press_t[SimStance.DEFENSIVE if act == "guard" else SimStance.MANOEUVRE] = tick


## The skid's let-go, taken back: a gesture that presses and releases a brake control in one go (touch's flick) is not a finger coming off the brake.
func drop_let_go(was: bool) -> void:
	_let_go = was


func let_go_waiting() -> bool:
	return _let_go


## SimCore.step took the intent (it does not on a hit-stop tick): the edges are spent.
func consumed() -> void:
	live += 1
	_clear_edges()


## The edges are spent (a step took them, or a pause dropped them). Only a step that was taken advances `live`.
func _clear_edges() -> void:
	_brace_dir = 0
	_brace_pending = false
	if _strike != null:
		_strike.clear_edges()
	_wound.clear()
	_aedge.clear()
	_tedge.clear()
	_special_edge = 0
	_let_go = false
	_edge_t0 = -1
	_attack_new = false
	_other_new = false
	_dir_held = false
	_lunge_seen = false

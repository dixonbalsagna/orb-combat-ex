class_name UiPlate
## A fighter's nameplate: name, stance, tier pips, the ego meter, charge, and the state chips (hidden, trail lost,
## charging, chain, signature ready). There is no health bar: damage is read on the crown and the silhouette.
## Every cue pairs colour with shape: stance icons, striped meter fills with tick marks, diamond pips, chips with icons.
## The plate mirrors for the right-hand fighter and fills its bars from the outer edge inward.

## Whether one of the brawl's small marks is up on this plate (the weight chip naming a blow, OPEN, a run, a bolt's land): under the three strengths only.
static func marks_up(m: UiFighterModel) -> bool:
	if not UiStance.launch_marks():
		return false
	return (UiStance.three() and m.blow_kind != "" and m.blow_t < BLOW_HOLD) or m.open_left > 0.0 or (m.run_n > 0 and m.run_t < RUN_HOLD) or (m.land_kind != "" and m.land_t < LAND_HOLD)


## How long the weight chip names the blow just thrown, how long a bolt's land and a run of unanswered blows stay on the plate (seconds).
const BLOW_HOLD := 1.2
const LAND_HOLD := 0.8
const RUN_HOLD := 2.5

const STANCE_IDS: Array = ["press", "guard", "dodge", "escape"]   # the sim's stance order: AGGRESSIVE, DEFENSIVE, EVASIVE, ESCAPE

static var _A := 1.0   # the plate's overall opacity this frame (dimmed during a cinematic)


static func _c(c: Color) -> Color:
	return Color(c.r, c.g, c.b, c.a * _A)


static func _base(y0: float, h: float, fs: int) -> float:
	return y0 + (h - UiText.height(fs)) * 0.5 + UiText.ascent(fs)


## Row 1 of a plate, planned: what shows and where, as offsets from the plate's near edge (the name's side; the plate mirrors). Pure, so
## `draw` and the tests share it. With `with_chip` (landscape) the stance badge sits at the far end of the row and is NEVER dropped: the
## whole word if it fits, else the icon alone. When the row is too narrow it gives way in this order (docs/ui/hud-spec.md section 41):
## the badge's word, the brink mark, the tag's pill (its text with a rule stays), the name's last letters (never under five letters and an
## ellipsis), and only as the last resort the tag. Returns {name, name_w, name_cut, tag, tag_x, tag_w, tag_pill, brink, brink_x, brink_sz,
## word, chip_w, chip_x, used_w, tier}; `tier` is how many steps it had to take (0 none).
static func row1_plan(inner_w: float, s: float, pm: Dictionary, name: String, tag: String, brink: bool, word: String, with_chip: bool) -> Dictionary:
	var fs: int = int(pm["fs_name"])
	var afs: int = int(pm["fs_state"])
	var cfs: int = int(pm["fs_chip"])
	var isize: float = float(pm["chip_h"]) * 0.68
	var cw_word: float = isize + UiText.width(word, cfs) + 20.0 * s
	var cw_icon: float = isize + 18.0 * s
	var brink_sz: float = float(pm["name_h"]) * 0.8
	var tw: float = UiText.width(tag, afs) if tag != "" else 0.0
	var name_full: float = UiText.width(name, fs)
	var gap: float = 10.0 * s
	var keep: float = 6.0 * s   # the room kept between the badge and the rest of the row
	# The tiers, in order: [word?, brink?, tag pill?, name cut?, tag?]
	var tiers: Array = [[true, true, true, false, true], [false, true, true, false, true], [false, false, true, false, true], [false, false, false, false, true], [false, false, false, true, true], [false, false, false, true, false]]
	var out: Dictionary = {}
	for ti in range(tiers.size()):
		var spec: Array = tiers[ti]
		var show_word: bool = spec[0] and with_chip
		var show_brink: bool = spec[1] and brink
		var pill: bool = spec[2]
		var cut: bool = spec[3]
		var show_tag: bool = spec[4] and tag != ""
		var cw: float = (cw_word if show_word else cw_icon) if with_chip else cw_word
		var avail: float = inner_w - (cw + keep if with_chip else 0.0)
		var tag_box: float = (tw + 12.0 * s if pill else tw) if show_tag else 0.0
		var brink_box: float = (gap + brink_sz) if show_brink else 0.0
		var rest: float = ((gap + tag_box) if show_tag else 0.0) + brink_box
		var nm: String = name
		var nw: float = name_full
		if cut:
			nm = _elide(name, fs, avail - rest)
			nw = UiText.width(nm, fs)
		if nw + rest <= avail + 0.01 or ti == tiers.size() - 1:
			var u: float = nw
			out = {"name": nm, "name_w": nw, "name_cut": nm != name, "tag": tag if show_tag else "", "tag_x": u + gap, "tag_w": tag_box, "tag_pill": pill, "brink": show_brink, "brink_x": 0.0, "brink_sz": brink_sz, "tier": ti}
			if show_tag:
				u += gap + tag_box
			if show_brink:
				u += gap
				out["brink_x"] = u
				u += brink_sz
			out["used_w"] = u
			out["word"] = word if show_word else ""
			out["chip_w"] = cw
			out["chip_x"] = inner_w - cw
			return out
	return out


## `text` cut to the most whole letters that fit in `room` px with an ellipsis, never under five letters (the ellipsis is the sixth glyph).
static func _elide(text: String, fs: int, room: float) -> String:
	if UiText.width(text, fs) <= room:
		return text
	var k: int = text.length() - 1
	while k > 5:
		if UiText.width(text.substr(0, k) + "\u2026", fs) <= room:
			return text.substr(0, k) + "\u2026"
		k -= 1
	return text.substr(0, mini(5, text.length())) + "\u2026"


## Whether this fighter's own meter is one that destruction fed (Menace, Anguish: the stand-in Protagonist's and the Rival's). Orb's decision 6 zeroed every feed to them, and the pillar 5 change of 18 December takes
## destruction-fed meters out of fights, so the bar can never fill: it is not drawn, and Charge takes its row. The feature `destruction_meters` brings it back, for the campaign events these ideas return as.
static func ego_dead(m: UiFighterModel) -> bool:
	return not UiData.feature("destruction_meters") and (m.ego_name == "menace" or m.ego_name == "anguish")


static func draw(ci: CanvasItem, m: UiFighterModel, rect: Rect2, pm: Dictionary, s: float, t: float, o: Dictionary) -> void:
	_A = float(o.get("plate_alpha", 1.0))
	UiText.no_outline = true
	UiText.defer = true
	var left: bool = m.left_side
	var pad: float = float(pm["pad"])
	var minimal: bool = UiData.feature("minimal_hud")   # docs/design/minimal-hud.md: the plate keeps the name, ki and the power pips (with SIGNATURE, the ready step); the stance chip, the state chips and the ego meter go
	var reduced: bool = bool(o.get("reduced_motion", false))
	# A light scrim: the plate is a quiet strip on the screen's edge, not a panel (Orb: nothing in the way of the fight).
	var shown: Rect2 = Rect2(rect.position, Vector2(rect.size.x, float(pm["ego_y"]) + float(pm["ego_h"]) + pad * 0.6)) if (minimal or ego_dead(m)) else rect   # the rows that go leave no empty band
	UiIcons.rrect(ci, shown, 10.0 * s, _c(UiLook.alpha(UiLook.SCRIM, UiLook.SCRIM_ALPHA)), _c(UiLook.alpha(UiLook.EDGE, 0.22)), maxf(1.0, 1.2 * s))
	# Landscape plates are compact: the stance chip shares the name's row, and the state chips share the pips' row.
	# Portrait plates (a narrow phone) keep separate rows.
	var combined: bool = not bool(pm["compact"])
	var x0: float = rect.position.x + pad
	var x1: float = rect.end.x - pad
	var inner_w: float = x1 - x0
	var ink: Color = _c(UiLook.col(UiLook.INK))
	var dim: Color = _c(UiLook.col(UiLook.INK_DIM))

	# Row 1: name, the YOU or AI tag, the brink mark and (landscape) the stance badge on the far side. One plan (row1_plan) decides what
	# shows and where, so the badge is always on the row and the tests read the same function.
	var fs: int = int(pm["fs_name"])
	var ry: float = rect.position.y + float(pm["name_y"])
	var rh: float = float(pm["name_h"])
	var nb: float = _base(ry, rh, fs)
	var tag_text: String = "" if m.no_tag else m.net_tag if m.net_tag != "" else (UiData.t("state.ai") if m.ai else m.you_label)   # AI for an AI fighter, a bright YOU (P1 and P2 for two players) for a human one, so it is never in doubt
	var word: String = UiStance.word(m.stance_kind)   # the five stances (UiStance): the held buttons, for both fighters
	if m.stance_armed > 0.0:
		word = UiStance.armed_word()   # an armed stance is neither held nor latched: it is for the next blow only
	var brink_on: bool = m.brink or m.horde_stage >= 3   # a Pile-On seat on its last legs says NEARLY BEATEN as a fighter on the brink does (the same mark and words, steady)
	var worn_on: bool = m.horde_stage == 2 and not brink_on   # a quarter of the body left in a Pile-On: WEARING DOWN, in words only, in the place the brink's mark and words take
	var r1: Dictionary = row1_plan(inner_w, s, pm, m.name, tag_text, (brink_on or worn_on) and combined, word, combined and not minimal)
	var nw: float = UiText.draw(ci, str(r1["name"]), Vector2(x0 if left else x1, nb), fs, ink, -1 if left else 1, 2.0)
	if str(r1["tag"]) != "":
		var afs: int = int(pm["fs_state"])
		var tag: String = str(r1["tag"])
		var tw_box: float = float(r1["tag_w"])
		var tx: float = (x0 + float(r1["tag_x"])) if left else (x1 - float(r1["tag_x"]) - tw_box)
		if bool(r1["tag_pill"]):
			if m.ai:
				UiIcons.rrect(ci, Rect2(tx, ry + 1.0, tw_box, rh - 2.0), 5.0 * s, _c(Color(1, 1, 1, 0.12)), _c(UiLook.alpha(UiLook.EDGE, 0.5)), 1.0)
				UiText.draw(ci, tag, Vector2(tx + 6.0 * s, _base(ry, rh, afs)), afs, ink, -1)   # full ink, not dim: dim on the scrim falls under 4.5:1 over bright scenery (G20 row V5)
			else:
				UiIcons.rrect(ci, Rect2(tx, ry + 1.0, tw_box, rh - 2.0), 5.0 * s, _c(Color(UiLook.col(UiLook.INK), 0.92)), _c(UiLook.alpha(UiLook.INK, 1.0)), 1.0)
				UiText.draw(ci, tag, Vector2(tx + 6.0 * s, _base(ry, rh, afs)), afs, _c(UiLook.col(UiLook.INK_DARK)), -1)
		else:
			# A tight plate: the tag's text with a rule under it, no pill (the bright rule is the human's, the dim one the AI's).
			var tcol: Color = dim if m.ai else ink
			UiText.draw(ci, tag, Vector2(tx, _base(ry, rh, afs)), afs, ink, -1)
			ci.draw_rect(Rect2(tx, ry + rh - maxf(2.0, 2.0 * s), tw_box, maxf(2.0, 2.0 * s)), tcol)
	var brink_word_late: bool = false   # brink_read: the words did not fit beside the mark on the name's row; the pips' row says them
	if bool(r1["brink"]):
		# Icon only, after the tag (the crown ring, the card and the silhouette say the rest).
		var steady: bool = UiData.feature("brink_read")   # the brink read: a steady mark and, where there is room, the words (the pulse made it easy to miss)
		var bcol2: Color = _c(Color(UiLook.col(UiLook.STAGE_BROKEN), 1.0 if (reduced or steady) else (0.6 + 0.4 * (0.5 + 0.5 * sin(t * UiLook.HZ_BRINK * TAU)))))
		var isz2: float = float(r1["brink_sz"])
		var bx2: float = (x0 + float(r1["brink_x"])) if left else (x1 - float(r1["brink_x"]) - isz2)
		if not worn_on:
			UiIcons.brink(ci, Vector2(bx2 + isz2 * 0.5, ry + rh * 0.5), isz2, bcol2)
		if (steady or worn_on) and minimal:
			var bw2: String = UiData.t("state.worn") if worn_on else UiData.t("state.brink")
			var bfs2: int = int(pm["fs_state"])
			var tw2: float = UiText.width(bw2, bfs2)
			var lead: float = 0.0 if worn_on else isz2 + 6.0 * s   # WEARING DOWN has no mark: its words take the mark's place
			var room2: float = (x1 - (bx2 + lead)) if left else ((bx2 + (isz2 if worn_on else 0.0) - (0.0 if worn_on else 6.0 * s)) - x0)   # minimal has no stance badge: the rest of the row is free
			if tw2 <= room2:
				UiText.draw(ci, bw2, Vector2((bx2 + lead) if left else (bx2 + isz2 if worn_on else bx2 - 6.0 * s), _base(ry, rh, bfs2)), bfs2, ink if worn_on else bcol2, -1 if left else 1, 1.5)
			elif not worn_on:
				brink_word_late = true
	if brink_on and not combined:
		var bfs: int = int(pm["fs_state"])
		var bt: String = UiData.t("state.brink")
		var bw: float = UiText.width(bt, bfs)
		var pulse: float = 1.0 if reduced else (0.6 + 0.4 * (0.5 + 0.5 * sin(t * UiLook.HZ_BRINK * TAU)))
		var bcol: Color = _c(Color(UiLook.col(UiLook.STAGE_BROKEN), pulse))
		var isz: float = rh * 0.86
		# It never crowds the name: the full chip if it fits, the icon alone if not, nothing on the narrowest plates
		# (the crown, the silhouette and the card still say it).
		var used: float = float(r1["used_w"])
		var avail: float = inner_w - used - 10.0 * s
		var full_w: float = isz + 8.0 * s + bw
		var show_text: bool = full_w <= avail
		if show_text or isz <= avail:
			var cw2: float = full_w if show_text else isz
			var bx: float = (x1 - cw2) if left else x0
			UiIcons.brink(ci, Vector2(bx + isz * 0.5, ry + rh * 0.5), isz, bcol)
			if show_text:
				UiText.draw(ci, bt, Vector2(bx + isz + 8.0 * s, _base(ry, rh, bfs)), bfs, bcol, -1, 1.5)

	# The pips' geometry and the signature chip's width are needed early: the state chips sit after the pips.
	var psize: float = float(pm["pip"])
	var pstep: float = psize * 1.4
	var pips_w: float = pstep * 3.0 + psize
	var tfs: int = int(pm["fs_tier"])
	var sig_ready: bool = m.charge >= m.sig_cost
	# The signature chip's states (Controls, stage-c-spec.md section 3): ready, queued (it fires at the director's next opening, with
	# the 180-tick cap ring once funded), need (queued and short of Charge: a fill toward 45), or a brief note of how an intent ended.
	var sig_mode: String = ""
	var sig_label: String = UiData.t("state.signature")
	if m.last_stand_left > 0.0:
		# The last stand: a free signature while the window is open (the card said so). Same chip, a count in its words and a ring running down round the star.
		sig_mode = "free"
		sig_label = UiData.fmt("state.last_stand", {"n": int(ceil(m.last_stand_left))})
	elif m.sig_queued:
		sig_mode = "queued" if (m.sig_funded or sig_ready) else "need"
		sig_label = UiData.t("state.queued") if sig_mode == "queued" else UiData.fmt("state.signature_need", {"n": int(m.sig_cost)})
	elif m.sig_note != "" and m.sig_note_t < 1.4:
		sig_mode = "note"
		sig_label = UiData.t("state.sig_" + m.sig_note)
	elif sig_ready:
		sig_mode = "ready"
	var sig_show: bool = sig_mode != ""
	if sig_show and not m.ai and marks_up(m):
		sig_show = false   # a plate has room for one chip beside the pips: while the weight chip, OPEN, the run or a bolt's land is up, SIGNATURE's chip waits (the legend still says it)
	var tier_rh: float = float(pm["tier_h"])
	var sig_w: float = UiText.width(sig_label, tfs) + tier_rh * 0.9 + 16.0 * s if sig_show else 0.0
	# The beam trial: IN THE BEAM while this fighter is taking a beam's damage (in the minimal HUD too: it is the one sign of it on the HUD). It takes SIGNATURE's place at the far end of the pips' row.
	var beam_on: bool = m.in_beam_left > 0.0
	var beam_chip: Dictionary = in_beam_chip(inner_w - pips_w - 8.0 * s, tier_rh, s, tfs) if beam_on else {}
	if beam_on:
		sig_show = false
		sig_w = float(beam_chip["w"])

	if not minimal:
		# Row 2: the stance chip (far side of the name's row in landscape), then state chips in the inward direction.
		ry = rect.position.y + float(pm["chip_y"])
		rh = float(pm["chip_h"])
		var cfs: int = int(pm["fs_chip"])
		var scol: Color = UiStance.col(m.stance_kind)
		var isize: float = rh * 0.68
		var cw: float = float(r1["chip_w"])   # beside the name on landscape: the whole word if it fits, else the icon alone (never left off)
		word = str(r1["word"]) if combined else word
		var cur: float = (inner_w - cw) if combined else 0.0
		# A stance change pulses the chip's edge for 0.8 s, so the rival's stance (a read) is seen when it changes.
		var flash: float = 0.0 if reduced else clampf(1.0 - m.stance_flash_t / 0.8, 0.0, 1.0)
		_chip(ci, rect, left, pad, cur, cw, ry, rh, _c(UiLook.alpha(UiLook.SCRIM, 0.85)), _c(scol), 2.0 + 3.0 * flash)
		var cx: float = (x0 + cur + (cw * 0.5 if word == "" else 8.0 * s + isize * 0.5)) if left else (x1 - cur - (cw * 0.5 if word == "" else 8.0 * s + isize * 0.5))
		UiIcons.stance5(ci, m.stance_kind, Vector2(cx, ry + rh * 0.5), isize, _c(scol))
		if m.stance_armed > 0.0:
			# The ring round the icon runs down over the arming's 90 ticks (a shape: a held stance has none).
			ci.draw_arc(Vector2(cx, ry + rh * 0.5), isize * 0.82, -PI * 0.5, -PI * 0.5 + TAU * (1.0 if reduced else clampf(m.stance_armed, 0.0, 1.0)), 24, _c(scol), maxf(2.0, isize * 0.11), true)
		var tx0: float = (x0 + cur + 8.0 * s + isize + 6.0 * s) if left else (x1 - cur - 8.0 * s - isize - 6.0 * s)
		if word != "":
			UiText.draw(ci, word, Vector2(tx0, _base(ry, rh, cfs)), cfs, ink, -1 if left else 1, 1.5)
		# State chips: after the stance chip (portrait), or on the pips' row after the pips (landscape), never over SIGNATURE.
		var chip_limit: float = inner_w
		if combined:
			ry = rect.position.y + float(pm["tier_y"])
			rh = tier_rh
			cur = pips_w + 10.0 * s
			chip_limit = inner_w - (sig_w + 8.0 * s if (sig_show or beam_on) else 0.0)
		else:
			cur += cw + 8.0 * s
		var chips: Array = []
		# The weight (the sticky light or heavy) comes first: the rival's weight is a read the player must always have. A heavy that fell
		# back to light for lack of Charge shows LOW CHARGE and the mark struck through for a moment.
		var fallback: bool = m.weight == "heavy" and m.weight_fallback_t < 1.5
		var blow_on: bool = UiStance.three() and m.blow_kind != "" and m.blow_t < BLOW_HOLD   # the three strengths: the chip names the blow just thrown (the blow cue), then falls back
		var weight_word: String = UiData.t("state.weight_fallback") if fallback else UiData.t("state.weight_" + m.weight + ("_energy" if m.energy else ""))
		if blow_on:
			weight_word = UiData.t("state.blow_" + m.blow_kind)
		chips.append(["weight", weight_word, UiLook.col(UiLook.WARN) if fallback else UiLook.col(UiLook.INK if m.weight == "heavy" else UiLook.INK_DIM)])
		if UiStance.launch_marks() and m.launcher_known:
			# The launcher: LAUNCH (a filled mark, bright) while a launch is ready, RESTING (a hollow mark, dim) after one landed. Steady, two states, no countdown.
			chips.append(["launcher", UiData.t("state.launcher_ready" if m.launcher_ready else "state.launcher_rest"), UiLook.col(UiLook.INK if m.launcher_ready else UiLook.INK_DIM)])
		if UiStance.launch_marks():
			# OPEN, a bolt's land and the run are short, urgent reads: the most urgent takes the weight chip's place (a plate has room for one chip beside the pips), the rest follow if there is room.
			var specials: Array = []
			if m.open_left > 0.0:
				specials.append(["open", UiData.t("state.open"), UiLook.col(UiLook.INK)])   # open after a miss: his guard is down for the ticks it says
			if m.run_n > 0 and m.run_t < RUN_HOLD:
				specials.append(["run", "", UiLook.col(UiLook.INK)])   # the run of unanswered blows on him: pips and a caret
			if m.land_kind != "" and m.land_t < LAND_HOLD:
				specials.append(["land", UiData.t("state.land_" + m.land_kind), UiLook.col(UiLook.INK_DIM)])
			if not specials.is_empty():
				var first: Array = specials.pop_front()
				chips.insert(0, first)
				chips.append_array(specials)
		if m.hidden:
			chips.append(["hidden", UiData.t("state.hidden"), UiLook.col(UiLook.HIDDEN)])
		if m.lost_trail:
			chips.append(["lost", UiData.t("state.lost_trail"), UiLook.col(UiLook.WARN)])
		if m.charging:
			chips.append(["charging", UiData.t("state.charging"), UiLook.col(UiLook.CHARGE)])
		if m.chain_n > 1 and m.chain_t >= 0.0:
			chips.append(["chain", UiData.fmt("state.chain", {"n": m.chain_n}), UiLook.col(UiLook.WARN)])
		var sfs: int = int(pm["fs_state"])
		var chip_h: float = rh * 0.82
		var chip_y: float = ry + (rh - chip_h) * 0.5
		for ch in chips:
			var label: String = ch[1]
			var lw: float = UiText.width(label, sfs)
			var w: float = chip_h * 0.9 + lw + 16.0 * s
			if ch[0] == "run":
				w = float(m.run_to + 1) * chip_h * 0.42 + 16.0 * s   # the pips and the caret, no word
			if cur + w > chip_limit and ch[0] == "launcher":
				label = ""   # no room for the word on a tight plate: the mark alone (a filled or a hollow triangle) still says ready or resting
				lw = 0.0
				w = chip_h * 0.9 + 12.0 * s
			if cur + w > chip_limit:
				break
			var gauge_full: bool = ch[0] == "run" and m.run_n >= m.run_to   # four of four: the next blow opens him; a steady heavier edge (never a blink)
			_chip(ci, rect, left, pad, cur, w, chip_y, chip_h, _c(UiLook.alpha(UiLook.SCRIM, 0.85)), _c(ch[2]), 3.6 if gauge_full else 1.6)
			var icx: float = (x0 + cur + 8.0 * s + chip_h * 0.35) if left else (x1 - cur - 8.0 * s - chip_h * 0.35)
			var icp := Vector2(icx, chip_y + chip_h * 0.5)
			match ch[0]:
				"weight":
					var bolt_blow: bool = blow_on and (m.blow_kind == "bolt" or m.blow_kind == "blast")
					var heavy_blow: bool = blow_on and (m.blow_kind == "heavy" or m.blow_kind == "release")
					if (m.energy or bolt_blow) and not fallback and not (blow_on and not bolt_blow):
						# The energy mark: a blast leaving a point (a dot and a short line). Plain shapes, no flame or crackle.
						var er: float = chip_h * 0.16
						var d: float = 1.0 if left else -1.0
						ci.draw_circle(icp + Vector2(-d * er * 1.3, 0.0), er * (1.4 if m.weight == "heavy" else 1.0), _c(ch[2]))
						ci.draw_line(icp + Vector2(-d * er * 0.2, 0.0), icp + Vector2(d * er * 1.9, 0.0), _c(ch[2]), maxf(2.0, er * 0.9), true)
					else:
						UiReads.weight_mark(ci, icp, chip_h * 0.62, (m.weight == "heavy" and not blow_on) or heavy_blow, _c(ch[2]), fallback)
				"launcher":
					var lr: float = chip_h * 0.3
					var tri := PackedVector2Array([icp + Vector2(0.0, -lr), icp + Vector2(lr * 0.95, lr * 0.75), icp + Vector2(-lr * 0.95, lr * 0.75)])
					if m.launcher_ready:
						UiIcons.fill_poly(ci, tri, _c(ch[2]))
					else:
						var closed: PackedVector2Array = tri.duplicate()
						closed.append(tri[0])
						ci.draw_polyline(closed, _c(ch[2]), maxf(2.0, lr * 0.4), true)
						if m.launcher_rest_left > 0.0:
							# The rest: a ring round the hollow mark that fills as it passes. No number, one step a second (Game Design's eleventh round; docs/ui/launch-teaching.md).
							# The rest's length is the director's (UiFighterModel.launcher_rest_total); full is the last second, and nothing flashes there.
							var tot: float = maxf(m.launcher_rest_total, 1.0)
							var rf: float = clampf(1.0 - m.launcher_rest_left / tot, 0.0, 1.0)
							ci.draw_arc(icp, lr * 1.6, -PI * 0.5, -PI * 0.5 + TAU * float(int(rf * tot)) / tot, 28, _c(ch[2]), maxf(2.0, lr * 0.35), true)
				"open":
					# Two brackets facing in: a gap, "he is open".
					var bw: float = chip_h * 0.3
					var bh: float = chip_h * 0.34
					for sgn in [-1.0, 1.0]:
						var bxp: float = icp.x + sgn * bw
						ci.draw_polyline(PackedVector2Array([Vector2(bxp - sgn * bw * 0.6, icp.y - bh), Vector2(bxp, icp.y - bh), Vector2(bxp, icp.y + bh), Vector2(bxp - sgn * bw * 0.6, icp.y + bh)]), _c(ch[2]), maxf(2.0, chip_h * 0.09), true)
				"land":
					# How a bolt landed, a shape: a solid dot (hit), a bar (guard), an arc (armour), a hollow dot (miss).
					var lr2: float = chip_h * 0.2
					match m.land_kind:
						"hit":
							ci.draw_circle(icp, lr2, _c(ch[2]))
						"guard":
							ci.draw_rect(Rect2(icp.x - lr2 * 1.3, icp.y - lr2 * 0.4, lr2 * 2.6, lr2 * 0.8), _c(ch[2]))
						"armour":
							ci.draw_arc(icp + Vector2(0.0, lr2 * 0.5), lr2 * 1.3, PI * 1.05, PI * 1.95, 12, _c(ch[2]), maxf(2.0, lr2 * 0.7), true)
						_:
							ci.draw_arc(icp, lr2, 0.0, TAU, 14, _c(ch[2]), maxf(1.6, lr2 * 0.45), true)
				"run":
					# The run: one pip for each unanswered blow, a caret after the last (the next blow closes).
					var pw: float = chip_h * 0.26
					var ph: float = chip_h * 0.5
					var px0: float = (x0 + cur + 8.0 * s) if left else (x1 - cur - 8.0 * s - pw)
					for pi in range(m.run_to):
						var pxx: float = px0 + (float(pi) * pw * 1.6 if left else -float(pi) * pw * 1.6)
						var pr := Rect2(pxx, icp.y - ph * 0.5, pw, ph)
						if pi < m.run_n:
							ci.draw_rect(pr, _c(ch[2]))
						else:
							ci.draw_rect(pr, _c(ch[2]), false, maxf(1.5, pw * 0.2))
					var cxx: float = px0 + (float(m.run_to) * pw * 1.6 if left else -float(m.run_to) * pw * 1.6) + pw * 0.5
					var caret := PackedVector2Array([Vector2(cxx - pw * 0.7, icp.y + ph * 0.5), Vector2(cxx, icp.y - ph * 0.5), Vector2(cxx + pw * 0.7, icp.y + ph * 0.5)])
					if gauge_full:
						UiIcons.fill_poly(ci, caret, _c(ch[2]))
					else:
						ci.draw_polyline(caret, _c(ch[2]), maxf(1.8, pw * 0.25), true)
				"hidden":
					UiIcons.eye_slash(ci, icp, chip_h * 0.75, _c(ch[2]))
				"lost":
					UiIcons.trail_lost(ci, icp, chip_h * 0.8, _c(ch[2]))
				"charging":
					UiIcons.caret_up(ci, icp + Vector2(0, chip_h * 0.12), chip_h * 0.5, _c(ch[2]))
				"chain":
					UiIcons.chevron(ci, icp, chip_h * 0.45, 1.0, maxf(2.0, chip_h * 0.11), _c(ch[2]))
			var ltx: float = (x0 + cur + 8.0 * s + chip_h * 0.75 + 4.0 * s) if left else (x1 - cur - 8.0 * s - chip_h * 0.75 - 4.0 * s)
			UiText.draw(ci, label, Vector2(ltx, _base(chip_y, chip_h, sfs)), sfs, ink, -1 if left else 1)
			cur += w + 6.0 * s

	# Row 3: tier pips (the next pip fills with momentum), the tier name, and SIGNATURE on the far side when ready.
	ry = rect.position.y + float(pm["tier_y"])
	rh = float(pm["tier_h"])
	var pcol: Color = _c(UiLook.col(UiLook.TIER_PIP))
	var pedge: Color = _c(UiLook.alpha(UiLook.INK, 0.9))
	for i in range(4):
		var fill: float = 1.0 if i < m.tier else (clampf(m.momentum / 100.0, 0.0, 1.0) if i == m.tier else 0.0)
		var pxc: float = (x0 + psize * 0.5 + pstep * float(i)) if left else (x1 - psize * 0.5 - pstep * float(i))
		var pc := Vector2(pxc, ry + rh * 0.5)
		# The partial pip fills from the fighter's near side, like the bars.
		if left:
			UiIcons.pip(ci, pc, psize, fill, pcol, pedge)
		else:
			_pip_right(ci, pc, psize, fill, pcol, pedge)
	var tname: String = UiData.tier_name(m.tier)
	var name_w: float = UiText.width(tname, tfs)
	if not combined and pips_w + 12.0 * s + name_w + (sig_w + 8.0 * s if (sig_show or beam_on) else 0.0) <= inner_w:
		var nx: float = (x0 + pips_w + 12.0 * s) if left else (x1 - pips_w - 12.0 * s)
		UiText.draw(ci, tname, Vector2(nx, _base(ry, rh, tfs)), tfs, ink, -1 if left else 1)
	if brink_on and minimal and UiData.feature("brink_read") and (not bool(r1["brink"]) or brink_word_late):
		# The narrowest plates drop the mark from the name's row (or keep it without its words); the brink read keeps it, on the pips' row between the pips and SIGNATURE: the words if they fit, the mark alone if not.
		var kfs: int = int(pm["fs_state"])
		var kword: String = UiData.t("state.brink")
		var kisz: float = rh * 0.86
		var kroom: float = inner_w - pips_w - 10.0 * s - (sig_w + 8.0 * s if (sig_show or beam_on) else 0.0)
		var kfull: float = kisz + 6.0 * s + UiText.width(kword, kfs)
		var kcol: Color = _c(Color(UiLook.col(UiLook.STAGE_BROKEN), 1.0))
		var kword_only: float = UiText.width(kword, kfs)
		if brink_word_late:
			# The mark is already on the name's row: only the words go here, and only if they fit.
			if kword_only <= kroom:
				var wx: float = (x0 + pips_w + 10.0 * s) if left else (x1 - pips_w - 10.0 * s)
				UiText.draw(ci, kword, Vector2(wx, _base(ry, rh, kfs)), kfs, kcol, -1 if left else 1, 1.5)
		elif kisz <= kroom:
			var kx: float = (x0 + pips_w + 10.0 * s) if left else (x1 - pips_w - 10.0 * s - (kfull if kfull <= kroom else kisz))
			UiIcons.brink(ci, Vector2(kx + kisz * 0.5, ry + rh * 0.5), kisz, kcol)
			if kfull <= kroom:
				UiText.draw(ci, kword, Vector2(kx + kisz + 6.0 * s, _base(ry, rh, kfs)), kfs, kcol, -1, 1.5)
	if beam_on and float(beam_chip["w"]) > 0.0:
		var bw3: float = float(beam_chip["w"])
		var bx3: float = (x1 - bw3) if left else x0
		var warn: Color = _c(UiLook.col(UiLook.WARN))
		UiIcons.rrect(ci, Rect2(bx3, ry, bw3, rh), 6.0 * s, _c(UiLook.alpha(UiLook.SCRIM, 0.92)), warn, maxf(2.0, 2.4 * s))   # steady: no blink, no pulse
		# Its shape, so it is not told by colour or words alone: two level bars (a beam).
		var mx: float = bx3 + rh * 0.55
		for dy in [-0.16, 0.16]:
			ci.draw_line(Vector2(mx - rh * 0.28, ry + rh * (0.5 + dy)), Vector2(mx + rh * 0.28, ry + rh * (0.5 + dy)), warn, maxf(2.0, rh * 0.12), true)
		if str(beam_chip["label"]) != "":
			UiText.draw(ci, str(beam_chip["label"]), Vector2(bx3 + rh * 1.0 + 4.0 * s, _base(ry, rh, tfs)), tfs, ink, -1, 1.5)
	if sig_show:
		var chh: float = rh
		# On a narrow plate (a phone) the chip shrinks to its star, so it never covers the pips.
		var avail: float = inner_w - pips_w - 8.0 * s
		var sw: float = sig_w if sig_w <= avail else chh * 1.2
		if sw <= avail:
			var sx: float = (x1 - sw) if left else x0
			var full_chip: bool = sw == sig_w
			var bright: bool = sig_mode == "ready" or sig_mode == "queued" or sig_mode == "free"
			var dark_ink: Color = _c(UiLook.col(UiLook.INK_DARK))
			var star_col: Color = dark_ink if bright else (ink if sig_mode == "need" else dim)
			var chip_fill: Color = _c(Color(UiLook.col(UiLook.CHARGE_READY), 0.92)) if bright else _c(UiLook.alpha(UiLook.SCRIM, 0.85))
			var chip_edge: Color = _c(Color(1, 1, 1, 1.0)) if bright else (_c(UiLook.col(UiLook.CHARGE)) if sig_mode == "need" else _c(UiLook.alpha(UiLook.EDGE, 0.5)))
			UiIcons.rrect(ci, Rect2(sx, ry, sw, chh), 6.0 * s, chip_fill, chip_edge, 2.0)
			if sig_mode == "free":
				# A second edge, so it is told from READY by shape: the chip is doubly framed while the window is open.
				UiIcons.rrect(ci, Rect2(sx - 3.0 * s, ry - 3.0 * s, sw + 6.0 * s, chh + 6.0 * s), 8.0 * s, Color(0, 0, 0, 0), chip_edge, maxf(1.2, 1.4 * s))
			if sig_mode == "need":
				# The fill toward 45 Charge, from the chip's near side.
				var frac: float = clampf(m.charge / maxf(m.sig_cost, 1.0), 0.0, 1.0)
				var fw: float = (sw - 4.0) * frac
				var fx: float = (sx + 2.0) if left else (sx + sw - 2.0 - fw)
				ci.draw_rect(Rect2(fx, ry + 2.0, fw, chh - 4.0), _c(Color(UiLook.col(UiLook.CHARGE), 0.5)))
			var scx: float = sx + (chh * 0.55 if full_chip else sw * 0.5)
			UiIcons.star4(ci, Vector2(scx, ry + chh * 0.5), chh * 0.62, star_col)
			if sig_mode == "free":
				var left_f: float = clampf(m.last_stand_left / maxf(m.last_stand_dur, 1.0), 0.0, 1.0)
				ci.draw_arc(Vector2(scx, ry + chh * 0.5), chh * 0.47, -PI * 0.5, -PI * 0.5 + TAU * left_f, 24, dark_ink, maxf(2.0, chh * 0.09), true)
			if sig_mode == "queued" and m.sig_funded:
				# The 180-tick cap: a ring round the star that runs down over 3 s (it pauses while the fighter charges).
				var remain: float = clampf(1.0 - m.sig_cap_t / 3.0, 0.0, 1.0)
				ci.draw_arc(Vector2(scx, ry + chh * 0.5), chh * 0.47, -PI * 0.5, -PI * 0.5 + TAU * remain, 24, dark_ink, maxf(2.0, chh * 0.09), true)
			if full_chip:
				UiText.draw(ci, sig_label, Vector2(sx + chh * 0.55 + chh * 0.45 + 4.0 * s, _base(ry, chh, tfs)), tfs, dark_ink if bright else (ink if sig_mode == "need" else dim), -1)

	# Rows 4 and 5: the ego meter and charge, each a labelled striped bar with tick marks.
	var efs: int = int(pm["fs_ego"])
	var ego_label: String = UiData.t("meter." + m.ego_name)
	var charge_label: String = UiData.t("meter.charge")
	var label_w: float = maxf(UiText.width(ego_label, efs), UiText.width(charge_label, efs)) + 10.0 * s
	var bar_h: float = float(pm["bar_h"])
	var shame_w: float = 0.0
	var shame_max: int = int(m.profile.get("shame_max", 0))
	var ego_row: bool = not minimal and not ego_dead(m)   # the meter's own row and bar: not in the minimal HUD, and not for a meter that destruction fed
	if shame_max > 0 and ego_row:
		shame_w = float(shame_max) * (bar_h + 4.0 * s) + 6.0 * s
	var bw2: float = maxf(inner_w - label_w - shame_w, 20.0)
	ry = rect.position.y + float(pm["ego_y"])
	rh = float(pm["ego_h"])
	if ego_row:
		UiText.draw(ci, ego_label, Vector2(x0 if left else x1, _base(ry, rh, efs)), efs, ink, -1 if left else 1, 1.5)
	var bx: float = (x0 + label_w) if left else (x1 - label_w - bw2)
	var by: float = ry + (rh - bar_h) * 0.5
	var notch: float = float(m.profile.get("ego_notch", 0)) / 100.0
	if ego_row:
		_bar(ci, Rect2(bx, by, bw2, bar_h), m.ego / 100.0, _c(UiLook.ego_col(m.ego_name)), left, notch if notch > 0.0 else -1.0, s)
	if shame_max > 0 and ego_row:
		var sq: float = bar_h
		for i in range(shame_max):
			var sxp: float = (bx + bw2 + 6.0 * s + float(i) * (sq + 4.0 * s)) if left else (bx - 6.0 * s - sq - float(i) * (sq + 4.0 * s))
			var r := Rect2(sxp, by, sq, sq)
			ci.draw_rect(r, _c(Color(0, 0, 0, 0.5)))
			if i < m.shame:
				ci.draw_rect(r.grow(-2.0), ink)
			ci.draw_rect(r, _c(UiLook.alpha(UiLook.INK, 0.8)), false, 1.2)
	ry = rect.position.y + float(pm["charge_y" if ego_row else "ego_y"])   # minimal, or a meter nothing feeds: ki takes the ego meter's row
	rh = float(pm["charge_h" if ego_row else "ego_h"])
	UiText.draw(ci, charge_label, Vector2(x0 if left else x1, _base(ry, rh, efs)), efs, ink, -1 if left else 1, 1.5)
	by = ry + (rh - bar_h) * 0.5
	var ccol: Color = UiLook.col(UiLook.CHARGE_READY) if sig_ready else UiLook.col(UiLook.CHARGE)
	_bar(ci, Rect2(bx if left else bx - shame_w, by, bw2 + shame_w, bar_h), m.charge / 100.0, _c(ccol), left, m.sig_cost / 100.0, s, sig_ready)
	UiText.flush(ci)
	UiText.no_outline = false


## The IN THE BEAM chip's width and words for the room there is: the mark and the words, else the mark alone, else nothing.
static func in_beam_chip(avail: float, h: float, s: float, fs: int) -> Dictionary:
	var label: String = UiData.t("state.in_beam")
	var w: float = h * 1.0 + 4.0 * s + UiText.width(label, fs) + 10.0 * s
	if w <= avail:
		return {"w": w, "label": label}
	if h * 1.1 <= avail:
		return {"w": h * 1.1, "label": ""}
	return {"w": 0.0, "label": ""}


static func _chip(ci: CanvasItem, rect: Rect2, left: bool, pad: float, cur: float, w: float, y: float, h: float, fill: Color, edge: Color, edge_w: float) -> void:
	var x: float = (rect.position.x + pad + cur) if left else (rect.end.x - pad - cur - w)
	UiIcons.rrect(ci, Rect2(x, y, w, h), h * 0.28, fill, edge, edge_w)


static func _pip_right(ci: CanvasItem, c: Vector2, size: float, fill: float, col: Color, edge: Color) -> void:
	# A pip that fills from its right side: draw the full pip mirrored by filling (1 - fill) from the left of an inverted clip.
	var s: float = size * 0.5
	var poly := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
	UiIcons.fill_poly(ci, poly, Color(0, 0, 0, 0.45 * _A))
	if fill > 0.0:
		var flipped := PackedVector2Array()
		for p in poly:
			flipped.append(Vector2(2.0 * c.x - p.x, p.y))
		var clipped: PackedVector2Array = UiIcons.clip_x(flipped, c.x - s + 2.0 * s * clampf(fill, 0.0, 1.0))
		var back := PackedVector2Array()
		for p in clipped:
			back.append(Vector2(2.0 * c.x - p.x, p.y))
		if back.size() >= 3:
			UiIcons.fill_poly(ci, back, col, true)
	var closed: PackedVector2Array = poly.duplicate()
	closed.append(poly[0])
	ci.draw_polyline(closed, edge, maxf(1.5, size * 0.09), true)


## A striped, ticked bar. The stripes and the quarter ticks carry the fill without colour; `mark` (0..1) is a taller
## marker (the Anti-hero's half-Pride line, or the signature's charge cost); `hot` brightens the edge.
static func _bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, left: bool, mark: float, s: float, hot: bool = false) -> void:
	ci.draw_rect(r, _c(Color(0, 0, 0, 0.6)))
	var fw: float = r.size.x * clampf(frac, 0.0, 1.0)
	if fw > 0.5:
		var fr: Rect2 = Rect2(r.position.x if left else r.end.x - fw, r.position.y, fw, r.size.y)
		ci.draw_rect(fr, col)
		# The stripes that carry the fill without colour: one tiled texture rect, not a line per stripe.
		ci.draw_texture_rect(UiIcons.stripes(), fr, true, Color(1, 1, 1, _A))
	# The three quarter ticks in one draw command.
	var ticks := PackedVector2Array()
	for q in [0.25, 0.5, 0.75]:
		var qx: float = r.position.x + r.size.x * (q if left else 1.0 - q)
		ticks.append(Vector2(qx, r.position.y))
		ticks.append(Vector2(qx, r.end.y))
	ci.draw_multiline(ticks, _c(Color(0, 0, 0, 0.5)), 1.0)
	if mark > 0.0:
		var mx: float = r.position.x + r.size.x * (mark if left else 1.0 - mark)
		var ext: float = maxf(3.0, 3.5 * s)
		ci.draw_line(Vector2(mx, r.position.y - ext), Vector2(mx, r.end.y + ext), _c(UiLook.col(UiLook.INK_DARK)), maxf(4.0, 4.0 * s))
		ci.draw_line(Vector2(mx, r.position.y - ext), Vector2(mx, r.end.y + ext), _c(UiLook.col(UiLook.INK)), maxf(2.0, 2.0 * s))
	ci.draw_rect(r, _c(UiLook.alpha(UiLook.INK, 0.95 if hot else 0.6)), false, maxf(1.0, (2.0 if hot else 1.2) * s))

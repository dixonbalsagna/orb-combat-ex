class_name CamParams
## Every number of the dynamic split screen (docs/camera/split-screen.md), in one place. Screen fractions are of the
## screen height (vh) or width (vw) as named; times are seconds on the fixed 60 Hz step; distances are world units.
## Defaults marked "Orb decides" in the design doc are the ones a playtest will change.

# --- the trigger (section 2) ---
const R_SPLIT: float = 0.055           # split when a fighter's height falls under this fraction of vh (Orb decides; 0.035 until director step 1, 2026-10-22: no one view under 40 px at 720p)
const R_MERGE: float = 0.07            # merge when it stays above this (Orb decides; 0.047 until director step 1)
# The player's split line (option camera_split_line: later, standard, sooner; Orb's build first). Standard is R_SPLIT above; the
# others replace it, and R_MERGE moves by the same ratio. The beam struggle's line and the pixel floors (MIN_PX) don't move.
const SPLIT_LINE_LATER: float = 0.040   # later: one picture longer, a fighter down to about 1/25 of the height (a friend's ask, vision.md)
const SPLIT_LINE_SOONER: float = 0.077  # sooner: a fighter stays at least about 1/13 of the height before the split (Orb's "raise")
const SPLIT_LINE_EASE: float = 2.0      # a change of setting mid-match moves the lines over this many seconds per unit of the factor
const SPLIT_POWER_EASE: float = 8.0     # split_ignores_power: the whole lowering (0 to 1) would take this long, seconds; power 1 to 4 is under 1.5 s of it
const R_BEAM_MIN: float = 0.032        # a beam struggle keeps the merged wide shot down to this
const MIN_PX: float = 18.0             # under 600 px of screen height the split line is at least this many pixels
const R_FLOOR: float = 0.032          # camera v2: no fighter is shown smaller than this anywhere (23 px at 720p)
const R_MAX: float = 0.14              # camera v2: the largest the one view zooms in (101 px at 720p), times the zoom setting
const R_CLOSE: float = 0.20            # a close-up shot (transformation, KO) may go this close, times the zoom setting
const FIT_MARGIN_X: float = 450.0      # camera v2: the one view's margin round two fighters, so melee is 11% of the height
const ZOOM_PREF_DEFAULT: float = 7.0   # the zoom setting, 0 to 10
const ZOOM_PREF_K: float = 0.08        # every size target is multiplied by exp(K (pref - 7))
const SHAKE_PREF_DEFAULT: float = 2.0  # the shake setting, 0 to 10; effective scale = pref / 10 * SHAKE_PREF_TOP
const SHAKE_PREF_TOP: float = 1.4      # 10 of 10 is the old prototype's strength (cap 4.2% of the height)
const SPLIT_DWELL: float = 0.25
const WIDE_HOLD: float = 0.4          # (1.0 until director step 1) extra dwell while the fighters are still moving apart: the shared zoom-out ("flying around the world") lasts this much longer
const MERGE_DWELL: float = 0.40
const MIN_SPLIT_AGE: float = 1.2       # before a dissolve merge
const MIN_MERGED_AGE: float = 0.8      # before splitting again
const MIN_OUT_OF_FRAME_AGE: float = 0.25   # ... or this, when a fighter is already out of the one view
const CLOSING_LOOKAHEAD: float = 0.4   # do not open if the fighters will be back over the split line by then
const SPLIT_LOOKAHEAD: float = 0.35    # a pair flying apart (SPLIT_LOOK_RATE) is judged on the size it will have this many seconds on: the split comes before the shared view has zoomed out for it
const SPLIT_LOOK_RATE: float = 1500.0  # ... from this separation speed, units a second, smoothed (KNOCK_APART_RATE's)
const LAG_DIV_KEEP: float = 0.04       # lag-in-pane: in a split, a followed fighter's chest stays this much of the width inside his side of the divider
const LAG_DIV_ACC: float = 0.015      # ... the hold eases in and out: its velocity changes by at most this much of the width a tick
const OPEN_KEEP: float = 0.10          # opening-keep: in the opening's seconds both fighters stay this much of the width inside the one view's edges ...
const SPLIT_LOOK_FROM: float = 3.0     # ... and neither this nor the shared view's ordinary zoom-out in a match's first seconds:the opening's framing is Orb's own question (split_sweep's OPENING_PLANET_CEIL), not this rule's
const SEP_RATE_TAU: float = 0.15        # the separation rate the one view zooms ahead for is smoothed over this
const SLAM_ZOOM_RATE: float = 3.0       # the slam's zoom rate cap, e-folds a second (it was unlimited: 17 and more)
const ZOOM_OUT_LOOKAHEAD: float = 0.3  # the one-view camera zooms for the separation it will have this soon, if growing
const FRAME_MARGIN: float = 0.46       # a fighter farther than this fraction of vw from the one-view centre opens the split at once
const BODY_H: float = 75.0             # a fighter's height in world units (FighterView.HEIGHT)
const SIZE_ASPECT: float = 0.5625    # the rig sizes the fighters by the screen's height, at most this times its width (16:9): a taller screen (the Steam Deck's 16:10) frames as 16:9 does, with more room above and below
const REF_MARGIN_X: float = 700.0      # the reference camera's constants
const REF_MARGIN_Y: float = 500.0
const REF_TIER: float = 0.06
const ZONE_W: float = 0.0  # 0 = off. Was 0.51 (UI's clear-zone width) to keep fighters out from under UI's edge chips; Orb preferred the longer shared zoom-out, and the chips dodge the fighters instead             # UI's fighter-clear zone is 51% of the width (docs/ui/hud-spec.md 2.1): both fighters fit inside it
const ZOOM_MIN: float = 0.006
const RING_SHOW: float = 0.9           # on World's ring arena no pane shows more than this share of the ring (the ground would repeat on the screen): SplitRig.z_min
const ZOOM_MAX: float = 1.15          # the reference camera's cap, kept for the parity docs; v2 uses R_MAX

# --- divider geometry (section 3) ---
const PHI_MAX: float = 0.5235988       # 30 degrees
const TILT_K: float = 0.6
const TILT_FLOOR: float = 900.0        # units; the tilt uses max(|u|, this)
const TILT_TAU: float = 0.20
const TILT_RATE_MAX: float = 2.0943951 # 120 degrees a second
const TILT_DEAD: float = 0.0523599     # 3 degrees
const ANCHOR_LX: float = 0.28          # x offset of a fighter from the divider centre, times vw, along n.x
const ANCHOR_LY: float = 0.24          # y offset, times vh, along n.y
const ANCHOR_DROP: float = 0.12        # the chest sits this far below the divider centre, times vh
const GAP_FRAC: float = 0.005          # divider gap, fraction of vw (at least GAP_MIN_PX)
const GAP_MIN_PX: float = 3.0
const FEATHER_FRAC: float = 0.05       # dissolve feather at its widest, fraction of vw

# --- pane cameras (section 4) ---
const R_PANE: float = 0.085
const ALT_START: float = 3.0           # body heights above the ground where the altitude zoom-out begins
const ALT_SCALE: float = 40.0
const ALT_FLOOR: float = 0.69
const TAU_X: float = 0.10
const TAU_Y: float = 0.14
const TAU_Z: float = 0.35
const CHEST: float = 38.0              # the point followed, above the feet
const MERGED_TAU: float = 0.2557       # the reference camera's ease: 1 - 0.02^dt
const M_YJOLT: float = 0.05            # the shared view's height target whose step changes by more than this share of the width in a tick (a body moved at once) is eased to, not led
const CAM_Y_MIN: float = -3200.0       # below the deepest sea floor (the reference camera's -180 predates the scaled world)
const CAM_Y_TOP: float = 200.0         # camera y is clamped to CEILING - this
const PLANE_Y: float = 0.7             # the fighter plane on screen in the reference camera, times vh
const VKEEP_TOP: float = 0.08          # the one view keeps both fighters' chests below this fraction of the height ...
const VKEEP_BOT: float = 0.88          # ... and above this one (the split opens at once past 0.04 and 0.96)

# --- opening, merging, the slam (sections 6 and 7) ---
const T_OPEN: float = 0.45
const RUSH_CUT_SCREENS: float = 1.2     # a rush this long in screens (at the rusher pane's zoom) cuts his pane ahead to where it ends
const RUSH_COMMIT_TICKS: int = 6        # the cut ahead is made this many ticks after the rush begins, if it is still on (0 = at once)
const INCOMING_MIN_CLOSING: float = 3000.0   # an incoming read shows when the other fighter closes this fast (units a second) off the pane
const CHASE_LEAD_X: float = 0.12        # lead room for a chased launch: the focus ahead of him by at most this share of the pane width
const CHASE_LEAD_T: float = 0.25        # seconds of his velocity (the lead before the cap)
const CHASE_LEAD_TAU: float = 0.3       # the lead is smoothed with this time constant
const RUSH_LEAD_MAX: float = 0.12        # the follow point's velocity lead in a rush is at most this share of the pane width
const ZIP_FRAME_TAU: float = 0.20        # the zip frame (the box the camera holds) is followed with this time constant
const STRUGGLE_FOCUS: float = 0.5     # the beam struggle (docs/camera/beam-struggle.md): the shared view's focus moves this share of the way from the pair's middle to the meeting point ...
# The brink (docs/camera/feel.md step 5): when the meeting point has been pushed most of the way to one fighter, the shared view
# frames the meeting point and the fighter about to lose, filling STRUGGLE_BRINK_FILL of the width; the winner may leave the edge
# (his beam still comes in from it). Weighted in between lean STRUGGLE_BRINK_0 and STRUGGLE_BRINK_1 (lean: 0 at the middle, 1 at a fighter).
const STRUGGLE_BRINK_0: float = 0.2
const STRUGGLE_BRINK_1: float = 0.6
const STRUGGLE_BRINK_FILL: float = 0.6
const STRUGGLE_BRINK_HOLD: float = 0.3   # the winner may stay off the edge this long after the brink, while the view widens back (no split for it)
const STRUGGLE_FADE: float = 0.4     # the framing comes in and goes out over this many seconds
const STRUGGLE_MID_TAU: float = 0.3   # ... which is eased (the point jumps 10 to 15% of the line at a surge)
const STRUGGLE_PUSH: float = 0.10     # the view tightens by up to this much as the point nears a fighter (the decision is near) ...
const STRUGGLE_BUILD: float = 0.08   # ... and by this much more as the struggle builds, eased over its whole time (shot grammar, 2026-10-23; was 0.04 over the last 40%)
const STRUGGLE_SURGE_PUNCH: float = 0.02   # a surge is a 2% punch of the zoom (6 ticks), a sharp one 3.5%: the beat, seen
const STRUGGLE_SHARP_PUNCH: float = 0.035
const STRUGGLE_DETONATE_WIDE: float = 0.7   # a detonation pulls the shared view out for this long (the crater is the picture)
const MERGE_LOOKAHEAD: float = 1.0     # the merge condition looks this many seconds ahead at a pair that is moving apart
const GOV_ARM_TAIL: float = 0.1         # the arming outlasts the charge's move by this many seconds
const GOV_ARM_SPEED: float = 6000.0     # a charge's cue arms the scroll governor as if the view were already moving this fast
const SWEEP_FEATHER_FRAC: float = 0.30   # the feathered sweep (a switch): the blend's half-width at its widest, a fraction of the width
# The re-frame at an impact (a body's velocity steps from rest: a beam's launch out of hit-stop, ground that falls away):
const LEAD_SLEW: float = 2700.0          # the lead velocity's change a tick, units a second (45 units a tick each tick): a step is eased over about three ticks
const ONSET_MAX: float = 12000.0         # a velocity step over this (units a second) is a fling: not eased, chased as before
# The travel budget (split_rig `_travel_budget`): how much of the screen's width a pane's picture may change by in a tick from
# camera motion of any kind, and what the camera does when a fight is faster than that.
const TRAVEL_MAX: float = 0.045          # the pane's displayed camera: its step at its zoom, in widths, plus half its zoom's change, a tick
const TRAVEL_MAX_REDUCED: float = 0.03   # under reduced flashing or reduced motion
const TRAVEL_CATCH: float = 0.01         # catching up with a target goes no faster than this (of the width a tick) more than the target itself moves
const PAN_CAP_REDUCED: float = 0.03     # reduced-pan-cap: under Reduce flashing, while a fighter is launched, each pane's displayed travel a tick (_travel: the step at its zoom plus half the zoom's change, in widths) eases down to this ...
const PAN_CAP_ACC: float = 0.0015       # ... its step changing by at most this a tick, up or down (and catching up afterwards the same way, braking in time) ...
const PAN_CAP_SOFT: float = 0.08       # ... it gives way, never cutting, when a fighter the aim keeps would come nearer than this (of the width and the height) to his picture's edge: the step grows by up to PAN_CAP_GIVE a tick toward what keeps him there ...
const PAN_CAP_GIVE: float = 0.006
const PAN_CAP_LAG: float = 0.3         # ... and likewise when the held picture would fall more than this (its travel) short of its aim ...
const PAN_CAP_PAD: float = 0.02        # ... and as a last resort it takes the least step that keeps everyone the aim shows in his picture (his chest this far inside)
const PAN_CAP_LET: float = 0.075       # a sharper send than this (the aim's travel a tick) it follows instead, its step growing as fast as the aim's own does (at least
const PAN_CAP_JERK: float = 0.025      # this a tick) up to the aim plus TRAVEL_CATCH: holding it back would only mean catching up faster later
const PAN_CAP_REL: float = 0.25        # when the cap lets go of a held picture for another shot (the split opening or closing, the swing, the peak launch's shot, a cut-in), what it held back of the pan eases out over this (s) ...
const PAN_CAP_REL_Z: float = 0.15      # ... and of the zoom over this (the cap only draws behind the rig's own zoom, which goes on as it would)
const TRAVEL_PAD: float = 0.04           # a subject is leaving his pane when the limited camera puts him within this (of the width) of its edge
const TRAVEL_WAIT: float = 0.6           # a subject outside his pane's picture (the budget held its camera back) is waited for this long before the pane cuts to him
const TRAVEL_COOL: float = 1.0           # a pane cuts for the budget at most once in this many seconds (a cut and its dip are a flash)
const TRAVEL_COOL_MORPH: float = 0.1     # (a pane that is opening or closing cuts at most once in this many: its target settles, and the fighter it opens for must be seen)
const GOV_HEADROOM: float = 0.9          # the zoom governor aims at this share of the budget (SCROLL_MAX is the budget's number), so the displayed camera can catch up
# The dolly (docs/camera/city-in-depth.md section 6): the camera's focus plane follows the pair's depth.
const DOLLY_TAU: float = 0.5             # the focus depth is eased with this time constant (s)
const DOLLY_CAP_BRAWL: float = 225.0     # and moves at most this fast in a brawl (units a second: 3 bh; the sim's own drift is 1.2 bh)
const DOLLY_CAP_FLIGHT: float = 900.0    # ... and this fast in a flight (12 bh a second)
const DOLLY_FEED: float = 0.5            # the focus takes this share of the target's own depth step outright each tick (the rest is eased)
const DOLLY_LAG: float = 300.0           # the focus is never farther than this (units, 4 bh) from the depth it is following: a fighter that far off is 0.8 to 1.35 of his size
const DOLLY_NEAR_RATE: float = 0.6       # the lens closes on a building face straight ahead no faster than this share of its distance a second ...
const DOLLY_NEAR_MIN: float = 60.0       # ... and never slower than this (units a second): the dolly is slowed, not stopped
const DOLLY_NEAR_LOOK: float = 1500.0    # a face farther than this from the lens is not looked at
const DOLLY_NEAR_CENTRE: float = 0.6     # "straight ahead": the face's span meets the central share of the view's width
const DOLLY_LAG_NEAR: float = 600.0      # while the cap binds the focus may trail the depth it follows by this much (units; 0.66 of his size at the close brawl)
const DOLLY_Z_FRONT: float = 187.5       # the band's limits for the focus depth (units; +2.5 bh and -29.5 bh)
const DOLLY_Z_BACK: float = -2212.5
# The patch and the open floors (docs/camera/city-in-depth.md sections 2 and 3): what the foreground opens, and how fast.
const CLEAR_PAD: float = 0.5             # the action's boxes are grown by this many body heights on screen
const CLEAR_P0: float = 0.18             # below this share of the pane the patch only; ...
const CLEAR_P1: float = 0.40             # ... above it everything stands as a stub; between, the building shrinks by smoothstep
const CLEAR_GROW: float = 0.045          # an edge grows at most this much of the pane's width a tick (the travel budget's number)
const CLEAR_SHRINK: float = 0.02         # and closes at most this much, and only after the hold
const CLEAR_HOLD: float = 0.75           # seconds with no demand for the space before anything narrows or stands again
const CLEAR_SINK: float = 0.5            # sigma 0 to 1 in at least this many seconds ...
const CLEAR_STAND: float = 0.75          # ... and 1 to 0 in at least this many
const CLEAR_LEAD_TICKS: float = 8.0      # the rectangle also reaches this many ticks of the chest's own screen step ahead of it
const CLEAR_LEAD: float = 0.5            # seconds of the action's own motion the rectangle leads by ...
const CLEAR_LEAD_MAX: float = 0.2        # ... capped at this share of the pane's width
const CLEAR_ROOM: float = 0.5            # a split pane's strip toward the rival runs at most this share of the pane's width
const GOV_TAU: float = 0.2             # a zoom-out the scroll governor asks for is taken with this time constant (and at the transition's rate cap)
const LAUNCH_FLOOR: float = 0.05         # a launched body's pane is governed like any pursuit, but he is never smaller than this share of the height for it
const SETDOWN_STEP: float = 120.0        # a body that is not launched and changes height by this much (units) in one tick was set down by the sim ...
const SETDOWN_HOLD: int = 30             # ... and the focus holds its height this many ticks before it follows him
const SETDOWN_ROOM: float = 0.22        # but he stays within this share of the height from the focus
const LET_TICKS: int = 6                # join-own: the height a half held so long is let go over this many ticks ...
const LET_STEP: float = 0.06            # ... each a little faster than the one before, up to this much of the height a tick
const ONSET_MAX_Y: float = 40000.0       # ... in y a step this big is a body set down on lower ground, not a flight (the fastest is about 8,000): eased as any re-frame
const CAP_TICKS: int = 4                 # a step arms the limiter for this many ticks (it stays on while it is binding) ...
const CAP_COOL: int = 30                 # ... and a step may not arm it again for this many ticks (one onset, not a whole ramp)
const SCROLL_CAP: float = 0.045          # the limiter: a pane's focus moves at most this much of the width a tick (SCROLL_MAX_REDUCED under reduced motion) ...
const CAP_MAX: int = 20                  # ... for at most this many ticks in one onset ...
const CAP_LAG: float = 0.14              # ... and gives way when the fighter is this far (of the width) from the focus: from there he is followed at his speed
const SCROLL_MAX: float = 0.045          # the scroll governor: the scenery crosses the screen no faster than this much of its width a tick ...
const SCROLL_MAX_REDUCED: float = 0.045   # ... and this much under reduced motion or reduced flashing. Kept at 0.045 for the audit's CD-04 (2026-11-26, the EP's call) on the saved reading docs/camera/runs/54474b97/cd04-gw1c/readings.txt: at 0.03 rushcity and AI seed 3 read worse at 1024x768 (AI seed 3 OVER GATE to FAIL), collapse better; at 0.045 with the cut gate every reading is as before
const BRAWL_FOCUS_TAU: float = 0.05       # the one view follows a brawl's centre eased with this time constant (its drift as the lead)
const BRAWL_RELEASE: float = 0.5         # and eases back to the pair's middle over this long when the brawl ends
const ZIP_RELEASE: float = 0.6          # after a hold the frame eases back to the live pair for this long
const ZIP_HOLD_MARGIN: float = 0.6        # a zip's hold runs this long past the cue's whole-zip ticks, until zip_end decides
const ZIP_HOLD_MAX: float = 2.2           # and never longer than this from the cue
const LUNGE_HOLD_AFTER: float = 0.4       # a lunge's hold runs this long after he is back (wind-up + out + back + this)
const LUNGE_HOLD_MAX: float = 1.6         # and never longer than this: a lunge that does not return is not a lunge to the camera
const LUNGE_FOCUS_LEAD: float = 0.1       # the one view's focus may lean toward the lunger by this share of the width
const KNOCK_APART_RATE: float = 1500.0  # a chased fighter flying apart this fast (units a second, smoothed) opens the split at once
const SNAP_MISS_SPLIT_WINDOW: float = 1.0   # the gravity well on: this long after a snap misses a fleeing rival, a pair parting faster than KNOCK_APART_RATE that the split look-ahead judges below the line splits without the dwell (docs/camera/pending/snap-miss-split)
const KEEP_HUMAN_IN: float = 0.05      # the one view, its drawn zoom lagging its own: the one human's chest kept this much of the width inside the frame
const KEEP_HUMAN_IN_Y: float = 0.05    # ... and this much of the height inside its top and bottom
const THROW_OPEN_AT: int = 1             # throw-open: the split opens this many ticks after the release ...
const THROW_OPEN_T: float = 0.20         # ... and takes this long, s ...
const THROW_OPEN_LEAD: int = 30          # ... the pane follows the speed he'll leave the freeze with, for this many ticks at most ...
const THROW_OPEN_FRESH: int = 30         # ... and it's the throw's own send, not a later one: within this many ticks of it ...
const THROW_OPEN_TIER: int = 3           # ... and the thrower's tier is this or higher (at tier 2 it opens as any launch's does, a few ticks later)
const THROW_SHARE_TIER: int = 2          # throw-open: from this tier a thrown computer has the large share (3: tier 2 keeps the small one, and shows about 2 body heights of trench)
const THROW_FRAME_TIER: int = 2          # throw-open, the slide: from this tier the thrown one's pane shows his trench: he settles further from the line and higher ...
const THROW_FRAME_AT: int = 5            # ... from this many ticks after the release ...
const THROW_FRAME_UP_AT: int = 3         # ... and up from this many, for a throw that starts in a crater and climbs out of it ...
const THROW_FRAME_BACK: float = 5.2      # ... with this many body heights between him and the line ...
const THROW_FRAME_AHEAD: float = 2.5     # ... but never fewer than this between him and the pane's far edge ...
const THROW_FRAME_UP: float = 0.12       # ... and this share of the height higher, for the ground under him ...
const THROW_FRAME_GAIN: float = 0.06     # ... what is still missing is made up by this share of it a tick ...
const THROW_FRAME_RATE: float = 0.01     # ... steered there by at most this much of the width a tick ...
const THROW_FRAME_MOST: float = 0.3      # ... and this much of it in all ...
const THROW_FRAME_IN: float = 0.35       # ... eased in over this, s ...
const THROW_FRAME_OUT: float = 0.6       # ... and out over this once he is up
const THROW_LEAN: float = 0.05           # throw-open, the early split: before his first dash his picture leans the way he is going by this share of the width ...
const THROW_LEAN_IN: float = 8.0         # ... in over this many ticks from the release ...
const THROW_LEAN_HOLD: float = 12.0      # ... held to this one ...
const THROW_LEAN_OUT: float = 14.0       # ... out over this many ...
const THROW_LEAN_RATE: float = 0.012     # ... and never faster than this share a tick (a throw that ends early lets it go gently)
const T_OPEN_URGENT: float = 0.20       # the split opens this fast when a fighter has left the shared view or one was knocked away
const T_CLOSE: float = 0.55
const SLAM_WINDOW: float = 0.8         # a rush this close to its end starts the lean
const SLAM_TIME: float = 0.2           # the door: a crisp whip of 12 frames timed to land on the contact, a hard ease at both ends, no blur
                                       # (2026-10-23; was 0.14 with the pane's takeover as p cubed: a slow start and a full-speed stop)
const SLAM_TIME_REDUCED: float = 0.04   # reduced motion: the slam is a near-cut
const SLAM_LEAN: float = 0.0           # how far the panes lean together before the slam (0: they hold until 0.14 s from contact)
const SLAM_STIFF_RAMP: float = 0.06    # the slam's stiff filters come in over this, seconds
const SLAM_TAU: float = 0.03           # stiff pane filters during the slam
const SLAM_FLASH: float = 0.08
const SLAM_CANCEL: float = 0.25
const SLAM_HEIR_E: float = 0.9      # the door had shut this far (the rusher's pane held all but a twentieth of the screen) when the contact came: the one view goes on from his pane's picture (SplitRig._slam_handover)

# --- orientation and the swap (section 5) ---
const HYST_M: float = 0.02             # antipode margin, fraction of W
const HYST_M0: float = 225.0           # pass-through dead band (3 body heights)
const FLIP_DWELL: float = 1.0
const T_SWING: float = 0.60
const T_SWING_REDUCED: float = 0.15
const INSTANT_SWAP_E: float = 0.9      # a pane expanded this far hides the swap: flip at once

# --- launch follow (section 8) ---
const LAUNCH_MIN_SPEED: float = 4000.0
const R_LAUNCH: float = 0.11
const LAUNCH_TAU: float = 0.02
const LAUNCH_LEAD: float = 0.05        # s of velocity added to the follow point
const LAUNCH_TRAIL: float = 0.35       # the fighter sits this far from the trailing edge, times vw
const T_ENGAGE: float = 0.32
const LAND_HOLD: float = 0.35
const T_SETTLE: float = 0.60
const T_REVEAL: float = 0.35           # the far pane wipes back in
const MAX_FOLLOW: float = 6.0
const LAND_PUSH: float = 0.08

# --- cinematics (section 9) ---
const R_CINE: float = 0.14             # respected transformation
const CINE_SLIVER: float = 0.14        # the other fighter's share of the screen (Orb decides)
const R_KO: float = 0.16
const KO_DOLLY: float = 1.5
const TIER_PUSH: float = 0.12
const TIER_PUSH_IN: float = 0.25
const TIER_PUSH_HOLD: float = 0.50
const TIER_PUSH_OUT: float = 0.60
const FOLD_FIT: float = 2.4            # the fold's diameter fits this many times across the shorter screen side

# --- comfort limits (section 12); the tests enforce them ---
const ZOOM_RATE: float = 1.2           # e-folds a second, ordinary
const ZOOM_RATE_TRANS: float = 2.4     # in a transition
const ANCHOR_STEP: float = 0.02        # screen motion of a fighter relative to its anchor per tick, times vw
const ANCHOR_STEP_TRANS: float = 0.05
const ANCHOR_REPORT_STEP: float = 0.15   # the frame's reported anchor moves at most this share of the width in a tick (a launch that begins in the last tick of a closing hands the nominal anchor from its rest value to the fighter's place at once; the picture is continuous, the report was not)
const DIVIDER_STEP: float = 0.06       # divider centre motion per tick, times vw, outside the slam
const SHAKE_CAP: float = 0.03          # times vh
const SHAKE_HIT_STEP: float = 1.0
const VIS_MARGIN_PX: float = 8.0       # SplitFrame.visible_half_plane's slack past the largest shake (SHAKE_CAP x SHAKE_PREF_TOP of the height) and the divider's feather and line

# --- the lag bound (camera v2 section 2) ---
const LAG_SOFT: float = 0.06           # a tracked fighter this far from his anchor (screen widths): ordinary filter
const LAG_HARD: float = 0.20           # ... this far: the focus is held to it (a whip)
const LAG_GAIN: float = 6.0            # the filters speed up by 1 + LAG_GAIN * (e - SOFT) / (HARD - SOFT)
const LAG_CUT: float = 1.5             # farther than this in one tick: a cut (a counted safety net)
const CUT_FADE: float = 0.08           # a safety cut's dip fades in over this, seconds
# The dip's depth is chosen so that no pixel can change by 10% of the maximum relative luminance (WCAG 2.2 criterion 2.3.1's
# threshold for a flash): a dip of d darkens a pixel of luminance L by d x L, at most d. It was 0.30, which on a bright sky
# is 0.21; it is under 0.10 now whatever is on the screen, so even unasked it cannot be a general flash. The register is
# asked at its leading edge as well (split_view.gd), and a refused dip is a cut with no dip.
const CUT_DIM: float = 0.09
const REDUCED_CUT_DIM: float = 0.06    # reduced motion: shallower still, and a slow one-way ease back
const REDUCED_CUT_FADE: float = 0.60
const CUT_DISSOLVE_S: float = 0.40     # a cut under Reduce flashing or reduced motion cross-dissolves over this (the compositor; Legal asks at least 0.3)
const PANEL_OPEN_REDUCED: float = 0.08  # under Reduce flashing a strip wipes open over this, and shut over PANEL_CLOSE_REDUCED
const LAYOUT_GAP_REDUCED: float = 1.0     # reduced-layout-calm: under Reduce flashing the layout (the split, the divider's swing, a strip) changes at most once in this long
const PANEL_CLOSE_REDUCED: float = 0.12   # back to the normal wipe on Orb's word 2026-10-18 (the 0.3 s wipes read as fading)

# --- fighters in depth (docs/camera/depth-and-chains.md) ---
const K_FACTOR: float = 1.8660254      # 1 / (2 tan 15 degrees): the camera's distance to the fighter plane is K_FACTOR * vh / zoom
const TAN_HALF_FOV: float = 0.2679491924   # tan(15 degrees): the lens is 30 degrees
const DEPTH_S_MIN: float = 0.2         # perspective scale floor, so the anchor compensation cannot blow up
const LEAD_FRAC: float = 0.35          # how far toward the aimed building the focus leads
const LEAD_MAX_X: float = 0.18         # ... at most this fraction of the width, on screen
const LEAD_MAX_Y: float = 0.12         # ... and of the height
# The blow push (docs/camera/feel.md): every landed blow above a light pushes the picture in a little, by its weight, and lets go:
# up over BLOW_UP, held for the hit-stop, back over BLOW_DOWN. After the filters, so it is crisp; a bigger one replaces a smaller one.
const BLOW_PUSH: Dictionary = {"medium": 0.008, "heavy": 0.016, "guard_break": 0.016, "perfect_block": 0.010, "launch": 0.020}
const BLOW_UP: float = 0.12           # the push's rise: a fast start and a soft landing, 7 frames (Research's impact push, 5 to 10; 3 until 2026-10-23)
# The one view leads a pair moving together (docs/camera/feel.md step 4): the focus sits ahead of them by their speed times
# MERGED_LEAD_T, at most MERGED_LEAD_X of the width, faded in between MERGED_LEAD_V0 and MERGED_LEAD_V1 (units a second), eased
# with MERGED_LEAD_TAU, and never so far that a fighter leaves the middle MERGED_LEAD_KEEP of the width.
const MERGED_LEAD_T: float = 0.3
# Anticipation (docs/camera/director.md section 4): the choreographer schedules each blow a few ticks ahead (the exchange's beats); before a
# heavy blow or a launch the one view leans toward the contact and tightens a little, so the hit lands where the eye already is.
const ANT_LEAD_TICKS: float = 18.0     # how far ahead a scheduled contact is read
const ANT_SHIFT: float = 0.25          # the focus moves this share of the way to the contact point
const ANT_PUSH: float = 0.20           # ... and the view tightens by this much
const ANT_TAU_IN: float = 0.18
# The camera's mass (2026-10-23, Orb: "rides the action with mass"; Research's follow is a damped spring): each pane's drawn
# camera changes its velocity by at most MASS_ACC of the width a tick each tick, so it speeds up and settles rather than
# stepping, and never strays more than MASS_DEV of the width from where the follow aims (beyond that it gives way at once).
# Off on a cut, in a layout change, the slam, a shot's own camera, the intro and reduced motion.
const MASS_ACC: float = 0.006
const MASS_DEV: float = 0.05
const WHIP_TICKS: int = 12            # a catch-up the follow cannot make is a crisp whip of this many frames, a hard ease at both ends, no blur
const WHIP_MAX: float = 3.0            # ... up to this many widths; beyond it a move would only smear, and it cuts (a change of space)
const ANT_TAU_OUT: float = 0.25
const ANT_W: Dictionary = {"launch": 1.0, "ender": 1.0, "heavy": 0.7, "medium": 0.0, "light": 0.0}
# the push's share by kind: a launch is followed by a chase or a split, so it tightens less (the opening starts from a camera near the pane's)
const ANT_PUSH_W: Dictionary = {"launch": 0.3, "ender": 0.3, "heavy": 1.0}
const MERGED_LEAD_X: float = 0.12
const MERGED_LEAD_V0: float = 300.0
const MERGED_LEAD_V1: float = 1200.0
const MERGED_LEAD_TAU: float = 0.35
const MERGED_LEAD_KEEP: float = 0.80
# The speed lead (2026-10-23): the framing leads the faster fighter's travel. In one view, when only one of them is moving away
# from the other, the focus leads by MERGED_LEAD_FAST of his speed times MERGED_LEAD_T (the pair's midpoint moves at half his speed).
# In the split, each pane leaves room ahead of its own free fighter: his speed times PANE_LEAD_T, at most PANE_LEAD_X of the
# width, faded in between PANE_LEAD_V0 and PANE_LEAD_V1, eased over PANE_LEAD_TAU, never closer to the divider than
# PANE_LEAD_KEEP of his rest distance from it.
const MERGED_LEAD_FAST: float = 0.5
const PANE_LEAD_T: float = 0.3
const PANE_LEAD_X: float = 0.08
const PANE_LEAD_V0: float = 600.0
const PANE_LEAD_V1: float = 2500.0
const PANE_LEAD_TAU: float = 0.35
const PANE_LEAD_KEEP: float = 0.6
const BLOW_DOWN: float = 0.25
# The sell and the rally (Game Design's rulings 23d, 2026-10-25; Encounter's cues sell, rally_link, rally_turn and rally_end):
# - The sell: a medium or heavy blow landed in the daze is pushed in harder than any blow (SELL_PUSH, a heavy's SELL_HEAVY times
#   that), held SELL_HOLD after each, so the push holds on while sold blows keep landing; each blow adds a 12-frame eased punch.
#   A sold blow that lands while an earlier push lets go rises again from where it is (no step).
# - The rally: the launch shot on the sent body persists from link to link (no layout decision at each landing) until the rally
#   ends or RALLY_GAP passes after the landing with no link. It takes in the chaser when he is near enough to keep both at RALLY_MIN_R of the height
#   or more (the pair within RALLY_FIT_X of the width and RALLY_FIT_Y of the height), eased in between; and the body's anchor
#   moves on a critically damped spring (RALLY_W), so an overtake's reversal and a spike's drop reframe smoothly (a spike, falling
#   faster than RALLY_SPIKE_VY, sits higher, RALLY_SPIKE_Y, the ground he is driven into in view below him).
# - A grab in flight (the base kind "grab": a haul, a bind, a slam, a reel) holds the shot's size until the next send: Legal e12,
#   nothing zoomed over a fighter held in the air.
# - The turn: the shot moves to the new body from what is on the screen (his place, the zoom), then eases to its own frame. No cut.
const SELL_PUSH: float = 0.035
const SELL_HEAVY: float = 1.4
const SELL_HOLD: float = 0.4           # the camera holds on this long after each sold blow (the sim's hit-stop is 12 ticks; the next blow comes within it)
const SELL_PUNCH: float = 0.012
const SELL_PUNCH_LEN: float = 0.2
const RALLY_GAP: float = 0.6          # a rally ends this long after both are out of flight with no link (the ruling's 20 ticks and a margin)
const RALLY_FIT_X: float = 0.3
const RALLY_FIT_Y: float = 0.35
const RALLY_MIN_R: float = 0.06
const RALLY_W: float = 8.0
const RALLY_SPIKE_VY: float = 2500.0
const RALLY_SPIKE_Y: float = 0.45
# The launch curve's arrival (docs/camera/director.md step 4b, Simulation's `flight` cue): from `arrive` (the contact about 10 ticks
# ahead) the chased body's pane widens by ARR_WIDE to take in where he lands, holds it ARR_HOLD past the contact, and lets go over ARR_OUT.
const ARR_WIDE: float = 0.15
const ARR_IN: float = 0.15
const ARR_HOLD: float = 0.45
const ARR_OUT: float = 0.35
# The ring's turn (World's window 3, `arena_turn`; Rendering rebuilds every pane's ground on that tick): a motivated hard cut on
# the tick to a low wide on the pair, the far land (the only land the turn changes: past 12,000 units) against the sky, every pane
# at TURN_WIDE of its size and TURN_PITCH degrees (a low angle, limited so the camera stays above the ground; a high angle looked
# into the slope behind the pair), held TURN_HOLD, then eased back over TURN_OUT. The cut in is a scene change (the world beyond
# the pair is a new one): the ridges change on the cut, never under a still camera (148,000 pixels at fight framing).
const TURN_WIDE: float = 0.6
const TURN_PITCH: float = -6.0
const TURN_HOLD: float = 1.2
const TURN_OUT: float = 0.5            # ... then the wide eases back to the fight's framing and level over this (the cut in is the scene change; the way back is a move)
# Pacing (docs/camera/director.md section 6): relax, build, peak and fade, from the blows landed in the last
# PACE_WINDOW, the feed's story weight and the decisive events (a launch, a transformation, a finisher, `decisive`). It weights the
# blow push by state (the anticipation's push stays as it is: weighting it moved the view under a strip), and sizes the one view by state (PACE_ZOOM: the reference size in relax and build,
# a little tighter at a peak and a little wider in the fade after it), eased over PACE_ZOOM_TAU in the plain one view only and
# held while the layout changes.
const PACE_WINDOW: float = 2.0
const PACE_BUILD_HITS: int = 3           # landed blows in the window for build
const PACE_STORY: int = 4                # a running plan of this story weight or more is a peak (a finisher is 5)
const PACE_BIG_HOLD: float = 1.0         # a decisive event keeps peak this long
const PACE_FADE: float = 1.5             # fade's length after a peak (unless the blows keep coming: build)
const PACE_MIN: float = 0.5              # a state holds at least this long
const PACE_BLOW: Dictionary = {"relax": 0.6, "build": 1.0, "peak": 1.3, "fade": 0.8}
const PACE_ZOOM: Dictionary = {"relax": 1.0, "build": 1.0, "peak": 1.05, "fade": 0.93}
const PACE_ZOOM_TAU: float = 0.6
# Angles by context (docs/camera/director.md section 6): a decisive moment at a peak (ANGLE_KINDS: a knockback, a guard break, an
# interrupt, a barrage, a beam or a clash) in the plain one view tilts to an angle chosen by the ground under the pair, a crane move
# eased in over ANGLE_IN, held ANGLE_HOLD while the camera keeps following, eased back over ANGLE_OUT; no cut (Orb, 2026-10-22). The variety ledger spaces them: one in ANGLE_GAP at most.
const ANGLE_LOW: float = -7.0          # city, towns, mountains: the towers and the ridge loom (limited so the camera stays above the ground)
const ANGLE_HIGH: float = 5.5          # ocean and forest, and only where the ground has something to show (ANGLE_SHOW_*): 5.5 degrees down keeps about
                                       # a third of the frame for the horizon and the sky (10 took it all, the EP's look gate, 2026-10-22)
const ANGLE_SHOW_R: float = 1000.0     # ... within this of the pair: a crater, a building, or ANGLE_SHOW_COLS columns scorched or cracked
const ANGLE_SHOW_COLS: int = 8
const ANGLE_HOLD: float = 1.0
const ANGLE_IN: float = 0.45           # the angle shot is a crane tilt, eased in over this ... (Orb, 2026-10-22: no instant camera move without a reason)
const ANGLE_OUT: float = 0.6           # ... and back to level over this; no cut either way
const PITCH_CUT_DEG: float = 1.0       # a change of angle bigger than this in a tick is a cut (an authored jump); an eased tilt is a camera move
const ANGLE_GAP: float = 20.0
# The landscape shot (the shot grammar, 2026-10-23): when the fight crosses into a new biome, or a standing landmark first comes into
# the frame, a short establishing frame in the plain one view at a calm moment. The view eases out to SCAPE_WIDE of its size (never
# with a fighter under SCAPE_MIN_R of the height), tilts to a slight low angle (the far land against the sky: a dolly alone barely
# changes it) and leans SCAPE_LEAN of the width toward the new ground. In over SCAPE_IN, held SCAPE_HOLD, back over SCAPE_OUT; no cut.
# A hit, the anticipation of one, a shot, the split or a clash lets it go at once, eased. One in SCAPE_GAP at most, none within
# SCAPE_PEAK_GAP of a peak or a building's fall; a crossing not shown within SCAPE_WINDOW is let pass.
# The peak launch's shot (docs/camera/swing-view.md; camera.md "The meteor launch"; game-design.md section 12). Widths are at 16:9 on a full ring. First values
const PEAK_LADDER: Array = [4200.0, 8000.0, 16000.0, 53000.0]   # by the lower of the two tiers (tier 4's sim-side send decides 32,000 or 53,000 by its height)
const PEAK_RING: float = 153600.0        # the ring those widths are for: a smaller ring scales them
const PEAK_GRAVITY: float = 1000.0       # the launch's gravity, for the apex he is sent to
const PEAK_GRAVITY_TIME: float = 0.001   # one second before the apex is this many seconds per u/s of vy
const PEAK_STEEP: float = 1.0            # steeper than 45 degrees is a launch up
const PEAK_WORTH: float = 1.3            # the shot runs only if it would widen the view by more than this
const PEAK_TOP: float = 0.05             # he may reach this share of the height from the top
const PEAK_PLACE_CLIMB: float = 0.85     # the launcher's place in the frame through the climb, for headroom
const PEAK_PLACE_HANG: float = 0.6       # ... craned to this over the climb's last second: the planet comes up
const PEAK_PLACE_LAND: float = 0.7       # ... and this on the ground again
const PEAK_PLACE_RATE: float = 0.3       # shares of the height a second
const PEAK_MARGIN_W: float = 2700.0      # the launch framing's margin
const PEAK_ASPECT_W: float = 2.2         # the width for a height low down, and across for the pair
const PEAK_LAND_W: float = 8000.0        # the width at the landing: the blast reads whole
const PEAK_EASE: float = 7.0             # how the width settles on its target, a second
const PEAK_START_TICKS: float = 6.0      # the width's rate comes up over these
const PEAK_IN: float = 0.2               # the shot takes the screen over this
const PEAK_HANG_VY: float = 900.0        # under this he hangs
const PEAK_ON_GROUND: float = 60.0       # what counts as landed
const PEAK_CATCH: float = 1400.0         # both this close: a catch, the exchange's framing takes over
const PEAK_HOLD: float = 0.5             # the hold after a landing
const PEAK_BACK_LAND: float = 1.3        # the returns
const PEAK_BACK_BRAKE: float = 1.5
const PEAK_BACK_CATCH: float = 0.6
const PEAK_BACK_KO: float = 0.5
const PEAK_BACK_MIN: float = 0.2
# The high-velocity moves (docs/camera/launch-director.md), first values
const CLOSE_R: float = 0.17              # a locked brawl's size: a fighter's height as a share of the screen's, against the fight's 0.12 and the cap's 0.14
const REVEAL_R: float = 0.05             # readable: a reveal keeps him at least this size (36 px at 720p)
const REVEAL_R_HIGH: float = 0.03        # ... and this with both at tier 3 or up, where the width is the point
const LEAD_AHEAD_X: float = 0.16         # lead_ahead: how far ahead the pane leads him at speed, of the width, against PANE_LEAD_X's 0.08
const LEAD_AHEAD_V: float = 6000.0       # ... reached at this speed
const SHARE_EVEN: float = 0.6            # split_share: the line eases to the middle for a beam struggle, and back, over this
const READ_FAST: float = 0.06            # readable: the least the scroll governor leaves a fast body in his pane (43 px at 720p), against R_FLOOR's 0.032 and LAUNCH_FLOOR's 0.05
const R_READ: float = 0.1                # readable: the size a slow body comes back to, at least (72 px at 720p), against the fight's 0.11 and the pane's 0.085
const READ_SPEED: float = 1500.0         # under this a body isn't really flying
const READ_AFTER: float = 0.3            # for this long, so an arc's top doesn't count
const READ_RELEASE: float = 0.3          # the one view's readable floor lets go over this long when a body speeds up (it dropped in a tick: the zoom target 27% wider, and the height target with it)
const READ_MZ: float = 0.012             # the zoom coming in as the panes merge, log units a tick (MZ_RATE's 0.0035 took over two seconds to reach a readable size)
const READ_MARGIN: float = 0.5           # the one view's margin round a slow pair, of its usual
const CLOSE_GAP: float = 300.0           # near enough to count
const CLOSE_IN: float = 0.7              # in over this, eased
const CLOSE_OUT: float = 0.35            # and out
const FT_SPEED: float = 3000.0           # a stop from this fast carries the frame on (camera.md, follow-through); a stop is under FT_STOP of the speed a tick ago
const FT_STOP: float = 0.35
const FT_AMOUNT: float = 0.02            # at most this much of the width
const FT_OUT: float = 0.13               # out, soft landing
const FT_BACK: float = 0.4               # and back
const REVEAL_SPEED: float = 3000.0       # flying this fast, for this long, with this much under him, opens the view (camera.md section 3)
const REVEAL_AFTER: float = 1.0
const REVEAL_LOW: float = 100.0
const REVEAL_HIGH: float = 20.0           # ... and no higher than this, body heights over the ground: past it no ground is in the picture (Orb's playtest of 2026-12-14; docs/camera/runs/f53caca62/high-flight), so it would open out and tilt onto sky. One already under way plays out as before
const REVEAL_HIGH_ON: bool = true         # ... whether that ceiling is on (reveal-high); off is the reveal as it was
const REVEAL_IN: float = 1.0             # out over this, held, back over REVEAL_OUT: low, wide, low
const REVEAL_HOLD: float = 0.5
const REVEAL_OUT: float = 1.0
const REVEAL_GAP: float = 8.0            # no closer than this
const REVEAL_W: float = 8000.0           # the width it opens to, at 16:9 on a full ring, the lower tier at REVEAL_TIER or up (Orb: below the size floor only at peak)
const REVEAL_W_LOW: float = 4200.0       # ... and under it: the size floor
const REVEAL_TIER: float = 3.0
const REVEAL_PITCH: float = -6.0
const REVEAL_PLACE: float = 0.8          # he goes this low in the frame
const FLAT_SPEED: float = 10000.0        # a flat send this fast can't be followed softly at fight size (director.md section 5): it gets its own shot
const FLAT_STEP: float = 0.06            # the frame's step after him, at most, of the width a tick
const FLAT_ACC: float = 0.004            # and how fast that step changes
const FLAT_HOLD: float = 0.4             # "hold": how long the frame stays still after he's gone
const SPEED_EXCURSION: float = 0.35      # how far a launched body may run ahead of his place in the frame while the camera catches him, of the width
const SPEED_SETTLED: float = 0.01        # ... and it has settled when what's left of it is under this
const SPEED_SMOOTH: float = 0.4          # how quickly the catch believes his speed has changed
const SPEED_PULL: float = 0.12           # ... and how much of that the camera takes back a tick
const ZOOM_ACC: float = 0.004            # the zoom's step changes by at most this a tick, log units
const PEAK_FALL_MARGIN: float = 1.25     # the descent's width over his height (Research: he comes in faster than he left)
const PEAK_PASS_FROM: float = 0.8        # the focus passes to the landing as the width falls through these shares of what holds both
const PEAK_PASS_TO: float = 1.2
const PEAK_PASS_AHEAD: float = 0.5       # just short of where he's going: this many seconds of his sideways speed ahead of him
# Why a cut is a cut (Orb, 2026-10-22: no instant move without a reason from real cinematography; docs/camera/director.md section 11)
## Each hard cut's luminance step where it changes the frame (the change in relative luminance, for the flash register's ask_cut; -1 unknown: weighed by its area alone).
## Measured on recorded clips (docs/camera/runs/d41ce393/cd-04/cut-steps.txt); a reason with no reading stays -1.
const CUT_STEP: Dictionary = {}
const CUT_HOLD_MIN: int = 6               # a refused cut doesn't ask again for at least this many ticks (the register says when there's room)
const CUT_REASONS: Dictionary = {
	"angle": "an authored shot's angle, on its beat",
	"relocate": "a change of space: the sim moved the pair",
	"side_swap": "no visible change: the divider isn't shown",
	"rush_pin": "a jump a move would only smear: the departure matched to the arrival",
	"solo_cut_in": "a shot taking over from another pane: on the action",
	"hold_to_victim": "cut on action, at the impact",
	"insert": "cut on action and the reveal of the damage; the return ends the insert",
	"transform": "a shock beat, on the break's onset",
	"intro": "into and out of an authored set piece",
	"travel_safety": "a change of space a move would only smear (the budget's; it ships off)",
	"far_catch_up": "a change of space: beyond WHIP_MAX a move would only smear",
	"motion_setting": "the player asked for a cut in place of a move; on the action where there is one",
}
# The swing's shot (docs/camera/swing-view.md; docs/world/ring-any-angle/camera.md, first values, nothing seen on real ground)
const SWING_STILL: float = 0.0087        # radians a second under which the world counts as still (half a degree)
const SWING_MAX_TICK: float = 0.0873     # the most a swing turns in a tick (5 degrees, past Orb's 240 a second): more is a correction
const SWING_SHOT_TICKS: int = 18         # a swing shorter than this is a jolt or a correction and gets no shot (a 15 degree one is 7 to 11 ticks)
const SWING_IN: float = 0.5              # the low angle and the lean come in over this
const SWING_OUT: float = 0.7             # ... and out over this
const SWING_REST_HOLD: float = 0.35      # the shot holds this long after the world rests: the landing's hold
const SWING_REST_END: float = 1.1        # the swing is over this long after the world rests
const SWING_PITCH: float = -4.0          # the fighter plane goes low in the frame, and the far land against the sky
const SWING_PITCH_TALL: float = -6.0     # ... lower with tall land in front: what comes round passes under his feet
const SWING_POC_STILL: bool = true     # in a Pile-On's calm picture a swing has no shot of its own: no low angle, no lean; and the ground it turns into view is the swing's to show, so no landscape shot follows it (SCAPE_PEAK_GAP after it, as the scape rule meant) (Game Design's rest swing, rulings 2026-12-15 section 1.1: the player keeps their place and the world wheels round them). Off: the swing's shot as in a duel, which dropped the player about 80 px and panned a still picture (pile_calm_check, 3 rows)
const SWING_LEAN: float = 0.04           # of the width, toward what's arriving
const SWING_TALL: float = 1500.0         # land or a building above this, within the camera's distance, is "tall"
const SWING_CORRECT: float = 1.047       # radians a second: a correction's ease, no faster than Game Design's 60 degrees a second
const SWING_SLOPE: float = 0.5           # the slope a hold is judged on (Rendering's section 7)
const SWING_FOOT: float = 10.0           # the units of foot error that show (Rendering's figure)
const SWING_CUT_GAP: float = 4.0         # the motion setting's cuts, outside a launch's own, no closer than this (Accessibility's first value)
const SWING_SMALL: float = 0.2618        # under 15 degrees: never cut, it folds into the next cut (Accessibility)
const SCAPE_WIDE: float = 0.72
const SCAPE_MIN_R: float = 0.06         # 43 px at 720p: the fighters stay readable
const SCAPE_PITCH: float = -4.0
const SCAPE_LEAN: float = 0.15
const SCAPE_IN: float = 0.6
const SCAPE_HOLD: float = 1.0
const SCAPE_OUT: float = 0.6
const SCAPE_SETTLE: float = 0.5         # the pair's middle stays in the new biome this long before the crossing counts (no flicker at a border)
const SCAPE_GAP: float = 30.0
const SCAPE_PEAK_GAP: float = 3.0
const SCAPE_WINDOW: float = 4.0
const SCAPE_SPEED_MAX: float = 1200.0  # not while either fighter travels faster than this (u/s) or the scroll governor holds the view: a chase is action
const ANGLE_KINDS: Array = ["knockback", "guard_break", "interrupt", "barrage", "beam", "beam_clash", "clash"]
const ANGLE_BIOME: Dictionary = {"city": "low", "village": "low", "mountains": "low", "ocean": "high", "forest": "high"}   # the rest alternate
const HIT_PUSH: float = 0.06           # zoom push on the first building hit; later links push less
const HIT_PUSH_LATER: float = 0.03
const MEET_PUSH_SPD: float = 3000.0    # ... with the projectile meeting on, the push is whole for a body this fast, units a second, and less for a slower one
const LOW_AIR_DEAD: float = 112.0       # a launched body this near the ground (1.5 body heights) is not followed up; 0 turns it off
const LAST_STAND_DUR: float = 0.7        # the last stand's cut-in on the fighter at the brink (one view), in seconds
const BOUNCE_PUSH: float = 0.03        # a ground bounce: a small impact push on the pane that has him ...
const BOUNCE_HOLD: float = 0.05        # ... held this long
const HIT_UP: float = 0.15
const HIT_HOLD_FIRST: float = 0.35     # the sim's hold on a first hit (buildings-in-depth.md 4b)
const HIT_HOLD_LATER: float = 0.12
const HIT_DOWN: float = 0.40

# --- the hybrid launch rule and the cut (camera-v2.md sections 3 and 12) ---
const HOLD_MAX: float = 1.5            # the camera stays on the attacker at most this long before the impact cut
const CUT_SHOT: float = 0.5            # the impact cut lasts this long
const CUT_PUSH: float = 0.10           # ... zoomed in this much past the chase size
const CUTAWAY_MIN_PX: float = 70.0     # the occlusion hole's radius is at least this, and 1.6 x the fighter's height
const CUTAWAY_K: float = 1.6

# --- the set-piece shots (camera-v2.md section 4) ---
const R_FIGHT: float = 0.11            # the fight size, for the start of a dolly
const R_FINISH: float = 0.16           # a finisher dollies in to this
const TRANSFORM_R0: float = 0.14       # a transformation: the face, then the body, then the reveal
const TRANSFORM_R1: float = 0.11
const TRANSFORM_R2: float = 0.07
# --- the opening: the crater-landing entrance and the staredown (rule-of-cool row 7, docs/architecture/intro-phase.md) ---
const INTRO_R_FALL: float = 0.10       # the descent: the faller at this fraction of the screen height, the camera falling with him
const INTRO_FALL_ANCHOR_Y: float = 0.38  # ... high in the frame, so the ground that comes up is below him
const INTRO_FALL_DROP: float = 180.0    # the faller starts this far above his anchor and drops to it as he lands (units)
const INTRO_FALL_EDGE: float = 0.05     # ... and the fall's speed lead keeps his chest at least this fraction of the height under the top edge
const INTRO_R_LAND_MIN: float = 0.07   # the landing: low and wide, the crater's diameter filling INTRO_LAND_FIT of the width,
const INTRO_R_LAND_MAX: float = 0.12   # ... his height between these
const INTRO_LAND_FIT: float = 0.55
const INTRO_LAND_PITCH: float = -6.0   # the low angle (limited by the ground rule, as the transformation's break)
const INTRO_LAND_ANCHOR_Y: float = 0.74
const INTRO_LAND_PUSH: float = 0.06     # the touchdown's impact push, 0.1 s
const INTRO_SHAKE: float = 10.0         # the touchdown's shake, px before the cap and the player's scale
const INTRO_ARRIVE_T: float = 0.6       # an arrival in the air (window 10's hovering start: the sim's entrance_land with mode "air"): no touchdown, so no cut,
const INTRO_ARRIVE_R: float = 0.12      # ... angle, push or shake; the fall shot settles with his brake, easing over this long to his height at this fraction
const INTRO_ARRIVE_ANCHOR_Y: float = 0.62   # ... of the screen and to this anchor (the solo shots' own)
# --- the building stage and the launch that is not followed (docs/camera/buildings-in-frame.md sections 3 and 7) ---
const STAGE_ZOOM_MIN: float = 0.5      # a stage is never wider than this zoom at 720p (the body at 37 px, 5.2% of the height)
const STAGE_MARGIN: float = 0.15       # of the width, each side of the two links a stage frames
const STAGE_BLD_HALF: float = 300.0    # half a building's width (units): the edge a stage must keep in frame
const STAGE_TAU: float = 0.25          # the focus eases to a stage with this time constant ...
const STAGE_STEP: float = 0.03         # ... and moves at most this much of the width a tick
const STAGE_LAG_HARD: float = 0.40     # in a stage the lag bound's whip is at this share of the width from the focus
const STAGE_EXIT: float = 0.46         # a body this far (of the width) from the focus has left the stage: the ordinary follow takes over
const STAGE_HANDOVER: int = 20        # ticks the lag bound takes to close from a stage's to the ordinary one after it ends (no yank)
const STAGE_MAX: int = 300             # ticks: a stage ends by itself after 5 s
const STAGE_LODGE: int = 54            # ticks a stage outlives the launch (the lodge's hold is 30 to 54)
const LH_SPEED: float = 0.03           # of the width a tick at the launch floor's zoom: a launch faster than this is not followed ...
const LH_ENGAGE_W: float = 0.6         # the rule engages once a fast body has covered this much of the width (at the pane's zoom): a spike that dies is followed
const LH_BIG: float = 0.15            # ... or at once when his step at the pane's own zoom is over this much of the width a tick (a fling: 32,000 units a second is 0.3; 7,000 at the close zoom is 0.09)
const LH_ENGAGE_W_REDUCED: float = 0.25   # under reduced flashing the rule engages sooner: after this much of the width covered ...
const LH_BIG_REDUCED: float = 0.05     # ... or at once at this step a tick (the reduced line is 0.03 where the ordinary is 0.045)
const MANY_PIX_FLOOR: float = 24.0    # one versus many (docs/camera/one-v-many.md): no body drawn is smaller than this many pixels (R_FLOOR is a share: 12 px on a phone in landscape)
const MANY_PIX_PRINCIPAL: float = 32.0  # ... and a principal not under this (R_PANE's 8.5% on that phone): the others join the frame while he stays at it
const MANY_ABOVE_HOLD: float = 0.5     # many-above: a marker over the top is on, or off, for at least this long, seconds
const MANY_KEEP: float = 0.75         # a body joins the framing set only if the zoom stays at 0.75 of the principals' own: a guard does not pull the frame out by a quarter
const MANY_JOIN: float = 0.9          # a body's weight is 0 at this share of the zoom's limit ...
const MANY_LEAVE: float = 1.1         # ... and 1 at this share (the weight moves at MANY_RATE a tick: no step)
const MANY_RATE: float = 0.025        # the weight's change a tick: a join or a leave takes 40 ticks
const MANY_REACH_RATE: float = 0.1    # ... a horde match's pack body in reach joins at this a tick (10 ticks): at 40 a body diving in was out of the picture for 18 (horde_view_read run 787)
const MANY_UP_BH: float = 8.0         # a body higher than this many body heights over the principals is a marker, not a reason to zoom out
const MANY_DEPTH: float = 600.0       # a body deeper than this from the principals' plane is out of the frame for sizing (drawn if on screen)
const MANY_PULL: float = 0.15         # the group's bounding centre pulls the focus off the principals' midpoint by at most this much of the width
const MANY_ASSIGN_BH: float = 4.0     # a body belongs to the second principal's pane unless he is this many body heights nearer the one (the partner always goes with the one)
const MANY_PANE_PULL: float = 0.15    # a pane's focus is pulled toward the centre of its assigned bodies by at most this much of the pane's width
const MANY_PARTNER_BH: float = 1.0    # the partner is the nearest of the others to the one; another takes over only when this much nearer
const HORDE_REACH_BH: float = 8.0     # a horde match: a pack body in the fight this many body heights from the seat it fights is framed as the partner is (weight 1, down to the pixel floor)
const LUNGE_BOX_X0: float = 0.30      # Orb's lunge dial (SplitRig.lunge_gentle, 1 or 2): the player's still box across ...
const LUNGE_BOX_X1: float = 0.70
const LUNGE_BOX_Y0: float = 0.47      # ... and up and down (docs/camera/runs/193f6d161/lunge, the recommended one) ...
const LUNGE_BOX_Y1: float = 0.85
const LUNGE_EASE: float = 16.0        # ... the most pace the picture takes up a second, each second, screen widths (1) ...
const LUNGE_EASE_GENTLE: float = 10.0 # ... and the gentler one (2): below 16 the picture fell behind and snapped more (2.0 a minute against 0.7)
const TOP_EASE: float = 6.0           # Orb's top-speed dial (SplitRig.pile_top_speed): the picture is brought down to it no faster than this, widths a second each second (0.1 a tick, under a hard start's 0.183)
const POC_STILL_X0: float = 0.38      # pile-on-calm: a seat's still box across the picture (shares of the width) ...
const POC_STILL_X1: float = 0.62
const POC_STILL_Y0: float = 0.55      # ... and up and down (shares of the height; the fighter plane is at PLANE_Y)
const POC_STILL_Y1: float = 0.82
const POC_KEEP_X0: float = 0.10       # ... a focus enemy's keep box
const POC_KEEP_X1: float = 0.90
const POC_KEEP_Y0: float = 0.12
const POC_KEEP_Y1: float = 0.88
const POC_Z_BAND_OUT: float = 0.06    # ... the zoom goes out when the aim wants it this much wider (log) ...
const POC_Z_BAND_IN: float = 0.25     # ... and in only when it has wanted it this much tighter ...
const POC_ZIN_DWELL: float = 5.0      # ... for this long, s
const POC_OMEGA: float = 6.0          # ... the follower's natural frequency, rad/s (critically damped: settles in about 0.8 s)
const POC_ACC: float = 2.5            # ... its acceleration cap, widths a second squared ...
const POC_ACC_Z: float = 1.0          # ... and the zoom's, e-folds a second squared
const POC_ZOOM_VMAX: float = 0.18    # ... the zoom's speed cap, e-folds a second (a fifth a second)
const POC_PUSH_GAP: float = 10.0      # ... a blow push no sooner than this after the last, s, and only a seat's own heavy blows, launches, guard breaks and perfect blocks
const POC_GIVE: float = 4.0           # ... both times this while a kept body is within POC_GIVE_BOX of his picture's edge
const POC_GIVE_BOX: float = 0.12
const POC_HARD: float = 0.05          # ... and a seat's chest is never nearer the edge than this
# whole-body (docs/camera/pending/whole-body): one player's own screen, and two players in one picture; shares of the height
const WB_EDGE: float = 0.03           # his head and his feet are never nearer the top and the bottom edge than this
const WB_ROOM: float = 0.04           # ... and his box stops this far short of that
const WB_Y0: float = 0.36             # his chest's still box, up and down
const WB_Y1: float = 0.64
const WB_LOOK: float = 0.04           # ... its bottom this much lower while a juggle or a roof look is open
const WB_GROUND: float = 0.93         # the ground under him is no lower than this, while he can stand as high as ...
const WB_GROUND_Y0: float = 0.36      # (calm-box: his box no longer goes up with him; 0.34 and 0.40 did, a box 6% high that turned the picture round at every hop)
const WB_GROUND_Y1: float = 0.64      # ... (his box's bottom goes up to this for it)
const WB_GROUND_FADE: float = 0.2
const WB_GV_Y: float = 0.25           # calm-box: the picture takes up his pace up and down this much as readily as across, so a hop is over before it follows
const WB_TALL: float = 0.95           # a body higher over him than this is let go
const WB_LOW_HOLD: float = 0.8        # a followed body over him: his box stays open downward this long after, seconds, and closes at this a second
const WB_LOW_BACK: float = 0.12
const WB_OVER_TOP: float = 0.05       # his partner or a juggled body over him: its chest this far under the top, with him no lower than WB_OVER_Y
const WB_OVER_Y: float = 0.76
const WB_OVER_FADE: float = 0.15
const WB_OVER_ROOM: float = 0.06
const WB_OVER_W: float = 0.45         # ... when it is this near him across, a share of the width
const WB_LOWEST: float = 0.82
const WB_HIGH_Y0: float = 0.55        # his target high over him or flying up: his box meanwhile (the box he has all the time without whole-body, nearly)
const WB_HIGH_Y1: float = 0.80
const WB_HIGH_AT: float = 0.40           # ... from when, at its middle, it would be nearer the top than WB_HIGH_TOP with him standing here
const WB_HIGH_TOP: float = 0.07
const WB_HIGH_W: float = 0.6
const WB_HIGH_AHEAD: float = 0.3      # seconds
const WB_HIGH_IN: float = 0.15
const WB_HIGH_HOLD: float = 0.5
const WB_HIGH_OUT: float = 1.5
const WB_TWO_Y0: float = 0.28         # two players in one picture: the pair's box, and its bottom while a juggle look is open
const WB_TWO_Y1: float = 0.66
const WB_TWO_LOOK_Y1: float = 0.72
const FR_Y: float = 0.60              # finish-room: for a body sent up his chest is let down to here, a share of the height ...
const FR_WIDE: float = 0.08           # ... and the picture is this much wider
const FR_IN: float = 0.2              # ... in this many seconds from the blow, until FR_HOLD after it, back over FR_OUT
const FR_HOLD: float = 0.6
const FR_OUT: float = 0.95
const LR_TICKS: int = 32              # launch-room: a body sent up is kept in the picture this many ticks after it goes (half a second and a little) ...
const LR_AIR: float = 0.05            # ... its head this many body heights under the edge
const LR_SIDE: float = 0.4               # ... sideways, its middle this many body heights inside the edge, WB_EDGE of the width in
const LR_SMALLEST: float = 0.0667     # ... but a standing body is never drawn smaller for it than this share of the height (48 px of 720)
const LR_LOWER: float = 0.1           # ... he is let down to FR_Y, and no lower, by the time the picture is this much wider (log)
const LR_IN: float = 7.0              # ... opening and shutting as a spring that never swings past, 1 / s
const LR_BACK: float = 2.5
const LRT_PAST: int = 10              # launch-room-top: ... with it the picture stays out for a body until this many ticks past the top of its flight, and after launch-room's first ticks ...
const LRT_FLOOR: float = 0.0615       # ... pile-wider's size floor for one player then, instead of READ_FAST (44.3 px at 720p against 43.2): it stays out longer, so it may not go quite as far
const LRT_JUMP: float = 0.03         # ... a tick that would change the picture's pace up or down by more than this share of the width is a jump: it is taken out of the picture ...
const LRT_CALM: float = 6.0          # ... and given back as a spring that never swings past, 1 / s (nine tenths of it in two thirds of a second)
const LRT_LEAD: int = 24              # ... it goes on opening for where the body will be this many ticks on, so it opens no faster than launch-room does (the spring is about 17 behind)
const SLD_STEPS: int = 24              # slide-hold: a finished body's way is walked ahead by the game's own step, this many of its ticks in each of ours ...
const SLD_FAR: int = 300               # ... and no more than this in all
const SLD_AGAIN: int = 12              # ... again this many ticks after the last answer, for a house, a body or a hole that changed it
const SLD_EARLY: int = 15              # ... the picture is there this many ticks before the body stops (a quarter second) ...
const SLD_MOVE0: int = 30              # ... having taken no less than this, and no more than SLD_MOVE1, to get there
const SLD_MOVE1: int = 66
const SLD_STAY: int = 36               # ... it stays this many ticks after the stop, then goes back over SLD_BACK
const SLD_BACK: int = 120
const SLD_LET: int = 36               # ... over this many when the player goes for somebody else: it begins on that tick
const SLD_FOE: float = 9.5             # ... the room an enemy about to hit a player needs is given at this rate a second (critically damped: nine tenths of it in 25 ticks) ...
const SLD_GIVES: float = 0.08           # ... when a player leaps, the picture gives the slide's room back this many widths a tick at most, as far as they stay whole
const SLD_WHOLE: float = 24.0          # ... but somebody winding up is whole in it: feet, chest, head and this many units to either side (the checks' 20, and 4 because the lens asked is a tick old)
const SLD_SEEN: float = 20.0           # ... an enemy counts once this many units to either side of its middle are in the picture without the move, as whoever plays would see it
const SLD_SOON: int = 24               # ... from this many ticks before they may begin to wind up (the shortest wind-up is 12, 24 at the slower attack speed)
const SLD_ME: float = 0.12             # ... a player's chest is never nearer the side edge for it than this share of the width
const SLD_LIES: float = 0.5            # ... the body lying there reaches this many body heights to either side of its middle ...
const SLD_AIR: float = 0.03            # ... and has this share of the width beside it
const SLD_CORNER: float = 40.0          # ... how sharply it stops at the room the players leave: at 12 it already held back 3 in 100 of the way with 7 in 100 of that room unused
const SLD_SOFT: float = 0.5            # ... how softly the room it needs begins, body heights
const SLD_GROWS: float = 1.2            # ... the picture may be this much wider by then than it is as they leave (seen: 14.9 bh to 17.8, 17.8 to 21.3): room is asked of that picture
const SLD_OPEN: float = 0.08            # ... for a stop it can't hold, and can with this much more of the width, the picture eases out that far as it goes over, and back with it (Game Design, section 16: never more) ...
const SLD_TALL: float = 0.08            # ... but never so far that a player is drawn under this share of the height
const SLD_SPARE: float = 0.25           # ... a stop counts as held with this many body heights to spare
const SLD_ASIDE: float = 17.0          # ... a stop further than this many body heights to the side of a player, or SLD_DEEP under one, is left alone from the start: the picture stays with the players (the EP, 29 December)
const SLD_DEEP: float = 7.0
const SLD_CLOSE: float = 2.0           # ... an enemy this near a player keeps their room up and down before they wind up too: the shortest wind-up is 12 ticks, and the room comes slower than that
const SLD_OVER: float = 1.0            # ... a stop this many body heights further than the picture can hold is still gone for; past that the picture stays as it is
const CB_X0: float = 0.28             # calm-brawl: under Reduce flashing his still box across, this far from either side ...
const CB_Y0: float = 0.28             # ... and up to here ...
const CB_Y1: float = 0.72             # ... and down to here, but only high up: from CB_LOW0 to CB_LOW1 body heights over the ground (near it they stood in the bottom
const CB_LOW0: float = 2.0            # third of the picture a quarter of the time)
const CB_LOW1: float = 3.5
const CB_FR_IN: float = 0.5           # ... the room above a body sent up opens in this many seconds, and shuts over CB_FR_OUT
const CB_FR_OUT: float = 2.0
const CB_GO_V: float = 250.0          # ... he goes one way across at this many units a second or more, for CB_GO seconds: the box's far side comes back to POC_STILL_X0's
const CB_GO: float = 0.5
const CB_GO_IN: float = 1.5           # ... over this many seconds, so the picture gives him room ahead
const CB_SIDE_IN: float = 0.3         # ... and a body he sends up has the side it goes to brought back so in this many seconds, for CB_SIDE_HOLD from the blow, then over CB_GO_IN
const CB_SIDE_HOLD: float = 1.0
const CB_SIDE_LOOK: float = 0.5       # ... but only as far as that body needs to be inside CB_SIDE_KEEP of the width this many seconds on
const CB_SIDE_KEEP: float = 0.98
const TW_PAN: float = 0.5               # throw-wide: a struggle's loser is thrown: the one view goes to the pair's middle in this many seconds ...
const TW_ZOOM: float = 0.7              # ... and out to hold them both in this many
const TW_FILL: float = 0.92            # ... apart by at most this share of the width
const TW_EASE: float = 0.8              # ... and once nobody is flying or down, by at most this, eased over TW_REST: room at the edges before the ordinary view takes over
const TW_REST: float = 0.4
const TW_TALL: float = 0.5             # ... and of the height
const TW_AHEAD: float = 0.75           # ... where the throw will have them this many seconds on
const TW_BACK: float = 0.2             # ... and comes in again over about this many seconds as they close
const TW_AFTER: float = 0.5            # ... until the ordinary view would hold them both; or, once he is up again, this long after they stop closing
const TW_CLOSING: float = 300.0        # ... (closing: at this many units a second or more)
const TW_SMALL: float = 0.0625         # ... never wider than leaves a fighter this share of the height (45 px at 720p): a throw longer than that opens the split
const TW_LOOK: float = 0.2              # ... this many seconds before it, while both are still in the one view
const TW_MOST: float = 4.0
const TW_TALL_MOST: float = 0.72   # the most of the height the two may be apart, chest to chest, before the split
const TW_EDGE: float = 0.03        # until the throw is over: how far inside his part of the picture each is kept, head and feet, shares of the height
const TW_KEEP: float = 0.03        # ... and how much more of that move each tick may bring, widths
const TW_KEEP_OPEN: float = 0.07   # throw-whole: ... while the split opens (he goes 0.1 a tick, and his half starts slower than the one view was going)
const TW_SOON: float = 1.0         # throw-soon: ... and the one view, before the split, goes to where he will be this many ticks on (a burst holds him 4 ticks, the blow before it 0.16 s), as far as keeps the other whole
const TW_PACE: float = 0.08       # ... and the other half's pace changes by at most this much a tick meanwhile, widths
const TW_CALM: float = 1.0         # the throw is over this long after the one view has them both again
const TW_NEAR: float = 0.6         # a struggle fought at arm's length: its move takes this share of the time ...
const TW_NEAR_D: float = 900.0     # ... the whole of it from this far apart
const TW_LIES: float = 40.0        # half a thrown body's length, units: it flies laid out flat ...
const TW_STANDS: float = 14.0      # ... and half its width standing
const TW_LEAD: float = 0.08        # ... and it goes this many seconds ahead of him
const TW_LEAD_MOST: float = 0.4    # ... keeping both this near the middle, widths
const TW_LEAD_TALL: float = 0.25   # ... and heights
const TW_OWN_MOST: float = 20.0    # ... or this long after it began, seconds
const FR_SAME: int = 30               # ... ticks: the same body's clock set again within this is the same blow (it is held 8 to 14)
const POC_TWO: bool = true            # ... calm-two: whether the calm one view also acts with both players in a Pile-On (docs/camera/pile-on-two-players-plan.md): they share one box and no enemy moves it. Off: the ordinary camera
const POC_TWO_X0: float = 0.35        # ... ... their box across the picture (shares of the width): it leaves room round them for the enemies that circle 2 to 4 body heights off ...
const POC_TWO_X1: float = 0.67
const POC_TWO_Y0: float = 0.34        # ... ... and up and down (shares of the height)
const POC_TWO_Y1: float = 0.76
const POC_TWO_PICK: float = 10.0     # ... ... the picture takes up a player's own pace at most this sharply, widths a second squared ...
const POC_TWO_PACE: float = 0.7      # ... ... ... and at most this much of it, widths a second ... (0.7 with lead-room, from scatter-pace's 0.85, 2026-12-17: lead-room takes up the rest of the pair's pace where they would run into a side third, up to POC_TWO_LEAD_MAX)
const POC_TWO_LEAD: bool = true      # ... ... ... lead-room (GB-031): while the pair's middle is outside the middle of their box, the picture takes up all the pace both players share, POC_TWO_LEAD_PICK times as sharply, and comes back as sharply as near an edge (POC_GIVE). Off: a pair dashing together ran ahead into a side third 5.0% of the time on main's data (16 matches, 2026-12-15; the ordinary camera 1.5%)
const POC_TWO_LEAD_IN: float = 0.06  # ... ... ... ... the middle of their box: the box drawn in by this each side (0.41 to 0.61 across, 0.40 to 0.70 up and down)
const POC_TWO_LEAD_MAX: float = 0.85   # ... ... ... ... and the pace it takes up then is at most this, widths a second, as scatter-pace's limit: uncapped, the pair flying together
#   across the night town of pileon-scatter-night-2p read 3 at 1024x768 half scale, 2 capped (docs/camera/pending/scatter-pace, part B)
const POC_TWO_LEAD_PART: float = 300.0   # ... ... ... ... but never while the pair moves apart faster than this, units a second (_sep_rate): then the picture's catch-up swept the dark town as the two parted (pileon-scatter-night-2p went 2.5 to 3; Rendering's look gate, 2026-12-16)
const POC_TWO_LEAD_PICK: float = 3.0 # ... ... ... ... (the take-up alone: 4.0%; the sharp return alone: 2.5%; both, on the whole box: 2.1%; both, on its middle: 1.4%)
const POC_TWO_STEP: float = 0.6      # ... ... as the split opens or closes, a half's aim that changes pace by more than this in a tick (widths a second) is eased, not followed
const POC_TWO_SETTLE: float = 0.05   # ... ... once one leaves it the picture goes on until the pair's middle is this near the box's (a share of the width, or the height) ...
const POC_TWO_SLOW: float = 260.0    # ... ... and while neither goes faster than this, units a second ...
const POC_TWO_QUIET: float = 0.6     # ... ... ... for this long, s ...
const POC_TWO_DRIFT: float = 0.06    # ... ... ... it drifts there, this much of the width (or the height) a second
const POC_TWO_SPAN: float = 1050.0   # ... ... the zoom is never tighter than a pair this far apart: one size for them together, whoever is near
const POC_TWO_TALL: float = 0.45     # ... ... one over the other, nor tighter than has them fill this much of the height
const POC_TWO_BAND_IN: float = 0.08  # ... ... it comes in again when they need this much less (log) ...
const POC_TWO_IN: float = 1.0       # ... ... ... at most this fast, e-folds a second ...
const POC_TWO_IN_ACC: float = 3.0   # ... ... ... gathering speed and braking at this, e-folds a second squared ...
const POC_TWO_ZIN: float = 0.1       # ... ... ... for this long, s: they came together, and it comes with them
const POC_TWO_AHEAD: float = 0.5      # ... ... flying apart, the zoom makes the room they will need this long on, s
const POC_TWO_STRAIN: float = 0.85    # ... ... they fill this much of it between the hard edges and fly apart (POC_TWO_PARTING): the split may open at once ...
const POC_TWO_PARTING: float = 1500.0  # ... ... ... at least this fast, units a second (SPLIT_LOOK_RATE)
const POC_TWO_FORCE: float = 0.98     # ... ... ... or this much, whatever they do
const POC_TWO_MELT: float = 10.0      # ... ... what the picture was off its aim as the calm view takes over melts at this rate, 1/s (critically damped)
const POC_TWO_MELT_V: float = 0.5     # ... ... from at most this speed of its own, widths a second
const POC_TWO_OUT: float = 2.5        # ... ... and goes out at most this fast for it, e-folds a second
const POC_CURVE: bool = true          # ... curve: whether a two-player Pile-On places bodies where the planet's curve draws them (docs/camera/curve.md). Off: where a flat world would
const POC_CURVE_ONE: bool = true      # ... and one player's too (curve-one, 2026-12-14: on the small planet 150 body heights up he was drawn 1.9 times as far from the middle as the flat sum had him). Off: the flat sum for one player
const POC_CURVE_ONE_FROM: float = 10.0   # ... ... one player's comes in with his height (curve-one-fade, 2026-12-16): the flat sum up to this many body heights over the ground ...
const POC_CURVE_ONE_FULL: float = 30.0   # ... ... the globe's from this, blended smoothly between (the sum on a radius R / k, k from 0 to 1: a bigger radius is a flatter world). Near the ground the two differ by a few hundredths at most, and the globe's alone put pileon-town-night-1p over its flash gate (3 at 1024x768 against 2.5; Tools' bisect, docs/tools/runs/9762c4f6/pileon-town-bisect): there the picture is the flat sum's again, as before curve-one
const POC_PANES: bool = true          # ... calm-panes: whether each half of a two-player Pile-On's split is a calm follower of its own player (step 4 of the same plan)
const POC_PANE_ACROSS: float = 0.09   # ... ... his box about his anchor, across the divider (a share of the width, or of the height), each way ...
const POC_PANE_ALONG: float = 0.20    # ... ... ... and along it
const POC_PANE_OPEN_HOLD: bool = true  # ... ... while the split opens, each half holds its player in his box with no lag, and the opening's blend eases it (Rendering's wander-off clip, 2026-12-15)
const POC_PANE_UP: float = 0.07      # ... ... ... and up and down, where the divider stands upright: short, so the half rises and falls with him as the one view does (Rendering's wander-off clip, 2026-12-15: at 0.20 a climbing player's half stayed low and filled with the hillside)
const POC_PANE_DIV: float = 0.04      # ... ... his chest is never nearer the divider than this (of the width)
const POC_PANE_GIVE: float = 0.08     # ... ... and nearer an edge than this the follower may move POC_GIVE times as sharply
const POC_PANE_R: float = 0.078       # ... ... how big he is drawn, of the height (R_PANE, a little less), whatever his speed
const POC_PANE_OPEN: float = 0.28     # ... ... a split that opens for a player on his way out takes this long, all of it at one speed, s (not under Reduce flashing: POC_PANE_OPEN_REDUCED)
const POC_PANE_OPEN_REDUCED: float = 0.6   # ... ... under Reduce flashing every opening takes this long, s (2026-12-20, the friend copy's scatter clip: the hurried opening over the bright hill against the night sky read 4 at 960, 2.5 at 0.6 s; 0.45 s read 3 at 1024)
const POC_PANE_OPEN_UP_REDUCED: float = 0.5   # ... ... and each half takes up its own height over this meanwhile, s: a climbing player isn't left at the one view's height (pile_calm's "two, the opening" 0.17 of the height, at most 0.20) and the scatter clip passes at 960 (0.28 s read 3, 0.4 s 3.5, 0.5 s 2.5)
const POC_PANE_UP_NEAR: float = 0.05   # ... ... but only for a half whose own height stands this far (of the height) from the one view's, fully from POC_PANE_UP_FAR: a climb;
const POC_PANE_UP_FAR: float = 0.15    # ... ... a sideways parting keeps the opening's own pace (pileon-apart-night-2p read area 3.5 at 1024 with it for every half)
const POC_PANE_PICK: float = 6.0    # ... ... it takes up his own pace at most this sharply, widths a second squared ...
const POC_PANE_PACE: float = 1.6     # ... ... ... and at most this much of it, widths a second
const POC_PANE_SWEEP: float = 1.1    # ... ... in a long fast flight it pulls back until the scenery crosses it no faster than this, widths a second ...
const POC_PANE_FAST_R: float = 0.048   # ... ... ... but never draws him smaller than this for it, of the height ...
const POC_PANE_FAST_TAU: float = 0.4   # ... ... ... his speed smoothed over this, s ...
const POC_PANE_FAR: float = 0.06     # ... ... further than this outside his box (of the width) ...
const POC_PANE_HASTE: float = 2.0    # ... ... ... it catches up this many times as sharply
const POC_PANE_BAND_IN: float = 0.05   # ... ... it comes in again when it may be this much tighter (log): a quarter left him small after a flight
const POC_PANE_OUT: float = 0.6      # ... ... ... and goes out at most this fast, e-folds a second
const POC_PANE_ZIN: float = 2.0       # ... ... it comes in after wanting to for this long, s
const POC_FOCUS_EASE: bool = true     # ... whether a jump of the goal (to a new focus, or as the zoom comes in) is eased as every other move. Off (until 2026-12-12): the jump was taken as the goal's pace, which has no limit, and the picture jolted (docs/camera/pile-on-camera.md)
# calm-sweep (Orb's copy, 2026-12-17: a dash dive into a town and the up-and-down fight after it read 4.5 on the flash gate, the camera's own move; held, 1.5):
# near the ground, while one player flies up or down fast, his calm picture eases out until the ground crosses it no faster than POC_SWEEP_V, never drawing him
# smaller than POC_SWEEP_R; it comes back in at the calm zoom's own pace. Switch: data/camera/swing.json pieces.calmSweep (off on main; a trial row turns it on in Orb's copy).
const POC_SWEEP_V: float = 1.5        # ... the fastest the ground may cross the picture up or down, screen heights a second
const POC_SWEEP_R: float = 0.048      # ... he is never drawn smaller than this for it, of the height (35 px at 720p; the halves' own sweep rule's floor)
const POC_SWEEP_LOW: float = 20.0     # ... only within this many body heights of the ground or the sea (higher up there is little to sweep)
const POC_SWEEP_TAU_UP: float = 0.25  # ... his speed up or down smoothed over this as it rises, s (0.25 from 0.15, 2026-12-19: a hop of a tenth of a second
#   no longer caps the picture: in Orb's state gate 1000 of pile_calm_check, a 2.8-body-height hop eased it out 3% and back, a third zoom turn in 10 s) ...
const POC_SWEEP_TAU_DOWN: float = 0.8 # ... and over this as it falls (a run of lunges holds the picture out)
const POC_SWEEP_OUT: float = 1.5      # ... it eases out at most this fast, e-folds a second
# The height tilt (docs/camera/height-tilt-plan.md; Orb's playtest of 2026-12-15, item 6: "the ground disappears too quickly"). The ground is drawn on a
# true globe, so the horizon sinks as the camera climbs, and a level picture loses all its ground past about 8.5 to 10 body heights on the small planet
# and 14 to 15 on the standard one (docs/camera/runs/bc84fe09b/horizon). Flying up, the one view tips down just enough to hold the horizon at HT_HORIZON
# of the height (the bottom of the picture is ground), never more than HT_CAP degrees; past the cap the ground sinks out gradually. Near the ground the
# sum asks for no tilt, so ground fights are today's picture. Shots ride on it: a low angle lowers it by its own degrees, a high angle takes the larger.
# Only the one view (one player, or both players in one picture, or a duel's): the halves of a split ease back to level. Switch: data/camera/swing.json
# pieces.heightTilt (off on main); the horizon and the cap are Orb's dev-key dials (SplitRig.ht_horizon, ht_cap; 0 turns it off).
const HT_HORIZON: float = 0.80        # where the horizon is held, of the height from the top (Orb's pick, playtest of 2026-12-19: the ground dial's step 1; 0.85 until then)
const HT_CAP: float = 22.5            # the most it tips, degrees (Orb's pick, playtest of 2026-12-19: "the magic number"; 15 until then; the dial's steps 22.5, 30, 15)
# more-horizon (docs/camera/pending/more-horizon; Orb, 27 December: more of the horizon when flying higher): the higher the picture stands, the more planet the tilt keeps in it.
const MH_FROM: float = 15.0           # from this many body heights over the ground the horizon's line rises, eased ...
const MH_TO: float = 60.0             # ... until here ...
const MH_RISE: float = 0.08           # ... by this share of the height (0.80 to 0.72) ...
const MH_TOP: float = 0.04            # ... and by this much more from there to the ceiling (0.68)
const MH_CAP_FROM: float = 0.13       # the tilt may pass its cap from this height on, of the planet's radius (big planet: 85 body heights; at 115 the cap is used up, by 175 the horizon would be gone) ...
const MH_CAP_TO: float = 0.49         # ... by all of MH_CAP_MORE here (big planet: the ceiling), bending over like a quarter sine
const MH_CAP_MORE: float = 20.0       # degrees
const MH_NEAR: float = 0.3333         # past the old cap the picture goes in for the tilt by this share (as a power) of what it would take to draw them as tall as level: 1 took two fighters
#   at 300 body heights from 13.7 to 11.1 body heights wide, against what flying up is for; with a third it is about 12.8, and they are about 84 in 100 as tall as today
const MH_OWN_FROM: float = 10.0       # one player who flies up by their own hand (SplitRig._mh_flies) climbs 40 body heights a second and outran the tilt's 4 degrees: from this many body heights up ...
const MH_OWN_KEEP: float = 0.14       # ... the tilt keeps this share of the height under the horizon where the climb will be ...
const MH_OWN_LEAD: float = 0.3        # ... this far ahead, s, ...
const MH_OWN_RATE: float = 10.0       # ... at most this fast, degrees a second (the EP, 29 December), ...
const MH_OWN_ACC: float = 48.0        # ... gathering speed at most this, degrees a second squared. Jumps, blows, throws, exchanges and chases: the 4 degrees, as before
const HT_TAU: float = 0.8             # the tilt it aims at is smoothed over this as it grows, s (bobbing up and down does not nod the picture) ...
const HT_TAU_BACK: float = 0.25       # ... and over this as it falls
const HT_LEAD: float = 0.5            # going down, it reads the height this far ahead, s (a dive lands sooner than a climb tops out)
const HT_RATE: float = 4.0            # it tips down at most this fast, degrees a second (0.13 of the height a second) ...
const HT_RATE_BACK: float = 12.0      # ... and comes back up at most this fast
const HT_ACC: float = 10.0            # ... gathering and losing speed at most this, degrees a second squared, tipping down (no start with a jolt) ...
const HT_ACC_BACK: float = 24.0       # ... and coming back
# Near ground (docs/camera/near-ground-view.md): the lens stands clear over the land between it and the fighters, so the view is never from under it. Where near
# land rises, the camera tips down by what that asks, which raises the lens; the fighters keep their place and size. Each half of a split on its own.
const NG_CLEAR: Vector2 = Vector2(1.25, 2.0)   # the lens over near land, body heights: over land no higher than the fighters' own, and over land a body height higher or more
const NG_PRESSED: float = 0.25        # ... and so high that no more than this of it is pressed under the sight line, body heights ...
const NG_FORE_DROP: float = 0.03      # ... (RenderLook.FORE_DROP: how far under the sight line near land is held, of its depth)
const NG_ROWS: Array = [0.2, 0.4, 0.6, 0.8, 1.0]   # where it reads the land, shares of the way from the fighters to the lens; pressed land counts from the second
const NG_READS: int = 6               # ... this many places a tick, over the view and NG_LEAD seconds of the flight ahead
const NG_LEAD: float = 2.0
const NG_TURN: float = 0.5236         # ... while the world turns as many again, on the line where it will be within that time, at this pace at least (30 degrees a second: the turn gathers speed)
const NG_SLOT: float = 0.25           # ... the highest of each row kept in slots this long, NG_SLOTS of them, s
const NG_SLOTS: int = 5
const NG_CAP: float = 12.0            # the most it tips, degrees: land higher than that clears is pressed, as before
const NG_ROOM: float = 0.75           # ... a little more than asked as it rises, so the next hill, a little higher, doesn't move it again
const NG_HOLD: Vector2 = Vector2(6.0, 12.0)   # ... it stays up this long after the last land that asked for it, s: in open country, and while lower hills still come (one height for the whole stretch)
const NG_UP: float = 6.0              # ... and rises at most this fast, degrees a second,
const NG_DOWN: float = 2.5            # ... comes down at most this fast,
const NG_ACC: float = 12.0            # ... gathering and losing speed at most this, degrees a second squared
const NG_ACC_TURN: float = 24.0       # ... and this while the world turns or is about to: the land comes round fast, and the turn hides a quicker start
const NG_BRAKE: float = 0.7           # ... slowing down a little early, at this share of it, so it stops where it should and never comes back
const NG_SIZE: float = 0.1            # the picture goes in by this much times the sine of its tilt: a body under the middle is drawn smaller from above (4 in 100 at NG_CAP), and this gives half of it back
const NG_SOFT: float = 0.5            # ... meeting another tilt over this, degrees
const NG_LOW: float = -12.0           # nothing asked
const LF_SLOPE: float = 0.10          # lens-floor: the lens is over the fighters' ground by at least this much of its distance ...
const LF_OVER: float = 0.5            # ... and this many body heights
const LF_RATE: float = 7.0            # ... the picture going up and back for it as a spring that never swings past, 1 / s
const LF_WIDE: float = 96.0           # ... that ground: the lowest of five places this far to either side of a fighter, units
const LF_HARD: float = 0.5            # ... and over the land right under it by this many body heights at once, whatever the spring has got to ...
const LF_CEIL: float = 0.9            # ... that land no higher than this over the line's ground, body heights (the near ramp's ceiling)
const LF_OUT: float = 1.25          # ... in a deep hole, where the feet leave the lift too little room: the picture this much wider at the most ...
const LF_OUT_IN: float = 40.0        # ... going out as a spring that never swings past, 1 / s (most of the way in six ticks), and back at LF_RATE ...
const LF_OUT_NEAR: float = 4.0       # ... and a fighter not rising, this many body heights or less over the hole's floor, counts as standing on it
const LF_LET: float = 3.0             # ... let go again at this rate, 1 / s
const CT_IN: float = 0.5              # crater-tip: only for a player whose feet are this far under the ground as it was before any hit, body heights ...
const CT_WAIT: int = 10               # ... and whom the land in front has hidden from the waist up for this many ticks running (a sixth of a second)
const CT_MORE: float = 3.0            # ... the least tilt that shows them, and this much more, degrees ...
const CT_TOP: float = 14.0            # ... never over this
const CT_PACE: float = 0.376          # ... the whole tilt no faster than today's fastest, degrees a tick (one real match, 20,000 ticks) ...
const CT_GAIN: float = 0.037          # ... and the tip's own pace changing no faster than all but one in a thousand of today's ticks, degrees a tick each tick
const CT_OUT: int = 8                 # ... let go once the player has been out of the hole for this many ticks
const CT_APART: int = 120             # ... and none begins sooner after that
const CT_RAMP: float = 0.10           # the land in front as it's held for the picture: this steep from the ground before any hit, LF_CEIL at most (Rendering's near ramp)
const LF_ASIDE: float = 4.0           # ... a fighter beside the picture holds it down by this many widths less for each width they are out of it
const LF_STEP: float = 0.04           # ... and it never moves the picture by more than this share of its width in a tick, but on a cut
const NG_LOOK: float = 7.0            # a low shot only where the fighters' ground is still looked down at by this, degrees, and NG_CLEAR.y holds under it
const POC_PITCH_EASE: bool = true     # ... whether the picture eases to an angled shot's height as the shot begins, with one player as with two. Off (until 2026-12-13): it took the jump to it as the player's own pace and went there in a few ticks
const POC_WIND_MOVE: bool = false     # ... whether a wind-up begun outside the picture moves it (until 2026-12-12 it did). Off: a pack blow needs its thrower within 1.5 body heights of the player (4 for a speedster), so it brings itself into the picture before the blow, and the move only jolted it (docs/camera/pile-on-camera.md)
const POC_FOCUS_DWELL: float = 0.5    # ... with no target held, another pick takes over the focus when it has been the pick this long, s
const POC_FOCUS_KEEP_BH: float = 12.0  # ... and keeps it while he is in the fight within this many body heights
const POC_BASE_SPAN: float = 600.0    # ... the zoom is never tighter than a pair this far apart (8 body heights, the reach): no punch in on a lone fighter
const POC_FIGHT_SPAN: float = 1200.0  # ... and while a pack body is in the fight near a seat, never tighter than this (the reach each side)
const POC_GV_K: float = 0.2          # ... the goal's speed is smoothed by this a tick
const POC_GV_LEAD: float = 0.0       # ... (the approach aims this many seconds of the goal's pace short: 0, it aims at the goal)
const POC_FIT: float = 0.5            # ... a focus's distance counts this much of the span (the seat stays near the middle)
const POC_ROOF_LOOK: bool = true      # ... the roof look (World's roof send; nothing while roof.json is off, as no roof send is made): a seat's roof send keeps its planned contact in the keep box from the send ...
const POC_ROOF_HOLD: float = 0.5      # ... until this long after the contact (the hole seen), the seats' still box opened up and down to the keep box meanwhile, s
const POC_JUG_LOOK: bool = true       # pile-on-calm's juggle look (split_rig _poc_jug_read): the picture leans to keep where a juggled body comes down, never widening (inert with the juggle off)
const POC_JUG_LEAD: float = 0.6       # ... from this long before it lands (its clock's forecast), s: a juggle's long hang between catches leaves the picture its size
const POC_JUG_HOLD: float = 1.5      # ... the two players' box stays open to the keep box this long after its last point (s): a run of slams is one lean
const POC_JUG_LEAN_V: float = 0.15    # ... the picture's goal leans up or down at most this much of the height a second meanwhile (calm: no bob for each slam)
const POC_JUG_FAR: float = 2400.0     # ... for a juggled body within this of a seat (units, along plus up and down)
const POC_JUG_MARCH: int = 120        # ... past its forecast, its landing read at most this many ticks ahead
const TARGET_FULL_BH: float = 18.0    # w11-target-frame (the target spec's S9): a seat's kept target is framed at full weight out to this many body heights (past the press's 17.8 bh reach) ...
const TARGET_FAR_BH: float = 30.0     # ... its weight falling smoothly to 0 at this (the leash, where the sim drops the target): past the full distance the frame leans toward it, never a cut
const TARGET_RATE: float = 0.1        # ... and its weight moves at most this a tick (10 ticks from 0 to 1, MANY_REACH_RATE's): a change of target eases in, the zoom and the focus easing after it
const TARGET_KEEP_RELEASE: float = 1.0   # w12-target-frame-keep: the players-first keep comes in with the frame's move at once and lets go over this long (let go in a few ticks, the picture's momentum carried the chest to 0.91 of the height)
const TARGET_PANE_PULL: float = 0.3   # ... a pane holding its seat's target lets the focus lean toward the set's centre by up to this much of the pane's width (MANY_PANE_PULL otherwise)
const TARGET_PICK_DWELL: int = 10    # ... the body a press would pick is held only once the sim has said it for this many ticks (a stick rocked between two bodies sways nothing; a blow in hand drops it at once)
const LH_SKY_ALT: float = 1500.0      # the rule does not engage for a body this high above the ground (units): the picture under a high flight is sky, which a chase does not change
const LH_SLOW: float = 0.8             # ... and ends when his speed has been under this share of the threshold ...
const LH_SLOW_TICKS: int = 6           # ... for this many ticks (or he has landed): one cut if he is far, else the ordinary follow takes him
const LH_CUT_OFFSET: float = 0.25      # "far": more than this much of the width from the held frame
const LH_CATCH_W: float = 0.15         # a launch shot does not end (the panes do not merge) while he is farther than this from his pane's focus ...
const LH_CATCH_MAX: float = 1.0        # ... for at most this many seconds more
const MZ_RATE: float = 0.0035          # merge zoom limit: while the panes merge the zoom comes in no faster than this (log units a tick) ...
const MZ_NEAR: float = 300.0           # a closing counts as merging for the zoom limit once the pair is this near (units): a closing that ends in a re-opening is not
const MZ_WINDOW: float = 2.0           # ... from the shot's end to this many seconds after the layout is one view
const LH_WAIT: float = 0.6             # (no longer read: the frame is held for the whole flight)
const LH_NEAR: float = 0.9             # on landing: nearer than this (of the width) from the held frame, the pane pans to him, farther it cuts once ...
const LH_STEP: float = 0.026           # ... at most this much of the width a tick (and the zoom's share with it: 0.03 in all) ...
const LH_ZOOM_STEP: float = 0.008      # ... and the zoom changes by at most this (of a log unit) a tick while it pans (half of it is travel)
const LH_CUT_UNITS: float = 20000.0    # (no longer read: one cut at the landing, none in the air)
const INTRO_STARE_PUSH: float = 0.10    # the two-shot pushes in this much over the staredown
const INTRO_FACES: bool = true          # two face cuts before the clock, if the animation has a face to show
const INTRO_FACE_R: float = 0.20
const INTRO_FACE_TICKS: int = 24        # each face lasts this many ticks ...
const INTRO_FACES_MIN: int = 120       # a staredown shorter than this (2 s) has no face cuts: three cuts in a second are the flash rule's, and the look is the shot
const INTRO_FACE_LEAD: int = 60         # ... and the first starts this many ticks before the clock; the last 12 are the two-shot again
const INTRO_BELL: float = 0.05          # the clock: a punch-in this big for 3 ticks
const INTRO_BELL_LEN: float = 0.05
const INTRO_EASE_OUT: float = 0.6       # the staredown push eases out over this after the clock

# --- the panel cut-in (pitches.md 8a option B, rule-of-cool.md row 11) ---
const PANEL_W: float = 0.56            # the strip's visible width, of the screen width
const PANEL_H: float = 0.20            # its height, of the screen height
const PANEL_SLANT: float = 0.22        # the slanted ends: this much of its height
const PANEL_TOP_Y: float = 0.19        # the top band starts here (the clear zone's top edge is 17.9%)
const PANEL_BOTTOM_Y: float = 0.80     # the bottom band starts here (the clear zone's bottom edge is 80.1%)
const PANEL_OPEN: float = 0.08         # seconds to wipe open
const PANEL_CLOSE: float = 0.12        # seconds to wipe shut
const PANEL_BODY: float = 60.0         # the stretch of the fighter that fills the strip's height, world units
const PANEL_FOCUS: float = 60.0        # the point of the fighter at the strip's centre, above his feet: the head and chest (the real renderer draws the plane a little low)
const PANEL_FILL: float = 0.88
const PANEL_PUSH: float = 0.06         # a slow push over the strip's life
const SIG_WINDOW: float = 4.0           # a signature asked for makes its panel within this many seconds (the tell, the 20 ticks of travel)
const PANEL_EARNED_GAP: float = 12.0   # earned hits share one panel in this many seconds; the peaks always play
const PANEL_RIPOSTE_WINDOW: float = 2.0  # a launch this soon after the launcher's parry is a riposte
# kind: {prio (a higher one replaces a lower one), dur (seconds), earned (shares the 12 s ration)}
# strip-waits (docs/camera/pending/strip-waits): after a beam struggle the strip waits for the loser's flight to be over.
const STW_MOST: int = 90        # ticks after the struggle's end: if it isn't over by then the strip doesn't come at all
const STW_KO: int = 180         # ... but a knockout's is never lost: it comes by this many at the latest
const STW_START: int = 30       # ... and if nobody has been thrown by this many, there is no flight to wait for
const PANEL_KINDS: Dictionary = {
	"ko": {"prio": 5, "dur": 1.4, "earned": false},
	"finisher": {"prio": 4, "dur": 1.1, "earned": false},
	"crippling": {"prio": 3, "dur": 0.8, "earned": false},
	"signature": {"prio": 2, "dur": 0.9, "earned": false},
	"clash": {"prio": 1, "dur": 0.7, "earned": true},
	"riposte": {"prio": 1, "dur": 0.7, "earned": true},
	"rally": {"prio": 1, "dur": 0.7, "earned": true},
	"double": {"prio": 3, "dur": 0.75, "earned": false},   # the even mash's double hit: the pair at the contact; rationed apart (DOUBLE_RATION)
}
const DOUBLE_RATION: float = 45.0        # a double hit's close-up: the first of a match, then at most once in this many seconds
const DOUBLE_OPEN_BEFORE: int = 6        # it opens this many ticks before the blows land
const DOUBLE_MAIN_RULES: float = 0.8     # the main view's rules (no push, the pull-back, half the shake) run this long past the contact
const DOUBLE_SLIDE_SPAN: float = 1000.0  # the pull-back holds both slides: 6 body heights each way is 900 units, and some room
const DOUBLE_PANEL_PUSH: float = 0.03    # the close-up pushes 3% inside its own frame

# --- the partner inset (Game Design's rulings-2026-12-20 §8; split_rig _pi_tick; first values, Camera's to tune with QA's rate) ---
const PINSET_SCORE_TRANSFORM: int = 5    # awesome: a transformation
const PINSET_SCORE_SLAM_JUGGLE: int = 3  # awesome: a slam that ends a juggle of PINSET_JUGGLE_SENDS or more catches
const PINSET_SCORE_SLAM: int = 2         # show-off: any other slam
const PINSET_JUGGLE_SENDS: int = 5
const PINSET_LOW: float = 0.2            # stakes: under this share of the body, with a blow winding up at them
const PINSET_PICK: float = 0.5           # two moments within this (s): the higher one plays
const PINSET_GAP_STAKES: float = 6.0     # stakes at least this far apart (s), ignoring every other wait
const PINSET_GAP_AWESOME: float = 20.0   # an awesome inset at least this long after an awesome one
const PINSET_GAP_SHOWOFF: float = 10.0   # a show-off at least this long after a show-off or an awesome one
const PINSET_GAP_ANY: float = 4.0        # any two insets other than stakes at least this far apart
const PINSET_SHOWOFF: float = 1.5        # held: a show-off
const PINSET_AWESOME: float = 2.0        # ... an awesome moment
const PINSET_KO: float = 1.4             # ... a knock-out (the strip's own)
const PINSET_STAKES_MIN: float = 1.5     # ... a stakes moment as long as it lasts, from this ...
const PINSET_STAKES_MAX: float = 5.0     # ... to this
const PINSET_STAKES_WAIT: float = 1.0    # a stakes moment waits up to this for your own big moment to end, then drops
const PINSET_CLEAR: float = 0.06         # the strip keeps this far (of the height) from a fighter of your fight, judged where each is now and as a wipe shut would end
const PINSET_SEEN_EDGE: float = 0.05     # the moment counts as in your picture within this much (of the width) outside your screen's edge: coming onto it
const PINSET_OPEN_AHEAD: float = 0.4    # it opens only on a band that stays clear this long ahead, as each fighter of your fight moves (s): never open only to shut
const PINSET_SEEN_AHEAD: float = 0.1    # ... and the moment counts as in your picture if it will be this soon (a partner dashing onto your screen)
const PINSET_SHUT_AHEAD: float = 0.3    # an open inset starts its wipe shut when a fighter of your fight will be in its band this soon (s)
const PINSET_EDGE: float = 0.02          # the strip at the end nearer the partner: this far in from the screen's edge (of the width)

# --- the winner in the wreckage (rule-of-cool.md row 8) ---
const FOCUS_EASE: float = 0.2          # 2v2: a finished fight's winner's framing turns to his focus across over this (Game Design: about 12 ticks)
const ACROSS_LEAD: float = 0.12        # ... leading toward it by this share of the width
const ACROSS_WIDE_SPEED: float = 10000.0   # ... flying faster than this (units a second) the scroll governor may take his framing as wide as ACROSS_WIDE_R
const ACROSS_WIDE_R: float = 0.02         # ... (of the height; 14 px at 720): towers streaming past at fight size flashed (4 in the register, both modes)
const ACROSS_NEAR: float = 150.0       # ... the lead falls away as he closes on it: none within this (units, 2 bh), all of it from ten times this
const WRECK_AT: float = 1.8            # seconds after the KO: the loser's close-up has played, the sim's slow motion is ending
const WRECK_T: float = 3.5             # the pull-back from a close-up to the wide shot, eased
const R_WRECK_0: float = 0.13          # it starts on the winner at this size ...
const R_WRECK: float = 0.04            # ... and ends with him this small (29 px at 720p)
const WRECK_ANCHOR_X: float = 0.20     # he ends this far (of the width) off centre, away from the most wreckage
const WRECK_REACH: float = 0.70        # the wreckage counted: this much of the screen width on the wreckage's side
const WRECK_BUILDING_W: float = 0.05   # a ruined building's weight against a crater's (area x depth)
const WRECK_MIN: float = 4000.0        # less than this much scar in view and he stays centred
const WRECK_TAU: float = 0.5           # the zoom filter during the pull-back
const BREAK_PITCH: float = -8.0        # the transformation's hero angle: a low angle, the silhouette against the sky (full version) ...
const HERO_PITCH_SHORT: float = -4.0   # ... and the short version's (shot grammar, 2026-10-23: eased in over the gather, craned up after)
const TRANSFORM_CRANE: float = 0.85    # the full version's crane up to level takes this share of the settle's half the shot still runs
const HERO_PITCH_RATE: float = 0.5     # degrees a tick at most for the hero angle outside a cut (PITCH_CUT_DEG is a cut)
const BREAK_CAM_MIN_H: float = 15.0   # the low angle keeps the camera at least this far above the fighter's feet (units)
const CUTAWAY_BREAK_R: float = 0.5      # the break asks for an occlusion hole this wide: half the screen height, the sky round him
const TRANSFORM_R0_SHORT: float = 0.125   # the short version's gather pushes half as far
const LIVE_PUNCH: float = 0.08         # the live version's 6-tick punch-in at the break
const LIVE_PUNCH_AT: int = 10          # ... after the 10-tick gather
const LIVE_PUNCH_LEN: float = 0.20
const LIVE_STEP_MAX: float = 1.2      # a transformation hold shorter than this is the live version (no pause): a push, no cut
const WIDE_PULL: float = 0.75          # a world-change pause pulls the shared view out to this much of its zoom
const WIDE_IN: float = 0.5             # seconds to get there, and to come back
const OV_COOLDOWN: float = 6.0         # between camera-only cuts (the sim-owned shots are exempt)
const OV_MAX_PER_MIN: int = 6
const OV_SMASH_DUR: float = 0.45       # the building-smash cut: the sim's 0.35 s hold and a beat
const OV_CRIPPLE_DUR: float = 0.80
const SHAKE_FALLOFF: float = 4000.0   # a shake event at this distance from a pane's centre is scaled down to SHAKE_FAR (Controls' shake pass)
const SHAKE_FAR: float = 0.35         # ... and the pane farther from the event gets this share of it
const SHAKE_DECAY: float = 0.02       # per second, the fx consumer's decay
const MODE_CHANGE_GAP: float = 0.8
const ANCHOR_JUMP_PX: float = 24.0      # a pane's anchor that steps more than this in the tick a shot hands the screen to another pane ...
const ANCHOR_JUMP_TAU: float = 0.25     # ... eases to its new place with this time constant (the anchors' own pace), never in one tick

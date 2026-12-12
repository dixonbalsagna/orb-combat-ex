# Encounter's checks on 06562e3bf

| Check | Time | Main's data | Orb's state | Orb's state, Pile-On off | Plan | Stale or a fault |
| :--- | ---: | :--- | :--- | :--- | :--- | :--- |
| `a_press_check` | 21 s | ok | **5 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `arc_check` | 43 s | ok | **8 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `arrive_check` | 71 s | **2 red** | **6 red** | **2 red** | keep | Stale. The same slope: he flew under a rival standing far above him. Level, he stops at the mark. It names no mode, so in Orb's full state it plays a Pile-On. |
| `carry_round_check` | 146 s | ok | **3 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `driver_check` | 28 s | ok | **12 red** | **3 red** | keep | Stale. A ballistic shot flies straight, so the slope stops it or cuts the send short. Level and in the air it passes. It names no mode, so in Orb's full state it plays a Pile-On. |
| `ending_check` | 59 s | ok | **9 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `flick_keep_check` | 20 s | ok | **7 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `flight_strike_check` | 62 s | ok | **2 script error(s)** | **2 red** | keep | Stale. With grab and charge on, the rival reels 5 ticks longer, so the row asked before they were free to act. It names no mode, so in Orb's full state it plays a Pile-On. |
| `full_send_check` | 357 s | ok | **12 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `morning_fixes_check` | 25 s | ok | **8 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `phrase_check` | 27 s | ok | **4 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `refusal_reasons_check` | 25 s | ok | **3 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `stance_check` | 26 s | ok | **5 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `stick_check` | 77 s | ok | **47 red** | **1 red** | keep | Stale. Its downed foe gets up 0.75 s into a longer hold. Kept down, nothing is thrown at them (Legal's RL-218). It names no mode, so in Orb's full state it plays a Pile-On. |
| `stick_lunge_check` | 22 s | ok | **5 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `strike_stages_check` | 26 s | ok | **5 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `sure_reach_check` | 133 s | **no verdict line** | **no verdict line** | **no verdict line** | keep | Stale. In a one-on-one every row passes, but it ended on a line the CI gate can't read. It names no mode, so in Orb's full state it plays a Pile-On, and finds no brawl to test in. |
| `swing_legal_check` | 182 s | ok | **4 red** | ok | keep | Stale. It names no mode, so in Orb's full state it plays a Pile-On, where nothing asks for a swing, so there is nothing to read. Every row about people and casualties passes there too. |
| `beam_ai_check` | 42 s | **3 red** | **4 red** | **3 red** | beam | Stale. It waits for the computer's first beam in one match, and that match took 150 s, at its cap. Now it looks through eight. It names no mode, so in Orb's full state it plays a Pile-On. |
| `beam_front_check` | 25 s | ok | **42 red** | **3 red** | beam | Stale. Its rows are the beam without the trial, and Orb's state has the trial on. With the trial off it passes. It names no mode, so in Orb's full state it plays a Pile-On. |
| `beam_move_check` | 10 s | ok | **19 red** | **6 red** | beam | Stale. The same as beam_front_check. It names no mode, so in Orb's full state it plays a Pile-On. |
| `push_mode_check` | 21 s | ok | **1 red** | ok | beam | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `outside_check` | 25 s | **1 red** | **79 script error(s)** | **1 red** | 2v2 | Stale. The opening World moved on 7 December is on a slope: the man stood 256 units away and the reach is 225. It names no mode, so in Orb's full state it plays a Pile-On. |
| `ending_team_check` | 20 s | ok | **25 script error(s)** | ok | 2v2 | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `walk_check` | 51 s | **1 red** | **1 red** | **1 red** | off | Stale. The same move: 4 of 10 sends reached a building where 7 must. With the old opening it passes. It names no mode, so in Orb's full state it plays a Pile-On. |
| `follow_check` | 47 s | ok | **19 red** | ok | retire | Stale. It names no mode, so in Orb's full state it plays a Pile-On. |
| `location_check` | 27 s | ok | ok | ok | keep |  |
| `pace_check` | 22 s | ok | ok | ok | keep |  |
| `press_answers_check` | 23 s | ok | ok | ok | keep |  |
| `reads_check` | 149 s | ok | ok | ok | keep |  |
| `city_push_check` | 24 s | ok | ok | ok | off |  |
| `knock_wall_check` | 98 s | ok | ok | ok | off |  |
| `launch_cuts_check` | 36 s | ok | ok | ok | off |  |
| `relief_check` | 16 s | ok | ok | ok | off |  |

## What failed

- `a_press_check`, orb: 5 row(s) failed
    - close: brawl_start
    - close: grapple_catch
    - close: a brawl
    - the middle band: taunt_start
    - the far band: taunt_start
- `arc_check`, orb: 8 row(s) failed
    - B held to the flash at tier 4 goes up the curve
    - one send (0)
    - and flies it (0)
    - from a training start, on a stunned foe: the meteor ([])
    - and he's flying
    - no swing during the shot
    - a level 3 upward stick strike banks the charge
    - and B, inside the stun, is the meteor (["DRIVE DOWN"])
- `arrive_check`, main: 2 row(s) failed
    - on: from 600, 1,500 and 3,000 he reaches the mark and never comes closer or passes him
    - on: no tick moves him more than 3 bh, and the last 1.5 bh take at least 4 ticks (RL-076)
- `arrive_check`, orb: 6 row(s) failed
    - on: from 600, 1,500 and 3,000 he reaches the mark and never comes closer or passes him
    - on: no tick moves him more than 3 bh, and the last 1.5 bh take at least 4 ticks (RL-076)
    - slip on: a tap of 1 to 5 ticks with the stick let go never comes inside the mark or passes him
    - slip on: with the stick held toward him, he crosses the mark no faster than his own flight
    - hold 13: a tap of 1 to 5 with the stick let go never comes inside the mark or passes him
    - negative control, hold 0: a press of 1 with the stick held travels further than today's (8.57 bh against 19.29)
- `arrive_check`, duel: 2 row(s) failed
    - on: from 600, 1,500 and 3,000 he reaches the mark and never comes closer or passes him
    - on: no tick moves him more than 3 bh, and the last 1.5 bh take at least 4 ticks (RL-076)
- `carry_round_check`, orb: 3 row(s) failed
    - on, the stick toward him: he follows round, the sides swap
    - on, the stick let go: he stays on his side, the set piece ends at the follow (0 ticks against 0), and he's free
    - negative control, off: let go, he's carried round anyway
- `driver_check`, orb: 12 row(s) failed
    - level 0 lands
    - level 0 moves him (0)
    - level 1 lands
    - level 1 moves him (0)
    - level 2 lands
    - level 2 moves him (0)
    - level 3 lands
    - level 3 moves him (0)
    - each level hits harder ([0.0, 0.0, 0.0, 0.0])
    - level 3 is a full send (free)
    - and goes far further than a tap (0 against 0)
    - level 3 breaks a guard, a tap doesn't
- `driver_check`, duel: 3 row(s) failed
    - level 3 is a full send (down)
    - and goes far further than a tap (360 against 232)
    - level 3 breaks a guard, a tap doesn't
- `ending_check`, orb: 9 row(s) failed
    - no input for the time: wear x1
    - idle on the brink for the push's time, the rival playing: he's open
    - the cap fires
    - both on the brink, with nobody near it before
    - lastAt: a finisher, and a KO
    - the fighter with the more wear falls
    - nobody touched anything: one no-contest cue (0)
    - a no-contest, with no KO
    - level wear with someone playing: a finisher, no draw
- `flick_keep_check`, orb: 7 row(s) failed
    - a stick press the first move refuses is told once: stick_refused not_yours, and no press_ack refused
    - on: launched, kept past the buffer, and it goes on his first free tick, with no refusal
    - on: stunned past recoverTicks, it's held and goes when the stun ends
    - on: its direction is read as it goes: the rival crossed over, so the same stick is away
    - on: a request the rival's planned exchange took is kept, not told answered, and goes when he's free
    - on: a request of his own that starts a planned exchange is its first strike: told it started, nothing kept, no refusal, nothing goes again
    - on: a request of his own that starts a planned exchange, the stick held, is its first strike: told it started, nothing kept, no refusal, nothing goes again
- `flight_strike_check`, orb: 2 script error(s): SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
    - the path by the stick's bearing: neutral the zip, toward the line, away the parting shot, the halves over and under (0 of 10)
    - the start cue's source is the button
    - X, Y and B: zip_light, zip_heavy and zip_big, tells of 6, 10 and 14
    - the price: X 10, Y 15, B 20, plus up to 10 rising from 3 bh to 12.5 bh
    - the range: at 1 bh it starts, at 13 bh it doesn't (today's long strike)
    - the take-back: the same tick and 4 ticks after LT's press convert, 5 doesn't
    - LT and a face button on one tick during his own lunge: LT calls it off first, and the flight strike starts
    - in a brawl, LT and X on one tick end it (brawl_end flight) and start the flight strike
    - in a brawl, LT held with no fresh LT press is the brawl's blow, and no energy is refused while the brawl goes on
    - the take-back of a paid dodge-cancel gives its 15 ki and its cooldown back, and ends the slip's protection
    - no energy: press_refused ki in its source, where UI's word and the pad's knock read it (its text the button), nothing starts, and LT's slip carries on
    - a press in a flight strike's last ticks starts the next link as it ends
    - and 21 more
- `flight_strike_check`, duel: 2 row(s) failed
    - from a brawl (Game Design 2026-12-03): the rival's guard no longer sends it out, nor one landed blow; a run of 3 points does past 5.0 s of the brawl, and before that only on its own brink; nothing with no reason
    - ... no computer exit before 5.0 s of a brawl (the walk and the parting shot read DirBrawl.aiMayLeave); the parting shot when it wants out
- `full_send_check`, orb: 12 row(s) failed
    - on: down at the top on a foe in the air is the slam: he's sent down (0)
    - on: at tier 1 the slam is CRATER SLAM and digs a crater where he lands (r 0)
    - on: at tier 2 the slam is CRATER SLAM and digs a crater where he lands (r 0)
    - negative control, craterSlam off: the planner's DRIVE DOWN, and no crater where he lands
    - the planet: at tiers 1 and 2 the slam is CRATER SLAM and digs a crater where he lands (r 0, 0)
    - the planet, craterSlam off: the planner's DRIVE DOWN (craters where he landed 0: the landing's own impact)
    - on: down at the top on a foe on the ground: the down send from where he stands (bury)
    - on: up at the top sends him up (0)
    - on: toward at the top sends him across (0)
    - on: a hold short of the top never sends
    - on: a quick down flick on a foe in the air doesn't send, and gives UI's hint cue
    - off: as before, no send
- `morning_fixes_check`, orb: 8 row(s) failed
    - a stage 1 hold of 14 ticks fires releaseTell after its release: -45 ticks
    - holding he's slowed (1.00); let go and waiting on the gate, full speed again (1.00)
    - a quick RB flick in a brawl says why: close (0)
    - out of one it's the heavy blast (request 0), and nothing's refused
    - a working fire-back is answered: a struggle, stick_start, no refusal
    - it costs the smallest stage's 12 (0.0)
    - one it can't pay says ki, once, and isn't answered
    - a second stick stun in one string is held back, and the flick lands: no refusal (stun_limit 0, hits 0)
- `phrase_check`, orb: 4 row(s) failed
    - its first press takes its piece
    - and its second
    - a mash reaches its part's blows by the third press (0 of 0)
    - a press leaves phrases alive
- `refusal_reasons_check`, orb: 3 row(s) failed
    - a newer flick replaces one still on its way, and nothing knocks for the one it replaced
    - locked, a mash on the full queue is one knock, with why (locked), and the next after a pause
    - free with three waiting, it says queue_full, once a burst (the drain has started one of his by the second)
- `stance_check`, orb: 5 row(s) failed
    - the check: his guard's up through it, and it lands
    - the push: he's shoved back
    - and the brawl holds
    - the step strike: he comes out past him
    - and the brawl holds
- `stick_check`, orb: 47 row(s) failed
    - a flick lands one quick strike (0)
    - it lands 7 live ticks from the request (-1)
    - its stun is 20 (-1)
    - it does damage
    - it never sends him (free)
    - the release lands it (0)
    - level 3's stun is 40 (-1)
    - level 3 stays in reach (free)
    - level 3 opens the send
    - one stun a string: the second still hits and stuns nothing (-1, -1, 0)
    - the third of one direction inside 3 s hits and doesn't stun ([-1, -1, -1])
    - from out of reach it closes, and lands as the stick's (0)
    - and 35 more
- `stick_check`, duel: 1 row(s) failed
    - no stick piece is thrown at a downed foe: {"strike.flick_rise":2,"strike.spike_heel":2,"strike.wheel_blade":4}
- `stick_lunge_check`, orb: 5 row(s) failed
    - from the middle band the flick asks for the light lunge (off, the heavy one)
    - it lands sooner: -1 ticks against -1 at 6 bh
    - it's still the stick's strike: its cues and its stun
    - it lands as a light: 0.00 against the medium's 0.00 (a light unit is 8.06)
    - held through the arrival it's the stick's charge, and it lands on the release (-1 ticks, 0.00)
- `strike_stages_check`, orb: 5 row(s) failed
    - with the stages, a top fighter's hold let go at 47 ticks lands at level 3 (stage 3 at 46): level -1
    - a base fighter has 2 stages: the same hold lands at level 2: level -1
    - a top fighter's hold to stage 5 lands at level 3, its blow's top: level -1
    - off, the same hold lands at the stick's own level 2: level -1
    - off, it goes by itself near autoGoTicks: after -1 ticks
- `sure_reach_check`, main: no verdict line
- `sure_reach_check`, orb: no verdict line
    - no brawl to test in
    - out of reach, it lands in reach (0 hit at 0.0, reach 68.0)
    - it waited 0 tick(s)
    - no brawl to test in
    - no brawl to test in
    - in reach, it doesn't wait (waited 0, 0 hit)
    - no brawl to test in
    - negative control, no wait: it lands from too far (0.0), so this check can see the fault
- `sure_reach_check`, duel: no verdict line
- `swing_legal_check`, orb: 4 row(s) failed
    - planet 7: 0 asks read for their words and picks
    - planet 3: 0 asks read for their words and picks
    - planet 11: 0 asks read for their words and picks
    - planet 25: 0 asks read for their words and picks
- `beam_ai_check`, main: 3 row(s) failed
    - the computer's beam starts as a hold, and its exchange comes at the release (-8985 ticks later)
    - it lets go at a stage, pays that stage (-1.0), and fires
    - its pacing keeps its signature wait (ready at 86.6)
- `beam_ai_check`, orb: 4 row(s) failed
    - the computer's beam starts as a hold, and its exchange comes at the release (0 ticks later)
    - it lets go at a stage, pays that stage (-1.0), and fires
    - its pacing keeps its signature wait (ready at 0.0)
    - off, the computer's signature is the old request: no hold, its exchange locks its rival (0 ticks)
- `beam_ai_check`, duel: 3 row(s) failed
    - the computer's beam starts as a hold, and its exchange comes at the release (-3262 ticks later)
    - it lets go at a stage, pays that stage (-1.0), and fires
    - off, the computer's signature is the old request: no hold, its exchange locks its rival (0 ticks)
- `beam_front_check`, orb: 42 row(s) failed
    - 600 away: the window opens, 1 ticks to arrival
    - 600 away: the window closes once (0)
    - 600 away: it lands on arrival
    - 2400 away: the window opens, 1 ticks to arrival
    - 2400 away: the window closes once (0)
    - 2400 away: it lands on arrival
    - 9000 away: the window opens, 1 ticks to arrival
    - 9000 away: the window closes once (0)
    - 9000 away: it lands on arrival
    - a dodge too early: he's clear
    - a dodge -19 from arrival: he's clear
    - a sig pressed 18 ticks into the charge answers it as he fires (-1)
    - and 30 more
- `beam_front_check`, duel: 3 row(s) failed
    - held 36: it fires on the release (80)
    - held 60: it fires on the release (80)
    - aim true, sector 2: a shot at him
- `beam_move_check`, orb: 19 row(s) failed
    - a top fighter's hold climbs six stages by the clock (12 to 120 ticks): []
    - the release starts the beam's exchange at once, for stage 6's 50 (paid 0.0), with no signature wait (ready at 0.00)
    - it fires on the release: -156 ticks after it
    - stage 6's hit is 96 x 3.6 = 230.0, its guarded hit the same share of the guard's (200.0)
    - with 31.4 energy, under stage 3's 32, the stages stop at 2 as the clock reaches 3, told once: stage 0, told 0
    - at the top (2 of 2) with less than its price, it steps down a stage: 0 to 0
    - held for 6 s, it never fires by itself
    - a second at the top costs 4, with no refill while he holds it (-5.00); the same hold without the move refills (-5.00)
    - his rival's light starts a brawl on the charger: he isn't locked out of it
    - a plain strike's hold doesn't refill with the move on (+6.30 in 40 ticks), and does off (+6.30)
    - in a brawl the charge doesn't end the brawl
    - the release ends the brawl and starts the beam's exchange (point blank)
    - and 7 more
- `beam_move_check`, duel: 6 row(s) failed
    - the release starts the beam's exchange at once, for stage 6's 50 (paid -0.0), with no signature wait (ready at 0.00)
    - the release ends the brawl and starts the beam's exchange (point blank)
    - the firing throws him back the way he already was, never through: 58 to 58
    - a target held when the release came: the lit hand waits till he's been free 0.3 s (fired -81 ticks after he was free)
    - and it says why as it starts waiting, once: soon (0)
    - held past its wait, it's refused and says so, and costs nothing (0 told)
- `push_mode_check`, orb: 1 row(s) failed
    - a signature answered by the stick's fire-back: a struggle
- `outside_check`, main: 1 row(s) failed
    - a blow from outside lands on a man in a trade of his own
- `outside_check`, orb: 79 script error(s): SCRIPT ERROR: Invalid access to property or key 'cur' on a base object of type 'Nil'.
- `outside_check`, duel: 1 row(s) failed
    - a blow from outside lands on a man in a trade of his own
- `ending_team_check`, orb: 25 script error(s): SCRIPT ERROR: Invalid access to property or key 'fights' on a base object of type 'Nil'.
- `walk_check`, main: 1 row(s) failed
    - 3 blows leaning, then B: at least 70% reach it (4 of 10)
- `walk_check`, orb: 1 row(s) failed
    - 3 blows leaning, then B: at least 70% reach it (1 of 10)
- `walk_check`, duel: 1 row(s) failed
    - 3 blows leaning, then B: at least 70% reach it (4 of 10)
- `follow_check`, orb: 19 row(s) failed
    - off, 18 after the send: the taunt
    - off, 60 after the send: the taunt
    - off, 120 after the send: the taunt
    - off, 240 after the send: the taunt
    - 18 after the send: the tap flies after him
    - 18 after the send: and the blow lands (-1)
    - 60 after the send: the tap flies after him
    - 60 after the send: and the blow lands (-1)
    - 120 after the send: the tap flies after him
    - 120 after the send: and the blow lands (-1)
    - on, 240 after the send: the taunt
    - no send: a far tap is the taunt
    - and 7 more

# The Pile-On page against the runs (Legal RL-413 condition 2)

QA, 2026-12-18, for the EP. Main at `27e848054` in a scratch tree, Orb's state (`orb-state.mjs`: 39 keys, 0 wrong), `ui/data/features.json` `pile_on_teaching` forced **true** (it is false on main), `horde_plate_stage` on as it is on main. The project's own main scene, headless, 1280 by 720, simulated pads, a probe as an autoload; below-normal priority, fresh data per run, no network. Three runs, each exit 0: **one player alone** (the bot plays to wave 3, then stands still until the pack puts it down), **two players** (both bots play to the end; player two put down in wave 2 by the sim's own down call, the one a landed pack blow makes), **two players, neither defends** (both put down by the pack). The probe reads the HUD's own state (each seat's plate stage, the legend's teaching row, the banner) and the sim's cues; nobody looked at a picture.

## Verdict per line of the page (`ui/data/mode_pages.json`)

| Line | Verdict | Read |
| :--- | :--- | :--- |
| 1. "Pile-On: eight waves of weaker fighters, alone or with a friend. Clear the eighth wave to win." | **True** | `waves` in the data and `UiData.horde_waves()` are 8. The two-player run cleared wave 8 (T 331.8: "Wave 8 cleared", "You cleared all eight together."); it plays alone and with a friend (this read's three runs) |
| 2. "Hit them. A light blow drops a weak one where it stands; a heavy blow sends it flying." | **Not checked** | Not on the EP's list; I did not read it against the run |
| 3. "A fighter that steps in and pulls an arm back is about to swing. Hit it first, tap dodge, or hold guard." | **Not checked** | The same |
| 4. "There is no health bar. Your plate says WEARING DOWN, then NEARLY BEATEN." | **True, as the HUD state** | No health bar was found in the plate's code (a search of `ui_plate.gd` and the HUD for a health or hp bar came back empty); the plate's words follow the seat's stage. In all three runs the order was **WEARING DOWN at 399 to 400 of 1,600 (a quarter), then NEARLY BEATEN at 0, then down 2 s later**: alone T 523, 685, 687; two players neither defending, player one T 392, 513, 515 and player two T 421, 576, 578. The words are what the plate's stage rule chooses (`state.worn`, `state.brink`); that they are drawn where they fit was not seen |
| 5. "Down means out of the fight for now. If your friend is still up, you get up in the next break. If everyone is down, the run ends." | **True** | Player two down in wave 2 (tick 1,988) with player one up: `horde_up` at tick 3,347, **the very tick wave 2 cleared** (the break's start), with 400 of 1,600 body. Neither-defends: seat 1 was still up and fighting when seat 0 went down (T 514.6); the run ended in the tick the second one went down (T 578.0): "Down in wave 1", "Both of you were down in wave 1." Alone, the one player down ended the run: "Down in wave 3", "You were down before the wave ended." |
| 6. "After each wave there is a ten-second break: WAVE 1 CLEARED, then the next wave." | **True** | All seven breaks of the two-player run are **600 ticks (10.0 s)** from the clear to the next wave; the banner **WAVE n CLEARED** shows at each break's start for n = 1 to 7 (2.4 s each) and the next **WAVE n OF 8** at its end; wave 8 has **LAST WAVE** and the result card instead |
| 7. "If your friend is down at the end, you both still win." | **True** | Proven on 454c53c0 (`docs/qa/runs/454c53c0/partner-win/`); in this run's wave 8 both were up. A note on line 5: a player who gets up in a break has 400 of 1,600 body, so **their plate reads WEARING DOWN as they get up** (T 55.78 in the two-player run) |

## "Behind you. Dodge or guard."

| Check | Verdict | Read |
| :--- | :--- | :--- |
| Shows for the first three warned swings | **True for each human seat** | Each human seat got three hints and no more, in every run: alone, 26 warned swings at the player, 3 hints; two players, 20 and 17 warned swings, 3 hints each (player two's at T 14.8, 29.7, 70.4); neither-defends, 46 and 47 warned swings, 3 hints each |
| Never for the computer's seat | **True** | The alone run's second seat (the computer's) got none, and no warned swing was aimed at it (0) |
| Stays still at least a second | **Fails for the first hint of a run; true for the rest** | 2nd and 3rd hints of every seat stay **1.47 to 1.48 s** (set for 1.5 s), unchanged. **The first hint of player one was replaced within 0.00 to 0.05 s** by "Tap an attack to chase. It lands as you catch them." in all three runs (the first warned swing falls at T 1.95 to 1.97, as the chase line comes up): the run's first hint is spent and never read. The hub counts it as shown, so a player gets two readable hints, not three. Not a fault of the page's words; UI's teaching row (`ui_event_hub.gd` `_teach`, which overwrites the line on every call) |

## For the EP

- **To UI:** the first warned swing of a run lands as the chase line comes up and is overwritten at once (0.00 to 0.05 s). Either the chase line yields to a hint, or the hint is queued behind it, or the first hint does not count. A look at the picture would settle whether the row flickers.
- Lines 2 and 3 of the page were not part of the brief and are unchecked. A run could read them (the light and heavy blows on a fodder body; the outcomes of a wound-up swing against a dodge, a guard and a first blow); say if you want it.
- The page's "WEARING DOWN, then NEARLY BEATEN" is true of a seat that is hit down; a seat can also get up at WEARING DOWN (line 5's 400 body), skipping straight back to it.

## Not covered

The picture (whether the plate's words fit and read, the teaching row's look and place, whether it "stays still" as drawn); lines 2 and 3; a natural down while a friend is up (the down in wave 2 was the sim's own call, the get-up after it is natural); a seat down in the last wave with its friend up is the earlier proof; Easy and Hard; a keyboard.

## Files

`logs/` the runs' `Q page` lines: `alone.txt`, `two.txt`, `both-down.txt`, and the first attempts of `alone` and `both-down` that hit my 10-minute cap before the down (`*-first-cap.txt`; they show the plate at WEARING DOWN and the first seat's NEARLY BEATEN), `scripts/page_cases.gd.txt` (the probe's observers and cases), `scripts/run_one.mjs` (the runner).

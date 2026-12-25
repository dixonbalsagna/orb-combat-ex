# Pile-On's own teaching: the words for Narrative and Legal (UI & UX, 2026-12-18)

First-five-minutes items 2 and 7 (`docs/ep/proposals/first-five-minutes.md`). **Paper for the words; the machinery is built behind `pile_on_teaching`, off.** Nothing here is shown to anyone until Narrative and Legal have read it and the EP turns the switch on. Made with AI assistance.

## 1. The Pile-On page (the first run's card opens on it, then Controls)

Title: **Pile-On**. Seven lines, in two columns (`ui/data/mode_pages.json`). Narrative's read of 2026-12-18 is folded in (lines 3, 4, 5 and 7), and its word for the pause between waves, "break", in line 6. Legal cleared these words (RL-413) on condition that the switch stays off until the plate shows WEARING DOWN and NEARLY BEATEN, that QA proves each promise in a run, and that the behind-you line is static, at least a second and never for the computer's seat.

| Col | Line |
| :-- | :--- |
| 1 | Pile-On: eight waves of weaker fighters, alone or with a friend. Clear the eighth wave to win. |
| 1 | Hit them. A light blow drops a weak one where it stands; a heavy blow sends it flying. |
| 1 | A fighter that steps in and pulls an arm back is about to swing. Hit it first, tap dodge, or hold guard. |
| 2 | There is no health bar. Your plate says WEARING DOWN, then NEARLY BEATEN. |
| 2 | Down means out of the fight for now. If your friend is still up, you get up in the next break. If everyone is down, the run ends. |
| 2 | After each wave there is a ten-second break: WAVE 1 CLEARED, then the next wave. |
| 2 | If your friend is down at the end, you both still win. |

Where each fact comes from: eight waves, the ten-second rest, "down" and the partner getting up, a light dropping a weak one and a heavy launching it: `docs/design/horde-first-size.md` sections 1 and 3; the shared win with a partner down at the end: section 3 ("a partner who is down at the end still wins"). The plate's two words: Game Design's ruling of 18 December section 8; **the plate does not show them yet** (it waits for Encounter's exact stage read), so line 4 stays out of the build until it does, and the switch stays off until then. Line 6's banner is real (first-five-small, Legal RL-410). **Open for Game Design:** whether "tap dodge, or hold guard" is the answer to a wind-up worth teaching in a first run.

### With the aimed finish on (25 December)

Only while `juggle.finish` is on (Game Design's section 2a: the blow that ends a juggle goes where the stick points). The slam's words give way to these, in the EP's wording (Legal has nothing to screen in them: no names, no claims):

| Where | Line |
| :--- | :--- |
| The How to play line, on a pad | Catch someone you sent flying and hit them again. Finish with the big blow: it sends them where the stick points. |
| The same, on a keyboard | Catch someone you sent flying and hit them again. Finish with {signature}: it sends them the way you're holding. |
| In the fight, on a pad | Big blow: sends them where the stick points. |
| In the fight, on a keyboard | {signature}: sends them the way you're holding. |

The line in the fight ends for good on a finish the player chose (B, the strike stick, or the spike). A finish the juggle's cap forces on an ordinary blow, or a shot's, leaves it to be said again. It keeps its own count, so someone who learned the slam is still told.

## 2. What a Pile-On's Controls page and legend leave out

Controls' list (the sim refuses exactly three presses in a Pile-On, the same on pad and keyboard): **the beam** with the energy family held (the signature press on B, `horde_sig`), **the right stick's beam** (`stick_refused`, `horde_sig`), and **the grab** (A, `horde_grab`). B with no stance held is the heavy blow and is **not** refused: Big blow stays on the page and in the legend.

| Leaves | Why (the sim's refusal) | Where it is now |
| :--- | :--- | :--- |
| **Action** (the grab and the throw, `context`) | `horde_grab`, "Not in this mode" | the legend's row and the Controls page's line |
| **Beam: hold Energy, hold the strike stick, let go** (`rh_beam`) | the beam, `horde_sig` | the Controls page's line |

**Open for Controls:** the legend's own beam wording while Energy is held (the strike stick's row reads Beam, hold to charge) is drawn by the legend's energy rows, not by a row of this list, and is not left out here. If it should go in a Pile-On, say so and it is a second small change.

## 3. "Behind you" (item 7)

The sim's warning for a wind-up from behind (`horde_wind`, source "behind") is two short knocks and a buzz. The line under the legend, the first three times per seat per run: **Behind you. Dodge or guard.** (Dodge and Guard lit.) Four words, naming two answers that work in a Pile-On. The warning's sound still waits on Orb's pick; this line does not.

## 4. Acceptance

- A Pile-On's first run: the card opens on the page, two presses reach the end, and Controls has no Action or Beam line and keeps Big blow. Any other mode: the card is as today.
- The legend in a Pile-On has no Action row and keeps Big blow.
- The line shows for the first three warned swings of a run, for a person's seat only.
- `hud_check` `_pile_on_teaching_rules`; the pages fit at 960 by 540 (Normal text), 1280 by 720, 1280 by 800 and 1920 by 1080 (Normal and Larger).

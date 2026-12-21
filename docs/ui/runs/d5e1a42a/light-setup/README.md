# Parked: the Light setup's row and one-time offer

UI & UX, 2026-12-20, on the EP's brief (docs/perf/light-setup-2026-12-20.md). Behind `features.json` `light_setup` (off): UI's mirror of Rendering's levers, turned on when they are live, so no row or question for something that does nothing. Nothing touches the sim. The page: `docs/ui/light-setup.md` (in the patch). No grant.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `light-setup.patch` | UI | the row, the offer, the words, checks, pseudo-locale, the page | b1e4ca6621d0 |

**Order:** after the whole UI stack **and `partner-inset`** (both edit the same lines of the settings code, `ui_hud.gd` and the data). Applies clean in that order (with the re-cut camera grant of partner-view) on main 2f207220a (27 patches), 0 CR.

## What the player sees

- **The row:** "Performance: Auto / Standard / Light" in Display (default Auto). After the offer's Yes it reads "Light (your choice)"; picking the row by hand clears that. The help is a draft for Legal.
- **The offer:** "This computer is running the game slowly. Use the Light setup?" with **Yes** and **Not now** (the plan's longer words, as the EP said), on the pause card's question (as Quit's is), the focus on Not now so a stray press says no. At the results it sits on the card that is there and hands it back. A card, a menu or Settings being open puts it off.

## The interface (agreed with Rendering through the EP)

- Keys: `performance` (auto, standard, light) and `performance_chosen` (saved, no row of its own; listed under `hidden` in settings.json).
- Rendering's probe calls `hud.offer_light(quiet)` at a quiet moment (between rounds or at the results); `quiet` is the host's word, since UI cannot tell a rest from a fight. It returns whether the card is up; on false the host asks again later. The HUD emits `perf_offer_shown` (mark it asked: once only is Rendering's, with the 25 per cent size re-read) and `perf_offer_declined` (Not now). Yes emits `option_changed("performance", "light")` then `option_changed("performance_chosen", true)`.
- What Light does is Rendering's and Animation's, applied on that change: the 30 fps cap, the fixed render size, the ground stride and civilian cut, `quality_pref = "low"` (not "minimal") and effects at LOW. UI does not set them; the Effects quality row is left as the player has it.
- The row Rendering still needs in its own park: turn `light_setup` on (`UiData.set_feature`) when the levers are.

## Gates

`ui/tools/hud_check.gd` 9,334 checks, 0 failed (the whole stack); `frame_cost_check.gd` 14, 0 failed; `node tools/validate.js` 0 errors and its self-test; the data job 45 steps, 0 failed. New checks: the row's place and words, the offer's every refusal, Not now, Back, Yes, the clearing, the results card, and the fit at 854x480, 1280x720 and 1920x1080. Not seen as a still.

## Words (Legal, RL-460: cleared, with "Light (your choice)" in place of "Light (chosen for you)", which is in)

The row's help ("Auto keeps the full game and, if this computer is running the game slowly, offers the Light setup once; it never switches by itself. Standard: full detail, as fast as your screen allows. Light: a smaller, steadier picture for slower computers, at 30 frames a second, stretched to your screen."), "Performance", "Auto", "Standard", "Light", "Light (your choice)", the question above, "Yes" and "Not now".

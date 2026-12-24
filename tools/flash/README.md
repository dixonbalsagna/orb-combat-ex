# The flash reading's drivers, and what each assumes

Three things make pictures for the analyser (`analyse-frames.js`, `wcag.js`). A driver that assumes something false can give a low figure that means nothing, so each assumption is written here with what holds it. "Not held" means nothing checks it.

**The analyser itself does not know what it was given.** A still picture, a menu or the wrong world all read as PASS. A PASS is a reading only with the driver's proof that the clip held what it was for.

## Web window (the nightly's counting reading)

`run-pixels.mjs` → `capture-web.mjs` → the page hook `render/tools/flash_capture.gd`, headless Chrome with software rendering.

| It assumes | Held by |
| :--- | :--- |
| One `step()` is one sim tick, drawn before the screenshot | the hook's contract (`capture-web.mjs`, top) |
| The planet may still be loading when the scene is asked for | the hook waits for the load before any tick |
| Page words change nothing that could hide or hold the picture | `run-pixels.mjs` takes only `clips.mjs` READING_WORDS |
| The ground fills the same on a slow machine | `RenderTileField.steady_fill` |
| The window still holds the event it is there to read | `window-check.mjs` in CI, on the headless run |
| The window is the clip's worst moment | **not held**: a full reading on a PC is the only proof |
| The captured picture changes | **not held** |

## Native window (beside the web reading; counts for nothing yet)

`flash_worst.gd --capture` under a virtual display with Mesa's software GL → `native-window.mjs --check` → `native-read.mjs --unproven`. The job `native` in `.github/workflows/flash-nightly.yml`.

| It assumes | Held by |
| :--- | :--- |
| Every page word of the nightly has a command-line twin | `native-window.mjs` refuses a word it cannot pass (`planet`, `touch`, `sky` pass; `meteor` must equal the program's default; `tiles=1` is the default) |
| One picture for every tick of the window | `--check`: the count |
| The picture is moving | `--check`: at least half the pictures differ from the one before |
| The same planet and Reduce flashing mode as the web | `--check`, from the run file |
| The event the window is there for is in its counted part | `--check`, `window-check.mjs`'s rule |
| The ground fills the same on a slow machine | `flash_worst.gd` sets `steady_fill` when capturing, as the web hook does |
| A window with no focus must not sit paused | `flash_worst.gd` closes the pause menu |
| The native match is the web's match tick for tick | **not held**: same seed, planet and inputs, but the two set a scene up in separate code (`flash_worst.gd`, `flash_capture.gd`) |
| Software GL draws what a player's card draws | **not held**: this is why it counts for nothing without Legal's word |

One window at a time: a clip joins the job's matrix when `native-window.mjs` can play it and a few nights sit beside the web's. Now: `clash-normal`, `clash-reduced`.

## The Windows program reading

A different driver, keys pressed on the shipped program: `tools/first-run/README.md`.

# Making clips (Tools, 2026-11-06)

**The one command, from the project folder:**

```
node tools/clips/make.mjs all
```

That makes the eleven clips Orb sent his friends (GIFs, 480 pixels wide, a few seconds, each under 600 KB) from the newest kept build, and puts them in `homework/Files/clips/<that build's folder>/`, with `index.txt` beside them: one line a clip, with its size, how long it is, and whether the flash check passed. Nothing is shown on screen while it works, and nobody has to look at pictures to choose a moment.

## What you can ask for

| You want | You run |
|---|---|
| One clip | `node tools/clips/make.mjs chase` (the names are in `node tools/clips/make.mjs --list`) |
| Another format | add `--format webm` (a video; the browser's own recorder makes it, nothing to install) or `--format png` (a numbered picture sequence). A WebM that held a picture is not written: see "Held pictures" |
| Another build | add `--build orb-first-play-18852c72-72c49cb5` (a kept folder, or part of its name) |
| Clips of a match you played | `node tools/clips/make.mjs --from-match <your saved match file>` |
| What a recipe would do, without doing it | add `--dry` |

A clip takes about one to three minutes (the game's page has to load, and each clip is played tick by tick). The kit starts its own browser through Tools' guarded launcher, at low priority, with a time limit, and stops it when it is done. Run one at a time.

## The clip button, while you play

In the private pages with the black box:

- **F9** on the keyboard, or **View and RB together** on a pad, marks **the last 15 seconds**. A small note, "Clip marked", shows in the bottom-left corner of the page for a second and a half. Nothing is drawn over the game.
- The game also bookmarks **by itself**: every launch, crater, the end of a beam struggle (when that is on), a building falling and a KO.
- Marks and bookmarks are saved with the match when you save the match file ("Save my match file"). Nothing is recorded as video while you play: the black box already keeps the seed and every press, a few hundred KB a match.
- Later, `node tools/clips/make.mjs --from-match <that file>` plays the match back once and cuts a clip for each mark and bookmark: a GIF for each bookmark, a WebM for each 15-second mark. The match is played on the build it was recorded on (the kit finds that kept folder by the key in the file; a different build refuses the replay and the kit says so). The kit also says whether the replay was exactly the match you played.

## How a clip is described

`tools/clips/clips.json` has one recipe a clip. A recipe says:

- **the scene:** one of the capture hook's scenes (`clash`, `collapse`, `signaturedummy`, and the film scenes `chase`, `chargehold`, `towers`, `plain` and Camera's `beamduel`) or a mockup script;
- **the seed and the page words,** so the same recipe makes the same clip every time (the game is deterministic). `nohud=1` hides the HUD; `power=1&peak=1` start the match at top power on a build that has it; Camera's `bdshot`, `bdgap`, `bdalt` set the beam duel's camera and distance;
- **the window:** `from` (the first tick), `frames` and `step` (ticks between pictures; 3 is every 20th of a second), **or an event:** `"event": { "name": "launch", "nth": 1, "before": 60, "after": 90 }`. The kit finds the event from the game's own record of what happened (launch, crater, building_fall, ko, catch, beam_clash_end, tier_up and more), so "the first launch" needs no looking at pictures;
- **the crop** of the 960 by 540 picture, the frame rate, the width and the size limit.

To make a new clip: copy a recipe, change the scene, seed, words and window, and run it. To move every clip to a newer build, just run `all` again with `--build`.

The encoder keeps one palette for a whole clip (so colours do not shimmer) and takes the palette down (64, 48, 40, 32, 24, 20, 16 colours) until the file fits. Every GIF goes through the flash check (`tools/flash/analyse-gif.mjs`) and its verdict is in `index.txt`; a clip that fails is replaced by another moment, not sent.

## The button strip, and the slots for the moves still to come

Every GIF and WebM has a **strip under the picture** (never over it, nothing covers a fighter): the left stick, LT, LB, X, Y, B, A, RB, RT and the right stick, each lit while the pad had it down (or had pressed it since the last picture), with a word under a lit one: **tap**, **hold** (12 ticks or more) or **mash** (three presses in 30 ticks). The right stick shows its direction and charge level. It is drawn from what the game was fed each tick (the hook's pad log), so it is what was pressed, not a guess. `--no-strip` leaves it off; a recipe sets `"strip": false` for a scene the computer plays, and `"stripSlot"` for the pad's slot (default 0). A build older than the pad log makes the clip without a strip. For a clip of a saved match (`--from-match`) the strip shows the pad of that match.

**Slots.** `clips.json` has a recipe slot for each flight strike (`flight-zip`, `flight-line`, `flight-arc`, `flight-parting-shot`) and each beam answer (`beam-answer-fire-back`, `-dodge`, `-powerful-block`, `-catch`, `-swat`, `-walk-in`), marked `"pending": true` with what each waits for. `all` skips them and naming one says what it waits for. When a move lands: give the slot a `scene` (a hook scene that presses it), its `words`, a `from` and `frames`, and remove `pending`; `node tools/clips/make.mjs --list` shows which are still open.

## Good to know

- **To show something a headless tool found,** use the scene `plain` with the tool's seed. The web build and the headless game then play the same match, tick for tick. Do not use `ai` for this: it readies new forms at ticks 300 and 1500 and changes a fighter at 900 and 1200, so from tick 300 on it is a different match. Give `plain` the same fighter pair and match setup as the tool, if the tool sets any. With the capture launcher: `--path "/play/?flashcap=1" --scenario plain --seed 99 --skip 2460 --ticks 12` (in Git Bash, put `MSYS_NO_PATHCONV=1` in front).
- **Which builds:** the film scenes and the event log are in the capture hook from 2026-11-06; a kept build made before then has the older scenes only (`clash`, `collapse`, `signaturedummy` and the other 15). Asking such a build for a film scene or an event window gives a plain message saying so. `selftest` uses an old scene on purpose, so it runs on any kept build.
- **The mockups** (`planet-today-vs-plates`, `megastructures-pan`) are made from pictures in the project (World's planet maps, Art's sheet), not from the game, and say so in their recipes. The globes are drawn by the kit from the flat maps, so the shading is simple.
- **Camera's three beam-clash clips** use the hook's `beamduel` scene. Since 2026-11-30 it fires with the right stick (RB held, the stick at the rival): from the move of beams off B until then it fired the signature button, which no longer throws a beam, and those clips showed the two walking in to brawl. A build made before that date shows no struggle.
- **A clip is only fit to send** when it is a moment of the game as it plays: no concept sheets of fighters, no dissolves or fades, and no launch-swing or meteor wide shots (those pan fast).

## The self-test

`node tools/clips/clips-selftest.mjs` checks the recipes, the event names, the encoder (frames made on the spot) and then makes the `selftest` clip end to end on the kept build `orb-first-play-10d8b8cf-68ee07cc`. It skips that last step, and says so, if that folder is not on the PC (`--no-e2e` skips it too).

## For sessions (token note)

Run the command and read `index.txt`; do not open the pictures. A batch of clips costs the command and its report. Only Pillow (`python`, already on this PC) is needed besides Node; nothing else was installed.

## Trial clips: moves that are not landed yet (2026-11-28)

For a move Orb judges before it is on main. A **trial web export** (the committed tree, plus parks, plus trial switches) plays **short seeded scenes with scripted pads**, and the clip has the button strip under the picture: which button, and tap, hold or mash, one band for each pad that matters, with a caption. Reduce flashing is ON (the default look).

```
node tools/clips/trial-web.mjs --out <scratch folder> --switches grab_charge,beam_trial --park docs/director/pending/grab-charge --park docs/director/pending/beam-trial
node tools/clips/trial-clips.mjs probe  --build <scratch folder>                    headless: does each scene do what its caption says?
node tools/clips/trial-clips.mjs record --build <scratch folder> --out <folder>     the clips, as GIF and WebM (real speed)
```

- Leave `--park` out once the park is landed. Switches are rows of `tools/trial-switches.json` as the built tree has it.
- A clip is a file of `tools/clips/trial/`: segments, each with a caption, a window of ticks, a **scene** (where the two are set down, and pad events at a tick or a few ticks after one of the sim's cues) and what the probe must see (`expect`, `never`). The scene format is at the top of `tools/clips/script_driver.gd`.
- The scenes are staged: the two are put down at a stated distance, and a second pad is scripted (or handed to the computer). The inputs go through the real pad path, and the sim is not edited.
- The build adds the scene to the capture hook in its **scratch copy only**; nothing of this is in the game. `trial.json` in the build folder records the commit, the patches (with their sha1s) and the switches.
- **Always probe before recording**, and again after any re-cut of a park: a scene's timing can stop meaning what its caption says.
- Before a clip is shown: `node tools/flash/check-clip.mjs --clip collapse-normal,collapse-reduced --site <build>/web`, beside the same commit without the parks.
- Self-test (CI): `node tools/clips/trial-clips-selftest.mjs` (it fails when the capture hook changes under the scene lines).

## Held pictures

The browser's recorder runs in real time. Its own start, or a busy PC, can leave one picture on screen for 1 to 4 seconds, which looks like the game freezing. Two guards (`tools/clips/webm.mjs`, `webm.html`):

- A throwaway recording is made first, so the encoder is warm.
- The file is read back. It is refused if any picture stays for more than 3 of the clip's own frames (0.15 s at 20 a second), if fewer than 95% of the frames are in it, or if it ends early. The recording is tried 3 times; after that no file is written and the clip is marked FAILED.

GIFs are not affected: each picture's time is written into the file, not taken from the clock.

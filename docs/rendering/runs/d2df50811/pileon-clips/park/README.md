# pileon-clips (Rendering, 2026-12-12): seven Pile-On clips for the flash check, and a retake that names a failed clip's owner

**Proved on 2026-12-12 and ready to land:** `docs/rendering/runs/d2df50811/pileon-clips/README.md` has the readings. Land `pileon-hook.patch` together with Tools' `docs/tools/pending/pileon-grant/pileon-tools-grant.patch` (`a8d9990ffcc8`). The rest of this page is as it was written before the run.

| Patch | sha1 | Files | Owner |
| :--- | :--- | :--- | :--- |
| `pileon-hook.patch` | `2fc6c5f2` | `render/tools/flash_capture.gd`, `render/core/main.gd` (two lines) | Rendering |
| `pileon-tools-grant.patch` | `63b9c3c4` (was `d61c8777`) | `tools/flash/` (`sources.json`, `clips.mjs`, `capture-web.mjs`, `nightly-ci-selftest.mjs`, `held-camera.mjs` and its self-test, new), `docs/tools/flash-check.md` | **Tools: needs a grant** |

**Don't land `pileon-tools-grant.patch`. Tools' patch in `docs/tools/pending/pileon-grant/` replaces it** (EP, 2026-12-12): this one at `63b9c3c4`, merged with Tools' own corrections. Mine stays here only as the record of what was merged.

**The grant changed once, after QA's read (2026-12-12).** Only `held-camera.mjs` and its self-test differ from `d61c8777`; the other five files are the same.

Land the hook first, or together with Tools' patch. The Tools patch alone would list clips the hook can't play.

## The question asked first: are all of Pile-On's flash sources listed?

Read from the code, every place in `render/` and `ui/` that asks the flash register:

| Who asks | Sources | In `sources.json` |
| :--- | :--- | :--- |
| VFX | `energy`, `block`, `shot_hit`, `mine`, `zip_break`, `explosion`, `transform`, `charge_full`, `double_hit`, `biome_star` | counted |
| Camera | `cut_dip`, `cut_in_panel`, `hard_cut` | counted |
| Rendering | `body_hit`, `head_flash`, `guard_flash`, `cue_flare`, `beam`, `beam_clash` | reserved |
| **UI** | **`divider_slam`** | **neither: for Tools** |
| **VFX** | **`cat_blast`, `far_impact`** | **neither, and nothing can reach them yet** |

**For Tools:**

1. **`divider_slam` needs to move to `counted`.** The list has it under `outside` as "no register ask", but UI does ask (`ui_hud.gd` `_slam_scale`). It asks only with Reduce flashing off, when a rush shuts the split. Any two-player scene can do that, so `check-log.js` would fail one that did.
2. **`cat_blast` and `far_impact`** come only from the `blast_cloud` cue, which nothing calls until the catastrophe tier is built. Add them when it is.
3. **`transform_cut` is listed as counted, but nothing in the code asks for it.**

**None of this can stop these clips.** They have Reduce flashing on, where the divider never asks. And `check-log.js` reads only the headless register run (`flash_worst.gd`), which has no Pile-On scene. Adding one would be a separate job with a CI cost, so I left it out.

## The clips

All are 1,500 ticks with Reduce flashing on, at 960 by 540 and 1024 by 768, in Orb's full state. The players are Encounter's mixed pad, keyed by the seed.

| Clip | Players | Where | Expected | Read before |
| :--- | ---: | :--- | :--- | :--- |
| `pileon-town-night-1p` | 1 | Planet 7, start town, night | pass | 2 |
| `pileon-town-night-2p` | 2 | the same | **fail**, Camera | 4.5 (3.5 and 5 at the two sizes) |
| `pileon-town-noon-1p` | 1 | the same, noon | pass | never read |
| `pileon-town-noon-2p` | 2 | the same, noon | **fail**, Camera | 3.5 |
| `pileon-towers-night-2p` | 2 | Planet 3, pale towers, night | **fail**, Camera | 4 |
| `pileon-sky-night-2p` | 2 | Planet 12, open sky, night | pass (the control) | 2 |
| `pileon-town2-night-2p` | 2 | Planet 7, seed 2, night | **fail**, Camera | 4 |

- **The old readings are a guide, not a promise.** They were at 1280 by 720 under each place's own sky, on main before Encounter's flurry fix. These clips hold the sky at its night or noon key, and the fight has changed since.
- **"Expected" changes no verdict.** A clip over the line is FAIL, with the owner beside it, until it reads PASS.
- **A build in any other state is refused.** The hook reads five of the switches the scene rests on (calm camera, kept target, fall flight, roof send, pack landing). If one is off, the capture stops and names it.
- The building-debris effects are as Orb has them (off). The other flash scenes keep them on, as worst cases.

**What it does to the release record:** these clips join the required set, so no full-set pass can be recorded until Camera's fix lands. Nothing turns red today: the recorded pass is from October and no longer matches main.

## The held-camera retake, against QA's conditions

1. **The verdict stays FAIL.** `held-camera.mjs` says "FAIL stands" on every line and exits 1 whenever a clip failed. A clip that was never read, or a retake that couldn't be taken, exits 2.
2. **The route:** held at or under 2.5, Camera. Still over, the effect's owner first. Down by more than 1 but still over, both. The held reading is the primary one; if a sensitivity run is still over the limit, it says so.
3. **The same fight:** the same scene, seed, page words, ticks and size, plus `heldcam=A.B.C`. The rig keeps running untouched and only the drawn picture holds. The word lives in the capture hook, which a build with Reduce flashing locked (every build players get) never starts.
4. **Lost players:** the hook notes every tick where a player's chest is in no view. The tool lists the ranges, and says when one falls inside an over-limit stretch. The scenery-only version (`scenery=1`) is taken for the first failure of each kind.

**Settled with QA (2026-12-12):**

- **A "kind" is the route, the player count and the planet.** Noon, night and seed 2 in planet 7's town are one kind; planet 3's towers are their own. The tool reads the player count from the scene (`pileon1`, `pileon2`), so a clip from another scene is always its own kind.
- **The camera is held from 70 ticks before each stretch**, so the jump to a held view is outside the analyser's one-second memory. It can still fall inside the two-second sensitivity run.
- **A jump can't quietly send a clip to the wrong owner.** When the held retake is over only outside the clip's own failing stretches, its line says so, gives the ticks, and names any jump of the held picture there. The route itself still follows QA's rule, so the line is a prompt to look, not a new route.

**What that line can't catch:** a jump whose stretch runs on into one of the clip's own. That counts as inside, so nothing is said. `routes.json` keeps the hold ticks and the held stretches for every clip, so it can be checked there.

It works on any failed clip, not only these.

## When the PC opens

Camera's side-by-side (windup-nod and focus-ease) goes first, then this, **on Tools' merged patch**.

The held and scenery-only captures go through `held-camera.mjs` only. Never give `run-pixels.mjs` `heldcam` or `scenery=1` by hand: Tools found that such a clip would have read PASS and been accepted in a release record. Its patch makes `run-pixels.mjs` refuse those words, and `nocam` and `nohud`, before it captures.

| Step | What it proves | About |
| :--- | :--- | :--- |
| 1. `selftest.js`, `nightly-ci-selftest.mjs`, `held-camera-selftest.mjs` | the lists agree; the route at its edges | a minute |
| 2. Rendering's `pane_check` and `determinism`; golden | the two lines in `main.gd` change nothing in play | 10 min |
| 3. A scratch tree, `orb-state.mjs`, a Web export; then one clip on a tree **without** the state | the refusal works | 10 min |
| 4. `run-pixels.mjs --only pileon1,pileon2 --jobs 1` | the seven clips at both sizes | 1 hour |
| 5. `held-camera.mjs` on the failures | the routes | 35 to 50 min |

In step 5 I'd also compare a retake's fight with its clip's, tick by tick, so "the same fight" is shown and not assumed.

Tools may want `held-camera-selftest.mjs` beside the other flash self-tests in CI. I haven't touched `ci.yml`.

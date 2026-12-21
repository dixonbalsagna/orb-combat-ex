# Browser version retired: what CI can drop and what captures still need (paper only)

Owner: Tools. 2026-12-21. Answers the EP's brief after ADR 0016 (no browser version for players; the internal web build stays as a test tool). Nothing here is changed yet. The public /play/ page is Orb's call and is not touched.

## 1. Retire now (guard only player-facing browser behaviour; no capture tool uses them)

| What | Where | Guards | Time it frees | Owner of the files |
| :-- | :-- | :-- | :-- | :-- |
| Web parity | `web-parity.yml`, and `web_parity.mjs --self-test` in `godot-parity` | native sim = WebAssembly sim, bit for bit (a browser player online or replaying) | about 5 min a night and on sim/data pushes | Tools (workflow), Architecture (`sim/core/tools/web_parity.mjs`, `docs/architecture/web-parity.md`) |
| Web online checks | `net-2`: "switch" pair and "page" pair (headless Chrome) | the browser online path (ADR 0016 stops it) | about 2 min; net-2 expected 24 to 22 | Tools (steps), Netcode (`net/tools/web_online_check.gd`, `docs/net/web-online.md`) |
| Custom web template | `web-template.yml`, `tools/web-template.json`, the `template` word in `tools/site.json`, `tools/site-template*.mjs`, `docs/tools/web-template-size.md`, `tools/engine/patches` | download size of the player page | by hand only: no run time, only upkeep | Tools |
| Web page-load budgets, phone head | `data`: `docs/perf/tools/web-head.mjs --check`; the phone head block of the Web preset; `tools/bench-web.mjs`, `site-crumbs.mjs`, `site-phone-note-selftest.mjs` | phone and page load | under a minute | Tools (the CI line), Platform/Performance (the files) |
| Web audio policy | `godot-audio-vfx`: "Audio web_policy check" | browser autoplay rules | seconds | Audio |
| Flash pixels dry run | `flash-pixels-dryrun.yml` | nothing (a one-off speed measurement) | by hand only | Tools |

Nothing in this block is used by `capture.mjs` for the look gate or flash reading, except that `web_online_check`'s page step calls `capture.mjs eval`; the tool stays, only that caller goes.

Kept on purpose: the `webrtc` job and `net/` online code. They are the **desktop** online path (the add-on over native sockets), not the browser.

## 2. The public page (decided: Orb, 2026-12-21, no browser play for good)

**Update:** parked as `docs/tools/pending/site-download-notice/` (new words, a hard refusal of a playable site on Actions, the `site` job cut to the notice only). The download page itself is planned in `docs/tools/download-page-plan.md`. What remains below is the later cleanup of dead code; the interim and pin code is entangled with the desktop builds' README words, the flash pass record and player-watch, so it is cut carefully, not with the park.

| What | Where | Note |
| :-- | :-- | :-- |
| Site build | `ci.yml` `site` job (Web export, pinned export, `build-site`, offline / interim / template checks, Pages artifact) and its budget row | `tools/site.json` is `offline: true` today, so /play/ already serves the notice. The job still exports the Web build every run (about 1 min of work, the setup-godot web templates step) |
| Pages deploy | `ci.yml` `deploy` job, `takedown.yml` | If /play/ stays as a notice, keep a notice-only publish (no export): `takedown.yml` already is that. If it comes down for good, both go, and the `deploy` entry leaves every `needs` list and the `check-workflows.mjs` list |
| Site tools | `tools/build-site.mjs`, `site-pin*.mjs`, `site-interim*.mjs`, `site-takedown.mjs`, `site-offline.mjs`, `check-site-*.mjs`, `site-*.json`, `docs/tools/site-interim.md`, `docs/tools/site-template.md` | Hook check (`check-site-hook`, RL-196: no capture hook on a public hostname) has no object once no page is public; its self-test is a Chrome step in `flash-selftests` |
| Player watch | `player-watch.yml` | reads the live /play/ and the nightly's age; keep until /play/ is decided, then cut the /play/ half and keep the nightly-age half while the web nightly runs (section 3) |
| Private preview | `tools/preview/` page publishing (`docs/tools/preview.md`) | showing the game is now a download; the clip scripts in it (`reel`, `clip-script`, `blackbox-clip`) are capture users and go with section 3 |

Budgets: removing `site` and `deploy` removes two rows of `tools/ci-budgets.json` (1.0 and 0.1 min measured). Honest size: the saving is upkeep and runner slots, not run time. The biggest jobs (godot-parity, orb-state, net, world) are all headless Godot and stay.

## 3. What the capture tooling still needs (stays until it has a native path)

- The Web export of the project (Web preset, standard template, `web-templates: 'true'` in setup-godot) in `flash-nightly.yml` (one export per clip job) and wherever a still or clip comes from the browser build.
- Headless Chrome under the guarded launcher: `tools/machine/{capture,browser,captures}.mjs`, `tools/flash/{capture-web,run-pixels,side-by-side,head-export,web-preset}.mjs`, the page hook (`?flashcap=1`, `render/tools/flash_capture.gd`), and their Chrome self-tests (`flash-selftests`: pixel pipeline, run-pixels, preview self-tests).
- The look gate (ADR 0010: side-by-side against the reference build) and my scene comparison (`docs/tools/scene-comparison-plan.md`, steps c to e: the reference replay is today a browser-build replay).
- `flash-cases` / `flash` (headless Godot count) do **not** use the browser and stay regardless.

## 4. What a native capture path takes

Already proven on a hosted runner: a release Linux export under Xvfb with Mesa software GL, `--write-movie <dir>/frame.png --fixed-fps 60`, which writes one PNG per rendered frame (`linux-usb-reading.sh`, `desktop-capture.yml`, the Windows reading's twin). The game's own `--flashcap` argument is already accepted natively (`boot_entry.gd` DIRECT list), so stepping a scene a tick per frame needs no new engine feature.

Steps, in order:

1. **Spike (about a day, one run):** play one nightly clip window (collapse, normal and reduced) natively under write-movie, read it with the same analyser, and compare with the web reading of the same window: speed (the web path is 8 to 21 s a tick) and the readings' agreement. Unknown until run: whether software-GL frames match Chrome's within the reading's margin.
2. **Frame-folder input:** `run-pixels.mjs` (and `side-by-side.mjs`) take `--frames-dir` instead of driving Chrome; the analysers (`analyse-frames.js`, `wcag.js`, `compare-frames.mjs`) already read frames, so they stay as they are. Build with self-tests, as the pixel pipeline's.
3. **Native flash-nightly twin:** a Linux job that exports the unlocked capture build on the runner (never uploaded; the desktop route scan still gates the shipped builds), runs the clips through step 2. Run both nightlies side by side for about a week.
4. **Legal's word:** the flash reading is Legal's condition tied to the public web build; with no web build the object becomes the desktop program, so the native reading should be the one that counts. Needs a Legal row that a native reading replaces the browser one, and new baselines (`nightly-baseline.json`, seed history) measured natively.
5. **Move the look gate and scene comparison:** reference and candidate both native on one runner; the reference build comes from the desktop builds.
6. **Then retire:** web nightly, Chrome driver and self-tests, the Web preset and web templates in setup-godot, `?flashcap` page hook.

**Forward+ on a runner (EP, 2026-12-21).** Two routes, both free but slow, neither measured yet. (1) A Linux runner with Mesa's software Vulkan (lavapipe): the same Xvfb and `--write-movie` or viewport-grab path with `--rendering-method forward_plus --rendering-driver vulkan`; it is the cheapest to try and the spike's `renderer` input does exactly this. (2) A Windows runner: no GPU there either, so Vulkan needs a software driver we would have to fetch and pin, or D3D12 through the WARP software adapter; more set-up for the same speed class. GitHub's GPU runners cost money, so the zero budget rules them out. Rough cost, a guess to be replaced by the first run: software Vulkan is likely several times slower a tick than software GL, so a 240-tick window that takes minutes on GL could take tens of minutes; fine for a by-hand look-gate picture, too slow for a nightly of ten clips without trimming the window. Reflection and shadows at Forward+ may also make a flash reading change, so Legal's note that each tier needs its own reading (RL-467) applies to this path too.

Open items for the new tier: a Forward+ look needs Vulkan on the runner (Mesa's software Vulkan driver, much slower than GL) or a Windows runner (software D3D12), neither measured; baselines for that tier start fresh. Mac has no hosted GL path I have run. Plan the Compatibility native path first; Forward+ capture is a separate spike.

## 5. Order and asks

1. Now: section 1 as one park each for CI lines (mine); Netcode, Audio, Architecture and Platform/Performance get their file lines through the EP.
2. After Orb's /play/ call: section 2 (site, deploy, site tools, player-watch's /play/ half).
3. After the spike and a week of paired nightlies: section 3 retires.

I will not start any of it until the EP says. My one Windows reading run is native (no browser) and is unaffected.

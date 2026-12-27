# Desktop test builds: Windows, Linux and macOS (Tools, 2026-10-28)

Owner: Tools. Brief: the EP, 2026-10-28 (ADR 0011, PC first). Re-cut on 2026-10-28 for Legal's RL-203, RL-204 and RL-205, and on 2026-11-25 for the EP's decision below. Nothing is signed or notarized (zero budget).

**These are test builds, not releases,** and **no build is ever a run file** (the EP, 2026-11-25): a run file on a public repository is a public download, and the testers' report-channel line is kept out of git and out of repository secrets. So there are two routes:

| For | How | What comes out |
| :--- | :--- | :--- |
| **Outside testers** | **On Orb's PC:** `node tools/desktop-local-build.mjs --audience testers --builds-yes <date>` | Windows `.zip` and Linux `.tar.gz` in `homework/Files/desktop/<commit8>-testers/` |
| Orb and Orb 2 | On Orb's PC: `node tools/desktop-local-build.mjs` | the same pair, named ORB-PRIVATE |
| Proof that a commit builds | `gh workflow run desktop-builds.yml -f audience=owner-private` | nothing is kept: the run exports, packs, checks and plays |

Legal's rulings (RL-262, `docs/legal/desktop-build-rulings.md`) allowed a one-day run file for outside testers; the decision is stricter and that path is gone from the workflow. Its section 3 still describes the old path (Legal's page).

## The testers' package, on Orb's PC

It refuses before anything is built unless the commit is **on main** and holds **Orb's recorded yes** (`docs/ep/approvals/desktop-test-builds.txt`: `date:` equal to `--builds-yes`, 0 to 30 days old, a `scope:` naming desktop test builds, `recorded-by:`). Before the slow part it refuses unless the testers' words are final (below) and the report channel is filled. Then: Reduce flashing locked on, the testers' menu (modes testers cannot use hidden), `routes --testers`, export, the Windows program's bench against the project's hash, pack, unpack, `verify --locked --testers`. The record (`build-record.txt`) has no folder paths and no report-channel line; commit it under `docs/tools/runs/<commit8>/` so `tools/store/itch-push.mjs` can find the checksums. No macOS package.

**Not played:** the Linux program, which is what a Steam Deck runs. It is an ELF and this PC cannot start it, and no runner ever sees this package. A person starts it on a Deck or another Linux machine before it is handed on. The owner-private workflow run plays a Linux export of the same commit, but not these bytes (the testers' menu differs).

## The workflow

GitHub, **Actions**, **Desktop builds**, **Run workflow**. One audience, `owner-private`; anything else is refused with the command above. It refuses a commit that is not on main, a package check that fails, and a feedback target that is a public issue (`ui/data/send.json`). `node tools/check-desktop-audience.mjs` (in CI) fails if an upload, a download, a publishing step, `--testers` or a second audience comes back. Inputs:

| Input | Default | What it does |
|---|---|---|
| `audience` | `owner-private` | The only value. |
| `ref` | the commit the workflow was started on | Any commit, branch or tag to build. |
| `frames` | `2400` | Ticks the Linux bench plays before it prints the gameplay hash. |

There is no input to unlock Reduce flashing: the builds are always locked. A run takes about 15 to 20 minutes on a runner (the templates download is 1.28 GB).

## What each holds

One folder per archive, and in it:

- **The game.** Windows: `orb-combat-ex.exe` (release, Compatibility renderer, x86_64, the game's data embedded). Linux: `orb-combat-ex.x86_64` (the same, ELF). macOS: `Orb Combat EX.app` (release, universal, the data in `Contents/Resources/Orb Combat EX.pck`, Godot's ad-hoc signature in `_CodeSignature`; the bundle id is a placeholder, RL-205).
- **`README.txt`** (Orb's own copy carries Legal's one-line seizure warning, RL-552, `SEIZURE_WARNING` in `desktop-package.mjs`, in place of the flashing notice; every other package as follows): the commit and date; the flashing notice and the AI line **word for word from the site's active notice file** (`tools/site.json` `interim.notice`; a draft is refused); Legal's PRIVACY section (RL-204); how to run it on that platform; the heading LICENSES. Legal's other words (the Windows warning sentences, the `xattr` lead-in) are constants in `tools/desktop-package.mjs`, and the self-test holds each against Legal's addendum in `docs/legal/page-fixed-lines.md`.
- **`NOTICES.txt`**: the Godot Engine license and copyright, the Open Sans license and the engine's other components, from `tools/site-licences.json`.
  - **Other people's code in the game** (RL-289, RL-292) is listed in `tools/third-party.json`. A listed snippet that the packaged tree holds gets its credit, copyright line and the MIT words into NOTICES.txt; the package check reads the built program itself and refuses it when a notice is missing, and refuses a testers' package that holds code with no known terms. `node tools/third-party.mjs --check` (CI) fails on an unlisted copy of a listed snippet and says when a row's code is gone. It cannot find code nobody has listed.
- **`build_info.json`**: `{"commit": "<sha7>", "date": "<date>"}`.

**No assurance words.** The package check refuses "safe", "tested", "verified", "virus-free" and "compliant" in README.txt and in the text we wrote around the licenses. The license texts themselves are other people's and stay as published (the Mozilla license says "compliant" once, in NOTICES.txt).

## What the run refuses (RL-203 condition 3, RL-204 condition 1)

Before the import, on the checkout (`node tools/desktop-package.mjs routes`), and the run stops if any of these fails:

- `ui/data/features.json` has `lock_reduce_flashing` true (the step before sets it) and `capture_hook` false (RL-196's build-time fix);
- the standing route scan (`tools/site-routes.mjs`, the six routes of RL-195 and RL-196) is clean: no override of the flag, no unguarded write of the option or the register, no unguarded debug key (F8 is refused under the lock), the capture hook attached only under `capture_hook` or an unlocked build;
- **the six words** that start a run with no flashing notice (`bench`, `frames`, `shot`, `nonotice`, `flashcap`, `study`, `BYPASS_WORDS` in `ui/hud/ui_hud.gd`) are exactly those six, and the capture hook cannot attach off the web;
- **no command-line flag reaches normal mode**: in every packed script (the three desktop presets' own exclude list applied), no statement that reads a command-line or page argument (`args.has`, `OS.get_cmdline_user_args`, the notice's argument reader) has a block that writes the lock flag, the Reduce flashing option, the register (`reduced_flashing`, `force_reduced`, `flash_calm`) or the debug key; and no packed script (a demo or test scene a tester could name on the command line) switches the lock off. This is a **static** check of the sources of the commit being built. It is not a run of the exported game with flags.
- **online play is off and unreachable**: no packed script names an engine network class (`HTTPRequest`, `ENet*`, `PacketPeer*`, `UDPServer`, `TCPServer`, `StreamPeer*`, `WebSocket*`, `WebRTC*`, `Multiplayer*`), any class declared under `net/` (read from the folder, its subfolders included; a name only in a comment does not count) or `res://net`, `project.godot` names no `res://net`, and **`net/*` is in the exclude filter of all three desktop presets**. The RL-204 privacy line depends on this. `rf_locked()` may have network play's own lock in front of the build's flag (`rf_net_lock or`, RL-362): it can only add the lock.
- **the one path to the link** (RL-374): `const LAN_LINK := "res://net/lan_link.gd"` may stand in `render/core/main.gd` only, and `LAN_LINK` is loaded only inside an `if` whose plain `and` chain holds `UiData.feature("lan_play")`, `not OS.has_feature("web")` and `ResourceLoader.exists(LAN_LINK)`. Any other `res://net` text in a packed script, data or scene file fails. `lan_play` is off or absent in `features.json`, no packed script names it except to read it, none sets a feature by a name that is not written out, and the flags are read from `features.json` only.
- **the records never ship**: all four presets (the web one too) exclude `audit/*`, and the built package is refused if its pack lists any file under `audit/`, or if the list cannot be read.

After the exports, on each unpacked archive (`desktop-package.mjs verify --locked`): every file is there; magic bytes (`MZ`, ELF, a universal Mach-O with two slices); the embedded pck's `GDPC` footer; sizes; the macOS bundle; `build_info.json` names the commit; Legal's README words; the lock compiled in; the capture hook off; `lan_play` not on; **no `res://net/` path anywhere in the packed file list**.

The Linux binary is also **played** headless (`--seed=4 --frames=2400 --bench`) and must print the project's own gameplay hash (`d4f6342a1009bdbc` at tick 2400 on 2026-10-28). **The Windows and macOS builds are read, not run** (a Linux runner cannot start them); the Windows exe was played headless on Orb's PC and printed the same hash.

**Not checked by the workflow, kept by people** (RL-203 conditions 2 and 4 to 6): that the commit passes what a pin move passes (a nightly on it, the signature clip and the collapse clip in both modes, reduced, within 2.5 / 3 / 2); that nothing links to or mentions the run; that nothing from it is called a release. The old rules about a run's files are retired or changed for the Alpha (RL-291, `docs/legal/desktop-build-rulings.md` section 5): there are no run files and nothing to delete.

## The macOS app is unsigned

There is no Apple developer account, so the app is not signed with a certificate and not notarized. Godot's own **ad-hoc signature** is on it, the minimum that lets an Apple silicon Mac run it at all once the tester allows it. README.txt tells them (Legal-cleared words): unzip and drag the app to Applications; try to open it and click Done; System Settings, Privacy & Security, **Open Anyway** (on macOS 14 and earlier Control-click, Open); or from Terminal, "remove the download flag from this app only": `xattr -dr com.apple.quarantine "/Applications/Orb Combat EX.app"`. On Windows the equivalent is SmartScreen's "More info", "Run anyway".

## What changed in the repo, and what lives outside Tools' paths

In Tools' paths: `.github/workflows/desktop-builds.yml` (new), `.github/actions/setup-godot/action.yml` (a new `desktop-templates` input: the same pinned `.tpz` and SHA-512, unpacking only the Windows, Linux and macOS release templates), `tools/desktop-package.mjs` and `tools/desktop-package-selftest.mjs` (new, in CI's data job), this page. `linux-export.yml`, the cheap Linux-only run for the Deck work, was folded into this workflow later (CD-12, 2026-11-07): the Linux export, the bench and the hash check are here, behind the same lock and route scan, and the file is gone.

Outside them, parked as `docs/tools/pending/desktop-builds/export-presets-macos.patch` for the EP to apply: `export_presets.cfg` gets (a) a fourth preset, **macOS** (universal, bundle id `io.github.dixonbalsagna.orbcombatex` and app name "Orb Combat EX", RL-205; ad-hoc signing, no notarization), and (b) `net/*` at the front of the **exclude filter of the Windows, Linux and macOS presets** (not the Web preset, so the demo's export and the flash-set rule are unchanged: RL-197). The workflow's routes check fails without (b).

**project.godot is not touched.** Godot refuses a universal or arm64 macOS export unless `textures/vram_compression/import_etc2_astc` is on, and `project.godot` is a FULL flash-set trigger (RL-128). The workflow sets that one line in its own checkout (`desktop-package.mjs astc`, before the import). The game imports no textures. To export the macOS preset by hand, switch the same setting on in a scratch copy, not in the tree.

The Windows exe has Godot's default icon and no file-version fields (`modify_resources=false`: `rcedit` is a Windows tool).

## The friend's online copy and the Mac package (2026-12-20)

`node tools/desktop-local-build.mjs --audience friend [--platform windows|macos|both]` makes the copy (**Windows is the default**, since 2026-12-20: Windows is offered first; `both` makes a Windows zip and a Mac .tar.gz from one command, each read from its own words before anything is built) for Orb's one friend (`docs/tools/friend-copy-plan.md`; Legal RL-424 to RL-429). It is a testers' package (the same refusals: Orb's recorded yes, final words, the report-channel line; the same lock and menu) with:

- **The switches of `tools/friend-switches.json`** built in, read back from the built program and named in the record. Never "all rows". No `--trial`, no `--feature`.
- **No music:** `audio/music/placeholder/` and `tracks/` are excluded from the export, and the pack's file list is checked.
- **The friend's README and permission page** (Legal RL-430, RL-443, RL-444; `docs/legal/friend-readme-words.md`): seven find-and-replace pairs (no key, no Steam Deck, a download link, "your own computer" on Windows and "your own Mac" on a Mac, "a portfolio or a talk counts as public"), made in `friendNotice` and checked against that page word for word by the self-test. The Windows run steps take the six friend-only lines after the SmartScreen steps (Smart App Control, the antivirus, the firewall alert with Private networks only, removing the permission); the Mac run steps take Legal's step 1 and the "Ask Orb before you use this step" line. **The firewall remover script is not packed** in the friend's copy. `verify` reads the README and the page against the same words.
- **The online words:** PRIVACY is Legal's online block (PW-7M on a Mac, PW-7 on Windows) then the log files; PW-8 and PW-9 replace the download-service and report blocks; NOTICES.txt holds the add-on's block.

**It is refused today:** the list's `online` is null (Netcode's path is not in), and `tools/webrtc-licenses.txt` (the add-on's full license texts) is not there.

**The Mac package** (`--platform macos`, the friend's default; Orb's own build may ask for it too): the "macOS" preset, universal, ad-hoc signed, not notarized, in a `.tar.gz` with the program's executable bit set inside the app. Nobody here can run it; the record says so.



- Orb's yes, in one sentence naming desktop test builds (RL-203), recorded by the EP; then the testers' package is made on Orb's PC.
- A Windows PC and a Mac that did not build it: open each, get past the warning with the README's steps, reach the first screen. Until then those two builds are structure-checked only.
- Legal: the bundle id and app name stay placeholders until the formal title search (RL-205).

## Running the tree-editing commands by hand

`desktop-package.mjs lock`, `astc` and the text commands edit the tree they are given, so `lock` and `astc` refuse a **working checkout** (a `.git` in the root, a folder or a linked worktree's file) outside CI. An export without `.git` (`git archive HEAD | tar -x -C <dir>`) is a scratch tree wherever the script is run from, even with its own copy of the script inside it: `node <dir>/tools/desktop-package.mjs lock --root <dir>`. Before 2026-10-28 evening the guard compared the root with the folder the script lives in, which refused exactly that case.

## The Windows jobs and the Linux still (A-TOOLS-13 and spike S5, 2026-11-14)

- **`windows-bench` and `windows-still` are gone** (2026-11-25): they downloaded the zip that only the removed outside-testers path uploaded.
- **`linux-still.yml`** (spike S5, dispatch only, its own file; not one of the desktop workflows, so it never uploads the binary): exports the Linux preset of a commit, starts it under Xvfb with the Compatibility renderer on software GL, and keeps one still. The one page of what was tried, what it cost and what it shows (`docs/tools/s5-linux-still.md`) is written from its first run.
- **`windows-local`** (in `desktop-builds.yml`; the EP, 2026-11-21): makes the Windows exe **on a Windows runner** (Godot 4.7.2's Windows editor and the Windows release template, each SHA-512 checked), so no artifact crosses and nothing is uploaded (Legal RL-262), starts it, plays the same bench match through the console wrapper of the same export and compares its gameplay hash with the Linux job's (a job output, text), then starts the windowed exe on the runner's desktop and measures one still of the screen. **The still is not kept** (a kept file is an upload): the summary says whether the game stayed up for 30 s, how many distinct colours the screen had, and shows the game's first lines. Never run on a runner before: the first dispatch is its test, and the still step is the likeliest to need a fix (a hosted runner has no GPU and WARP is untested here). `tools/check-desktop-audience.mjs` holds: the job has no upload or download step.
- The hash comparison across Windows, Linux and the project's own bench is what A-TOOLS-13 asks for beside the still; the seed-only planet comparison across the two platforms stays with World's digest tool (the brief's amendment), read beside S5.

## The owner-private build on Orb's own PC: one command (A-TOOLS-01, 2026-11-14)

Legal's RL-262 says the file for Orb and Orb 2 is made on Orb's own PC with the same packaging tool, never kept by a CI run. `node tools/desktop-local-build.mjs [--commit <rev>] [--out <folder>] [--godot <exe>]` does the whole sequence for Windows (and, since 2026-11-23, Linux: see the last section), about 3 minutes, headless and at below-normal priority:

1. `git archive` of the commit into a scratch folder: **the committed files only, never your working tree**, which it does not read or change (so `write-build-info.mjs` runs on the scratch copy, never in the shared folder);
2. lock Reduce flashing on, put the version number into the export preset, the routes check (lock, bypass words, no net/, feedback target not a public issue), write build_info.json;
3. import, export "Windows Desktop" (release), then the project's bench and the **exported program's** bench: both must print the same gameplay hash;
4. pack: the program, README.txt (Orb's owner-approved notice and the line "ORB-PRIVATE: a private build for Orb and Orb 2 only ..."), NOTICES.txt, build_info.json; zip as `orb-combat-ex-ORB-PRIVATE-windows-x86_64-<commit8>.zip`;
5. unzip it somewhere new and verify the folder the way a player's PC finds it.

It stops at the first failing step and names it. It writes the zip, `<zip>.sha256.txt` and `build-record.txt` to `homework/Files/desktop/<commit8>-ORB-PRIVATE/` (git-ignored; `--out` changes it). The file moves to Orb 2 by a drive, the home network or a private message, never a public link. `--with-working-tools` is a TEST-ONLY switch (it copies the working copy of the packaging tool into the scratch folder, says so in the record and the last line, and the package is then not a build of the commit alone).

**Tried on 2026-11-14** on commit 5963d224 (main), this PC, with the working-tree packaging tool because the ORB-PRIVATE change was not committed yet: every step ok, bench hash `7b8c8aff21d1a5cb` from both programs (the same as the CI run's, 43589936940), zip 44,397,278 bytes. Not tried: a run without `--with-working-tools` (it refuses until the ORB-PRIVATE change is in the commit being built, and says so); a run of the resulting program with a window (no session opens a Godot window; the program was started headless for the bench only); Linux (the tool is Windows only today); Orb 2's PC.

## Linux in the same command, saved runs and clean records (path to Alpha 1, job 7, 2026-11-23)

- **`node tools/desktop-local-build.mjs --platform windows|linux|both`** (default `both`; the paragraph above is the Windows half). The Linux package is `orb-combat-ex-ORB-PRIVATE-linux-x86_64-<commit8>.tar.gz`: the "Linux" preset exported, README.txt, NOTICES.txt and build_info.json from the same packaging tool (`text --platform linux`, the owner notice and the ORB-PRIVATE line), packed by `tools/lib/targz.mjs` (the program 0755, the rest 0644: Windows' own tar cannot give a file an executable bit, so the archive is written by our own writer, the same bytes for the same inputs), unpacked somewhere new with the system tar, and checked by `desktop-package.mjs verify --platform linux` (files, ELF magic, pck footer, notices, lock, the private line). The record also says the program has its executable bit inside the archive.
- **What it does not do on a Windows PC: play the Linux program.** It is an ELF. The record says "NOT played on this PC" and gives the project's own bench hash for comparison; the `desktop-builds.yml` run plays the Linux binary on a Linux runner and compares its hash with the project's. On a Linux machine the same command plays it. No WSL is installed here, so no Linux program has been started from this tool.
- **`build-record.txt` is written clean:** the scratch folder is `<scratch>`, a user's folder `<user>`, the repository `<repo>` (`tools/record-paths.mjs`; CI's data job checks that no user folder path is in anything under `docs/tools`). The records of the first two Windows builds (cb8d7934 and b624340a) were cleaned with it and filed as `docs/tools/runs/<commit8>/owner-private-build-record.txt`.
- **`node tools/desktop-run-record.mjs <run id>`** saves a `desktop-builds.yml` run as a page: the jobs with results and times, the failed steps with the last lines of their log, the gameplay hash each job printed and whether they agree, the packages' sizes and SHA-256 sums as they stood on the runner, and the artifact count (0 for an owner-private run). Default file: `docs/tools/runs/<commit8>/desktop-run-<id>.md`.
- **The build number** is `tools/version.json` plus the top entry of `docs/tools/changelog.md`, added together by `node tools/version.mjs --next` in the commit that is built (the build counter is 0 until then, so a build says 0.1.0). `node tools/version.mjs --check --ready` fails until the entry has its line for players.

## The testers' menu hides the modes testers cannot use (path to Alpha 1, job 14, 2026-11-23)

`ui/data/features.json` `testers_package` (false) hides the mode rows whose `testers` is false in `ui/data/modes.json` (today the campaign and the network row; `ui/core/ui_modes.gd`; `docs/ui/menus-a1.md` section 4 said "Tools' package build sets it", and nothing did). Now: **`node tools/desktop-package.mjs testers --root <scratch tree>`** sets it (same scratch-tree guard as `lock`); `desktop-builds.yml` runs it for the `outside-testers` audience only; **`routes` and `verify` take `--testers` or `--no-testers`** and the workflow passes the one that matches the audience, so a testers' package whose flag is off (or has no row to hide), or Orb's own owner-private build with the flag on, fails the run. `verify` reads the packed `features.json` and `modes.json` from the package itself. Proven on a real Windows export of main with the edit (the packed flag read true; `--no-testers` on it fails; `routes --testers` before the edit fails); UI's `hud_check` already holds that the menu's rows follow the flag. Not changed: the rows marked "coming" (couch 2v2, horde, practice, custom planet) still show as "Coming" in the testers' menu, since their `testers` flag is true; whether testers should see an unbuilt row is UI's and Orb's call.

## The testers' words and the report channel (A2, 2026-11-25)

An outside-testers package carries its own README.txt and NOTICES.txt words from `tools/site-tester.json` (Legal RL-264, `docs/legal/tester-folder-notices.md`, held word for word by the self-test), not the site's notice. The folder also holds `WHAT-YOU-MAY-DO.txt`, Legal's permission page (`docs/legal/permission-page.md`, RL-265), which the game's licence line points to. `desktop-package.mjs text --testers` makes them and `verify --testers` reads a package against them. Two things refuse the package today, both on purpose:

1. **The words are a draft** (`"draft": true`) until Orb has seen them and the EP records the yes. Then, in one commit: set `draft` false.
2. **The report channel is not filled.** Git holds only `[REPORT CHANNEL, given with your key]`. Orb writes one line, a plain description of the private channel, in `.private/testers/report-channel.txt` (git-ignored), or `--channel-file <file>` names another. A missing line, a placeholder, two lines, a link, an invite, an address or a handle is refused.

**Where the package is made (the EP, 2026-11-25):** on Orb's PC, never by the workflow ("The testers' package, on Orb's PC", above).

## The package holds its manifest and nothing else (A2 job 4, Legal RL-320 (1), 2026-12-01)

`desktop-package.mjs verify` now refuses a package folder that holds a file beyond its manifest (`manifestOf`):

| Package | Holds |
| :--- | :--- |
| Windows, Linux | the program (`orb-combat-ex.exe` or `.x86_64`), `README.txt`, `NOTICES.txt`, `build_info.json`; for the testers' package also `WHAT-YOU-MAY-DO.txt` |
| macOS | the same text files and the app folder; inside the app, only an `override.cfg`, a script (`.gd`, `.gdc`, `.cs`), a library or program (`.dll`, `.so`, `.dylib`, `.exe`) or a second pack is refused, because the Mac export's own parts are not all listed here |

An added `override.cfg` (which makes the program load any script it names), a pack (`.pck` or `.zip`, with or without the program's own name), a script, a library or any other file is refused by name with its reason, in any case or folder. The self-test has a negative-control row for each kind, on both Windows and Linux, on the Mac app and on the testers' package. The record of a build lists the unpacked folder's files and sizes, so a hand-out can be compared with it.

**The safety switches are read back from the built program.** After each export the build reads `lock_reduce_flashing`, `capture_hook`, `testers_package` and `dev_keys` out of the program's own packed data (not the tree's file): the lock must read true, the capture hook false, the testers' flag as the audience needs, and for the testers' package the developer keys false (RL-308). A switch that differs from the tree it was exported from is refused. The record prints each value.

**The import and the exports run with their own data folders** (`playEnv`: APPDATA, LOCALAPPDATA, HOME and the XDG folders inside the scratch folder, the export templates linked in), as the bench runs already did.

### Ways the program takes files from outside the package (RL-320 (2): to check again before any public or store download)

| Way | Today |
| :--- | :--- |
| `override.cfg` beside the program | refused by `verify` |
| a pack or zip beside the program | refused by `verify` (any `.pck` or `.zip`) |
| a script, library or program added to the folder | refused by `verify` |
| a command-line word given by a person who starts the program from a terminal (`--main-pack`, `--script`, `--path`) | not a package file; the package ships no launcher; not checked |
| `user://` (settings, saves, the report logs) | the game's code loads no script from it: a search of the project's `.gd` files finds `GDScript.new()` with source text only in `net/snapshot.gd`, which the export leaves out (exclude_filter `net/*`); `OS.execute` appears in the shipped game only in `ui/core/ui_report_logs.gd`, to ask the system whether a process id is alive (`tasklist`, `kill -0`), and runs no file of the package folder or of `user://`; `OS.create_process` appears in check scripts only |
| the engine's own search for a pack named like the program | not tested here; Legal's condition (2) asks Tools to check every way before a public download |

## Feature switches in Orb's own build (2026-11-26)

`node tools/desktop-local-build.mjs --feature dev_keys=on` (repeatable, `=on` or `=off`) builds with a `ui/data/features.json` switch other than main's. Owner-private only: refused for `--audience testers`. Only the scratch copy is edited; the lock and routes checks run on the result; the record says `NOT EXACTLY MAIN` and names each switch, `build_info.json` holds them under `features`, and each is read back from the built program. `lock_reduce_flashing`, `reduce_flashing`, `capture_hook` and `testers_package` cannot be changed this way. The files go to `homework/Files/desktop/<commit8>-ORB-PRIVATE-switches/` with names ending `-switches`, so the first run keeps taking the plain build.

## Orb's trial build (2026-11-28)

    node tools/desktop-local-build.mjs --trial --feature dev_keys=on

**The developer keys are not a trial row** (since 2026-12-01): the list holds only switches meant to land on main, and the keys never will (Accessibility C15, M3). Add `--feature dev_keys=on` to Orb's own build when they are wanted; leave it out and the build has none. A testers' package takes no `--feature`, and its check refuses a program whose own data has the keys on.

Builds the owner-private pair with every switch of `tools/trial-switches.json` on (name some to turn on only those: `--trial ballistic_shots`). A trial switch is a value in a data file that is off on main and on in Orb's build; its row is added by whoever lands the switch, in the same change. After each export the rows are read out of the built program's own data: those asked for must be on, all others off, and the build fails otherwise. The record says `NOT EXACTLY MAIN`, `build_info.json` holds `trial`, and the files go to `homework/Files/desktop/<commit8>-ORB-PRIVATE-switches/`. Refused for testers. `node tools/trial-switches.mjs --list` shows the rows; `--check` (in CI) fails when a row no longer fits the tree and notes one main has turned on.

## Orb's LAN build (2026-12-11)

    node tools/desktop-local-build.mjs --lan --trial --feature dev_keys=on

Pile-On for two, one player on each PC, over the home network. The list it follows is Netcode's, `docs/net/lan-horde-build/README.md`. `--trial` and `--feature` are as above and are not required.

- **Who and where.** Orb and Orb 2 only. Windows only (`--platform` can be left out). Refused for `--audience testers` and in a CI run: a public build never packs `net/` (Legal RL-204, RL-374). The public and testers' paths are unchanged.
- **What it changes, in the scratch copy only:** the horde switch on (`data/fight/horde.json`), the planet dials on (`data/biomes/dials.json`), `lan_play` on (added to `ui/data/features.json`), and the Windows Desktop preset packs `net/` but not `net/tools/`. The routes check runs first, on the tree without these four changes (lock, bypass words, feedback target and the rest), because after them it would refuse `net/` by design.
- **What goes beside the game:** `READ-ME-FIRST.txt` and the firewall remover (the `.cmd` and the `.ps1`), the commit's own bytes. Each must match the sha1 in Netcode's README, so a changed text needs its table row changed with it. The CI self-test checks that too.
- **README.txt** carries Legal's network paragraph (`--private --net`).
- **Read back from the built program:** the three switches, `net/lan_link.gd` packed and nothing under `net/tools/`. The folder verify must report exactly four differences (the network is packed; three files are beside the game) and nothing else.
- **Where it lands:** `homework/Files/desktop/<commit8>-ORB-PRIVATE-lan-horde/`, the zip ending `-lan-horde`. Copy the same zip to both PCs: a different copy is refused when they connect.

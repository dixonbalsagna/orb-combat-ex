# Orb's private LAN horde build: the switch list and the folder's texts (Netcode, 2026-12-07)

**What this is for:** Pile-On for two, one player on each PC, over the home network, in Orb's private build.
- The EP made `fdc0ed4d-ORB-PRIVATE-lan-horde` from this list on 2026-12-07.
- Its switches were read from the packed program: horde, dials and `lan_play` on, and `net/` packed without `net/tools/`.
- Only Orb and Orb 2 play it. Public builds exclude `net/` (Legal RL-204).

## The files here

Each file's sha1 is the one the EP kept beside that build, but for `READ-ME-FIRST.txt`, whose words and sha1 have changed since (RL-510). That build's three texts beside the exe were byte for byte the packed folder's. The hashes are of the LF files, which is how git stores them. A Windows checkout with `core.autocrlf` true writes CRLF, so hash `git show HEAD:<path>`, not the checked-out file.

| File | sha1 (first 8) | What | In the build |
| :--- | :--- | :--- | :--- |
| `READ-ME-FIRST.txt` | `30773690` | the players' note. Legal passed it under RL-382 with two line changes (step 2's end, step 3's flashing sentences). Since RL-510 it carries PW-10a to PW-10d, true with or without Play online (what this is, the last sentence of WHO PLAYS, step 2, a line after step 5). Since RL-511 and RL-512 also PW-10e (its first line), PW-10a's new first sentence, and PW-10f (what happens when one PC drops), reworded by RL-558 because a Pile-On has no computer to take over. The rest of its WHO PLAYS line is RL-253's word for word | beside the exe |
| `Remove the firewall permission (afterwards).cmd` | `0417f2c6` | a double-click that runs `firewall-remove.ps1` | beside the exe |
| `firewall-remove.ps1` | `5b3fc845` | asks Windows for Yes, then deletes the firewall rules for **every** `.exe` in its folder (`netsh advfirewall firewall delete rule name=all program=<exe>`). Never run by Netcode: it changes Windows' firewall. Keep other programs out of the folder (on Orb's page, not in the note) | beside the exe |
| `README-for-the-build-folder.txt` | `f13b33e0` | Legal's three paragraphs as the LAN kit writes them (`lan_kit.mjs`'s `readmeLines`: RL-204 privacy line, RL-342 log and network paragraphs) | **not used**: see step 8 |
| `dials-on.patch` | `ad85459f` | the EP's: World's planet dials on (`data/biomes/dials.json` `enabled` true) | applied in the scratch tree |

## The switch list

Make the edits in a scratch copy of main at the build's commit, never in the repository.

| # | Where | What | Why |
| ---: | :--- | :--- | :--- |
| 1 | `render/core/main.gd` | nothing: on main since `2c8af7532` (horde-lan-pick, Rendering's lines) | Versus stays Versus. A network match is a horde run in a build with the horde switch on (`lan_match` sets `"horde"` from `UiData.horde_on()`) |
| 2 | `data/fight/horde.json` | `"enabled": true` | Simulation's switch: the Pile-On row and the horde run |
| 3 | `dials-on.patch` | `data/biomes/dials.json` `"enabled": true` | World's planet dials, as Orb's build has them |
| 4 | `ui/data/features.json` | `"lan_play": true` | `main.gd` loads `net/lan_link.gd` only with this on, off the web, and when the file is packed. The mode list then offers Play over a network |
| 5 | `export_presets.cfg`, preset "Windows Desktop" | `exclude_filter` starts `net/tools/*, ` instead of `net/*, ` | packs the network code, keeps its tools out (as `lan_kit.mjs` does) |
| 6 | `node tools/desktop-package.mjs lock --root <tree>` | `lock_reduce_flashing` true, `capture_hook` false | as every desktop build (RL-203). Network play also holds Reduce flashing on by itself (RL-362) |
| 7 | `build_info.json` | the build's stamp | LAN saves and reports name the build (A-NET-05) |
| 8 | `node tools/desktop-package.mjs text --platform windows --out <folder> --private --net` | `README.txt`, `NOTICES.txt` and `build_info.json` in the folder | **The build used this README**, the desktop package's own: the flashing notice, the AI line, how to run, and PRIVACY with Legal's privacy line, the log paragraph and (`--private --net`) the network paragraph. Not `README-for-the-build-folder.txt` |
| 9 | the folder | `READ-ME-FIRST.txt`, the `.cmd` and the `.ps1` beside the exe | Legal's network paragraph says "the note that came with the game says how to remove that permission": the note and the remover are that |
| 10 | export once | the same folder copied to both PCs | the hello compares the match key and the data: a different copy is refused with "Couldn't start: the two PCs have different game files" |

**Not these:**
- `lan_kit.mjs`: the v1 kit for a typed address. It writes the host's address into its shortcuts, and it patches lines the menu link now has.
- The public package path. Its routes check flags `lan_play` and `net/`, which is right for public builds (RL-204, RL-374).

**The firewall:** both PCs bind UDP 47101 (finding each other), and the host listens on UDP 47100 (the match). So Windows may ask on each PC the first time. "Private networks only" lets the game in only where Windows calls the home network Private, which the note's step 2 sets.

**Checked before the build** (`docs/net/runs/b8d8eeba/horde-lan-pick/`), on copies of the s482 tree with the horde switch on:
- `two_pc_check --self-test`;
- `lan_check` and `lan_cards_check`, in scratch variants whose two-fight setups name no horde and whose match ends are a horde run's end;
- `rollback_check --setup=lan`.

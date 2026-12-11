# lan-build-mode: `desktop-local-build.mjs --lan` (Tools, 2026-12-11)

The EP's brief: the queued LAN build mode, so Orb's LAN Pile-On builds come from the real tool and not from a rewritten private copy.

    node tools/desktop-local-build.mjs --lan --trial --feature dev_keys=on

`lan-build-mode.patch` (sha1 a8af4d2a, 0 CR) applies on main 7ea374ed5. Three files: `tools/desktop-local-build.mjs`, its self-test, and `docs/tools/desktop-builds.md` (a new section). No CI file changes: the self-test is already a CI step. Netcode's, the packaging tool's and the workflows' files are not touched.

## What `--lan` does

It follows rows 2 to 9 of `docs/net/lan-horde-build/README.md`, in the scratch copy only:

- Refuses (exit 2, before anything is copied) for `--audience testers`, in a CI run, with `--platform linux` or `both` (it is Windows by default), and with `--feature lan_play=...`.
- Checks the note and the firewall remover against the sha1s in Netcode's README, before the slow part.
- Lock, trial and feature switches, version and **the routes check run first, as always**. Then: horde on, planet dials on, `lan_play` on, the Windows preset packs `net/` but not `net/tools/`.
- README.txt with `--private --net`; the three kit files beside the game.
- Reads back from the built program: the three switches, `net/lan_link.gd` packed, nothing under `net/tools/`.
- The folder verify must report exactly four differences (net/ packed; three files beside the game) and nothing else.
- Files it in `<commit8>-ORB-PRIVATE-lan-horde`, the zip ending `-lan-horde`.

## Three differences from the EP's scratch tool, each stricter or clearer

| The scratch tool | `--lan` | Why |
| :--- | :--- | :--- |
| routes check not run | run on the tree before the four LAN changes | keeps the lock, bypass-word, feedback-target and other route checks; only the net/ and lan_play rules are out of its reach |
| folder verify a note | a gate: exactly the four expected failures | an extra file or a missing notice now stops the build |
| zip named `-switches` | zip named `-lan-horde` | a LAN zip and a one-PC switches zip of the same commit had the same name |

## Proof

- **Self-test:** 53 checks, 0 failed (also with `CI=true`); build-changes self-test 14 of 14. The refusals are tested on the pure function and on the real command. With the CI refusal removed, or the pack and verify checks gutted, the self-test fails (2 checks each).
- **Real build** of main 7ea374ed with `--lan --trial --feature dev_keys=on`: exit 0, record `build-record-7ea374ed-lan.txt`. Against `4007188e-ORB-PRIVATE-lan-horde` (`records-compared.txt`):
  - the same 8 files in the folder; NOTICES.txt, the three kit files byte for byte;
  - README.txt differs in the commit line only; build_info.json holds the same switches;
  - 55 record lines identical; the rest are the same steps in new words, plus the new checks.
- **Plain build unchanged:** see "Non-LAN check" below (59 of 59 record lines identical).
- Not done: nobody has played the new folder on two PCs. The LAN link itself is Netcode's and is not changed here.

One trap found on the way: a mutated copy with the CI refusal removed let the self-test's command run go on to a full build (inside my scratch clone; nothing of Orb's was touched). The self-test now passes a made-up commit to the command, so a lost refusal fails the check and can never build.

## Non-LAN check

The same commit built twice with `--platform windows --trial --feature dev_keys=on`, once with main's tool and once with the patched one: both exit 0, and all 59 step and read-back lines of the two records are identical (commit, sizes, hashes, dates and scratch paths set aside). Without `--lan` the names, folders, steps and record are as before. The testers' path was not built (it needs Orb's recorded yes); its refusal and rules are in the self-test, and every new branch is behind `--lan`, which testers refuse.

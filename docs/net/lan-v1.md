# LAN test, version 1: a match between two PCs

Netcode, 2026-11-01. **Ready, not started. It has never connected two programs, and it must not be run until Orb says so,** because the firewall step needs Orb's real yes.

## What it is

One fight on the globe (planet 7, `planetGen` 3), one player on each PC, over the native link. Or, with the 2v2 shortcuts, two fights on one globe, a player in each against the computer (`docs/net/two-v-two-lan.md`). It's a private build only.

- **`net/lan.gd`, `NetLan`:** the game's own loop steps the sim through a `NetHost`, and the local pad is the host's bot. The window's title says "Waiting for the other PC", "Connected" or what went wrong. A log (ping, step counts) goes next to the game.
  - **Either PC can start first, however long apart.** The PC that joins calls again every 3 seconds until it's answered, because ENet gives up on a single call.
  - **Each PC's pad is its own fighter's slot.** The old PC plays the second fighter, so its pad is the hub's second slot, and its rumble and a struggle's stick follow that fighter.
  - **The camera treats this PC's player as the human,** so their pane is the bigger one, as against the computer (Camera's split share, 0.7).
  - **A pad leaving can't hand a fighter to the AI** on one PC only, which would part the two PCs.
  - **`--lan-2v2`:** each PC keeps its own fight in the state between ticks, so to the game it's a 1v1 against the computer. The step puts fight 0 in place itself (Simulation's cross-fights), and after a trade the PC follows its player into the fight he's in.
- **`net/session.gd`:** `presentOut` keeps a new tick's feed and fx for the game to draw and drops a re-run's. `slotOf` maps the players to slots 0 and 2 in two fights. Off, as on main, nothing changes.
- **`net/enet_transport.gd`:** an optional filter on who may connect, and `redial`. Off, as everywhere but here, nothing changes.
- **`net/tools/lan_kit.mjs`:** makes the folder from a scratch copy. It refuses a tree with a `.git`.
- **`net/tools/lan_words.txt`:** what Orb reads first, which becomes `READ ME FIRST.txt`.

**The public builds don't change.** They exclude `net/`, and `tools/desktop-package.mjs routes` refuses otherwise (Legal RL-204). So the kit patches the game's calls into its scratch copy: `render/core/sim_host.gd` (3 edits), `render/core/main.gd` (6), the meteor trail's page word in `render/vfx/meteor.gd` (1, if it's there), and `export_presets.cfg`'s exclude becomes `net/tools/*`. It stops if a line no longer fits. It also locks Reduce flashing on, as the desktop builds do. **It fits both main and the tree Tools' stack exports for a kept build,** whose host steps through the black box's `_bb_step`.

**So `export_presets.cfg` on main must keep `net/*` out.** `tools/desktop-package.mjs routes` on the kit's patched tree fails with exactly that. Having the network code in costs about 80 KB of the 119 MB build. When LAN becomes a real feature, this needs Rendering's and Legal's proper version.

## The input wait

**On a LAN the wait is always 2 ticks (33 ms), whatever the PC's speed.** `NetDelay.choose` only raises it to shorten rollbacks it expects from the link's ping, and a LAN's ping predicts none. It can't see a slow tick. So `--lan-delay=N` sets a floor, on `Host` or `Join`. The larger proposal wins, so one PC asking is enough, and the window's title says what was agreed.

## A press and a freeze

A press lands 2 ticks later, and a frozen tick reads no input. So while the freeze lasts past the delay, `NetLan` sends the held controls only and keeps the press, as the hub already does offline. It goes once, when it can land. With two fights it reads this PC's own fight's freeze.

## After the first 2v2 together (2026-11-07)

Orb's first real 2v2 together stuttered in bursts, and for a stretch the old PC seemed to show the main PC's fight. The logs said the old PC dropped real time in heavy late-match moments (frames past the game loop's 100 ms catch-up), the main PC waited for it and then rolled back 16 to 20 ticks, and a 20-tick rollback of two fights costs about 45 ms on the main PC. So, in `net/lan.gd`:

| What | Why |
| :--- | :--- |
| A PC runs at most 8 ticks past what the other has confirmed (`LAN_AHEAD`; 20 elsewhere) | On a LAN, past 133 ms the other PC has stalled, not the link. Holding costs less than re-running 20 ticks afterwards: a rollback's worst drops from 20 ticks to 8, its mean cost from 45 ms to 19 |
| Time sync waits a frame or two at a time, deciding every 10 frames (`SYNC_MAX_WAIT`, `SYNC_EVERY`; 8 and 30 elsewhere) | Catching up is a skipped tick, not a visible hold |
| A snapshot every second predicted tick (`SAVE_EVERY`; every tick elsewhere) | A re-run tick is its step and half a save |
| Every ten seconds the log says how the frames went: the worst, those over 50 and 100 ms, the ticks the game loop dropped, the most re-run in one frame, time sync's waits, the stalls | The next test says which PC hitches, and whether it's the picture, the sim or a rollback |
| S holds this PC's fight before every tick, through a pause, and at the end of every frame (`view()`, which the kit's `SimHost.advance` calls). Every change of the view, and S ever found holding another fight at the start of a tick, gets a line in the log with the tick and why | A pause's rollback re-runs ticks, and a step leaves fight 0 in S: until now a PC paused while the other's late inputs arrived showed fight 0. The log will say if anything else ever does |
| A PC whose player is out shows his partner's fight 2 sim ticks after the tick on which his fight's KO clock first reads 1.8 (`PARTNER_AT`, from Camera's `CamParams.WRECK_AT` in the game, and `PARTNER_TICKS`). That clock runs slowed through the KO's slow motion | The camera's KO close-up plays out on his own fight first (Camera's rule) |

None of it changes what the sim does or the packets: only when a PC waits, what a rollback costs and what it shows.

**The link hardened (the audit's CD-10, finding F-10).** The other PC could freeze or exhaust this one, and a gone PC froze the match:

| What | Where |
| :--- | :--- |
| A peer asking for an input wait past 8 ticks fails the handshake: the title says "Couldn't start" and why (the wait sizes the session's first inputs) | `NetHandshake.MAX_DELAY` |
| Play again and leave (step 5): "again" and "bye" go between the PCs each frame while they matter. When both have pressed Play again, each builds the next match from a seed both derive from the last (a joiner that adopts takes the host's offer again) on a new handshake of the next round over the same link; hellos carry their round, so one from the match before is told apart, and a PC whose "again" was lost starts on the other's next-round hello. The warning isn't repeated (RL-343). A bye shows friend_left; mid-match the computer takes that side at once. States: over_waiting, friend_wants_rematch, friend_left. **An end can be a guess** (2026-12-13, `docs/net/own-ending.md`): a press still on its way from the other PC can undo it. "Again" is sent, the next match starts and the match is saved as over only once every input up to the end is here (`NetSession.overFinal`), so the other PC never hears of a wrong one. If the end is undone, so is the Play again pressed on it, and UI hears the state again | `NetLan.play_again`, `leave`, `NetHandshake.round` |
| The match-over card: fresh ground and changing fighter (the alpha, 26 December; Orb's two asks, `docs/design/the-rematch.md`). UI calls `set_fighter(id)` and, on the host, `set_ground(word)` as the card moves, and `play_again(ground)` as ready. Ground words: `new` (a new seed and planet, as before), `fresh` (the last start again, made whole), `kept` (not built: plays as `fresh`). Only the host's counts. While the match is over, each PC that has set something tells the other ("card", numbered so a late one is dropped), so the friend reads `ground()` and the host `friend_fighter()` before either presses; the states over_waiting, friend_wants_rematch and off then carry `friend` and `ground`, and `friend_ready()` says the other has pressed. The press is the last word: "again" (and the next round's hello, for a PC whose "again" was lost) carries the choice, so each PC has both before it builds. A pick is checked against the roster's two (`NetLan.pickable`). While two players can't share a fighter, the one who changed to the other's gets it and the other takes theirs: "starting" carries `swapped`. A card that sets nothing sends nothing new, and `play_again()` behaves as before. Saved files: beside the game, and on a Mac in the game's own data folder (`saved_dir()`). |
| Finding a game by its code (step 4, `NetDiscovery`): a joiner asks the home network once a second; a hosting PC that waits for its one friend answers with its four-letter code (its address's last number and a check: any one letter typed wrong is refused). An answer is listed only if well formed, of this protocol, from the same /24, and its code is its sender's address. `host()`, `find()`, `join(code)`, `poll()`. The code is on screen only, never in the LAN log (RL-338). The UDP link runs in the game and CI only (`discovery_check`) | `NetDiscovery`, `NetDiscoveryUdp` |
| No address and no code in any log or file (RL-338), the engine's own lines included. The ENet link's failure texts name the port only. In CI (net-4), each ENet peer of `enet_check` writes its own Godot log beside its out file, `discovery_check` provokes the two failures a player's PC can meet (the discovery port and the game's port already taken), and `addr_check` then reads the peers' logs and out files and Godot's own last logs, and fails on an IPv4 address, the IPv6 loopback, a link-local or unique-local IPv6 address, or the join code of either loopback address used. It prints the file and line of a find, never the text; its control plants documentation addresses (RFC 5737) and checks the codes in memory only | `addr_check` (CI), `NetEnetTransport` |
| Every status as a state for UI's cards and edge line (UI's `net_state`, `docs/ui/lan-cards.md` section 8): host_waiting, host_ready, join_calling, join_warning (the joining PC holds its hello until its player has read the warning, `accept_warning()`), join_ready, starting, silent (nothing for 3 s), back, gone, paused_by_friend, out_of_step (with whether the report saved), failed (version, files, world, slow, port, no_answer). The LAN log has each one's name, never a code or the match. The kit's title stays as it is | `NetLan.netState`, `onNetState` |
| UI's cards on the link (section 8a of `docs/ui/lan-cards.md`). `NetLanLink` is the one object the HUD is given; the game makes it only in a build that packs the network and switches it on (`features.json` `lan_play`), never on the web, and names no net class itself, so a public build's row says Coming. Host builds the match from the menu's choices; Join lists, calls, builds the host's match from its offer (`join_building`, the planet loading over frames), then the warning. The game's ticks go through the link from the frame its match is built, so none runs before the friend's. A rematch is built the same way. After `cancel()` or `leave()` the stream says off, never starting. This PC's home-network address is found here, never from a virtual, VPN or ZeroTier adapter, and kept in memory only. The LAN log goes in the saved folder, which the one-press report zip carries, so a failure before a match is in the zip. No match starts on a PC whose Reduce flashing isn't locked on (Legal RL-362; UI holds it on from Play over a network, and `mayPlayFn` is the link's backstop: the handshake sends no hello and agrees to nothing). `lan_cards_check` drives UI's real HUD from two links' states | `NetLanLink`, `NetLan.pump`, `buildingFn`, `mayPlayFn` |
| Held at the cards (Orb's LAN test of fdc0ed4d, 2026-12-10). UI's start menu and pause menu hold the sim, so a host on its waiting card ran no tick, and its link opened only on a tick: nothing listened on the port, and every join failed no_answer. A host now opens its link from the menus' frame as soon as its match is built, without running a tick; a port that won't open is "port" on its card. Before its match's first tick, a held PC keeps the link and the hello going and says nothing about a pause, and a pause heard then doesn't count, so two PCs held at their cards both start, and so do two held at their match-over cards for Play again. `lan_cards_check`'s held rows hold each stand-in game as main.gd does; their controls put back each half of the old behaviour | `NetLan._listen`, `NetLan.idle`, `NetLan.begun` |
| The build's progress on the cards (Orb's LAN test of d0e047ef, 2026-12-20: a big planet looked hung at "Getting ready"). While a joiner builds the host's match it says how far it has got, once a second (`{hs: "building", p}`, 0 to 100, then 100 once built). The joiner's building card, the host's waiting card (its own build) and the host's "friend is here" card show the percent in steps of 5. The host's card keeps the friend's percent for 6 s after the last word of it, since a joiner's frame can last a few seconds (a medium planet's load step). The game says how far its build is (`main.gd` `lan_build_progress`); a game that can't say shows the words as before. An older peer ignores the packet, so PROTO stays. The LAN log names each state once, not each step. **The hang itself** was a link lost before the match: ENet drops a peer that doesn't service its link for about 5 s by default, the old PC's big-planet build ends in one long frame, and before a match a closed link was never reported, so both cards said "getting ready" for ever while the joiner's calls again were turned away. Now ENet's limits are three minutes at least and five at most (World: a big planet's match start is one blocking call, 12 s on the main PC and several times that on the old one) (`NetEnetTransport.PEER_TIMEOUT`; mid-match the 8 s `DROP_MS` still applies), and a link that closes before the match, after the friend was heard, is a card on both PCs ("failed", "lost"), with no more calls. `lan_cards_check`'s build-progress and lost rows play it; `enet_check --join-stall` and its `--stall-control` prove the limits (CI only) | `NetHandshake.building`, `theirBuilding`; `NetLan.buildProgressFn`, `lost`, `_checkLost`; `NetLanLink`; `NetEnetTransport.PEER_TIMEOUT` |
| Pile-On for two with Orb's trial switches (2026-12-11), as Orb's build plays it over the network. The host offers the LAN setup with the trial's keys and the horde on, and the joiner adopts it. Two people's seats are played by the checks' bots, with every trial switch on, the kept target, the roof send, the pack landing and the fall flight too. On lan and p120, both PCs play at least 1,200 ticks and agree at every checkpoint. Kept-target changes, ballistic shots, roof sends into a house, felled bodies' landings and felled bodies flying on outside their places happen, and on p120 a flying body crosses a rollback. A PC whose build has the roof send, the pack landing or the fall flight off is refused at the hello ("files"). With any of the five off on one PC alone while the match runs, the PCs are found out of step. `rollback_check --setup=pileon` plays the same match against a straight run | `lan_check`'s Pile-On rows, `NetTrial.pileOnSetup`, `NetTrial.apply(on, true)` |
| The two PCs stop agreeing: each saves a report by itself, marked "desync" with the tick, and the title says "A report was saved." only if it was (the folder README's network paragraph says a report is saved by itself, Legal RL-342) | `NetLan._onOutOfStep` |
| Two PCs that built different worlds (a cache that differs by what was played before) refuse each other at the start: the title says "Couldn't start: the two PCs built different worlds. Close both games and try again.", and the LAN log says which part (the ground, the towns or the match) with both PCs' worlds | `NetWorld`, `NetHandshake.DIFFERENT_WORLDS` |
| Every game packet is checked before anything in it is used: its fields of the right kinds, at most 128 inputs from a tick no more than 240 past this PC's frame, takeovers of a real slot at a tick not already final, at most 16 checkpoints. One that fails is dropped whole and counted | `NetHost.valid`, `rejected` |
| When the link closes, or nothing comes from the other PC for 8 s, the computer plays its seat from the next untaken tick (`NetSession.dropSlot`) and the match goes on. The title says "The other PC has gone: the computer plays its fighter", the log gets a line, and the game shows a banner, THE OTHER PC HAS GONE, then THE COMPUTER PLAYS ITS FIGHTER, now and again for 15 s. In a Pile-On the director empties that seat instead, so the fighter leaves the field: the title and the log say "you play on alone" and the banner YOU PLAY ON ALONE | `NetLan._checkDrop`, `_notice` |
| With two fights, a takeover hands over the player's body where it is now (slot 2 for the old PC's player), not the session's index | `NetSession._switch` |

`lan_check` plays a hostile second PC through the codec (a hello asking for 100,000 ticks, one packet handing slot 200 to the AI, a flood of inputs far ahead) and a gone one, with a negative control for each. Before any internet play: encryption (ENet DTLS) and a security review (CD-10, not in this).

**The energy model (Sunday's play-test, 2026-11-08).** Only the page turned the energy model on, through its setup word, so the LAN round played the old launches and flight. NetLan's three setups (`SETUP`, `SETUP2`, `SETUP2X`) now carry `"power": true`, the page's `"travel": 1.5` and `"dash": true` (Simulation's power-dash: the dash at any range; a sim without it ignores the word); the data stays off. Both PCs read the same setup and the match key holds it. `rollback_check` and `desync_check` gain a `lan` setup (the 1v1 exactly), and their `fights2` and `together` setups are NetLan's own, so they play it too.

**The slip's brake (2026-11-09).** The three setups also carry `"slip": true` (Simulation's dash-slip: an LT let go before tick 6 of the dash eases to the slip's speed; it needs the dash on, and a sim without it ignores the word). The brake's state is in the desync digest (Simulation's grant to `net/desync.gd`). Controls' `dashHandover`, which the brake needs to do its job, is not a setup word: it is `switches.dashHandover` in `data/input/timing.json`, which each PC's pad layout reads when it turns the pad into the intent it sends. The LAN folder is built from the page's own tree, so it has the page's value. The intent's dash bit is what goes over the wire, so the two PCs can't drift on it (the folder is the same on both anyway). `lan_check`'s setup row reads the slip with the model and the dash, and a setup with `"slip": false` is caught (its control).

## Saved matches and reports (2026-11-08, after Orb's lost seed-77 match)

Each PC saves the match as `lan-<commit8>-<main|old>-<yyyymmdd-hhmmss>-<reason>.json` in `saved\` beside the game (the build's commit in the name, so files from different builds never mix): at "The match is over", on entering each pause, when the window closes (the kit's hook in `main.gd`), and on a report (F9, or View + RB on a pad, or UI's panel calling `NetLan.report(tag, note)`). `--lan-save=DIR` moves the folder; `--lan-save-at=T` saves once at tick T (tests).

| Field | What it holds |
| :--- | :--- |
| `kind`, `pc`, `slot`, `mode`, `build`, `reason`, `savedAt`, `tick` | `orb-lan-match`; main or old; the player's starting slot; 1v1, 2v2 or 2v2-together; the exe's `build_info.json`; over, pause, quit, report or test; the local time; the session's frame |
| `marks` | every report this match: `{tick, kind: "report", tag, note, at}`, as the page's black box marks |
| `frames` | `slow`: [tick, ms] of every frame over 50 ms; `rollbacks`: [frame, depth] of every rollback |
| `net` | delay, rollbacks, deepest, checks matched, round trip, packets dropped by the checks, the tick a gone PC's seat went to the computer |
| `replay` | SimReplay (`meridian-replay`, v4): every player's confirmed inputs to `finalTo`, the toggles (a dropped seat on its sim slot), SimHash's gameplay hash at each final checkpoint (every 60 ticks; `NetSession.hashChecks`), and the final hash when the confirmed tick is the present (on a LAN, most of the time) |

It plays back through the project's own replay path: `node tools/preview/blackbox-verify.mjs <file> --tree <the LAN folder>\tree` (the folder's own tree; see the build's stamp below). `lan_check` proves both PCs' files play back (1v1, 2v2 together, a dropped seat), with negative controls for a changed input and a toggle on the wrong body.

**The checkpoint hashes leave the frame (2026-11-14).** A saved match's replay checkpoints are SimHash's gameplay hash every 60 ticks. SimHash walks every column of the planet (about 25 ms at medium, four times the columns at huge), and the session used to run it in the frame, on every run of a checkpoint tick, so a LAN match could hitch once a second and again in a rollback that re-ran one. Now the session hashes each checkpoint once, when it becomes final, from the copy the checkpoint already holds, on a worker thread (`NetSession._hashLater`); a saved file waits for any job still running (`hashesDone`). The values and their order are the same: `lan_check` plays the same match both ways and finds both PCs' replays byte for byte the same, with none of the hashes on the game's thread, and a control that hashes the present state instead is caught.

**Where the HUD says reports go (UI's S-04, 2026-11-20).** On a desktop build UI's HUD names the folder the recorder writes (`user://reports`). The LAN kit sets `ui_hud.report_lan = true` with its report hook, so a LAN game says "Saved reports go in the 'saved' folder beside the game.", and it writes the HUD's sentence into the LAN log at the match's start (`report where: ...`). The kit's rows check that line. `--lan-no-report-lan` (tests only) leaves the flag off: the control, which shows the desktop folder.

**The build's stamp (A-NET-05, 2026-11-14).** Each LAN folder's game names its build once, in `res://build_info.json`, the file `SimReplay.buildId()` reads. The kit writes it in the shape of Tools' page stamp: `{commit (7), date (the commit's), stack, lan: true, built (the kit's own UTC time), id}`. The id is the page's own (`<commit8>-<cache key 8>`): the kit changes only render and UI files, so the sim, data and net a replay runs on are the page's, and a LAN save plays on the page (Tools' LAN report clips) and on its kept tree too (the stand-in's B1 review, finding 1). `built` tells one LAN folder from another. Both PCs, running the same folder, share the stamp. A saved file's `build` is that stamp and its replay's `build` is the id; the file name keeps the commit's first 8 from the id. The kit writes the same stamp into the folder's `tree/` (the game's sim, data, net, project and class cache as exported, read-only), so a saved match plays back there. Anywhere else (another build, a dev tree) it is refused as another build's before its first tick, with both ids, the same reason a solo replay gets; UI writes the sentence. `--build` is needed only for a tree with no page stamp. `lan_check` loads a foreign LAN save from disk and checks the refusal, with a control that leaves the build check out.

## Making the folder

```
node net/tools/lan_kit.mjs --tree=SCRATCH_COPY --out=FOLDER --godot=PATH\Godot_v4.7.2-stable_win64_console.exe --host-ip=192.168.1.20
```

Build it on the main PC, with that PC's own home-network address: the kit stops if the address isn't the PC's own. `192.168.1.20` is only an example; no real address is written in this repository.

**From a kept build:** the kept folder holds only `sim/`, `data/`, `net/` and `project.godot`. So the whole tree is made again with Tools' own stack code, with no Godot, from the kept commit. Then two checks show it's the build Orb played: those four parts byte for byte against the kept `tree/`, and every file in the folder's game against the kept page's `index.pck`, by the MD5 each package stores per file. Both scripts are kept in Netcode's scratch.

| File | What it does | Where |
| :--- | :--- | :--- |
| `READ ME FIRST.txt` | The steps | |
| `Allow through the firewall (main PC, once).cmd` | Adds one inbound rule, after Windows' one approval box: this game, UDP 47100, addresses in the host's /24 only, so ZeroTier members can't reach it | Main PC |
| `Host (main PC).cmd` | Starts the game, listening on that one address | Main PC |
| `Host with a longer wait (main PC).cmd` | The same, with `--lan-delay=3`, so Orb can compare by playing | Main PC |
| `Join (old PC).cmd` | Starts the game and calls the main PC. It asks for nothing | Old PC |
| `Host 2v2 (main PC).cmd`, `Join 2v2 (old PC).cmd` | Two fights, one on each PC, each against the computer | Each PC |
| `Host 2v2 together (main PC).cmd`, `Join 2v2 together (old PC).cmd` | The same, a team: hits across the fights and Encounter's blows from outside on, the partner's fight not drawn. Both PCs must use them | Each PC |
| `Remove the firewall rule (main PC, afterwards).cmd` | Takes the rule away, and any Windows added | Main PC |

## The folder of 2026-11-01, from the kept build 3d997381

**Same commit, the same 92 parks.** `sim/`, `data/`, `net/` and `project.godot` are byte for byte the kept tree's, but for the `.uid` files an import makes. Of the 1,287 files in the game's package, 1,268 have the kept page's MD5. The 19 that differ:

- **The kit's own:** `main`, `sim_host` and `meteor`, the three `net/` scripts, `build_info.json`, `features.json` (the lock), and the exported scenes and caches that follow from them.
- **UI's work since the page was made:** `ui_event_hub`, `ui_hints` and `terms.json`, saved between 23:10 and 23:18, after the page's 22:48. The wording changes ("LOST HIM" becomes "LOST SIGHT", a line under the brink), and the new hints sit behind UI's own switches. The stack takes UI's files from its working tree, so they can't be had as they were.
- **One Camera test file,** not part of play.

## Proof, and what's missing

No socket was opened, no firewall script was run, and `enet_check` wasn't run.

| Test | Result |
| :--- | :--- |
| Net checks on the stacked tree, every page switch on | `rollback_check` field, right stick, field with right stick and four fighters; `desync_check` field; `swing_check`; `two_pc_check`; `lan_check`: all pass. `word_check` fails one row, "off", because the page's switches are on. Not a LAN risk, as the stick is on |
| `lan_check`, two `NetLan`s over the loopback's links, a 12-tick freeze every 97 ticks, on lan and p120, one fight and two | Every press went exactly once (52 of 52 a peer). At most 2 landed on a frozen tick. No desync. Two fights: each PC's state holds its own fight between ticks, and each player's fighter acts |
| `lan_check --negative-control` | With the freeze rule off, 14 presses landed on frozen ticks. With output cleared, no fx reached the game. Two fights run with a PC's own fight in place: the checks part. No map of players to slots: the second player's fighter never acts. All caught |
| `rollback_check --setup=fights2` (players in slots 0 and 2), with the right stick | 6 sessions, 7,200 hash comparisons, 0 failures. Negative control 4 of 4 |
| `swing_check`'s apart rows | A late input crossed the line where turns rest 3 times on far, and the peers still equal the straight run. A body moved on one peer only parts them |
| **The kept build's folder, its game run headless** (`--lan-loop`, the other PC simulated in-process, no socket), as the main PC and as the old PC | lan: 0 rollbacks, every check matched. p120: hundreds of rollbacks, deepest 7, every check matched. No script errors |
| Both firewall scripts | They parse. **Never run** |
| `enet_check --late-host=40000` (the old PC started 40 s first) | Written for CI. **Never run here** |

**Not proven, and only Orb's first try can show these:**

1. **Whether the rule stops Windows' own box.** If the box appears anyway, the words say to click Allow access.
2. **The real link between two programs with `NetLan`.** `enet_check` covers the same transport with bots, in CI, on 127.0.0.1.
3. **The start menu, the warning and the pads in a real window.** Headless runs skip the menu, and nothing here has drawn a window.
4. **That calling again works over a real link.** It's written for CI and hasn't run there yet.

The two processors already agree: Performance's old PC test ran Netcode's two-PC check on both (`docs/perf/oldpc-result-2026-11-01.md`).

**Known rough edges, all in the words:** one match only, no rematch; a pause holds the other PC, which says so, and the link stays up; a lost link just stops. In 2v2 the other fight isn't drawn; together, it can still reach you. The first try's log gives real ping and rollback numbers.

## Legal's terms (RL-230, RL-241, RL-249, RL-253)

**Orb and Orb 2, one on each PC (RL-253).** Orb 2, the old PC's player, stands where Orb stands for private builds and tests, on Orb's ruling; no real name is recorded anywhere. Each reads the flashing-effects warning on their own PC, either may stop at any moment, and any report of a symptom stops the tests and goes to Legal through the EP. A third person is a new name for Legal.

| Term | Where it's met |
| :--- | :--- |
| The warning before play on both PCs, not bypassed | The game's own start menu carries it, and the shortcuts pass no skip word. `--lan-loop` skips the menu only with no window. Asked of the game's own rule on the kit's tree, for all three shortcuts: locked, no bypass, the warning shows. **Nobody has seen it in a window** |
| Reduce flashing locked on | `desktop-package lock`, and the kit stops if the flag isn't on or the capture hook is |
| Orb and Orb 2, one on each PC, nobody else in either room (RL-253) | The WHO PLAYS line, verbatim, and the kit stops if it isn't |
| Each reads the warning on their own PC and either may stop (RL-253 (2), (3)) | Step 5 of the words |
| RL-241's sentence for two fights | In WHO PLAYS. The kit stops without it, and the 2v2 shortcuts go in only with it |
| RL-249's sentence for 2v2 together, the partner's fight not drawn | In WHO PLAYS. The kit stops without it. The together shortcuts don't pass `--others` |
| RL-249: the beam warning from the other fight (`beam_warn`) steady, thin, a 6-tick ramp (RL-227) | UI's and VFX's: the edge alert that shows it |
| Home network only, the /24 filter, no ZeroTier | The kit stops unless the address is this PC's own, on a real adapter. The rule allows that /24 only, and the host also refuses any other address itself (`NetEnetTransport.allowPrefix`). **The filter's rule is tested, but not over a real link** |
| The firewall rule removed afterwards | Step 8, "do this every time" |
| Nothing recorded or shared, the kit and address stay on Orb's PCs | The WHO PLAYS line and step 3. The logs hold no address or PC name, and handing them over is Orb's choice |
| Private preview, never the public pin | Built only by this kit, and the public builds' guard refuses it |
| No flash number from it counts | It reads none. **When either PC draws the other fight, RL-241 wants both fights' light counted together on one screen, and the 2v2 flash clips run, before anyone but Orb sees it** |
| The words say the game opens a link | The first line, and the kit stops if it's gone |
| RL-204's privacy line stays out | The kit stops if the words hold it. The kit copies no README from the public package |

# inset-cues: what's left before the partner inset is on in Orb's copy (Camera, 2026-12-21)

> **SHELVED, 2026-12-21. Don't land any of this.** Orb: "i'm not sure a picture in picture is necessary, as long as the camera snaps responsively and appropriately" (docs/ep/vision.md). Kept for reference: the partner inset, the strip you call up, and all four patches. Its last changes were never run. The swinging ring replaces it (docs/camera/ring-snap.md).

For the EP. Orb asked for it on 20 December, to show off a partner's big hits. Everything here stays behind `partnerInset`, which is off. All four patches apply on 2d8cf615f, with or without `building-meet`.

## The answer

**On a network it couldn't have shown a big hit at all.** Orb and Orb 2 play over a network, and there the only show-off it knew, a slam, never opened. This park fixes that and adds the other big hits. After it, what's left is one trial row and the look checks.

| | What was wrong | Now |
| :--- | :--- | :--- |
| **Slams, online** | The network's record of a slam left out who did it | Netcode's grant adds it, and the inset opens |
| **When it opens online** | With no record that frame, the inset fell back to this PC's guess of the match | It reads only what both PCs agree on |
| **Other big hits** | Never counted | Six new rows, below |
| **Nothing called it** | The game never handed it the records, its sound, its setting or its name plate | Rendering's grant, 7 lines in `main.gd` |

## The new rows (Game Design's §8 scores)

| Your partner | Score |
| :--- | :--- |
| Breaks 5 or more with one stage-6 beam or the signature | 4, awesome |
| Breaks a body with a level-3 blow | 3, awesome |
| Sends a body through a building, or into its face | 3, awesome |
| Lands a level-3 charged blow (one a guard takes doesn't count) | 2, show-off |
| Lands a level-2 charged blow | 1, show-off |
| Breaks a body with a heavy | 1, show-off |

Co-op's pay-off (2, show-off) waits for co-op's cues.

## Added later the same evening: the strip you call, and two fixes (no Godot has run these)

The EP asked for them on paper, to be checked with the rest after the next copy.

| | Before | Now |
| :--- | :--- | :--- |
| **Reduce flashing on (the default)** | A frozen picture. My mistake: Game Design's §8 says live | Live |
| **Reduced motion, or Panel cut-ins Still** | A still, up for 1.5 to 5 s | A still for at least 3 s, and none opens within a second of the last |
| **Panel cut-ins Off** | It still opened | No strip, as §8 says |
| **You tap Up in a network match** | Nothing | The strip opens on your partner for 3 s, with a wider shot. A tap while one is open keeps it 3 s longer. A stakes moment takes it over |
| **The press can't open it** | | `inset_call` says why, for UI's words |
| **Your partner turns round** | The shot jumped to the other side of them | It keeps the side it opened on. That only mattered once the strip was live |
| **A bigger moment replaces a running strip** | It could change bands | It keeps its place |

A call starts none of the waits, so the moments still come when they're due. It's never over a fighter of your fight, nor during your own big moment. Who does the rest: `docs/camera/partner-inset-plan.md`, "The strip you call up".

**The readings below are from before these changes** and will be taken again.

## How often it opens

Two scripted players, 2 minutes, Orb's state, Reduce flashing on. The scripted players never charge or fire a beam, so only slams, heavies and stakes can show here.

| | Player one | Player two |
| :--- | ---: | ---: |
| As the records arrive over a network, 3 ticks late | 2.5 a minute | 3.0 a minute |
| The same, with player two hurt so the danger rows happen | 3.5 a minute | 3.0 a minute |

Game Design's aim is 2 to 4 a minute. In every run it was over a fighter of your own fight for 0 ticks, inside a wait 0 times, on a moment already in your picture 0 times, and open in local split play 0 times.

**The level-3, level-2, beam and wall rows have never fired in a test.** They need a scripted player who charges, or a real match.

## What's left, in order

| # | What | Who | Size |
| ---: | :--- | :--- | :--- |
| 1 | Read and land the four patches here | Netcode, Rendering, Tools | A read each |
| 2 | The trial row `partner_inset` (parked, `docs/tools/pending/partner-inset-row`), with Netcode's `NOT_SIM` entry | Tools | Parked |
| 3 | `inset-no-swing` (parked): How to play stops promising the swing to your partner, which isn't built | UI | Parked. No Godot has run it |
| 4 | The look gate: stills beside the reference in both flash modes, then the flash reading. `grant-flash-capture` gives the capture page a `seat=` word, so a clip shows one player's own picture | Camera | One browser capture at a time, about an hour of machine time |
| 5 | Frame time with the strip open. It costs about what a full second pane does, since the strip is only smaller on the card (`docs/camera/second-pane-cost.md`) | Performance | A quiet window |
| 6 | Whether it can be read without the sound, and with Reduce flashing on | Accessibility | A read |

**Not needed first:** the ring swing and holding Up to look at your partner (§9.7). They wait on Simulation, and `inset-no-swing` keeps the game from mentioning them.

## The patches

| Patch | Files | Owner |
| :--- | :--- | :--- |
| `inset-cues.patch` | `render/camera/split_rig.gd`, `split_view.gd`, `camera_params.gd`, `tests/partner_inset_read.gd` | Camera |
| `grant-netcode.patch` | `net/moments.gd`: keeps `horde_blow` and `building_hit`, and a cue's `attacker`, `cause`, `stage`, `weight`. Records only, nothing hashed | Netcode |
| `grant-rendering.patch` | `render/core/main.gd` | Rendering |
| `grant-flash-capture.patch` | `render/tools/flash_capture.gd`: `seat=0` or `1` | Rendering or Tools |

`inset-cues` needs `grant-netcode` and `grant-rendering` to show anything. The inset also needs a match over a network: with both players at one PC, the partner is already on the screen.

# Sound on the desktop builds (Audio and Music, 2026-11-25; A-AUDIO-04)

Describes main from `7bfbfe6a` (`friends-sound.md`). **Nobody has listened to any of it.**

## The settings

| Setting | Value | What it does |
| :--- | :--- | :--- |
| `project.godot` `audio/general/default_playback_type.web` | `0` (Stream) | **Web only.** Godot's web default is "Sample" playback, which read silent on this project's build and skips the bus effects. `0` mixes in the engine instead. |
| The same setting for desktop | not set | A desktop build already mixes in the engine (Stream). **Nothing to add.** |
| Driver, mix rate, latency | not set | Godot's defaults: 44.1 kHz; WASAPI on Windows; on Linux PulseAudio (which PipeWire serves, as on a Steam Deck) with ALSA as the fallback. **Nothing to set for Linux** on current evidence; a Deck is the first real test of that. |
| The page player (`audio/audio_web.gd`) | web only | The browser plays the one-shots itself. A desktop build never uses it: every sound goes through Godot's mixer, its buses and the master limiter. |
| Master limiter | `audio/data/mix.json` `master_limiter` | -6 / -1 dB (below). |

No change to `project.godot` is asked for.

## The overdrive, and the fix

Godot's old `AudioEffectLimiter`, as set up until now (threshold -6, ceiling -1), **lifted everything by 5 dB and then flattened whatever went over**. Test tone through it, headless:

| Tone in | Old: peak out, shape | New: peak out, shape |
| ---: | :--- | :--- |
| -18 dB | -13.0, clean | -13.0, clean |
| -6 dB | -1.0, slightly flattened | -1.0, clean |
| -1 dB | -1.0, badly flattened | -1.0, clean |
| +4 dB and over | -1.0, close to a square wave | -1.0, clean |

(`docs/audio/runs/friends-sound/limiter-old-vs-new.txt`.) So every loud moment on desktop (and in the web build's looped sounds) was distorted. In three seeded matches played through the real voices, the sum before the limiter peaked at +1.3, -1.7 and -4.7 dBFS, and 0.02 to 0.15% of the sounding samples were over -6 dB: the biggest hits, craters and beams (`pre-limiter-levels.txt`; the figures move a little run to run, as it plays in real time). **It is a likely cause of the crackle Orb heard on 9 November, not a proven one** (that build and machine are not recorded).

The fix: Godot's look-ahead limiter (`AudioEffectHardLimiter`) with the same two numbers. Everything under -6 dB comes out at **exactly the same level as before**; what is over is turned down smoothly instead of squared. No data shape changed.

## The proof that a build makes sound

`audio/audio_proof.gd` plays a fixed list (a light hit, a heavy hit, a crater, a blast, a grunt, a building hit, a collapse, a menu confirm, nine loud sounds at once, the wind) through the game's own voices and buses, records what the Master bus puts out, and checks: not silent, not clipped, under the ceiling, the expected length; and that the limiter keeps a tone's shape.

```
godot --headless --path . --script res://audio/audio_proof_main.gd     # from the project
orb-combat-ex.x86_64 --headless -- --audio-proof                       # the Linux program
orb-combat-ex.console.exe --headless -- --audio-proof                  # the Windows program
```

An official release program takes no `--script` and no scene path ("compiled without support for path overrides"), so the second form uses the `--audio-proof` argument in `render/core/boot_entry.gd`.

**Results (this PC):** a Windows release export passed all 14 lines (`docs/audio/runs/friends-sound/`). **CI:** the exported Linux and Windows programs of `7bfbfe6a` both passed, with identical peaks and lengths (Desktop builds run 45767037480; `docs/audio/runs/7bfbfe6a/`).

**What it covers now (2026-12-01).** Section 0 opens the audio bus: each of the mix's seven buses exists, the hard limiter is on the Master bus, and the engine's mixer runs (driver and rate, printed). Section 3, after the base set, plays the newer sets **switched on for the proof only**: the brawl pass's guard, double and launch sounds, the beam trial's count and the distant impact (the near and far ways, and "ended in sight with nothing down is not played"), and the music's menu and fight loops out of the Music bus, so a build that has lost their data or their placeholder tracks fails. Same pass rules as the rest: not silent, not clipped, under the ceiling, about the right length. 27 lines.

| Where it runs | What | When |
| :--- | :--- | :--- |
| `ci.yml` job godot-audio-vfx | the editor build on a Linux runner (`audio_proof_main.gd`) | every push |
| `desktop-builds.yml`, Linux job | the **exported Linux program** (`-- --audio-proof`) | when the workflow is started by hand |
| `desktop-builds.yml`, Windows job | the **exported Windows program** (`orb-combat-ex.console.exe -- --audio-proof`) | when the workflow is started by hand |

**Result of 2026-12-01 (this PC, a Windows release export of main `eed10810` plus the proof change):** all 27 lines passed, the music's tracks among them (`runs/eed10810-proof/windows-exported-proof.txt`). 
**Result of 2026-12-02 (CI, main `84788a7c`, Desktop builds run 46830754863):** the **exported Linux program** passed all 27 lines (`runs/84788a7c/linux-exported-proof.txt`). The same run then failed at a later step that is not sound (the forced-crash check's report size), so its Windows job was skipped: **the exported Windows program has the new lines proved on this PC only**, not on a runner. (The Windows job starts only when the Linux job passes.)

**Result of 2026-12-02, second run (CI, main `dccecb86`, Desktop builds run 46842554818, the whole run passed):** the **exported Linux program and the exported Windows program, each on its own runner,** passed all 27 lines (`runs/dccecb86/`). That closes the gap above: both desktop programs are proved to open the audio buses and play the base set, the newer sets and the music out of their own mixer. Still not proved by anything headless: that a given machine's speakers play it, and the Steam Deck. **A-AUDIO-04: met** for what a headless check can show on Windows and Linux (the EP, 2026-12-02); the Deck's first look is still to come.

**What it does not prove:** headless uses the engine's dummy audio driver. The program, its data and its mixer are proved; **that a given machine's speakers play it is not**. The nearest checks for that are Orb's listening pass (Windows) and the friends' Deck questions (`docs/audio/listening-sheet.md`).

## The Steam Deck: first look at sound

The Deck is Linux with PipeWire, so it takes the Linux program's path (PulseAudio, served by PipeWire). **Nothing about it is proved yet**: no headless run can say that a Deck's speakers, headphone jack or Bluetooth play it. The rows below go into the Deck first look (`docs/perf/deck-bench-first-look.md`, after run 1: they need the game played by hand, not the bench), and the friends' Deck questions on `listening-sheet.md` stay as they are.

| # | Do | Look for | Yes / No |
| --: | :-- | :-- | :-- |
| S1 | Start the game, choose Against the computer, and listen through the Deck's own speakers for a minute. | Hits, a beam and the wind come out of the speakers. Nothing crackles or stutters. | |
| S2 | Plug in headphones (or pair Bluetooth ones) in the middle of the match. | The sound moves to them and carries on; nothing loud and sudden. | |
| S3 | Press the Deck's volume buttons. | The sound gets louder and quieter; at the lowest it is silent. | |
| S4 | Put the Deck to sleep for a minute and wake it. | The sound comes back (the match may have stopped; the menu clicks count). | |

Send back the number of any row that is No, with a few words. If S1 is No, say whether the Deck's own system sounds (its menus) play: it tells the game from the machine.

# Adaptive music: a plan (Audio and Music, 2026-12-21)

Paper plan, no code, no downloads. The brief is the EP's, carrying Orb's words of 2026-12-21: a satisfactory way to make looping, dynamic, gameplay-driven music (Suno, or whatever does it better); "if a fight could dynamically alter the score, if each fighter had their own motif that could influence the track, these are things that would absolutely floor me"; "beyond chiptunes and synth-heavy 8 bit style tracks". Earlier direction stands: tongue-in-cheek, riff-heavy speed metal (`suno-direction.md`). Nothing here changes the music that plays today (`music-system.md`, off by default).

## 0. The short version

- **Engine side is solved enough.** Godot 4.7.2 has what we need (checked in the engine itself, section 1): clips that switch on a beat or a bar, and layers that stay in sample-exact step. Everything else is plain code in `audio/audio_score.gd` and `audio/audio_music.gd`, driven by cues the sim already sends. **The hard part is the music files, not the code.**
- **One grid for everything:** 160 BPM, 4/4, E minor, sections of 8 or 16 bars (12 s and 24 s exactly). Every stem from any source is cut or conformed to that grid, so any layer meets any other and any two fighters' motifs sound together.
- **Motifs are owned by a lane:** each fighter gets a (register, rhythm cell) pair nobody else has, so any two motifs differ in at least one and cannot trample each other. 3 registers x 4 cells = 12 fighters, which is the roster target.
- **Source, ranked:** (1) Suno on our grid, with a guide track we make so the key, tempo and motif are ours and Suno supplies the band; (2) a human composer or band, the highest ceiling and the only one that costs somebody's time; (3) composed in code and rendered with sample libraries, the most controllable and the lowest ceiling for metal guitar; (4) ACE-Step 1.5, an open model that runs on Orb's PC and takes the tempo and key as settings (Research's survey, `docs/research/ai-music-tools.md`). Legal's rights order for the AI tools (RL-476) is **Suno (paid plan), then ACE-Step, then Stable Audio 3, then Eleven (never in the repository)**; Lyria is out. Section 4.
- **Orb's part is small:** choose the route, press Generate on a few prompt packs we write, download the stems, and say which takes they like. Section 5.
- **First proof:** one 4-layer loop, one motif, switching to a clash section on a beam struggle. Section 7. About 150 to 200k tokens.

## 1. What Godot 4.7.2 gives us

I asked the engine itself (a class-list probe on 2026-12-21, headless, 4.7.2), not my memory.

| Class | What it does for us |
| :--- | :--- |
| `AudioStreamInteractive` | **Horizontal sections.** Up to 63 named clips. A transition rule per (from, to) pair, or from/to any clip: *when* it leaves (`IMMEDIATE`, `NEXT_BEAT`, `NEXT_BAR`, `END`), *where* it enters (`START`, `SAME_POSITION`, `PREVIOUS_POSITION`), a fade (`IN`, `OUT`, `CROSS`, `AUTOMATIC`) counted in beats, an optional **filler clip** (a drum fill or riser played between the two), and "hold previous". A clip can auto-advance to another (a sting that falls into the next section). |
| `AudioStreamPlaybackInteractive` | `switch_to_clip_by_name`, `switch_to_clip`, `get_current_clip_index`. This is the whole control surface: our code says "go to clash" and the engine picks the bar line. |
| `AudioStreamSynchronized` | **Vertical layers.** Up to 32 streams that start and stay together, each with its own volume (`set_sync_stream_volume`). Fading a layer in is changing one number. |
| `AudioStreamPlaylist` | An ordered list with crossfades; useful only for the end stings. |
| `AudioStreamRandomizer` | Variation of a one-shot (stings, hits): not for loops. |
| Beat metadata | `bpm`, `beat_count`, `bar_beats` exist on **`AudioStreamOggVorbis` and `AudioStreamMP3` only**. `AudioStreamWAV` has none. `loop` and `loop_offset` are on Ogg and MP3 too. |

What that means:

- **Beat and bar switching needs Ogg (or MP3) clips with the tempo set.** Our WAV placeholders cannot do it. So the music pipeline needs a Vorbis encoder (Tools to vet one; a download, so the EP's yes first). MP3 is a worse choice: its encoder padding shifts a loop by about 1,100 samples, which would pull stems out of step.
- **Two unknowns the proof decides first** (step 0 of section 7): does an `AudioStreamSynchronized` inside an Interactive clip pass its tempo up, so `NEXT_BAR` works on it? And does `set_sync_stream_volume` change a stream that is already playing? Plan A is Interactive clips that each hold a Synchronized layer set. If the tempo is not passed up, **plan B** is one player per layer, each with its own Interactive over that layer's clips, all told to switch on the same tick; they start together and run at the same rate, so they stay within a few milliseconds of each other and still switch on bars.
- **Volume moves in steps per frame**, not per sample: a fade is a 0.3 to 0.8 s ramp of 20 to 50 steps, which is smooth for a layer and what `audio_music.gd` already does for the hot layer.
- **Cost:** a Synchronized plays every layer all the time, silent ones too. 5 base layers plus a match's 2 to 4 motif stems is 7 to 9 Vorbis streams, a few percent of one core; Performance should confirm.
- Mobile and web are parked, so none of this is designed around them.

## 2. How a fight drives it (from cues, not from the sim)

The rule of the whole system is unchanged: **`AudioScore` reads the sim's state and events, never writes them, draws nothing from its RNG.** The sim sends the same events whether the music is on or off; the music words it makes are a pure function of (state, events, tick), so the same seeded match asks for the same music at the same ticks (`score_check` already pins this for the intensity word; the new words get the same row, plus a hash of the word stream). What the *engine* does with the words (which bar line it lands on) is audio-thread timing and is not part of any replay, as with every other sound.

**Words `AudioScore` would send** (extending today's `screen`, `sting`, `intensity`, `duck`):

| Word | Meaning | Read from |
| :--- | :--- | :--- |
| `section` | calm, brawl, clash, transform, finisher, ko | below |
| `layers` | the target level of each vertical layer (drums, bass, rhythm, lead, heat) | the heat meter, below |
| `motif` | fighter slot and "in" or "out" | below |
| `sting`, `duck` | as today | as today |

**Sections.**

| Section | When | Today's source |
| :--- | :--- | :--- |
| menu | start menu | `screen` |
| calm | the opening and any lull: the heat meter is low | heat |
| brawl | the default fight | heat |
| clash | a beam struggle is on | `S.game.clash != null` |
| transform | the seconds a transformation heats up | `transform`, `form_release`, `tier_up` events |
| finisher | a finisher plays | `finisher_start` |
| ko | the match is over | `SimCore.ended` |

**The heat meter.** A number from 0 to 1 that rises on every blow landed, on damage taken, and on a fighter at the brink or low on health, and falls on a gap or a quiet stretch. It is what turns "calm / brawl" and the vertical layers on and off, with a floor under it so a lull never drops to silence, and **hysteresis plus a minimum dwell in bars** so the music cannot chatter (a section holds at least 2 bars, a layer at least 1). Today's `intensity` rules (struggle 1.0, finisher 1.0, transform 0.9, brink 0.85, low health 0.65) become the heat meter's inputs: nothing already tuned is lost.

**Vertical layers** (five, in order they enter): drums, bass, rhythm guitar, lead, heat (a stab, a shout, double kick). Calm has drums and bass at low level; brawl adds rhythm; hot adds lead; a clash or a finisher is all five.

**Pile-On.** The same words: the wave number sets a floor on the heat meter, the player's fighter's motif is the one that plays, and the run's end is the `ko` section (behind today's `pile_on_end` switch).

**Quantised, not instant.** Every section change waits for the next bar (clash may use the next beat); stings may drop on the moment, as now. A clash starts within at most one bar (1.5 s at 160 BPM), which reads as the band reacting. If Orb finds a bar too slow for the clash, that one transition goes to the next beat; it is data in the transition table.

**Ducks, stings, the fallback.** The ducks stay (the KO, a finisher, a transformation). With no adaptive files present, the five-file system of today plays exactly as now, so nothing breaks while the new files are being made.

## 3. Per-fighter motifs

Each fighter has a **motif**: an 8-bar looping stem (a 2-bar figure stated four times, with the last bar varied) that enters on the next bar when:

- the fighter **powers up or transforms** (`tier_up`, `form_release`, `transform` for that fighter),
- the fighter **wins a clash** (the `decisive` event, winner),
- (later) the fighter lands a finisher or gets a comeback.

It stays 8 or 16 bars, then fades. Two fighters' motifs can play together.

**The lane rule that makes any two layer.** Everything is on one grid (160 BPM, E minor). A motif is described by:

- **Register lane:** low (bass/baritone, around E2 to E3), mid (rhythm range, E3 to E4), high (lead range, E4 to E5).
- **Rhythm cell:** one of four fixed patterns of which sixteenth-note slots the motif may sound on (for example cell A the downbeats, B the off-beats, C a gallop on beats 2 and 4, D a syncopated run), so two motifs never sit on the same hits.
- **Notes:** E minor pentatonic (E G A B D) plus at most one chromatic passing tone (F, the "metal" flat two) on a weak slot, and the section beds under them are riffs on an E pedal: so any motif is consonant over any section.
- **Timbre:** a different instrument family per fighter (the protagonist's lead guitar, the rival's low brass-guitar, the cyborg's synth-guitar, the empress's choir or violin and so on), picked by Art and Narrative's personality notes.

Twelve fighters = three lanes x four cells, **so every fighter has a pair no one else has, and any two of them differ in at least one**. That is a design rule and a lint (`music_check` can read each motif file's register and onset pattern and reject a collision), not a test of 66 pairs.

**Files.** Motif stems are independent of the section: one 8-bar stem per fighter, reused over every section (the sections' beds all sit on the same pedal), so twelve fighters need twelve stems, not twelve times seven. A match builds its layer set from only the fighters in it.

**What exists today to hang this on:** fighters are keyed PROTAGONIST, RIVAL (and REFERENCE) in `data/fighters/`; the cyborg and empress energy files are parked. The motif table is data (`audio/data/music.json`, an `adaptive.motifs` block per fighter id), so a new fighter adds a row and a stem, and no code.

## 4. Where the music comes from, ranked

Honest scale. "Floor Orb" is the goal; none of these is free of a catch, and the unknowns are named.

**(1) Suno on our grid, with our guide tracks.** *Best chance at Orb's wish for the money we have (none).*

- Generate to a fixed tempo and key by saying so in the prompt **and by giving Suno our own guide audio** (a rendered 8-bar loop of our riff and motif made by our own tool, at 160 BPM in E minor; Legal already cleared uploading our own procedural clips, `docs/legal/suno-music.md` item 6) so the band plays *our* notes. How closely Suno's audio input follows a guide is **not something I have tested**: the proof's first experiment.
- **Stems:** Suno's Studio exports a multitrack (the help centre says so; the list of tracks and their quality I could not see). Separated stems from a mixed song have bleed: a muted drum stem can leave guitar ghosts. The cleaner way is to ask Suno for **partial arrangements** ("drums and bass only", "rhythm guitar, no drums") at the same tempo and key, then keep the takes that fit the grid. The fallback order for a take we love whose stems we do not have is in route 4 below (Demucs is out: its weights are not cleared).
- **Conform:** a conform tool (ours, in `audio/tools/`, extending `music_check.mjs`) measures each take's tempo drift, its beat grid and its key, and says: cut at these samples to make an exact 8 or 16 bars; stretch by this much (a small stretch of a percent or two is inaudible; more is not worth it); transpose by this much (one or two semitones at most) or reject. Cutting loop points on a bar is easy; **making an AI take loop without a seam is not guaranteed**: the end of a bar must flow into the start, so we cut where the take is already steady and keep the 4-bar ring-out/entry for the stings.
- **Quality:** the real band sound Orb wants, with the usual AI faults (soft transients, drifting tempo, a stray vocal ghost). **The hit rate (takes that fit the grid out of takes generated) is unknown**; it decides the effort. My guess to be tested: one usable take in three to five.
- **Effort:** low for Orb, medium for us. **Cost in rights:** section 6.

**(2) A human composer or band.** *The highest ceiling, and the only route where stems, motifs and loops come out designed rather than found.* A metal musician told "160 BPM, E minor, eight-bar stems, here is the lane table" can hand over exactly what section 3 needs, with real guitar tone and a real tongue-in-cheek. The catch is that it costs somebody's time and probably money (zero budget, ADR 0005), so it is only live if Orb knows a person who would do it for credit or a share. Everything in this plan (the grid, the lane rule, the conform tool, the engine side) is the same, so choosing this later loses nothing. **Orb's question:** is there anyone?

**(3) Composed in code, rendered with sample libraries.** *The most controllable; the lowest ceiling for metal.* Claude writes the arrangement as MIDI (drums, bass, rhythm riffs, lead, the twelve motifs) and a sampler renders it. Drums and bass can sound decent; **distorted rhythm guitar from free sample libraries is the weak spot** and is where a "beyond chiptune" ear will notice. Licensing is the work: every library and soundfont must permit **commercial use and use of rendered audio in a game that is public and open source**, many free ones forbid commercial use or require a credit, and "CC BY-NC" is out. A renderer (a sampler, or a software synth) is a download. Best role for this route: the **guide tracks of route 1** and the **placeholders for the proof**, where it is already wanted.

**(4) Other AI music tools (updated 2026-12-21 from Research's survey, `docs/research/ai-music-tools.md`, and Legal RL-476).**

- **Rights order: Suno (paid plan), then ACE-Step, then Stable Audio 3, then Eleven (never in the repository).** Lyria is out (Lyria RealTime, the one that followed a live tempo and key, shuts on 15 December 2026).
- **ACE-Step 1.5** is the one that matters. It is open, MIT code and weights (Legal to confirm the weights as published, LR-032), runs locally on Orb's GPU at the 16 GB boundary, and takes **`bpm`, `keyscale` and `timesignature` as settings** (the tempo is an anchor and may land a few BPM off). Its tasks fit this plan directly: **`lego`** adds one named track (drums, bass, guitar, keyboard, synth, strings and more) to audio we give it, which is the clean way to get layers on our own grid (our guide drums in, bass and guitar out); **`extract`** isolates one instrument from a finished take; repaint reworks a time range, which could repair a loop seam. The cost: a download of several GB and a Python setup (the EP's yes first); runs that use the GPU (below-normal priority, one at a time, never while Orb plays, through a wrapper Tools writes); and a training-data claim that is the vendor's own, which Legal notes as such.
- **Stable Audio 3** (gated weights, community licence) and **Eleven Music** give no stems of their own, or only through a separate endpoint; both stay behind the first two.
- **Demucs** pretrained weights are out (their licence is unclear and probably non-commercial); its code being MIT does not help.
- **Stem fallback order, when Suno's own stems are not enough:** a partial-arrangement take (ask for the layer alone), then ACE-Step's `extract`, then Eleven's stem endpoint (never in the repository).

**Not an option:** other people's music, sampled or "inspired"; real artists' names in a prompt (rule of the project).

**My recommendation:** run route 1 as the proof's second step (after the engine proof), with route 3 as the guide and placeholder, and ask Orb about route 2 once. Both cost Orb a few minutes and nothing else.

## 5. What Orb does, and what Audio does

| Orb (the least possible) | Audio |
| :--- | :--- |
| Say yes to a route (1, with 2 left open) | Write the grid, the lane table, the conform tool, the prompt packs with a guide loop for each |
| Generate about six takes from packs we write, press download for the stems, drop the files in a folder | Check each take (tempo, key, loop points), cut it, make an Ogg, and file it with its record |
| Listen to a short clip of the result and say what feels wrong, in words | Build the engine side, the data, the checks, the clips (recorded off the real player, with the button drawn on them), and re-run until Orb has heard it |
| Say yes before a track is committed to the public repository (Legal RL-306) | Keep every original untouched in `audio/music/incoming/` with its record; commit only a processed copy and only with the yes |
| (Optional) hum or whistle a tune for a fighter's motif | Turn it into the guide stem; a human melody helps the rights position (`suno-music.md` item 3) |

## 6. Questions for Legal, routed by the EP

1. **Suno's current terms for stems and for the Studio multitrack:** are stem downloads "downloads" under the plan's allowance and commercial licence, and does a stem count as the same output? Does the download allowance (a count per month) fit a project that needs many takes to find a few that fit? (Premier was 60 a month; read the page.)
2. **Editing:** the terms allow "light editing and format conversion" and forbid removing fingerprints or metadata. Is **cutting to loop points, a small time-stretch, a small transpose, mixing stems into layers and re-encoding as Ogg** within that? Does re-encoding drop the metadata, and does that matter?
3. **Audio input:** our guide loops are our own, made by code written with AI; Suno holds a licence to uploads. Anything to add to what item 6 of `suno-music.md` already says?
4. **Exclusivity and the litigation risk** (two labels sued in September 2026): a second source for the final music, so a ruling does not leave a hole. Does the plan need a line for "if Suno's terms or access change"?
5. **Sample and soundfont licences** (route 3): list the exact libraries, their licence text, whether a rendered audio file can be redistributed in a public repository, and the credit lines needed.
6. **Open-weight models:** answered in part by RL-476 (Demucs weights out; ACE-Step second in the rights order, weights to be confirmed as published, LR-032). Still open: whether ACE-Step stems made from a **Suno** take (`extract`) carry any limit of Suno's terms.
7. **A human composer:** a licence or work-for-hire note Orb could use, how credit would work, and what that does to the project's licence (still undecided).
8. **AI disclosure:** Steam and itch.io listing text; the in-game credits line; `NOTICE.txt` for the music folder; the rule "made by code written with AI" for the guide tracks and placeholders, "made with Suno" for Suno files. Does a game with a hybrid of human-written motifs and AI-played stems say it differently?
9. **A music-recognition check on every take** before it ships (a metal riff can land near an existing one by accident): who runs it and which tool is allowed (a download, or a web service that would get our audio).

## 7. The first small proof

**Goal:** show the mechanics are real and sound good, with placeholders, in about one working session. One 4-layer loop, one motif, switching to a clash section on a beam struggle.

**Step 0, the two unknowns (a probe, no music):** build a test `AudioStreamInteractive` with two clips, each an `AudioStreamSynchronized` of Ogg tones with the tempo set; play on the engine's dummy driver; ask `get_current_clip_index` and the playback position to learn (a) whether `NEXT_BAR` quantises on a nested Synchronized, (b) whether `set_sync_stream_volume` changes a live stream. The answer picks plan A or plan B (section 1). Needs a Vorbis encoder (see needs below), or the probe uses a few Ogg files made once by hand.

**Step 1, the stems (placeholders, ours):** made by our own synthesis tool, **made by code written with AI, no person played them**, and marked so (`NOTICE.txt`): at 160 BPM in E minor, 8 bars each, two sections:
- *brawl:* drums, bass, rhythm, lead (4 layers);
- *clash:* the same four layers with the clash's pattern (half-time pounding, tremolo lead);
- one *motif* stem (the PROTAGONIST's: a lane and a cell from the table).
These will sound like our existing sketches, **not like the final music**. They are there so the proof tests the mechanics and the feel of the switching, not the tune.

**Step 2, the driver:** a data block in `music.json` (`adaptive`, off), an `AudioMusic` branch that builds the Interactive from the files and plays it, and `AudioScore` sending the new words. Behaviour:
- the fight starts in brawl with layers by the heat meter;
- a beam struggle begins: `section: clash`, entered on the next bar, one-beat cross fade;
- it ends: back to brawl on the next bar;
- the protagonist's `tier_up` or a clash win: the motif enters on the next bar and leaves after 8 bars.

**Step 3, the checks:** on the engine's dummy driver, in the real mixer: the switch lands on a bar line (position mod 1.5 s of the clip within 10 ms), the layers stay in step across a loop (sample offset 0 over 20 loops), the layer volume ramp is smooth (no step over 1.5 dB per frame), the fight with the switch off sounds exactly as today, the word stream is the same for a seed twice and the sim state hash is unchanged by reading it. Run in Orb's state as well as main's.

**Step 4, a clip for Orb:** a 60-second recording of a scripted match off the real player, with the beam struggle starting at 20 s and the motif at 40 s, the events marked on the clip, sent with a caption (made by code written with AI).

**Step 5, the source experiment (only if Orb says yes, after the engine proof).** Two shapes; Orb picks:

- **5a, Suno alone:** one guide loop uploaded, three takes generated, the stems and a plain take downloaded, and a report: tempo drift, key, loop-cut cleanliness, how closely the band followed the guide.
- **5b, the blind proof (Research's suggestion and Legal's rights order; the one I recommend).** One brief for both tools: 8 bars, 160 BPM, E minor, a palm-muted riff over double-kick drums, instrumental. **Five takes from Suno and five from ACE-Step, plus one ACE-Step run that uses `lego` to layer bass and guitar onto our own guide drums.** Our conform tool scores every take (tempo drift, key, loop seam) and writes the numbers down **before** anyone listens. Then Orb listens **blind**: the takes are cut to the same length and loudness and named by a letter, and Audio keeps the key to the letters until Orb has chosen. "Good for metal" is only settled by ear, so that listening decides the route; the numbers only decide which takes are worth Orb's ears. It also gives both hit rates (takes that fit the grid, out of takes made) and tells us whether `lego` layers beat partial-arrangement takes.

Either way the report gives the hit rate that decides how much of route 1 or 4 to build.

**Needs from the EP for the proof:** (a) approval to download a Vorbis encoder (the Xiph `oggenc`, BSD; or a build of `ffmpeg`), vetted by Tools and Legal, as a one-time download for the music pipeline; and, for 5b only, ACE-Step 1.5 (several GB, a Python setup, Legal's LR-032 read first) with a Tools wrapper for GPU runs; (b) Orb's yes to the grid (160 BPM, E minor) before any file is made to it, since every later stem is cut to it; (c) a go for the Godot runs (one process at a time, short).

**Rough token cost** (my own work; Orb's tokens are only for reading and a few messages):

| Piece | Tokens |
| :--- | :--- |
| This plan | about 30k (spent) |
| Step 0, the probe | 20 to 30k |
| Steps 1 to 3, placeholders, driver, checks | 120 to 160k |
| Step 4, the clip | 20 to 30k |
| **The proof in all** | **about 150 to 220k** |
| Step 5a, the Suno experiment: guide tool, conform tool, report | 60 to 100k |
| Step 5b, the blind proof: the above plus the ACE-Step runs, the blind pack and its key | 100 to 160k |
| The full system after a route is chosen: all sections and layers, the heat meter's tuning, twelve motif slots, the lane lint, packs for each take, records | 400 to 700k, spread over weeks, most of it waiting on takes |

The first sound Orb can hear is Step 4. The first sound Orb would call music is Step 5, and it depends on a take that fits. The GPU runs of 5b are long runs: below-normal priority, one at a time, never while Orb is playing.

## 8. Open points

- **The grid** (160 BPM, E minor) is my pick: fast enough for speed metal, a whole number of milliseconds per beat (375), 8 bars exactly 12 s, an open E string for guitar riffs. Orb may want faster (180 would make a bar 1.33 s) or a different key; any change is cheap now and expensive after files exist.
- **Whether a bar is too slow for the clash switch** is a feel question for the clip.
- **Where in the build the music's settings row goes** (volume exists; UI's row is still to add).
- **Disk:** Ogg stems at 160 kbps are about 1.2 MB a minute. Five layers x seven sections x 24 s plus twelve motifs is about 15 MB: small, but not committed without Orb's yes.
- **Nothing is made until Orb says yes to the grid and the route.**

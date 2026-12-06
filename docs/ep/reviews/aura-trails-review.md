# Aura trails (the one-aura trial, second look): the stand-in's review

2026-12-06, about 06:40 PST. For the EP. Read: the park `docs/vfx/pending/aura-trails/` (`apply.patch` 8b17d429, all 432 lines), the record `docs/vfx/runs/6c843db1/aura-trails.txt`, the three sheets in `docs/vfx/img/aura-trails-floor/`, against my first review (`look-l3-review.md`) and Orb's call: keep the trial, every look gets a trail, and the aura reads at fight distance before Orb judges again.

**Read, not run.** One reader, no agents, no captures of my own. I did not re-check items 1 to 8 of the first review.

## Verdict

| Question | Answer |
| :--- | :--- |
| Land it, switched off? | **Yes.** Nothing in the read stops it |
| Is it what Orb asked for? | **Yes, at the size the sheets show.** All four looks leave a ghost, and the two thin looks now have a glow of their own colour |
| Ready for Orb to judge in window 8? | **Yes, after one picture** (item 1), and with two lines on the play page (items 3 and 4) |
| Can Orb's answer settle "too small to tell"? | **Only by play.** No sheet shows the small end of fight distance (item 2) |

**What is sound:**
- **Drawing only.** The body's last places are kept in the view, read from the sim's clock and the pose the view already has. Nothing is written back; the hash check passes with the look off and on.
- **A still reproduces.** The trail runs on the sim's clock, so hit-stop holds it. The first review's item 1 would have broken this; it doesn't.
- **No trail across a jump.** The seam, a cut, a new match and an aura not shown for a while all start the history again, each with a check row.
- **The floor is behind the body, in the look's own colour.** It is zero inside the body's outline, it rides the aura's own level (so it shows only when the aura does), and a look that already reads is left alone ("the stronger of the two"). It is not a marker.
- **The rival is still cut out.** The cut is by where the pixel is, so the ghost can't darken a rival standing deeper either.
- **One pass.** The layers are still walked once a pixel; Medium's lighter trail and Low's none are data, and Medium's can be turned off in the data file with no code change.

## Before Orb plays it

**1. One picture: the ghost during a fast move.** This is the one I'd hold the switch for.
- The ghost is the whole aura drawn round the place the body was 0.18 seconds ago, at up to 400 units away. A body is about 65 to 80 units tall.
- In the sheets the fighter has moved about 30 units, under half a body, and the ghost overlaps the aura: it reads as a trail, and it looks good.
- At 500 units a second (the check's own number) the ghost sits 90 units back, more than a body height, touching nothing. At 900 (a speed in the finisher data; I did not confirm it is the fighter's own) it would be 160 units back, two bodies. I could not find the dash's speed in the data, which is why this is a picture to take and not a finding. Nothing is drawn between the ghost and the fighter.
- I think Orb would read that as a second aura hanging in the air behind the fighter, not a trail, and might answer "stop" because of it.
- **Ask VFX for:** one still of a dash or a flight strike with the aura up, the fastest move a charged fighter makes. If the ghost comes loose, a small fix: fade it out as the distance grows past about one body height, or hold it at that distance. Either keeps what the sheets show.

**2. Say plainly that the small end isn't shown.**
- The brief said 45 to 90 pixels. In the sheets the fighter is about 100 pixels tall: the camera's closest, two fighters side by side.
- The floor exists for the small end (at least 6 screen pixels wide however small the fighter is), and that is the size no sheet shows. At 45 pixels a 6-pixel glow each side is a large share of the figure; I can't tell from here whether it reads as an aura or as a soft outline.
- **Ask VFX for:** the same pair with the fighters far enough apart that each is about 45 pixels tall, and one at 90. If that is more than a small job, let Orb's play settle it and keep "too small to tell" among the answers.

**3. Play page: set Effects quality to High before judging.**
- On Auto the game can step to Medium in a busy moment. Medium's trail is 0.55 of High's, so the blue sparks' ghost falls to about a fifth strength, and Low has none.
- Orb would then judge trails that come and go, and no sheet shows Medium at all.

**4. Play page: what to do and where to look.** "Hold charge, then move and strike while charged. Look just behind the fighter as they move: each look leaves a faint ghost of itself. Standing still shows none; that is on purpose." Without the last sentence Orb will hold charge, stand still, see no trail and say so.

## What Orb will see, look by look

From the sheets, at about 100 pixels tall:

- **Orb's first find:** as before, with a clear ghost of the whole shape behind a moving fighter, the body's outline showing as a hollow in it. The strongest of the four.
- **Black plasma waves:** as before, with a ghost of the dark arcs. Reads well.
- **Blue jump sparks:** now a pale blue-white glow hugging the body, where before it was thin rays and little else. It reads at this size now. The price: the glow is the first thing seen and the sparks are second, so it looks less like sparks than it did. The ghost is faint.
- **Golden cloud:** a pale cream glow round the body, plus the cloud and the falling atoms, with a ghost of the atoms behind. It shows best over the dark window; over the pale wall of that street it is weak, so over a day sky it may be weak too. The glow is cream more than gold.
- **The two glows are both pale** (the floor takes the look's first colour and lightens it). At 100 pixels blue and cream are easy to tell apart. At 45 I'd expect them closer; item 2's picture would show it.
- **As before:** the look follows the character, not the player. When Orb plays the Rival, the computer's Protagonist wears it.

**The question.** Three of the four answers still fit. "Keep if trails" is spent now that trails exist. I'd ask: **keep / keep, but the trail needs work / stop / too small to tell.**

## For the EP, not for Orb

- **Two looks no longer match the energy toy's recipes.** The trail slider went 0.08 to 0.4 for the golden cloud and 0 to 0.35 for Orb's find. Orb's find is Orb's own recipe, and Orb made it with no trail; this follows Orb's later call, so I think it is right, but it belongs in the note's table of differences, and the toy changes when it is later generated from this data.
- **Cost is unread.** VFX's own estimate is two thirds to three quarters more noise work for each soft layer at High and Medium, and it names Orb's find (the default look) and the golden cloud as costing more at High than they did. If Orb's PC drops frames while charging, Orb will judge that, not the look. One reading from Performance at High before the build is cut would cover it.
- **The record's long worst-case flash clip fails on main with no look at all,** and reads the same with the patch. That is main's, not the aura's, but window 8's gate will meet it. The record has no "before" in normal mode, so "the same as before" is shown for the reduced mode only.
- **Pressed by nobody.** The pictures come from a staged scene (one fighter charging and striking). No match was played with it on.
- **`docs/vfx/look-l3.md` and one run folder are still untracked,** as VFX says; they need committing with this landing.

## Not this park's (named so it isn't lost)

- "Reduced motion" didn't reach the look at the first review, and nothing in this patch changes that (not re-checked on main). Now there is a moving ghost for it not to reach.
- A wide move's rectangle grows with the shift (up to 400 units), so the fast move in item 1 is also the costly one. Item 1's fix bounds both.

## Second read: the re-cut (c0459092), about 07:35 PST the same day

Read: the park's README and the changed lines of the patch, the record's re-cut section, and the four new sheets. Not run.

**Ready for Orb's judgement in window 8: yes.**

| First read's item | Now |
| :--- | :--- |
| 1. The ghost in a fast move | **Closed.** Held at 60 units back and faded to half at speed. In the sheet the unbounded ghost hangs apart as I feared; bounded, at three and six times the distance, it stays attached and fainter |
| 2. The small end | **Closed for gold and for Orb's find.** At 45 and 90 pixels the gold glow reads as an aura, soft and wide, not an outline. Blue: see below |
| The golden glow read cream | **Closed.** It reads gold, over the pale wall too (a little mustard against the dark window) |
| 3 and 4. The play page's lines | **Still needed** (Effects quality on High; hold charge, move and strike; standing still shows no trail on purpose) |

**Blue jump sparks is the weak one now.** At 45 pixels it is a blue-grey haze with a few faint rays; the sparks that named it are nearly gone. At 90 it is a glow with sparks. I would not build the per-look floor number before Orb plays:
- Orb's build wears Orb's find (`data/look/look.json`), so blue is not what Orb judges by play in window 8.
- If the play page shows the four looks in pictures, say it plainly: "the blue one is more glow than sparks at the moment; say if you want the sparks back."
- The number is right to build afterwards, as a field of the look with a default, so a thin look a player mixes later is not washed by one global glow. That is L1's shape, not this park's.

**Three gaps in the record, for the gate and not for Orb:**
- The hash check on the final code has no result line ("see the line below when it ends", and no line follows).
- The long worst-case flash clip was not re-read on the re-cut, and Orb's find in normal mode now reads 1.5 on the short clip where it read 0.5 before the patch (inside the limit).
- No sheet shows the black plasma or a full four-look pair on the final floor numbers (0.6, 1.7, 0.9); the fast-move sheet is on the step before (0.5, 1.5, 0.8) and looks right.

Cost is still unread, and no sheet shows Medium.

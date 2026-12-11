# A flurry's half: the grunt hardly moves (Animation, 2026-12-11)

Game Design's rulings of 2026-12-11 section 7: a light (or a bolt) that lands on a bruiser or a speedster within 12 ticks of the same seat's last light on it counts half. Encounter's cue is `horde_blow` with text `half` (actor the seat, source the body's key), on the blow's own tick. The player has to read that the flurry did less, with no glow or marker.

## What it shows

- **A nudge in place of a reel:** a few units of the first reel's throw-back, at 0.3 weight for 5 ticks, then back to guard. A whole light throws the head 20 or so units; a half moves it a few.
- **The two reels' turns skip it:** whole, half, whole is thrown back, then doubled over. A half is not counted.
- **While a whole reel is still up,** a half shows nothing of its own: the body is already displaced.
- **The hit's generic reaction** takes half its size (`reel.half.hit`).
- **With the shrug:** a half on a winding grunt shrugs exactly as a whole light does. The sim says `horde_shrug` too, and the half adds nothing to it.
- Under Reduce motion the nudge takes the reel's 0.85. No glow, outline or marker.
- Data: `data/anim/horde.json` `reel.half` (`weight`, `ticks`, `hit`); schema grant in the same park. Render only; with the cue absent nothing changes.

## Checks (`anim_check`, "flurry half")

The cue is handed to the animator on the blow's landing tick, as the sim will send it.

- A half moves the head at most 0.4 of what a whole light does, and at least 1.5 units; also under Reduce motion.
- Whole, half, whole: two reels, one nudge, the third light the second pose; whole, whole, half, whole: the last throws back again.
- A half inside a live whole reel shows no nudge.
- A half on a winding bruiser or speedster looks as the shrug alone.
- The cue's key finds the body it is said of.

## Not covered

- The generic hit reaction of a half on a body that is not reeling is only halved, not removed.
- Audio and VFX have their own halves of the picture.

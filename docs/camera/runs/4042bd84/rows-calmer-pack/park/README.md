# rows-calmer-pack: camera rows that assumed the old pack speed (test only)

CI run 49571455580 on e86c642b was red on four camera rows after the calmer Pile-On pack landed (f0fe71fb0, af5d0cb4a).
No camera code changed between my gate of the camera stack (04cfa6272) and that run. Three of the four rows failed on how much
happens in their staged match, not on the picture. This park fixes those three, and the zoom row, which only Orb's state
shows. The fourth red row, "two, the middle", is a real change in the two-player picture on main's data, parked on its own
(`docs/camera/pending/two-middle-line/`).

Files: `render/camera/tests/pile_calm_check.gd`, `render/camera/tests/target_frame_check.gd`. No camera code, no data.

## The four rows

1. **"two, together"** (pile_calm_check, main's data). Every picture line passed (off the picture 0 ticks, turns 13.8 a minute
   against 70.2, nothing violent, no blow from an unseen enemy). It failed only its sample: at least 20 pack blows, so that
   "no blow from an enemy never in a picture" means something. The calmer pack landed 2 in 1.7 minutes at refill 30.
   Fix: that line is now its own row, **"two, blows"**, read over both two-player scenes (together and split up), at least
   `TWO_BLOWS` (15) blows. Refill 12: 46 blows on main's data (16 together), 78 in Orb's state; 0 from an unseen enemy.
2. **"refocus"** (pile_calm_check, main's data). The hardest tick was 0.166 widths a second against its 0.167 limit, and nothing
   was left moving. It failed only "at least 5 target switches" (4 with the calmer pack, 8 before). Fix: three more seeds
   (1002, 1005, 1006): 18 switches on main's data, none harder than the limit.
3. **"quiet, held"** (target_frame_check, Orb's state). The picture with the frame on was the picture with it off on every tick
   (first difference -1). It failed only "the frame holds a body in reach for 100 ticks before one of its own". With Encounter's
   eased entrance on (`entryEaseTicks`, Orb's copy), the first body held is the kept target itself while it still slows in,
   4.5 body heights off and not yet landed, so it is the frame's own from its first tick (tick 45). With the ease off, the row
   passes as before (proved). Fix: with the eased entrance on, the row asks only that nothing differs before that first hold.
   Over the 1500 ticks after, the two pictures differ by at most 0.026 of the width (a probe; not in the row).
   A first try that counted an arriving body as "in reach" was wrong: the pictures then differ from tick 45, because the
   frame does treat it as its own. Not parked.

4. **"zoom"** (pile_calm_check's gate and stand rows, Orb's state; the whole check there was never reached in CI because
   target_frame failed first). "gate 1000: zoom: at most 21% in a second" against a fifth (20%). Traced: a pack body reached the
   picture's edge, and the calm camera's keep let the zoom go out up to POC_GIVE (4x) its own top speed to keep it in. Eased,
   no turns. The camera's own comment allows it ("the zoom never faster than a fifth a second, but where a kept body is at his
   edge"); the row never did. Far-flat-out brings pack bodies back to the edge fast, so only Orb's state shows it. Fix: a tick
   where the zoom moves faster than its own top speed (POC_ZOOM_VMAX; only the keep can do that) marks its second as a give-way.
   Those seconds are counted apart and shown in the row, and the fifth holds for every other second. On main's data the row
   reads as before.

   **For Orb's page:** the picture can widen briskly for a moment when an enemy rushes in from the side; that's it keeping the
   enemy in view.

## Apply

On HEAD (0bc50e869 or later; the files are unchanged since e86c642b6):
`git -c core.autocrlf=false apply docs/camera/pending/rows-calmer-pack/rows-calmer-pack.patch`

## What still fails after this park

- "two, the middle" on main's data (6.9% against its 5% line): see `two-middle-line`, which needs Rendering's yes.

Proofs: results.txt.

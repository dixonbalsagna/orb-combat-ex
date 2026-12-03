# Calming the launched-fighter follow under Reduce flashing: options beyond the cap and the hold

Camera, 2026-12-02, for G4 (`docs/tools/g4-plan.md`, kind F: 16 of the 28 over-limit stretches). This is a paper: options and their costs, nothing built.

## What the count sees
- The flash reading counts pixels whose brightness swings past its threshold, per second, over an area share.
- A follow over a static scene swings a pixel each time an edge crosses it: a lit window, a pale tower's side, a crater band.
- The count therefore grows with three things:
  - how fast the scenery moves on the screen;
  - how dense and contrasted the edges are, which is Rendering's and World's side;
  - how much of the pane the scenery fills.
- Changes of direction add to the 2 s memory reading, and a stop-start follow reads worse than a steady one.

The two parked levers each work on one of these:
- `reduced-pan-cap` caps the screen speed.
- `launch-hold-reduced` holds the frame still and then catches up.

Everything below works on the speed, the edge share or the direction changes in other ways.

## What F is on main b22dfc09 (a finding, 2026-12-03)
G4's F windows, traced headless on b22dfc09 with Reduce flashing on (the windows are the plan's, read on 704a169f; window 4 has since moved some matches):

| Clip, window | Peak travel a tick | Ticks over 0.03 | Of those, a fighter launched | Layout | Fighters |
| :--- | :--- | :--- | :--- | :--- | :--- |
| rushcity 311-490 | 0.128 | 166 | 0 | split 120, slam 21, opening 18, one view 7 | free |
| rushcity 574-609, 804-885 | 0.073, 0.063 | 28, 49 | 0 | one view | free |
| rushcity 1243-1301 | 0.072 | 59 | 0 | split 51, opening 8 | free |
| ai-9 602-715 | 0.235 | 97 | 0 | split 71, opening 17 | free |
| ai-9 3041-3230 | 0.262 | 164 | 0 | split 132, opening 18 | free |
| ai-7 728-781, 907-948 | 0.140, 0.108 | 49, 41 | 0 | split, opening; slam | free; locked |
| ai-PROTAGONIST-74 1427-1511 | 0.041 | 7 | 7 | one view | launched |
| ai-RIVAL-107 3540-3597 | 0.075 | 44 | 43 | a body's own shot | launched |

**The F stretches are mostly not launched bodies.** They are fighters flying free and fast, mostly followed in a split pane, plus the split's 18-tick opening. `reduced-pan-cap` acts only while a fighter is launched, and it leaves a body's own shot and the split's opening to the rig. So on this main it changes the picture in only a handful of places: rushcity 1197-1207, ai-9 955-999, ai-PROTAGONIST-74 673-682 and 901-934, ai-RIVAL-107 558-582. It changes none of the windows above.

**Option 0: the cap's trigger widened** (the nearest lever, not built). Under Reduce flashing, cap any split pane's travel, not only a launched body's, with the same ease, give-way and last resort.
- What it changes: the 120 to 164 fast ticks in each of the windows above.
- Cost to build: small, because it is the cap's own code with a wider condition. Its check needs free-flight rows (`chase_rush_check` has some).
- Look cost: a fast flyer leads his pane by up to 0.08 of the width in every chase, not only after a big hit.
- Risk: the give-way rules carry more weight. The split's opening, which is 18 ticks of each window, stays the rig's.

## Options

| # | Option | What it changes | Cost to build | Look cost (Orb's taste) | Risk |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Sky-side framing in flight.** While a launched body flies high or flat over a city, the pane's aim rises so the skyline sits in the lower third and the sky fills the rest. | The edge share: facades fill less of the pane. The sky's gradient barely changes under a pan. | Small: an aim offset under the launched-follow, eased in and out, with the existing keep rules. About one session with proof. | Medium: less city behind the flight, and the "planet-scale destruction" read is weaker. | A low flight through streets can't rise without losing the ground. Limit it to flights above the roofline. |
| 2 | **Level follow.** In flight, the pane pans across only; height is covered by zoom (the comfort cap's rate). | Vertical pans sweep whole rows of windows at once; across-only sweeps fewer edges per tick in a city grid. | Small to medium: a mode in the chase follow, plus the keep-in-pane rules (lag-in-pane, own-pane) for height. | Low to medium: an uppercut's rise reads as the body leaving the top, then a widen. | Zoom changes count too (half their change in the rig's travel measure), so a fast widen can cost what it saves. Needs a reading. |
| 3 | **Steady dolly.** The follow's speed is matched to the flight's average and held: a single ease in, a constant pan, a single ease out. No hunting around the lead and lag bounds. | The 2 s memory: fewer accelerations and reversals. The speed itself is not cut. | Medium: a flight-time mode of the mass stage, fed the launch's planned speed. | Low: it looks like a crane move. | On a flight that bends (a bounce, a building hit), the dolly must re-plan. A miss shows as drift. |
| 4 | **Anticipation from the launch plan.** The director knows the launch vector before release (the launch planner). The pane starts its pan and widen on the wind-up, so it reaches flight speed earlier and its peak is lower for the same flight. | The peak speed: the same distance over more time. | Medium: the planner's chosen vector, read by the rig (read-only; the sim never reads the camera), plus a pre-roll on the follow. | Medium: the camera tips the launch off a beat early, which some will read as telegraphing. | A parried or cancelled launch has to back out of the pre-roll, which is a move for nothing. Gate it on the commit point. |
| 5 | **Leapfrog holds.** A generalised hold: the pane holds a static frame while the body crosses it, then makes one eased move to the next static frame ahead along the path. | Static frames swing no pixels. Each move is one eased pan instead of a continuous stream. | Medium: on top of `launch-hold-reduced`, with frames placed from the planned path. | Medium to high: it reads as a different camera style, as Orb's hold-or-follow question already asks. | Placement needs the path. A frame chosen badly shows the body leaving early. |
| 6 | **Catch at the landing.** For the fastest sends, the follow lets the body go and one cut, through the cut register, takes the pane to where he lands; it waits there. | The fewest changes of all: one full-frame change, then static. | Small: the cut kinds and the register exist (cd04); the landing point is the sim's. | High: the flight itself isn't seen, and Orb asked for cuts to be rare and reasoned. | The cut is itself a large change, so the register must budget it. Also the "never lost" rules during the gap. |
| 7 | **One wide view for a flight.** While a fighter is launched, prefer the merged view at its floor zoom over a split pane at a tight zoom. The same world speed moves fewer pixels at a wider zoom. | The speed on the screen, by zoom. Most F stretches are in a split pane at close zoom. | Medium: a split-timing rule in reduced mode, with the size floor (MIN_PX) as the guard. | Medium: small fighters during flights, and Orb chose the split for readability. | Below the size floor this can't apply, and there the split stays. |
| 8 | **Wider lens in flight.** A shorter focal length with the camera closer keeps the fighter's size while the background, which is further away, moves slower on the screen. The ratio goes with camera distance over background distance. | The background's screen speed, without touching the follow. | Large: the projection is shared by the depth, feet, ground and pane checks, and Rendering's gates own those. | Medium: wide-angle distortion at the pane's edges. | Rendering's 15 gates and the feet checks would all need re-baselining. |

## With Reduce flashing off too
For this candidate G4 reads Reduce flashing only: the friends' builds ship with it locked on (Legal RL-358, `docs/legal/flash-normal-mode-ruling.md`), and the normal look is not to bend. This table is for a later candidate. For each option, whether it could also act in the normal look without making that look worse:

| # | Both modes? | Why |
| :--- | :--- | :--- |
| 1 Sky-side framing | yes | a framing choice, not a slower or held camera; it keeps the normal look's speed and shake |
| 2 Level follow | yes, after a reading | the same move with height taken by zoom; the normal zoom punch adds zoom change, so it needs its own reading there |
| 3 Steady dolly | yes | it costs no taste in either mode: a crane move instead of hunting |
| 4 Anticipation | yes, after Orb's word | the telegraph cost is the same in both modes |
| 5 Leapfrog holds | no, unless Orb picks the hold | a different camera style; the normal look is Orb's "follow close" |
| 6 Catch at the landing | no | it hides the flight, which is the normal look's spectacle, and adds a cut |
| 7 One wide view | no | Orb chose the split for readability; trading it for calm is a Reduce flashing bargain |
| 8 Wider lens | yes, after a reading | it acts in both modes alike, but it is the largest build and re-baselines Rendering's gates |

So options 1 to 3 are the ones to try in both modes from the start.

## Not camera, for completeness
- Calmer window grids and pale towers, and the dusk ground. These are Rendering's and World's levers, already in the G4 plan.
- They act on the edge density, which none of the options above touch. Together with any camera option they multiply.

## What I'd try first
0. **Option 0**, the cap's trigger widened, because the F windows on this main are free flight, not launches. It is the smallest build that reaches them.
1. **Options 1 and 2 together.** Both are small and both cut the edge share without changing how fast the camera follows, so the "follow close" feel Orb chose stays. Read them on the F windows the plan names: rushcity 311-490, ai-9 602-715, ai-7 728-781.
2. **Option 3** if the 2 s memory reading stays over after that: it costs no taste.
3. **Options 5 and 6** only if Orb picks "hold wide then catch up" in the G4 question. They are that answer, taken further.

Each needs its own look gate: a same-match side-by-side in both flash modes. Each also needs a reading on its windows before a full-clip reading.

## A cheaper way to compare them before capture
A headless proxy, built on what the rig already measures:
- each pane's travel a tick, times the share of the pane covered by building facades (`docs/camera/buildings-in-frame.md`'s projection), summed over a window;
- run per option on the F windows, it would rank them in minutes instead of hours of capture.

It doesn't replace the pixel reading; it orders the queue. Building it is small, about half a session.

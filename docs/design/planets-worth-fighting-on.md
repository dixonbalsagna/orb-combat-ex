# Planets worth fighting on: three spots

Game Design, 21 December 2026, on the Executive Producer's ask. Goes with [ground-that-breaks.md](ground-that-breaks.md). Nothing is built. 1 bh is a body height (75 units). *First value* means mine, to be judged by eye.

**What makes a spot fun to break.** It breaks **in stages**, so tier 4 does something tier 1 couldn't. It has **a drop**, so a hit goes somewhere. And its scar **shows from far off.**

## 1. The three

| | **1. Layered canyon land** | **2. A frozen lake below hills** | **3. A cliff city** |
| :--- | :--- | :--- | :--- |
| **The moment** | You drive someone into the far wall and the coloured beds break open behind them | A slam sends cracks racing over the ice. A bigger one drops them through it | A body goes through a tower, over the edge, and lands far below |
| **Tier 1** | Cracks a wall, opens one bed | Scars the ice white. It holds | Holes in fronts, broken paving |
| **Tier 2** | Opens a bowl on a flat top | A full-power hit breaks through | Through a low tower |
| **Tier 3** | Slabs stand up along the edge | An ordinary launch breaks through | Towers fall. The edge starts to go |
| **Tier 4** | Notches the canyon's edge | The lake breaks into plates | A bite out of the cliff, street and all |
| **What it gives both sides** | Edges to fly off, walls to be thrown into | Long glides. Then water, where a body surfaces as in any lake | A long fall, and buildings on one side only |
| **Never on** | Flat or very wet planets | Hot planets | Planets with no towns |

**Order: canyon, lake, city.** The canyon is the picture everyone is already making, and the generator already cuts canyons and flat tops. The lake needs one new rule (ice on a lake). The city comes last: turning the camera in a city still drops frames.

**One number for the lake:** ice **0.8 bh thick** (*first value*) breaks at a force of about 8. That sits between a tier-1 full-power hit (6.3) and a tier-2 one (12), so powering up is what opens the lake. A hole stays open for the match.

## 2. What World's generator would need

**The spot itself** (*first values*):

| | Canyon land | Frozen lake | Cliff city |
| :--- | :--- | :--- | :--- |
| Length along the fight's line | 120 bh or more | 80 bh or more | 60 bh of town, then the drop |
| Height | Walls 8 to 16 bh (6.4 today) | Shore rising 4 bh or more on at least one side | A drop of 12 bh or more, within 30 bh of the last building |
| Room to fight | A floor at least 30 bh wide, so nobody fights in a slot | Flat ice | Flat ground at the foot, at least 40 bh |
| Exists today | Canyons and terraces (`land.json`). The beds come with the bones | Lakes, cold climate, and an `ice` layer in the bones | Towns and cliffs, separately |
| New | Deeper cuts, wider floors | Ice on a lake where it's cold enough | A rule that sites a town on the flat top beside a drop |

The cliff city stands **beside** the slope, never on it, so the rule that keeps buildings off mountains and ice still holds. Legal's rules hold too: people get clear, and a barred building never falls.

**Placing the fight near it:**
1. Make the planet as now. Nothing is moved or added for the fight.
2. Look along the opening line for the three kinds, both ways.
3. **Slide the start along that line** until a spot lies **on each side, its near edge 40 to 100 bh away.** World already proposed this slide for steep openings, and it moves no town.
4. If there's only one, put it on one side and a town on the other. If there are none, start as today. A plain planet is allowed.
5. **The start stays fair:** both fighters on the same ground, at about the same height, neither nearer the edge of a drop.

**Target:** a spot within 100 bh of the start on **8 of 10** rolled planets. World measures how many have one today before building anything.

## 3. How a fight gets there without steering

Hits already carry a fight along. A spot only has to be where that goes.

| Where the spots are | Fights that reach one in 12 sends | Landings on it |
| :--- | ---: | ---: |
| One, 40 bh away, 120 bh long | 69 to 78% | 22 to 28% |
| **One each side, 40 bh away, 120 bh long** | **100%** | 45 to 55% |
| One each side, 100 bh away | 81 to 100% | 27 to 33% |
| One each side, 200 bh away | 26 to 77% | 6 to 18% |

(*Arithmetic:* a fight pushed either way at random by 12 sends, of 20 to 60 bh or of 30 to 120 bh. Real players choose their directions.)

Four plain things do the rest:
- **One on each side,** so whichever way the first big hit goes, it goes somewhere good, and neither player is being driven toward "the" place.
- **It can be seen from the start:** a notch in the skyline, a white flat, towers over an edge. Players go where it looks good.
- **Fights roll downhill.** A skidding body already goes further down a slope than up it. A canyon floor and a lake lie at the bottom of theirs.
- **It's long enough to stay on.** One send doesn't carry you straight across.

**What we never do:** a marker, a pull, a longer or bent send, a camera turn to show it off, a bonus for being there, or a computer fighter that heads for it. If fights don't reach a spot, move the start closer.

**What already turns the course stays as it is.** Some big launches swing the view's line toward a town or a landmark, and in Pile-On the rests turn it toward ground you haven't fought over (both ruled as backdrop, [rulings-2026-12-18.md](rulings-2026-12-18.md)). Neither is taught about these spots.

## 4. QA's rows

| # | Row | Pass |
| ---: | :--- | :--- |
| 1 | 200 rolled planets: a spot within 100 bh of the start | 80% or more |
| 2 | Fights that reach a spot, computer against computer | 70% or more, with nothing new steering toward them |
| 3 | Share of a fight spent at one spot | 20 to 60%. Over that, it's a trap |
| 4 | Win rate by which side a spot, or its drop, lies on | 45 to 55% |
| 5 | Lake ice: full-power hits at tier 1 and tier 2 | Holds; breaks |
| 6 | Feet visible on the canyon floor, from the fight's camera | Always |

## 5. What I need

- **World:** a count of how often each spot already happens near a start, and whether canyon walls of 8 to 16 bh with a 30 bh floor are a change of numbers or new work.
- **Camera:** can both fighters be framed when one is at the top of a 16 bh drop and one at the foot?
- **Encounter:** nothing. The landmark swing and the rest swing stay as they are, and row 2 is read with them as shipped.
- **Orb, once there's a picture of each:** which of the three first?

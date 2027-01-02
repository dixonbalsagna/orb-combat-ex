# Pick your ground (match setup, on paper)

UI & UX, 2026-12-22, on the EP's brief. Game Design's choices are in [where-a-fight-starts.md](../design/where-a-fight-starts.md), the kinds and pictures in Art's [rock-kinds.md](../art/rock-kinds.md). **Built to this page (2026-12-22); it shows only with World's switch** (section 5).

![The sheet, on a planet with no lava field and no worn range](img/pick-your-ground/sheet.png)

## 1. Where it lives

The setup pages have no spare row at 1280x720 (Pile-On for two has just given up a box to fit one). So **the "Planet size" row becomes "Planet"**, in two lines: "Planet", and under it the ground's name with a **›**, "Surprise me ›". The arrows sit round the size only (Left and Right step it), and **A on the row opens this sheet**. No page gains a row. It is the first piece of the [Make a planet](make-a-planet.md) page, which grows out of it.

- **On the sheet:** Planet size at the top (Left, Right, as today), then the tiles. A on a tile picks it and goes back. B goes back with nothing changed. A mouse clicks a tile.
- **Left and Right on the setup row** still step the size, so today's habit works without opening anything.

## 2. The tiles

In this order: **Surprise me** (the default), then the seven kinds. Eight tiles, three across, **each in a place of its own from the start**, so nothing moves. ("Anywhere" was taken off: beside "Surprise me" a player could not tell what it did. World's code keeps it, unused.) A found kind shows Art's picture, cropped, and its name. The shapes differ as well as the colours. The line right under the grid says what the lit one is.

The sea floor is not offered: a fight starts on dry land.

**A kind not found yet** is an empty frame with its name, quiet. It fills with its picture the moment it is found, and can be picked from then. No spinner and nothing blinks. The cursor passes empty frames.

**A kind this planet hasn't got** keeps its frame, which says "Not on this planet" once the look has ended.

**Missing means only one thing:** the planet has no fair starting spot of that kind (Game Design's ruling, 2026-12-22). A town plays no part. **In Pile-On a picked kind beats the town:** the fight starts on it, at the spot nearest a town, however far. A pick never asks for another planet.

**On Surprise me, a Pile-On starts by a town** (2026-12-22), while World's town start is on: the sheet's Surprise line then reads "In Pile-On, the fight starts by a town.", the host sends the start word `surprise`, and the joining PC's card leaves "Starts on" out.

- **The planet changes** (a new size, a new match): if the picked kind is still there it stays picked. If not, the choice goes back to Surprise me and the line says so: "This planet has no folded range, so it's a surprise."
- **The planet isn't made yet:** Surprise me is there at once and works; the frames fill as the kinds are found, with "Looking at the planet…" in the line until the look ends.
- **What you pick is what you fight on:** the setup page holds the planet's seed from the moment the sheet shows its kinds until Start.
- **A planet whose starts are all worked out ahead** (its `job` comes back done): every frame is full from the first moment, there is no look and no waiting line. The look stays for planets that aren't.
- **Surprise me never makes anyone wait.** Start before the look has ended plays the start World worked out ahead, at once; the look goes on quietly, and the match after is a new kind.
- **A kind picked by hand is always the kind played.** Only a found one can be picked. Start before the look has ended waits for the rest of it.
- **The pick beats the first fight's rule.** A first match asks World for a spot that also passes that rule (the throw lands well), and on planet 7 only the folded range has one. A picked kind without one is asked for again without the rule, so the first throw of that match may fail. Found by driving the real game, 2026-12-22.

**Remembered:** a kind is kept while the game is open. A new run of the game starts on Surprise me, and Surprise me goes on from the ground it last gave (`surprise_ground` in the preferences), so a new run's first surprise is a different ground. A picked kind files nothing.

## 3. Who picks

| | Who | What the others see |
| :--- | :--- | :--- |
| **One player** | You | |
| **Two pads, one PC** | Whoever drives the menus, as for every row today | The same screen |
| **Two PCs, hosting** | The host, the same row and sheet | The joining PC's "Before you join" card says "Starts on: Folded range" before the friend readies up |
| **Match over** | Nobody picks. **Rematch** stays where you are. **New match** goes to setup with the choice as it was | |

**On the "This match" card**, "Planet size: Medium" becomes "Planet: Medium, Folded range". The same number of lines, so the card doesn't shrink its type further.

## 4. Every word, for Legal

**Legal cleared every word here** (RL-505), but for two since, marked **new**.

| Where | Words |
| :--- | :--- |
| Row and card | "Planet", "{size}, {start}" |
| Sheet | "Where the fight starts", "Planet size", "Pick", "Back" |
| Choices | "Surprise me" |
| Kinds | "Lava field", "Rift", "Folded range", "Worn range", "Old high ground", "Old sea bed", "River and desert beds" |
| Lit tile: Surprise me | "A different kind of ground each new match." |
| Lava field | "Black rock in thin flows, with a few glowing cracks." |
| Rift | "Tall columns of dark rock, with one orange band." **new** |
| Folded range | "Mountains with layers bent into waves." |
| Worn range | "Old mountains in thin, leaning sheets." |
| Old high ground | "Huge pale blocks and round boulders." |
| Old sea bed | "Flat pale layers that step down like stairs." |
| River and desert beds | "Red cliffs with a pale band and a dark one." |
| A frame for a kind the planet lacks | "Not on this planet" **new** |
| Gone with the planet | "This planet has no {kind}, so it's a surprise." |
| Waiting | "Looking at the planet…" |
| Friend's card | "Starts on: {start}" |

## 5. How it is built

| | |
| :--- | :--- |
| **The switch** | `data/biomes/starts.json` `enabled`, with `sim/world/starts.gd` present: World's own, so the two go on together. Off, every screen and every match is as before |
| **The tile ground** (the default) | A picked ring plays on it (Rendering's `setup_of` keeps the arena) |
| **The planet** | The host hands the HUD `planet_fn` (its own `planet_part`), so the sheet reads the planet Start will play |
| **The look at it** | World's job, a share each frame. Its single steps run to a third of a second (measured on a busy PC, so only roughly), so it runs **only where no fight is running**: with the sheet open, and, once a first match has been played, on the start menu and the match-over card. Kinds are proven late in the look, so the frames fill near its end (`kindsSoFar`) |
| **The ready start** | On Surprise me the first fight, and any fight started before the look has ended, takes the start World worked out ahead (`WorldStarts.baked`), the one the match itself would use |
| **What Start sends** | `planet`, `planetGen`, `touch`, `arena` (World's, as it comes) and `start_kind`. Nothing of it is saved in the settings but Surprise me |
| **New match, Play again** | A ground picked by hand keeps its planet and its spot. On Surprise me, with the random planet on, a new planet is drawn (with it off, New match takes the planet's next start) |
| **Over a network** | The host picks. The joining PC's card says "Starts on" and the kind |
| **A long name** | Large text in a longer language: a tile's words, and the name under "Planet", step down by themselves until they fit; nothing else changes size |
| **Small or narrow screens** | Where the setup is the single card (under 1000x600, or touch) there is no planet row, as for the size today |

**A trap for whoever replaces the stand-in:** nothing of the sheet may stay in a `static var` when the game quits. A Callable of one of our scripts left in one (`UiStarts.job_override`) crashes Godot on the way out, exit 139. The check reads the sheet's statics and fails if one is added.

## Open

| Question | Whose |
| :--- | :--- |
| How long the look at the planet takes on each size (World will write it in [pick-a-kind.md](../world/pick-a-kind.md)) | World |
| The plain names of the kinds: "Rift" and "Old high ground" mean little to some. Art's pictures carry them | Narrative |
| The order. After rock follows the plates; lava waits on the new plates (Game Design) | EP |

## 6. The ice age for one spot (proposed 2026-12-23, not built)

For [the throw on other grounds](../design/the-throw-on-other-grounds.md): the same spot, frozen.

**Where:** the sheet's ninth place, bottom right, empty today. It is a switch, not a ninth tile: a plain button with no picture, because the eight tiles are kinds of ground and this is the age of the planet, on whichever of them is picked. No page gains a row, nothing moves, the d-pad reaches it like a tile, and A or a click flips it with the sheet still open.

**What it says** (all new; cleared by Legal, RL-523). Legal's condition: "ice age" stays in sentence case, as a setting's label only; never "Ice Age" as the name of a mode, a stage or an event.

| When | Words |
| :--- | :--- |
| The button | "Ice age: Off", "Ice age: On" |
| Lit, and this spot has a frozen age | "The same place, frozen. A thrown fighter slides further." |
| Lit, and it has none | "No ice age for this ground." |
| The setup row and the "This match" card, on | "Medium, Folded range, ice age" |
| The friend's card, on | "Starts on: Folded range, ice age" |

**When it works:** only on a kind picked by hand whose spot World has proved fair both as it is and frozen. Anywhere else the button stays in its place, quiet. On "Surprise me" it is quiet too. Picking a ground with no frozen age turns it Off. Like the kind, it is kept while the game is open and never written down.

**What it needs from others, so it is not a UI change alone:**

- **World:** which spots have a frozen age (none is proved today), and the start as it is at Normal together with the Cold climate step. Today any dial step throws the worked-out start away, and `dials.json` is off, where every step reads as Normal. The two cold lines on Design's page come first.
- **The hosts:** the match's setup carries the climate step, on one PC and between two.

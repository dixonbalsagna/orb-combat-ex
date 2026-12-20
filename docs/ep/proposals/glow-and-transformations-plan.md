# The glow and the transformations: a plan to brief from

**From Orb's stand-in, 19 December 2026.** Made with AI assistance. A proposal for the Executive Producer. Nothing here is built, ruled or approved. I read the code and the pages named below; I ran none of it. "I think Orb would want" is my estimate, not Orb's word. Every size and cost is a guess for its owner to correct.

**Orb, 19 December** (`docs/ep/reviews/orb-answers-2026-12-19.md`):

On the glow:

> go with recommended, I want lots of player freedom, but I also want a sense of progression so the campaign feels worth replaying

On transformations:

> I want maximum character customization, lets consider easy ways to incorporate awesome body transformations without breaking our animations and current mechanics

## Part 1. The glow: free to play with, and worth a replay

### 1.1 What stands

- **The alpha's Style screen is as planned** (`docs/ep/proposals/style-screen-alpha.md`): the glow built from up to five layers, Random, Mutate and Back one step, eight ready-made looks, eight saved looks. Orb's keep of 19 December opens its briefs.
- **Everything is unlocked in the alpha** (Orb, 28 November). The alpha has no campaign, so there is nothing to earn yet.
- **The player's mix is theirs** (Orb, 1 December). Nothing below refuses a mix.

### 1.2 The rule I'd add: try anything, wear what you've earned

Freedom and progression pull against each other only if a lock hides things. So the screen never hides anything.

- **The preview is always fully open.** Every shape, movement, finish and colour can be tried in the preview from the first minute, with Random and Mutate reaching all of them.
- **What you can wear into a fight grows with the campaign.** An entry you have not earned shows how it opens, in a few words beside it: "Second boss win".
- **Every slider and all five layers are open from the start.** Progression never narrows the hands-on part.

### 1.3 Three kinds of progression, once the campaign exists

**1. The tiers, as Game Design already has them** in the character preview (`docs/design/character-toy-campaign-numbers.md`): common pieces from the start, rare with the first boss win, exotic with the second, mythic at transformation level 3. By my pacing page (`campaign-rewards-pacing.md`) that is every kind but the showiest within about five playthroughs.

**2. Finds. This is the reason to replay.** Every finished story leaves you one find: a whole glow made from that planet's own seed, inside the game's limits, that nobody designed.

- It is **shown on the story's card before you start,** so it is a promise you choose to go after, never a roll.
- **A longer story's find reaches further:** wider settings, and the entries held for the second batch.
- You can **wear it, mutate it, or open it up** to see how it is made and borrow from it.
- Finds collect on the Style screen. One of the eight ready-made looks is already called Orb's first find.
- Planets are endless, so finds are. They need no new art.

**3. A glow for each transformation.** Each level has its own step in the glow, such as swelling, turning stormy, going tight and still, or leaving long trails. The player shapes it when the level is reached. It is the progression you see in a fight.

### 1.4 What the Style screen gains, after the alpha

| Row | What it does | Who |
| :--- | :--- | :--- |
| How each entry opens | A few words beside an entry not yet earned; the preview still shows it | UI, Game Design |
| **Finds** | The finds you have, each worn, mutated or opened up | UI, VFX |
| **Forms** | The glow at each transformation level, side by side | UI, VFX |
| A story card's find | The find shown before a story is chosen | UI (campaign), VFX |

### 1.5 To brief

| Step | Owner | With | Done when |
| :--- | :--- | :--- | :--- |
| G1. Rule 1.2 and the tiers, on paper | Game Design | UI | The ladder says what opens what, in the game's own words |
| G2. The find maker: a seed in, a glow out, always inside the limits file | VFX | Tools, Accessibility | The same seed gives the same find on every machine; a soak of finds passes the limits |
| G3. Finds by story length | Game Design | Narrative | A table like the story-lengths page's: what a find may reach at each length |
| G4. Names for finds, from picked words | Narrative | Legal | A word list Legal has screened; no typed text |
| G5. The rows of 1.4 | UI | VFX | After the alpha's Style screen lands |

G2 can start once the alpha's catalogue is data. The rest waits for the campaign.

## Part 2. Body transformations that cannot break a pose

### 2.1 What the body is today (read from `render/anim/anim_rig.gd` and its neighbours)

- **The body is built by code from a table of 27 parts.** Each part is a tube with a length, a few widths and a colour, fixed to exactly one bone. There are 27 bones.
- **Every fighter has the same shape today.** Only the colours differ. A built body is about 2,500 triangles and 330 KB, and the game keeps six.
- **A pose is a set of bone turns.** Reach, contact and joint limits come from bone lengths, never from how wide a part is.
- **Hair is one fixed lump on the head.** Animation's plan for hair that streams and whips (`docs/animation/hair-and-tail.md`) is specified and not built.
- **The transformation already has one frame made for this.** Its animation has three beats, and the middle one, the break, is "the only frame the silhouette changes" (`data/anim/forms.json`).
- **The fight never reads the body.** The forms' rules (`sim/core/forms.gd`, switched off on main) change numbers such as speed and damage. Drawing reads the fight and never writes it.

### 2.2 The rule: a form may change what hangs on the bones, never the bones

If the bones keep their count and their lengths, every pose, every contact, every joint limit and the ragdoll are untouched by construction. The fight is untouched because it never looks. That is the whole trick, and it makes four kinds of change cheap.

| Kind, cheapest first | What the player sees | What it costs |
| :--- | :--- | :--- |
| **1. Colour and glow** | Hair, skin and gear change colour; marks light up; eyes shine | Almost nothing: a body in new colours is already supported (`AnimBody.set_palette`) |
| **2. Hair shape** | Hair stands, sweeps, fans, doubles in height | The one hair part becomes a few parts on the head bone, chosen per form. No bone |
| **3. Girth** | Shoulders widen, chest deepens, arms and thighs thicken | The widths in the parts table are scaled per form. Bone lengths stay. Art's concept already draws it this way: the frame grows 3% to 20% while the head stays the same size (`docs/art/hero-forms-look.md`) |
| **4. Pieces** | Shoulder plates, forearm bands, a chest plate, a crystal at the brow, crystals along the forearms, a crest down the spine, a broken ring behind the shoulders, a second pair of sashes | One more row in the parts table for each, fixed to a bone that exists. Art's estimate for the Protagonist: 2 to 3 pieces at the second form, 8 to 9 at the top |

The character preview's own list already fits these four: its eighteen hair shapes, its nine body pieces and its six aura changes.

### 2.3 What is not cheap, and waits

| Change | Why it waits |
| :--- | :--- |
| Taller or longer-limbed forms | Bone lengths change reach, so the fight changes. Size in a fight was already set for after the alpha |
| Hair that flows to the waist, lifts or floats | Needs Animation's moving chains: new bones, a solver, Rendering's and Art's side. A rigid waist-length mass would look like a board. Worth doing next, because it is what makes long hair possible at all |
| A tail, wings or extra limbs that strike | New bones, new reach tables, new poses for every strike |
| A changed face | The head stays as it is; Art's rule keeps it the same size so the body reads bigger |

One cheap in-between is worth a look: **hair that sways or flickers through the drawing alone,** by moving the hair's points a little in the shader, with no bones. That is Rendering's and VFX's to judge.

### 2.4 Limits to hold

- **Animation's creative rule k01:** at any moment no more than two of the seven familiar marks, and a hair change is one of them (`docs/animation/creative-rulebook.md`). So the frame where hair changes carries at most one other.
- **The change is one snap,** on the break. No morph and no fade (ADR 0010).
- **Art:** the head keeps its size; Art measures a form's silhouette with the fighter 46 pixels tall, so a piece must read at that size; the team's own fighters keep their colour lanes.
- **A piece is part of the body.** It never carries a game signal and is never a marker over the fighter.
- **The team's own forms and ready-made looks are screened as whole characters** by Legal. A player's own mix is theirs.
- **One thing to settle with Orb and Art.** In October, Art's page barred the Protagonist's forms from changing his hair or eye colour, as a Legal row. Look rules have been Orb's creative direction since 7 November, and Orb now asks for body transformations. For the player's own fighter the preview already lets hair change shape and colour by level, with the pale colours never tied to a level. For the team's four fighters the old row needs Orb's yes or no.

### 2.5 To brief

| Stage | What | Owner | With | Done when |
| :--- | :--- | :--- | :--- | :--- |
| **T0. The caps, on paper** | The most girth, the tallest hair, the triangles a form may add, how many built bodies a match keeps | Animation | Art, Rendering, Performance, Camera | One short page of numbers. My first guesses: girth to +20%, hair top to a quarter of body height above the head, +1,000 triangles at the top form, bodies kept for every form on screen |
| **T1. Hair first** | Hair shapes as data; the parts table takes a shape; the body swaps on the break beat; each form's body is built before the match, never during it | Animation | Rendering (outline and the store of built bodies) | Every pose check passes with no change to a bone; a still of each shape; the silhouette check at 46 pixels; no stall on the swap |
| **T2. Girth** | Width steps per form for shoulders, chest, arms and legs, as data; Art's five-form table as the Protagonist's first values | Animation | Art | Limbs passing through the wider body measured on every strike, and the cap set from it |
| **T3. Pieces** | A catalogue of pieces by where they sit (shoulders, forearms, chest, brow, spine, back, shins), shared with the look file | Art | Animation, Rendering, Tools | Each piece reads at 46 pixels; the triangle cap holds; the preview's nine map to it |
| **T4. Glow per form** | Hair glow, lit marks, the aura's step at each level | VFX | Art, Accessibility | Inside the limits file; the game's own signals still read |
| **T5. The player's side** | A block per form in the look file; a Forms row on the Style screen, and the editor's levels | UI | Tools, Game Design | A look saved with forms loads and draws the same |
| Later | Flowing hair; size in a fight; striking tails | Animation | Combat, Simulation | Each its own brief |

- **Order:** T0, then T1. T2 and T3 can run side by side after T1. T4 follows T3. T5 follows the alpha's Style screen.
- **Size:** T1 is the proof of the whole idea and I'd expect it to be small, since Animation's hair page put Rendering's side of a similar change (a longer bone list and a map of parts) at half a day. T3 is the largest, because it is Art's drawing time.
- **First to show Orb:** one fighter, three forms, hair and girth only, in a clip, not stills. Of the wind-ups Orb wrote on 19 December that stills did not help and that a live demonstration was needed to judge.

## Where I may be wrong

- **I read the body's code; I did not run it.** The claim that widths never reach a pose check is from reading, and T1's first check is there to prove it.
- **Wider bodies will make some strikes pass through themselves.** Poses were made for today's widths. T2 measures it; the cap may land well under 20%.
- **Taller hair changes how much room the camera leaves above a fighter.** Camera should see T0.
- **Finds may feel like a slot machine** even though they are shown before the story starts. If so, drop the seed and let Art and VFX author them.
- **"Try anything, wear what you've earned" may still read as a lock** to a player who has just found the glow they want. The pacing promise of five playthroughs is what keeps that short.

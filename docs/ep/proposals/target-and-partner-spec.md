# Who you hit, and where your partner is: one spec

Orb's stand-in, 2026-12-07 (Monday evening), for the EP. A proposal: nothing here is built, ruled or approved. **Third cut, the same night.** The second was corrected from the three fact sheets (section 9 names them and says what each changed). This one folds in Game Design's rulings (`docs/design/rulings-2026-12-07.md`, "Target and partner"): hold to chase in Pile-On is a yes with conditions, the turn-on-the-striker rule is a yes for later, and section 4 changed in five places. Where the ruling and my earlier cut differed, the ruling won; each such place says so.

**Orb's brief (2026-12-07):** "switching focus between targets, so the player always feels like they're attacking the fighter they intend to, at the very least it should not be a surprise or frustrating when the fighter targets an opponent they didn't expect or intend. along those lines, being able to close distance with your co-op partner when you want to team up, or conversely splitting up if you want to take on an opponent somewhere else."

**What I read.** The code on main at f27e3e6e, whose game files are the same as the build Orb plays (fdc0ed4d; the two commits since are documents): `sim/director/horde.gd`, `sim/core/horde.gd`, `sim/core/roster.gd`, `sim/director/outside.gd`, `sim/core/cross.gd`, the press path in `sim/director/exchange.gd` and `stick.gd`, the shot's aim in `blast.gd`, the facing line in `sim/core/fighter.gd`, the camera's Pile-On roster in `render/camera/split_rig.gd`, the edge pointers in `ui/hud/ui_hud.gd`, and the default pad layout. Against Game Design's pages (`docs/design/horde-first-size.md`, `two-v-two.md`), Research's study (`docs/research/co-op-brawler-part-2.md`, B and D), Orb's rules, and the three sheets. **Read, not run,** by me and by all three sheets.

Sections 10 and 11 are written for Orb and use no team words. The rest is for the team.

**Added 2026-12-09:** section 12, my provisional answers to Orb's four questions, so steps 5 and 6 can be built behind a switch before Orb has played. Orb's own answers override it. **The same day,** Game Design's three provisional rulings (`docs/design/rulings-2026-12-09.md`) are folded into sections 4 and 7: the hold with no target, where the turn points, the leash, and the partner flight. Each place is marked "provisional, 2026-12-09".

## 1. In short

1. **One rule for every mode: you have one target, and it stays yours until you change it.** Today in Pile-On every press picks again, which is where the surprises come from.
2. **You change it three ways:** push a stick at someone as you press; tap the D-pad left or right; or your target goes down.
3. **You always see who it is without anything drawn on them:** your fighter turns to face them, the picture holds them, and they square up to you when you pick them. A change always makes the same small sound.
4. **Nothing flies you anywhere on a tap.** A tap reaches as far as the lunge. *Holding* an attack flies you to a far target, and letting go stops you.
5. **Your partner can be that target.** D-pad down makes your partner who you are headed for; hold an attack and you fly to them. Splitting off is the same with an enemy: D-pad left or right to one elsewhere, hold to go.

## 2. Today: every way a press picks a target

| Mode | A press goes to | When it is chosen | What can change it |
| :--- | :--- | :--- | :--- |
| **Versus and Solo, one against one** | The one opponent (`SimRoster.opp`). The stick shapes the move, never who | Never chosen: there is one | Nothing. No surprise possible |
| **One against several** (the Empress's guards, parked) | Everyone but the first fighter targets the first; the first targets the second | Fixed by starting place | Nothing |
| **Team Battle, separate fights** (the network build's `--lan-2v2`) | Your own fight's opponent, fixed from the start. Nothing reaches the other fight. Your partner is never in your picture | Never | Nothing. `SimStage.trade` could swap partners between fights; it exists and nothing calls it |
| **Team Battle, together** (`--lan-2v2-together`; its switches are off on main) | Your own opponent. But if an enemy of the other fight is within 3 body heights **and nearer than your own**, a light or heavy is a single blow at that one (`DirOutside.focusAcross`). A shot does the same out to 40. Once your own fight is won, every press flies to the nearest enemy anywhere | At each press, by distance alone | Only who is nearer at that instant. No stick, no button |
| **Pile-On** (what Orb plays tomorrow) | The nearest enemy inside the lunge's reach (17.8 body heights), in front or behind, **on the side the left stick is pushed** if it is pushed past half (`DirHorde._pick`). Nobody in reach: a swing at the air, said | **At every X, Y or B press**, the kept press of a string included | The left stick's left or right. Nothing else |
| Pile-On, a shot (RB with X or Y) | Whoever your last punch went to, or the nearest once that one fell (the "mark", through `SimRoster.opp`) | Not at the shot's press at all | Only a punch at someone else, or the quiet change when that one falls |
| Pile-On, a right-stick strike | The same pick as a face button | At the press | The **left** stick's side. The right stick's own direction is not read for it |

Things that hold today and should be kept:
- A dodge or a guard press calls a lunge off at once, at no cost.
- A press never flies you past the lunge's reach.
- Shots and blasts pass through your partner, and no press ever picks them. No friendly fire (Orb's answer 6).
- Being hit by someone never changes who you are attacking.
- With two players on one PC in Pile-On, the picture already becomes one when you close on your partner and splits when you part, eased (Camera's sheet).

## 3. The surprise cases, each with its fix

All in the build Orb plays unless marked. "Body height" is bh. Encounter's sheet lists the same six at the root of these (its "where a player can fly at someone he didn't mean").

| # | What happens | Why | Fix (section 4's rule) |
| ---: | :--- | :--- | :--- |
| S1 | **The hop.** You are hitting a tough enemy; a weak one circles a step nearer; your next press goes to the weak one, even if it is behind you | Every press takes the nearest. There is no memory of who you were hitting | Your target is kept until you change it or it falls. With no target and no stick, nobody behind you past 8 bh is ever picked |
| S2 | **The long jump the wrong way.** You back off to the right from an enemy at arm's length and press: you fly up to 17.8 bh to the right at someone else | With the stick past half, *any* enemy on that side, however far, beats *any* enemy on the other side, however near (`horde.gd:560`) | Pointing counts only inside a narrow cone, and while you are trading blows the left stick doesn't re-pick at all |
| S3 | **Up and down don't count.** An enemy is above you, you push up and press: the stick is ignored and the nearest is taken | Only the stick's left and right are read (`heldMx`) | The stick's full direction is read |
| S4 | **The right stick points, the left stick decides.** You flick the right stick at the enemy on your left; the left stick is leaning right; you go right | A right-stick strike is handed on as a plain press, and the pick reads the left stick | A right-stick strike is aimed by the right stick (ruling in section 4) |
| S5 | **The shot at the wrong one.** You punch one enemy, turn, hold RB and fire at the one in front: the shot flies at the one you punched | A shot goes to the mark, which only a punch moves | A shot follows the same rule as a blow, chosen at its own press |
| S6 | **The quiet change.** Your target falls and you are given the nearest enemy, anywhere, with no sign. Your next shot goes there | The mark moves by itself (`_marks`) | When your target falls you get someone near and in front or nobody, and the change makes its sound |
| S7 | **The body language lies.** Your fighter stands facing the last enemy you hit, and the next press goes to another | Facing follows the mark; the pick doesn't | With one kept target, facing and pick are the same thing |
| S8 | **The jump after a knock-out.** Your target falls and a press you had already made is thrown at the nearest enemy in reach, up to 17.8 bh away | The kept press picks afresh over the whole reach. Game Design's page says a string steps to the next body "within 1.5 bh"; I could not find that limit in the code or the data, and no sheet mentions one | A kept press steps only to a body within 1.5 bh. A fresh press may lunge. Game Design: this is its rule already, so step 1 fixes a bug; it isn't a new rule |
| S9 | **Lunging at someone you can't see.** The picture frames the enemies that are attacking *you* within 8 bh. Your press can pick one 15 bh off that is attacking your partner | The camera goes by who is on you; the pick goes by who is near | The picture holds your target, and with no stick the pick prefers who is in front and near |
| S10 | **Swinging at the air with the fight elsewhere.** All three are on your partner, 20 bh away. Every press is a swing at the air | The agency rule: a tap never flies you (kept) | The swing turns you to face the nearest enemy; holding the press goes there |
| S11 | **Team Battle together: the flip.** Two fights drift together; as bodies circle, "nearer than my own" changes from tick to tick. One press goes to your opponent, the next is a blow at the other, which hovers half a second and whiffs if he isn't open. A shot does it out to 40 bh, most of a screen | Distance alone decides, at each press | The same kept target and the same ways of changing it |
| S12 | **Team Battle together: your fight is won.** Every press now flies to the nearest enemy, however far | The rule after a KO | Game Design's ruling: your target eases to the other fight by itself, with the change's sound and rumble. A tap still reaches only the lunge; a hold flies. Today's tap-flight (`outside.gd:73`) is removed in step 7 |
| S13 | Between waves the mark can be a place with nobody in it | The mark names a slot | A target is a body in the fight or nothing. *(Nobody has checked what a shot does then.)* |

## 4. The rule

**Each player has one target, or nobody.** It lives in the sim, is part of the match's hash, and is the only thing a press, a shot, the fighter's facing and the camera read. In Pile-On it is the mark a player already has (hashed today, Encounter's sheet); what changes is what moves it. A target is an enemy in the fight, or, for flying only, your partner (section 7).

**At a press** (a face button, a right-stick strike, a shot), in this order:

1. **Pointed.** A stick pushed past half picks the enemy nearest its line inside a cone of 45° either side, within the press's reach, in any direction. A farther enemy beats a nearer one only if it is more on the line by more than a body height (the near-tie number): among enemies within 1 bh of the best line, the nearest to you is taken, so pointing never flies you past the enemy beside you to one barely straighter; your target's own near tie, below, is checked first (Game Design, provisional, 2026-12-09).
   - A face button and a shot read the **left** stick. A right-stick strike reads the **right** stick, by the ruling below.
   - **While you are trading blows** (your target is within 2 bh), **the left stick never re-picks, in any mode.** Game Design's ruling; it replaces my 8 bh guard. Orb's rule is that the left stick moves and defends and the right hand attacks; backing off while pressing would point at whoever is behind; and in Team Battle the stick also shapes the move, so a push meant for a launch would become a new target. While trading you change target with the D-pad, or in Pile-On with a right-stick flick at someone. Past 2 bh, the left stick's cone stands.
   - **A near tie keeps your target,** only while your target is within the press's reach. Someone else must be clearly the one pointed at (first value: nearer the stick's line by a body height's worth). Camera's sheet asked for this so the pick and the picture don't flicker while bodies jostle. With your target past reach, the press picks the enemy pointed at, said `point`, so X never swings at the air at someone you are pointing at; the far target is still kept with no stick, and by step 5's hold (Game Design, provisional, 2026-12-09).
2. **Kept.** Otherwise your target, if it is still in the fight and in reach. With your target past the press's reach, an enemy within 2 bh comes first: the nearest on any side, the one in front first, is hit and becomes your target, said `press`; with nobody that near, a tap swings at the air and your target is kept, and step 5's flight to the far target needs nobody within 2 bh, or the D-pad, because a hold on a press that hit someone is an ordinary held press (Game Design, provisional, 2026-12-09).
3. **Near.** With no target and no stick: the nearest enemy within 8 bh on any side, the one in front first.
4. **In front.** Otherwise the nearest enemy in front of you within reach. (Game Design's steps 3 and 4. My "nearest within reach" kept a lunge of up to 17.8 bh at someone behind you; an enemy behind you past 8 bh now needs a stick, the D-pad, or the turn from step 5.)
5. **Nobody.** A swing at the air, as today, and your fighter turns. No flight on a tap, and a tap sets no target. Where the turn points (Game Design, provisional, 2026-12-09):
   - with a stick pushed past half, to the enemy nearest its line inside the 45° cone, **out to the leash (30 bh)**. Past 2 bh only: the left stick still never re-picks while you are trading blows;
   - otherwise to the nearest enemy anywhere, as before.
   - The far cone serves only a press that found nobody to hit. A press that hits someone in reach (steps 1 to 4) is unchanged, and leaving a target in reach for a far enemy is the D-pad's job. The pick is made at the press, before anyone knows whether it is a tap or a hold, so a tap's meaning never depends on what you do next.

**The right stick: does a flick mean "that one" or "the away move"?** Controls' sheet asks the spec to rule, because a right-stick push is read as toward or away from your target, and "away" is a move of its own.
- **In Pile-On's first size, the flick means "that one".** A blow there is a light, a medium or a heavy by weight; I found no away move against the weak enemies (Encounter to confirm). So the direction is free to choose with.
- **Wherever the four strikes exist** (one against one, Team Battle, and Pile-On once its enemies have them): **the move wins while you are trading blows.** Within 2 bh of your target, a flick away is the away move, always. Out of that distance, a **full, quick flick** at an enemy inside the cone picks them, and the strike is thrown toward them. A slow push never changes the target.
- **A strike keeps the target it started with** (Controls). A change of target swaps which screen side is "toward", so it only ever happens at a press, never mid-strike.

**The left stick is the weaker pointer.** Controls warns that you hold it to move, so backing away while attacking points at whoever is behind you. Game Design's ruling settles the worst of it: it never re-picks while you are trading blows. Past 2 bh the cone and the near-tie rule guard it. If Orb's play or QA's read still finds retreat switches out there, the left stick can drop to a tie-break (it picks only when you have no target) by one number in the data.

**Your target changes only when:**
- you point at someone else as you press (1);
- your press takes one: from nobody, by steps 3 and 4, or the enemy on you when your target is past reach (step 2). Said `press` (Game Design, provisional, 2026-12-09);
- you tap the D-pad (section 5);
- it goes down or leaves: your target becomes the nearest enemy in front within 8 bh, else nobody, and the change makes its sound. In Pile-On it never becomes someone across the field by itself;
- **in Team Battle only** (Game Design's earlier ruling, kept): once your own fight is won and the only enemies left are in the other fight, your target eases across to them by itself, with the same sound and rumble. A tap still doesn't fly you; a hold does;
- you press escape (the right stick's click): nobody. A dodge does **not** drop it. In Pile-On you dodge all the time, and losing your target each time would bring the hop back;
- you open the gap past the leash (30 bh, the number enemies already use) by flying away: nobody. The leash drops a target only while the gap is growing. A target picked past 30 bh, by the D-pad or by the hold's take, is kept while the gap closes or holds (Game Design, provisional, 2026-12-09);
- you hold an attack with no target (the hold's take, below);
- the partner heading arms, lapses or arrives (section 7).

**It never changes** because someone else hit you, because someone came nearer, or mid-swing.

**A kept press** (pressed before the last blow landed) goes to your target. If your target has fallen, it steps to a body within 1.5 bh or is dropped with its said cue. It never takes a new body further off than 1.5 bh by itself. This is Game Design's rule already (the Pile-On page's section 6); the code doesn't do it, so step 1 fixes a bug. A right-stick flick made while a blow is on its way picks its body when the flick is made (step 1's cone, reach and near tie): if that is someone other than your target, the kept blow goes to them when it is thrown, as long as they stand and are in reach, whether or not the last blow's body fell, and they become your target, said `point`; if the flick picked your target or nobody, or its body has gone, it is a kept press like any other, and a kept face-button press never re-picks (Game Design, provisional, 2026-12-09).

**In Team Battle,** a target who is in an exchange with your partner takes a single blow from outside, not an entry into their brawl (Game Design's rule, kept). Pile-On has no exchanges.

**Hold to go: ruled yes for Pile-On** (Game Design, 2026-12-07; its Pile-On page's section 6 is amended by one sentence). Your target is past the lunge's reach: a tap swings at the air, as before. Holding the attack flies you to it. The conditions:
- only when your target is past the lunge's reach at the press. Inside reach a held press is unchanged;
- it starts after a hold of 10 ticks (data). Before that it is the tap's swing at the air;
- it flies after **your own target only** (pointed or kept), no faster than flat-out flight;
- **with no target, the hold takes one** (Game Design, provisional, 2026-12-09). The press swings and turns you by step 5. After its 10 ticks the hold takes the enemy you were turned to face as your target, with the change's sound, and flies by these conditions. The turn comes first and the flight 10 ticks later, so the press shows where it will go before it travels. A tap never takes a target: a tap isn't the choice of a far enemy;
- in reach, the ordinary lunge with its wind-up takes over, so the arrival can still be read and called off;
- letting go, a dodge or a guard stops it at once, at no cost. You can be hit on the way;
- if the target falls mid-chase you stop where you are. The chase never moves to someone else.

**The rows that prove it** (Game Design's, across the thousand seeded runs):
- **0 chase ticks without the attack held.**
- **0 target changes from any cause besides pointing, the switch, a fall, the leash, escape, a press that takes a target (`press`: from nobody by steps 3 and 4, or the enemy on you by step 2), the ease across (Team Battle), the hold's take, and the partner heading's arming, lapse and arrival.** Each change makes the change sound. Game Design's row named the first four; the EP added escape and the ease across (2026-12-07); Game Design added the hold's take, the partner heading and the press's own pick (provisional, 2026-12-09). `horde_check` counts `press` in two parts, from nobody and from a far target, to show how often the second fires.
- **0 holds that go nowhere:** every attack held 10 ticks or more, with nobody in reach and an enemy in the fight, starts a flight (provisional, 2026-12-09).

**The numbers are data** (first values, accepted by Game Design as data): cone 45°, trading distance 2 bh, near 8 bh, near-tie 1 bh, string step 1.5 bh, leash 30 bh, hold time before flying 10 ticks, the partner heading's window 120 ticks (`partner.armTicks`).

## 5. The switch: D-pad left and right

- **What it does.** A tap moves your target to the previous or next enemy: the next one further left or further right of your current target as you see them, wrapping round. It reaches **every enemy in the fight**, the ones past your lunge included. That is how you pick the enemy on your partner.
- **What it never does.** It throws no blow, moves you nowhere, and costs nothing.
- **Its feel.** Your fighter turns their head and chest to the new target at once. The picture eases over to hold both of you in about a fifth of a second (Game Design's 12 ticks). The new target squares up to you. One sharp tick of rumble on your pad and one short sound from the target's side. Nothing snaps and nothing is drawn on anyone. With nobody to switch to: the refusal knock that exists.
- **Why the D-pad** (Controls' sheet):
  - It is free for nearly everyone. It only mirrors the right stick when that setting is on (by itself on a pad with no right stick); then the Back button is "next", as Game Design ruled on 2026-11-01.
  - The right stick's click is taken by escape, and a hold there would delay it. The triggers with a face button are kept for the special moves. So I dropped my first cut's "click the right stick" option.
  - These presses aren't attacks, so a left thumb on the D-pad doesn't break "the right hand attacks".
  - Its cost is the left thumb leaving the move stick for a moment. So the press keeps the stick's last push for about 6 ticks, for every grip (Controls' claw rule).
- **When you need it.** To choose without attacking, to reach far enemies, and, since the left stick doesn't re-pick while you are trading blows, to change target in the middle of a fight (in Pile-On a right-stick flick does that too). Out of a fight, pointing does most of the work.
- **Keyboard:** Controls' suggested keys (U and O for one player; its sheet has the rest).
- **When the fight's bearing turns** (Orb's ring at any angle), left and right mean left and right on the screen. The input layer maps that to the world, as it already does for the right stick.

## 6. What tells you who you'll hit (nothing drawn over a fighter)

1. **Your fighter faces them.** Head and chest turn to the target whenever you are free, up and down included. Today the body only flips left or right. Camera's sheet calls this the strongest cue there is. (Animation, Combat.)
2. **The picture holds them.** Your target keeps full weight in your view, so it is never the body the frame drops; a far target pulls the picture toward it, eased, and never during a hit's freeze. A target off the screen gets the edge pointer. (Camera. With a kept target the camera reads the target itself. It also reads one read-only field from the sim, "who the next press would take", and the picture holds that body too: for a pointed press and for a press with no target, so you see who a press would lunge at before you press. Never during a blow, when the next press goes to your target (2026-12-09).)
3. **They answer.** When you pick an enemy it turns to square up to you: one short pose, the enemy's own. It reads as "that one knows". (Animation, on Encounter's cue.)
4. **A sound and a rumble tick where a change could surprise you,** the sound from the target's side. A change you didn't make is never silent; a change that comes with your own blow or your own knock-out is carried by that blow and adds nothing. Which change gets what, how strong, and how often is in `docs/ep/proposals/target-feel-spec.md`, which replaces my first cut's "on every change, the same each time" (2026-12-09). Keyboard players have no rumble, so the body cue and the sound must each work alone. (Audio, Controls.)
5. **The wind-up points before it travels.** A lunge's first moments show its direction, and dodge or guard calls it off free. This exists; the play page should teach it.
6. **Held back for Orb's word:** a thin outline in the player's colour on the target, **off by default**, as a setting. It is the clearest cue and also the closest to a marker over a fighter, which Orb has rejected. Question 4. (UI could instead tint the target's edge triangle when it is off screen; that is not over a fighter and needs no ruling.)

## 7. Your partner: teaming up and splitting off

**Finding them (Pile-On).** Most likely the filled pointer at the screen's edge with their distance, **not confirmed**. In Pile-On the camera's pair is the two players (Camera's sheet), and the HUD's pointer code runs over the pair's two slots and points each toward the other (`ui/widgets/ui_split.gd` `pointers`), so as I read it the pointer a far rival has in Versus points at your partner here. Nobody has run it, and no sheet says so for Pile-On. Orb's play answers it (section 10, item 7). If there is none, a partner pointer joins step 6. On one PC the picture splits into a side each when you part and becomes one again as you close, eased.

**Teaming up: D-pad down.** Controls' sheet proposed it, and it is better than my first cut's "hold the D-pad", which kept the left thumb off the move stick for the whole flight. **Ruled yes by Game Design, provisional, 2026-12-09** (`docs/design/rulings-2026-12-09.md`), to be built behind its own switch, off on main. Orb's question 3 still decides whether it stays.
- **A tap of D-pad down arms the heading.** Your fighter turns to face your partner and the picture leans their way. Two light taps of rumble and a sound of its own. It stays armed for 120 ticks (`partner.armTicks`).
- **Hold an attack while it is armed and you fly to them,** flat out, from any distance beyond the arrival spot, which is two body heights to their side. The six conditions of hold to go (section 4) apply, with "your partner" for "your target", except "only past the lunge's reach", which doesn't fit a partner.
- **Letting go stops you and restarts the 120 ticks,** so you can let go, look, and hold again. A dodge or a guard calls the flight off.
- **Someone on you comes first.** A press with an enemy within 2 bh, tap or hold, hits that enemy and ends the heading.
- **A tap while armed, with no enemy within 2 bh, is a swing where you stand.** It is no lunge at your old target and nothing toward your partner. The heading stays armed and its window keeps running.
- **No blow ever lands on your partner.**
- **The heading ends:**
  - on arrival: your target becomes your partner's target, with the usual sound. You have joined their fight;
  - on the lapse, 120 ticks with no hold: your last target is yours again, with the sound;
  - when your partner goes down or leaves: you stop where you are, with the sound;
  - on D-pad left or right, on pointing at an enemy as you press, or on escape.
- **It is no faster than flying flat out yourself,** it passes through nothing, and you can be hit on the way.
- **The enemies on you follow you** at their own speed, slower than yours, as they do today. So flying to your partner brings the fights together. That is the team-up.
- **The rows that prove it** (with the switch on, across the thousand seeded runs): 0 partner-flight ticks without the attack held; 0 headings armed past 120 ticks without a hold; 0 taps whose line runs toward the partner; 0 blows landing on a partner.

**Calling: D-pad up.** Your fighter says a line, and your pointer pulses once at the edge of your partner's screen. No movement. (Game Design's free "I need you" call, 2026-11-01.)

**Splitting off.** D-pad left or right to an enemy elsewhere, then hold an attack to go. Or simply fly: the enemies on you come with you. **Breaking away needs no new button** (Controls): escape and a dodge away already carry you off, and escape drops your target.

**Pulling an enemy off your partner: ruled yes, for later** (Game Design, 2026-12-07; step 9 here, which its page cites as step 8 from my first cut). Today an enemy keeps attacking whoever it chose until that player goes down, leaves or flies 30 bh away, and hitting it doesn't turn it. The rule, after Orb has played steps 1 to 6:
- an enemy struck by the player it is *not* attacking, with 2 blows that land unguarded within 120 ticks, turns on the striker;
- never mid wind-up;
- once turned it keeps its new choice for at least 180 ticks, so two players can't keep it turning and never let it swing;
- never with only one player up;
- its cue is the squaring-up pose of section 6;
- data keys `pull.hits` 2, `pull.windowTicks` 120, `pull.holdTicks` 180;
- QA's row: an enemy's time between swings with two players stays within 10% of one player's.

**The camera** (Camera's sheet: in Pile-On none of this needs a new rule, only testing).
- The panes open when keeping both in one view would make a fighter shorter than 0.055 of the screen's height, and merge above 0.07, each eased, with no split in a match's first 3 seconds.
- **Three things to test with a regroup,** because a regroup is a rush toward the partner:
  - Camera's two parked easing fixes (the rush-closing and horde-tail ones, due in window 9b) must be in;
  - two players flying at each other may merge on arrival and overshoot into a split again: a pass-by must not pump the picture;
  - a regroup from high in the air to a partner on the ground can leave one under the frame's edge for a moment.
- **Over a network:** each PC runs the same rig on the same match. Which player each PC puts in which pane is unverified (Netcode).
- Your picture is never taken to show your partner's fight.

**Team Battle is harder, and needs a ruling.** In separate fights your partner is never in your picture and nothing reaches them. Going to your partner there means a trade of partners between the two fights (`SimStage.trade`, refused while either fight is busy) or the "together" rules, plus the planned eased focus switch and a decision on **whose fight the picture follows** (Camera, Encounter). I'd build Pile-On first and bring Team Battle that ruling with a played Pile-On behind it.

**The computer partner** (Pile-On's first size has none, and Game Design's ruling on computer seats is open; these are the rules for when it exists, from Research's study D and Game Design's "one order"):
- By default it fights beside you: it keeps within 8 bh, takes your target, and never lands the knock-out unless you leave it for two seconds.
- It takes another enemy by itself only when that enemy is winding up on you from behind.
- **Your same two presses work on it:** D-pad up calls it to you; D-pad down and a held attack flies you to it.
- **One order,** on a second tap of D-pad up: "stay close" or "go ahead". Going ahead, it takes the enemy furthest from your target.
- It writes inputs inside the sim with keyed draws, as the opponent's computer does.

## 8. Is it mechanically sound?

- **Deterministic.** The target is sim state and hashed. No draw is added.
- **The input record has room, just.** Its second word has 5 spare bits of 32. Previous, next, partner and call take 4. That needs lines from Simulation, Netcode and Tools, and leaves one bit, so the next new button will need a wider record.
- **Agency (Orb: "PLAYER AGENCY MUST BE RESPECTED").** Every flight is a hold that ends on release. No tap, no enemy and no rule moves the player. The game picks for the player only when their target falls, and then only someone near and in front, with the sound.
- **No free escape.** Flying to your partner is no faster than flying flat out yourself, isn't safe from blows, and the enemies on you follow.
- **No friendly fire.** A partner is only ever a place to fly to.
- **The wrapped world.** Every distance, cone and "next to the left" is taken along the shortest arc.
- **One against one doesn't change.** With one opponent every step of the rule gives that opponent, and the D-pad presses do nothing. Pile-On isn't in the golden's matches, so the golden doesn't move (Encounter); the gate proves it.
- **Mashing.** A player who only mashes X now stays on one enemy until it falls, then takes the next near one. I expect that to make mashing a little stronger against a tough enemy and a little weaker at clearing weak ones. QA's mash read should say.
- **The two-pad checklist** has no row that uses the D-pad, and its match has no partner. A co-op version needs its own rows, and a D-pad press on a returning pad must be swallowed as A is (Controls).

## 9. Build order, owners, size

Line counts are Encounter's; the rest are my guesses for the owners to correct.

| # | Step | Owners | Size | Why this order |
| ---: | :--- | :--- | :--- | :--- |
| 1 | The kept target in Pile-On: section 4's order, the cone, the near tie, no left-stick re-pick while trading, the right stick aiming its own strike, shots on the same rule, the kept press's 1.5 bh step (a bug fix against Game Design's page), the change's cue. Data keys, `horde_check` rows, the "0 unexplained target changes" row, the mash re-read | Encounter (`horde.gd` only: about 40 to 80 lines), Simulation (a grant if the state goes in the core), Game Design (numbers), QA | Small to medium | It removes S1 to S8 and S13 with no new button. The biggest gain for Orb's complaint |
| 2 | Seeing it: the head and chest turn, the squaring-up pose, the panned sound, the rumble kinds | Animation, Combat, Audio, Controls | Small | Makes step 1 legible |
| 3 | The picture holds your target (S9); the sim's read-only "who would be picked" field | Camera, Simulation | Medium | Needs step 1's state |
| 4 | The D-pad: previous and next, the input record's bits, keyboard keys, the hint row and settings words, co-op rows for the two-pad checklist | Controls, Encounter, Simulation, Netcode, Tools, UI; Legal reads the words | Medium | First new input |
| 5 | Hold to go in Pile-On (S10), by Game Design's six conditions, with the "0 chase ticks without the attack held" row | Encounter (Game Design has ruled and amended its page) | Small | Makes a far target useful |
| 6 | The partner: D-pad down and up, the rush to a partner (about 40 to 80 lines in Pile-On), the regroup's three camera tests, the line and the pulse. **The flight on the held attack is ruled provisionally (Game Design, 2026-12-09) and goes behind its own switch, off on main; Orb's question 3 decides whether it stays.** The call (D-pad up) doesn't depend on it | Controls, Encounter, Camera, Audio, UI, Narrative | Medium | After Camera's two fixes land in 9b |
| 7 | Team Battle together on the same rule (S11, S12): `outside.gd`, about 50 to 100 lines, behind its switch. The tap-flight after a won fight goes (`outside.gd:73`); the ease across and the single blow from outside on a target in your partner's exchange stay | Encounter, Game Design | Small to medium | Not played over a network yet |
| 8 | Team Battle in separate fights: the ruling on whose fight the picture follows, then the trade (about 60 to 120 lines) and the eased focus switch | Game Design and Camera first; then Encounter, Simulation, Netcode | Medium to large | Needs a ruling, and a played Pile-On behind it |
| 9 | Pulling an enemy off your partner (ruled, with its three data keys and QA's swing-rate row); the computer partner and its one order (Game Design's ruling on computer seats still open) | Encounter, QA; Game Design first for the computer partner | Medium, then large | After Orb has played steps 1 to 6 |

Steps 1 to 3 need no decision from Orb and could be built while the answers come. About 15 to 25M tokens for steps 1 to 7 *(my estimate)*.

**The three sheets, and what each changed here:**
- **Controls,** `docs/controls/facts/target-partner-inputs-2026-12-08.md`: the D-pad is free and the right stick's click is not; D-pad down for the partner and up for the call; break away needs no button; the right stick's clash with the away move (ruled in section 4); the rumble and the panned sound; the input record's spare bits.
- **Camera,** `docs/camera/facts/partner-split-merge-2026-12-08.md`: Pile-On's picture already follows team-up and split-off; the pair in Pile-On is the two players; the near-tie rule; the three regroup tests; Team Battle's missing partner view.
- **Encounter,** `docs/director/facts/target-choice-2026-12-08.md`: the six root cases (they match S1, S5, S6, S11 and S12; none of mine was contradicted); the quiet change (S6, which I had folded into another row); the two Team Battle forms; the line counts.

**Still unverified by anyone:**
1. Whether a kept press really picks over the whole reach (S8). I read it so; no sheet speaks to the 1.5 bh step.
2. What a shot does between waves (S13).
3. That no away move exists against Pile-On's enemies (the right-stick ruling leans on it).
4. Which player each PC puts in which pane over a network (an open item for Netcode).
5. Whether Pile-On's filled edge pointer points at your partner (read so by me in the HUD code; unrun; Orb's item 7 asks).

## 10. For Orb's play page (two minutes, plain words)

**What these are.** You asked for two things: that you always hit who you mean to, and that you and your partner can team up or split up when you want. Nothing is changed in tomorrow's build yet. Here is how it works today, so you can feel where it goes wrong, and what we plan.

**Try these tomorrow, and notice:**

1. **Who a press goes for.** With the left stick at rest, each press goes for whoever is nearest *at that moment*, in front of you or behind. Hit a tough enemy twice while a weak one drifts in close. Does your third hit jump to the weak one? That jump is the first thing we want to remove: your target should stay yours.
2. **Pushing the stick.** Push the left stick left or right as you press, and you go for someone on that side, even a far one. Try backing away from an enemy next to you while pressing X: you may fly off the other way at someone distant. Up and down don't count yet: try an enemy above you.
3. **The right stick.** Flick the right stick at an enemy on one side while the left stick leans the other way. Today the left stick decides.
4. **Shots.** Punch one enemy, then hold RB and press X while pushing toward another. Today the shot flies at the one you punched.
5. **Calling it off.** If your fighter winds up toward the wrong enemy, tap dodge (LT) or guard (LB). The lunge stops at once and costs nothing. This works today.
6. **Out of reach.** When every enemy is far off, a press swings at the air. It never flies you across the field; that is on purpose.
7. **Your partner.** Fly well away from Orb 2, then get back to them. Is there a pointer to Orb 2 at the edge of your screen when you're apart, and is it enough to find them? What does your screen do as you part and as you come back? Then try both ways of fighting: the two of you on one enemy, and each on your own.

**What we plan,** in one breath: you keep one target until you change it. You change it by flicking the right stick at someone, by tapping the D-pad left or right, or when your target goes down. The left stick picks for you only when you aren't already trading blows with someone. Your fighter turns to face your target and the picture holds them, so you can always see who it is, and every change makes the same small sound. A tap never flies you anywhere. *Holding* an attack flies you to a far target; let go and you stop. D-pad down makes your partner the one you're headed for, so the same hold flies you to them. D-pad up calls them.

## 11. Questions for Orb (answer while you play)

1. **When a weak enemy steps between you and the one you're hitting, should your next hit stay on your target, or take whoever is closest?** We plan "stay".
2. **Reach your left thumb to the D-pad in the middle of a fight** (it does nothing yet). **Is that a comfortable place for "next target" and "to my partner", or does leaving the stick for a moment bother you?**
3. **To get back to your partner: would you use "press down, then hold an attack to fly to them, let go to stop"? Or would you rather only steer there yourself, with a clearer pointer?**
4. **Would a thin outline in your colour on the enemy you're locked on to be welcome, or is that the kind of marker you don't want on fighters?** Without it, the cues are your fighter turning to face them, the picture holding them, the enemy squaring up to you, and the sound.

## 12. Provisional answers, until Orb has played (the stand-in's guesses, 2026-12-09)

**PROVISIONAL. These are my estimates of what Orb would say; Orb hasn't answered. Orb's own answers after the play test override every line here, and nothing in this section is an approval.** The EP asked for them so steps 5 and 6 can be built behind a switch now and need not wait. Each answer says what would change if Orb answers the other way, so the team can see what is safe to build.

The spec's questions 1 to 4 (section 11) are the play page's questions 5 to 8, in the same words. One answer each.

### Question 1 (play page 5): stay on your target, or take whoever is closest?

- **My answer: stay.** How sure: high.
- **Why:** it is the ask itself. Orb's words were that the player should "always feel like they're attacking the fighter they intend to" and that a change should never be "a surprise or frustrating". The hop to the weak enemy (S1) is a change nobody chose.
- **If Orb says "closest":** steps 2 and 3 of section 4's order swap, so with no stick the nearest enemy within 8 bh comes before the kept target. Everything else in step 1 stands: the cone, the right stick aiming its own strike, the shot chosen at its own press, the 1.5 bh step, the change's sound. Hold to go would then fly to whoever is in front at the press and stay on them for that one flight.
- **Build now:** step 1 as written, with "kept before near" as one data switch so the swap costs no code.

### Question 2 (play page 6): is the D-pad a comfortable place?

- **My answer: yes as a second way, never as the only way.** How sure: low to medium. This is about Orb's own hands and only the play test can say.
- **Why:** I think Orb would accept a thumb leaving the stick in a calm moment (choosing a far enemy, heading for a partner) and would dislike it in the thick of a brawl, since the left stick is how you move and defend. In Pile-On that holds up: a right-stick flick already changes target in a fight, so the D-pad is never needed mid-brawl.
- **The weak spot:** where the four strikes exist (one against one has no switch to make; Team Battle does), a flick away while trading blows is the away move, so there the D-pad is the only way to change target mid-fight. That is a Team Battle problem (step 7), not a Pile-On one.
- **If Orb says it bothers them:** the actions stay and the buttons move. "Previous", "next", "partner" and "call" are four named actions in the input record; which button sends them is a line in the layout data. Controls would bring two other places to try.
- **Build now:** step 4's four actions under their own names, with the D-pad as the first binding. No code should read "D-pad"; it should read the action.

### Question 3 (play page 7): fly to your partner on a held attack, or steer yourself with a clearer pointer?

- **My answer: both. Build the flight, and make the pointer clear whichever way this goes.** How sure: medium.
- **Why:** Orb asked for "being able to close distance with your co-op partner when you want to team up". Flying there yourself already works today, so I read the ask as wanting more than that. The flight respects Orb's agency rule because it is a hold that ends on release. And the pointer is needed in both cases: you can't team up with someone you can't find.
- **One thing I'd change so it never surprises Orb: the heading lapses.** As written, D-pad down leaves your partner as your destination until you choose an enemy. Press down, change your mind, and a little later your attacks would go nowhere near the enemy beside you. So:
  - D-pad down *arms* the heading: your fighter turns to your partner and the picture leans their way.
  - Hold an attack within 2 seconds and you fly (first value 120 ticks, data).
  - Otherwise it lapses and your last target is yours again, with the usual change sound.
  - A tap while it is armed, with an enemy within 2 bh, hits that enemy and ends the heading. A tap is never thrown toward your partner.
- **The same six conditions as hold to go** (section 4), with "your partner" in place of "your target", plus: you arrive two body heights to their side, and no blow ever lands on them.
- **If Orb says "I'd rather steer myself":** the flight's switch stays off and its code (about 40 to 80 lines, Encounter's count) is removed later. D-pad down keeps the turn, the lean and one pulse of the partner pointer, as a "where are they?" press. D-pad up, the call, is unchanged. Camera's three regroup tests are still worth running, because two players steering toward each other pump the picture the same way.
- **Build now:** step 6 behind its own data switch, off on main. The pointer to your partner is not behind the switch.

### Question 4 (play page 8): a thin outline on your target?

- **My answer: no.** How sure: high.
- **Why:** Orb rejected markers over the fighters on 2026-10-18, and an outline on a body is one, however thin. Orb's rule stands until Orb changes it.
- **So:** no outline is built, on or off by default, and nothing else is drawn on a fighter to show the target. The cues are section 6's first five. The one extra that is allowed is tinting the target's pointer at the screen's edge when the target is off screen, since that is not over a fighter.
- **If Orb says it would be welcome:** UI and VFX build it as a setting, and Orb says whether it starts on. Until then it is not on any build order.

### What these answers free up

| Step | Can it be built now? | Behind |
| :--- | :--- | :--- |
| 5, hold to go | Yes. Game Design ruled it; none of the four answers changes its code, only who it flies to (question 1) | its own data switch, off on main |
| 6, the partner flight | Yes, as provisional. Needs Game Design's word first (below) | its own data switch, off on main |
| 6, the call and the partner pointer | Yes. No answer changes them | no switch needed |
| 4, the four actions | Yes. Question 2 can only move the buttons | the layout data |
| The outline | No | not built |

Whether either switch is on in the build Orb plays next is the EP's call, not mine.

### Two holes these answers showed, for Game Design

1. **Hold to go with no target.** Section 4 says a hold flies after "your own target only", and that with no target a press swings at the air and turns you to face the nearest enemy. So a player with no target and every enemy far away could hold an attack and go nowhere, which breaks "never out of range". I think Orb would expect the hold to take the enemy you have just been turned to face as your target, with the change's sound, and then fly. It is still the player's own act: a hold, ended by letting go.
2. **Pointing past the lunge.** Pointing picks "within the press's reach". Until the D-pad exists (step 4), nothing can pick an enemy past the lunge, so step 5 built before step 4 would have no far target to fly to except by hole 1. For a held press I'd let the cone reach as far as the leash (30 bh). A tap's cone stays at the lunge.

**Both ruled the same day, each changed** (Game Design, provisional, `docs/design/rulings-2026-12-09.md`); sections 4 and 7 carry the ruled text, and where it differs from the lines above, the ruling wins. Hole 1: yes, after the hold's 10 ticks, and the leash now drops a target only while the gap grows. Hole 2: the far cone is not for every held press; it serves only a press that found nobody to hit, by pointing where the turn goes. The partner heading's lapse was ruled yes too, with a tap while armed made a swing where you stand and a release restarting the window.

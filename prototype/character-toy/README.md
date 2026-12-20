# Character Toy

A one-page toy that gives a rough preview of a fighter who grows across campaign runs. Open `index.html` in Chrome by double-click. Nothing to install, nothing leaves the PC, and it reads and writes no game file.

Built for Orb's asks of 2026-11-29 and 2026-11-30 (`docs/ep/vision.md`: the grown-fighter words; hair, transformation cosmetics and size; the campaign map and progression), to the EP's directive `docs/ep/briefs/character-toy-directive.md` and the outline `docs/ep/proposals/custom-character-toy-outline.md`. Made with AI assistance (Claude).

**Every name, price, budget, gate and fight result in it is a placeholder for Orb to react to. None of it is balance, and none of it is in the game.** Where it would live in the game is in `docs/ep/proposals/character-toy-to-game.md`.

## Sharing it

The toy is one file, `index.html`. It can be sent to someone as it is: it opens from disk, needs no internet, loads nothing from anywhere and sends nothing anywhere. Legal's conditions for sending it to a few close friends are in `docs/legal/character-toy-friends-words.md` (RL-333 to RL-335), and the file follows them:

- **The first screen** is Legal's card, word for word. It is shown every time the page opens, with one button ("Got it, open the toy"), and nothing animated is drawn until that button is pressed. It says the toy is AI-assisted and unfinished, asks the friend to keep it to themselves, warns about moving, glowing effects, and says it does not go online and keeps nothing when it is closed.
- **Nothing is kept in the browser.** No storage of any kind is used, so the card's "keeps nothing when you close it" is true. A fighter is kept by saving it as a file. If a later sitting adds progress saved in the browser, that line of the card has to change first, and that goes to Legal.
- **How to play** (top of the page) opens its own sheet.
- **Send feedback** (top right, and a section on the right-hand side): the friend types notes, with a nickname if they like (24 characters at most), one box a note: up to 30 notes of 1,000 characters each, Legal's figures. The words beside the box are Legal's. The text that would leave is always shown in the box under the buttons, so the friend reads exactly what they are sending. "Save feedback file" writes a small file; "Copy feedback as text" copies the text shown. They send it themselves.
- **What a file holds:** the fighter, the run, the notes, the nickname, the toy's version label, and a block named `game` for the team (ids, a state for each, and one fixed note; Legal, RL-353). Nothing about the computer: no page address, folder, browser, screen, clock or place is read.
- **A loaded file's notes are never read back in** (Legal's condition 4). The notes in the box belong to the person at the page: loading a fighter, starting a new run and Undo all leave them as they are. So a friend who closes the page and later loads their own saved file gets the fighter back, not the notes; the notes are still in the file they saved.
- **Names on screen:** the card and the feedback box use the owner's handle, as Legal's words do; it is on no other screen. In the file's source, the energy catalogue keeps the format labels of the energy toy it is copied from (they begin with the handle), and team role names remain in data notes and comments. Review numbers, repository paths and the project's codename are not in the file, and the checks hold that.
- **Where script does not run** (a mail app's preview, for one), a plain notice says the page is not running yet and how to open it. Those words, the line under the feedback box and the 24 hair shape names passed Legal's look (RL-345), which also settled that progress stays a file the player saves.
- **Saving is the friend's own act.** A line under the feedback box says nothing is kept when the page closes or reloads. A saved file's link stays good for a minute, in case the browser asks where to put it first.
- **Browsers:** written to standards that Chrome, Edge, Firefox and Safari all support, and tested in Chrome only. The aura needs WebGL 2; where a browser lacks it, the body, hair and everything else still work and the page says so.

## The three tabs

| Tab | What it shows | What you do there |
| :--- | :--- | :--- |
| **Campaign** | A branching route from the first mission to the boss, and a table of every playthrough so far | Click a lit place to go there, or let the toy play by its rule |
| **Fighter** | Your fighter in the middle, with a card beside each part: hair, outfit and legs to the left, face, body, and stance and title to the right; the row of transformation levels under the fighter; three places to try freely | Open a card and change that part; pick a level to dress it; try cards outside the campaign |
| **Moves** | Two stick figures and two buildings | Press a move to see it acted out on a dummy |

The right-hand side is there on Campaign and Moves, and whenever cards are open. On the Fighter tab in a wide window it waits behind three buttons at the top right (The sheet, The run, Unlocks), so the fighter can have the middle. It is in the order a newcomer needs it: the sheet (the fighter in plain words), how you end a fight, the run, the transformation ladder; then, folded until you open them, the unlocks, save and load, feedback, and the team's section.

## The first five minutes

The ninth sitting, for a friend opening the file for the first time. It adds no mechanic and changes nothing a seed gives: the engine and both data blocks are as they were.

- **A guide line** sits under the top bar on a first playthrough, one prompt at a time, worked out from where you are. There are five prompts for three moments, and they come round at every stop:
  - before the first fight: "Start here: click the lit First mission on the map";
  - with cards open: what to do with them, after a win ("You won. Point at a card...") or at a place ("This place teaches...");
  - after a lost fight: "You lost that one. The route goes on: press Carry on";
  - between stops: "Now choose where to go next: point at a lit place to see what it gives and your chance".
- **It says nothing it cannot back.** The two prompts that point at the map wait for the Campaign tab. At a lost boss it is silent: the fight's own note says the playthrough ends. It comes after the first-screen card, never instead of it (Legal, RL-371): nothing of it shows until that card's button is pressed.
- **It goes when the first playthrough ends,** and "Hide the guide" puts it away sooner, for as long as the page is open (a new run on the same page does not bring it back). Nothing about it is kept, so reloading the page brings it back for a fighter on a first playthrough, and a loaded fighter past their first playthrough has none.
- **The right-hand column is in a friend's order.** The sheet comes first, then "End the fight with" (open now, since the ending counts against some opponents), the run and the transformations. The long list of unlocks is folded with save and load, feedback and the team's section.
- **The sheet's rows are in the order a friend meets them,** under two headings. "Your build": the fighting style, grabs, special energy attack, signature and the two finishers, as the cards and the opponents name them, then the beam, size and the shelf. "How you look": the energy look, hair, body, face, outfit, stance and title, and each level's look. The beam's own controls ("Pin the beam") sit above the rows.
- **A message now shows at the foot of the window,** clear of the guide and of the headings over the map.

## What a designer of screens asked for (sitting 10)

A friend of Orb's who designs screens for a living tried the toy on 16 December 2026 (his words are in `docs/ep/reviews/ux-friend-toys-2026-12-16.md`; the sorting of his fifteen points is in `docs/ep/reviews/ux-friend-toys-triage-2026-12-16.md`). This sitting built the ones that needed no decision from Orb. Nothing in the engine or the data changed: the same seed and the same clicks deal what they dealt before.

- **Tabs that are tabs.** Campaign, Fighter and Moves are drawn as tabs over one panel and behave as tabs: Left and Right move along them, Home and End go to the ends.
- **Choices in sight.** Every hair slider is now a row of numbered steps. Every short list (a style, a parting, eyes, a top, a stance) is a row of buttons with the chosen one lit. Every colour is a round swatch, and the chosen colour's name is written under the label, so colour is never the only sign. Only the title, a list of ten, is still a drop-down. A locked choice shows a padlock and can still be pressed: the toy then says how it is earned.
- **Parting.** A style with no parting to choose (Spiked) shows the Parting row switched off, with the reason under it.
- **The fighter stays in sight.** On the Fighter tab the stage is pinned while the controls scroll under it. In a narrow window it pins to the top of the page. (Since the next sitting this is how a narrow window behaves; a wide one puts the fighter in the middle.)
- **Click a part of the fighter.** A click on the hair, the face, the top or the legs goes to that part's controls (since the next sitting, it opens that part's card). The stage says so in one line. Nothing is changed by the click itself.
- **A picture of every place.** The map draws a small flat picture in each stop and no letter: the hall for a Dojo, a temple or a laboratory, the district's scenery for a fight, with a plain figure standing in it for the rival and the boss. A stop that was played carries a tick or a cross at its corner. "Try a place" has the same pictures on its three cards. The pictures are the toy's own, drawn in code from flat shapes, and stand in for the game's art. The table under the map keeps its letters, with their key.
- **A card at a glance.** Each offered card opens with one row: the sign of the track it changes, one large sign and one word for the kind of change (+1 New, a swap, a re-roll, a lock, a level up), and what it does to the budget (Budget +1, Budget −1, Budget ±0, or Look only). The words underneath are unchanged.
- **Moves.** The moves are a list down the left with a play mark on each, and the stage stands beside it. "Plain figures" draws the fighter as plainly as the practice dummy; it is off unless ticked, so the fighter in its own look stays the default until Orb chooses.

Not built, and why: turning the fighter round by dragging (the toy's fighter is a flat drawing, so there is nothing to turn; it belongs in the game's own editor); the fighter in the middle with its controls round it (a new layout, for Orb's eye first; built in the next sitting, below); the toy's name (the first-screen card is Legal's text word for word).

## The fighter in the middle (sitting 11)

Orb looked at a sketch of this layout on 17 December 2026 and asked for it to be built in the toy, so that the game's own editor has something worked out to follow. It is the designer's biggest point from the sitting before. Nothing in the engine or the data changed, and the first-screen card is untouched.

- **The fighter stands in the middle of the Fighter tab** and never leaves it. The picture is cut to the fighter and their aura. Two buttons under it, **Fighter** and **Beam and blast**, move the picture between the fighter and the beam and blast that stand beside it; the move is a short eased slide, and none at all if the computer asks for less motion.
- **Six cards, each beside the part it changes.** Hair, Outfit and Legs stand to the left; Face, Body, and Stance and title to the right. One card is open at a time. The others fold to one line that says what is chosen, in the toy's own words, with a colour's swatch beside its name. Click a card to open it; click the open one's heading to fold it.
- **A thin line runs from each card to a point beside its part.** Beside, never on: nothing is drawn over the fighter. The point follows the fighter as a transformation makes them bigger, and it moves out past the hair when the hair on show is wide (fanned spikes, lifted hair). The open card's line is the bright one.
- **Click a part of the fighter** (hair, face, top, legs) and its card opens, as before.
- **The row of levels is under the fighter:** Base and levels 1 to 3 as four small pictures. Pick one to dress its hair: the Hair card opens on that level, and the fighter in the middle shows that level as far as the run has reached. A level not reached yet can still be designed; its small picture shows it, and the card says so.
- **The fighter's name is typed under the fighter,** and **Roll a new look** is there too.
- **The sheet, the run and Unlocks are behind buttons** at the top right of this tab. A button opens the right-hand column over the right edge of the page at that section; Close, Escape or a click on the page beside it puts it away. "Send feedback" opens it at the notes.
- **In a narrow window** (under 1,100 pixels) there is no room beside the fighter: the whole picture stays pinned to the top as before, the six cards stand under it in one column, there are no lines, and the right-hand column is under the page as before.
- **When cards are open, or an old fighter is on show,** the page is as it was: the whole picture with the aura, the beam and the blast, and the right-hand column in sight.

For the game's own editor, this is what the toy now shows working: a part's controls open beside that part and only one set at a time; what is chosen can be read without opening anything; the level being dressed is picked under the fighter and the fighter shows it; the figures and the build are a button away, not always on screen. What the toy cannot show: turning the fighter round by dragging (its fighter is a flat drawing), and a controller.

## Sooner (sitting 12)

Orb, 19 December 2026, after letting the toy play about 97 playthroughs (`docs/ep/reviews/orb-answers-2026-12-19.md`): "I want to make sure players don't feel coerced to play 100 games and can reach satisfying levels of customization much sooner."

Measured first (`docs/ep/proposals/campaign-rewards-pacing.md`), then ruled by Game Design (`docs/design/rulings-2026-12-19.md`, sections 10.1 and 10.4). Five things changed:

1. **A level brings its look.** Reaching a transformation level opens the rest of its hair shapes, its motions and the bright glow, and the cards that change its aura and body pieces. There is no Look card at the Dojo any more. The tree keeps Size and Perk to chase.
2. **Ask for one thing.** At a place, a row above the cards names what it teaches. Press one and the place lays out three cards of that thing, other kinds first. A dismiss brings three more you have not seen, for as long as the place has any. "Seen" counts everything the visit has shown: the place's usual three from before you asked, every deal since, and the fourth card. When the place runs out, the cards that come back are marked "seen before" and the row says so. That holds on the route and in "Try a place" alike, where asking again keeps the list. The place says it has run out only after a long search has found nothing new (600 tries in a row, more where it has shown many cards), and remembers it for the rest of the visit; the first time that happens the page may pause for a moment. Asking is free, once a visit on the route, and as often as you like in "Try a place".
3. **What you asked for does not use up the visit.** Take a card that changes the kind you asked about, and the place then lays out its usual three, the Temple's glimpse and the Lab's wildcard included, and you may take one more. A card that changes no kind is the visit's card as ever.
4. **Any place offers an open level,** not only the Dojo. Orb's rules hold: nothing on a first playthrough, and level 1 behind its feat.
5. **The tree's reward is "Take a perk at every level".** It was "Take all three Look branches", which would now come by itself.

**The toy's own player now wants something.** Played by its rule, the toy goes after one build picked for the seed: one fighting style, one special, one kind of signature, one kind of each finisher and one catch for a grab, none of them the starter's. It asks for them at places, takes the stronger of two cards that both bring one, and never gives one up. Two or three lines under the rule say what it is after, how many of the six the fighter holds, the playthrough by which it had them all, and when each transformation level came. So "Auto: play N more" now shows where a fighter arrives, as well as how it keeps changing.

**What the numbers say** (60 seeds, 12 playthroughs each, by the toy's own rule; the playthrough by which half the seeds have it, then nine in ten):

| | Before (sitting 11) | Now |
| :--- | :--- | :--- |
| The six main picks it wanted | not in 12 playthroughs, on 43 of 60 seeds | 3, then 5 |
| Level 1's look open to change | 7, then 12 | 2, then 4 |
| Level 3's look open to change | 7, then not in 12 | 4, then 5 |
| Transformation level 3 | 4, then 7 | 4, then 5 |
| Eight of the ten rewards | 4, then 7 | 4, then 5 |
| The boss beaten, playthroughs 3 to 6 | 65 to 75% | 72 to 85% |
| Build spend at playthrough 5 | 39.7 | 38.3 |

- "Before" for the first row is a second player with a build in mind who cannot ask (`tools/pace.mjs`, part 2, `--no-ask`).
- **Why point 3 is there.** Game Design first ruled that the card you asked for was the visit's one card. Measured that way, a player who went after their build had it by playthrough 3 but fell about 9 build points behind, beat the boss 40 to 53% of the time where it had been 65 to 75%, and reached level 3 later than before. Going after your build made you lose. Game Design then ruled the visit stays open (section 10.4). It is one word in the toy's data, `ask.keepsVisit`.
- **Game Design's line,** which the check and `tools/pace.mjs` both read: a player who chases a build stays within 3 build points of one who does not, beats the boss within 10 points as often, and reaches level 3 as soon. Measured: 0.1 build points behind at most, the boss beaten 75% against 71%, level 3 by playthrough 4 (nine in ten by 5) for both. The one who does not chase is the same rule on an engine whose player wants nothing.
- **A first playthrough by the same clicks, with nothing asked, is exactly what the toy gave before.** The check holds ten fingerprints taken from the eleventh sitting's build.
- Rerun the numbers with `node prototype/character-toy/tools/pace.mjs` (plain Node, about a minute).

**What to try:** press "Auto: play N more" with 12 and read the lines under the rule. Then, by hand, go to a place and press a thing in "Ask for one thing it teaches".

## Playing the campaign

1. **Click the first mission.** A fight is settled at once by one roll: the more your fighter has grown, the better the chance, and the kind of opponent weighs two of your tracks (see Opponents, below). Every lit fight on the map shows your chance, and afterwards the toy tells the fight in a few beats.
2. **A win gives a reward:** a choice of two cards for one system. Take one, or take nothing.
3. **Then choose where to go next.** Each place leads to the ones beside it in the next column. Point at any place to see what it may give.
   - **A fight (F):** coins, and two cards for the system it names, if you win.
   - **The rival (R),** from the second playthrough: see below.
   - **The Dojo (D):** fighting style, grabs, the melee finisher, each reached transformation level's look, and one branch of the transformation tree a visit.
   - **Any of the three places** offers the next transformation level once it is open (since the twelfth sitting; it was the Dojo alone).
   - **The Ancient temple (T):** the energy look, the special energy attack, the signature, the energy finisher.
   - **The High-tech training laboratory (L):** style, grabs, the special attack, the signature, both finishers, and a wildcard as its third card.
4. **At a place, three cards.** Point at one to see it on your fighter. Or first **ask for one thing it teaches,** in the row above the cards, and the three are of that thing. Take one, press **Dismiss all three** for three new ones (free the first time at a place, then it costs coins), buy **A fourth card**, or **Leave**.
5. **The boss (B)** ends the playthrough, won or lost. A win gives three cards from any system. The next playthrough then starts on a new route, harder than the last for the first nine playthroughs.

**Automatic play.** "Auto: one step", "Auto: finish this playthrough" and "Auto: play N more" let the toy play by a stated rule: go after one build picked for the seed, asking for it at places, and of two cards that both bring it taking the one that leaves the stronger build; go where there is most room to grow; take a transformation level, then a branch of its tree, when one is offered; otherwise take the card that adds most to a budget without straining it; otherwise a look; otherwise nothing. It goes to the Dojo for a branch, turns aside to meet the rival on every second playthrough when the rival is the next stop (it looks one stop ahead only, and a Dojo with a level to give still comes first), uses the free dismiss only, and buys a fourth card only with coins it could not carry over. It picks its ending by the kind of opponent (Game Design): the ending the kind is weak to; otherwise a plain last hit rather than the ending the kind resists; otherwise a pick of its own. It is seeded, so the same seed plays out the same way.

**The table under the map** has one row a playthrough: the route taken, what was taken at each stop (point at a mark), whether the boss was beaten, the transformation level, the coins won, and how much of the budget is used. **See the fighter** shows that playthrough's fighter as they stood at the boss; **Back to now** returns.

**Transformations and the campaign.** Nothing to do with transforming is offered on a first playthrough. Level 1 also needs **the feat**, and the toy has two candidates to try, chosen under "The feat is" in The run:
- **Beat the boss.** The stand-in's first guess.
- **Beat the boss, and win a fight from the brink.** Game Design's proposal: a comeback, which can be earned from the first playthrough. In the toy a won fight is sometimes "won from the brink", more often the worse its odds were, and the toy says so.

With the feat done, any place offers level 1 from playthrough 2, level 2 from playthrough 3 and level 3 from playthrough 4, and each level brings its look. Orb's words on the gate were "not my final call".

## Opponents, the ending and the fight told in beats

The sixth sitting. The kinds and their weights are first values. Game Design's reading of them, and its two changes (a milder boss; at least two kinds among a map's middle fights), are in `docs/design/character-toy-campaign-numbers.md`. None of it is balance, and none of it is the game's fight.

**Every fight in a middle column, and the boss, is against a kind of opponent.** The map names it under the fight, and pointing at the fight says what it does. The first mission is a plain fight, and the rival has its answers instead of a kind.

| Kind | Its line | Worth more against it | Worth less |
| :--- | :--- | :--- | :--- |
| **The Shell** | A guard that never drops | Grabs | Fighting style |
| **The Slip** | Never where you reach | Special energy attack | Grabs |
| **The Crowder** | On top of you from the first second | Fighting style | Special energy attack |
| **The Marksman** | Answers a beam with a beam | Melee finisher | Signature |
| **The Anvil** | Too heavy to throw down | Energy finisher | Melee finisher |
| **The Bulwark** | Braces behind a wall of its own energy | Signature | Energy finisher |

- **What it does.** In a middle fight the points you have spent on the first track count half again, and those on the second count half. Each of the six build tracks is the strong side against one kind and the weak side against another.
- **The boss is milder: a quarter more and a quarter less** (Game Design). It is the one fight a route cannot avoid, and the rival already answers your heaviest track.
- **The ending counts.** A finisher's side only comes into it when you choose to end the fight with that finisher ("End the fight with", on the right). A plain last hit is always neutral: any attack may end a fight. Choose an ending and the chances on the map change with it.
- **The boss's kind is on the map from the first click of a playthrough,** and the line under the map says it, so the cards you take along the route have something to aim at. It is drawn from the seed and the playthrough alone. Nothing about your build is read: only the rival reads the build.
- **The middle fights of a map offer at least two different kinds** (Game Design). The boss does not count toward the two, and a single path may still hold none.
- **The chance is on the map.** A lit fight shows "58 in 100" in place of its label. Pointing at a fight still ahead gives its chance now and, where a finisher matters, the ending that chance assumes.
- **A harder middle fight pays more,** because the coins a fight pays go by its chance (the table below), and a kind can move a fight across a line of that table. The boss pays the same whatever its chance.
- **The fight is told in beats,** two to four of them, from the fighter's own parts by name: what got through, what was shrugged off, a win from the brink, and how it ended. A plain fight trades blows. In a fight that was lost, a part that worked is said to have landed clean, never that the opponent had no answer. Against the rival, no track it had a live answer to is praised. The telling follows the roll; it does not change it, and it draws nothing.
- **Watch it** (in the fight's note) plays those beats on the Moves stage with the moves of the fighter who fought. Pointing at a card, a tab, or "Stop watching" ends it, and the playback is dropped with it.
- **The table under the map** keeps each fight's kind and beats: point at a mark.
- **Kinds are drawn on a small stream of their own.** A seed starts with the same first route and the same first cards as before kinds existed, and a route drawn at a later playthrough is the same too. Once a fight comes out differently, because its chance differs, the cards and the routes after it differ as well. Over seeds 1 to 600, twelve playthroughs each by the rule, fights are won as often as before (76 in 100) and so is the boss (64 in 100); one set of sixty seeds differs from the next by more than kinds change either figure. Since the seventh sitting the rule picks its ending by the kind, and over the same seeds it wins a little more: 77 fights and 66 bosses in 100.

## Districts and the signature's mark

The seventh sitting. It is a first picture of "signatures adapt": one signature, played over different ground and aimed differently, leaves different things behind. It changes no fight's chance and no card.

**Every place on the route sits in a district,** one of seven of the game's own biomes. The map shows it as a small shape at the place's corner, the key under the map names the shapes, and pointing at a place says it beside the name ("Dune standoff, in the desert").

| District | A fight there is named | The game's name for a signature there | What a cut leaves |
| :--- | :--- | :--- | :--- |
| **The ocean** | Seawall clash | HORIZON CLEAVE | The sea parts along the line |
| **The village** | Harbour brawl, Outskirts chase | BOULEVARD RAZE | The lane is scarred from end to end |
| **The plains** | Old road meeting | FIELD SCAR | A long furrow is left across the field |
| **The city** | Sky ambush | BOULEVARD RAZE | A street's length of scar is left between the towers |
| **The forest** | Canopy skirmish | FIRESTORM | The trees along the line burn |
| **The desert** | Dune standoff | GLASS TRENCH | The sand melts to a trench of glass |
| **The mountains** | Ridge duel | RIDGE BORE | It bores through the ridge and chips rain down |

- **A fight's name and its district go together.** Since the eighth sitting a fight's district follows from where it lies on the planet's ring (the next section), and a middle fight takes the name that fits. Each kind of place is one named hall, so it draws one district for the playthrough, on land, and every place of that kind on the map is there.
- **The variant names are the game's own,** read from `data/combat/sigvariants.json`; a check holds them equal. The city and the village share one name there today; the village's own (LANE SWEEP) is written in that file and waits on Orb's pick, and the toy follows the file.
- **A won fight's signature leaves its mark on the district.** How deep depends on the build:

| The signature | What it leaves | Said as |
| :--- | :--- | :--- |
| Runs along the ground (the path "Along the ground", or the kind "Ground vent", which always does) | **A cut:** the district's own mark | "Your held line cut GLASS TRENCH into the desert: the sand melts to a trench of glass" |
| Level | **A scorch;** over the ocean, a line of steam | "Your held line ran level over the desert and left a scorch" |
| Angled up | **Nothing** | "Your held line, angled up, left no mark on the desert" |

- **The tally under the map** counts the districts the fighter's signature has cut, across every playthrough in the file: "3 of 7 districts". It counts the playthroughs a loaded file keeps, the last 200. A fighter whose signature is level or angled up cuts none, however far they travel, unless it is a ground vent, which always cuts; changing the signature's path at a place changes that from the next win.
- **The Moves tab has a "Ground" row.** Pick a district and the stage changes: its sky, its far shapes and its ground. Play the signature and it ends on the mark it leaves there. Seven grounds, six names (the city and the village share one) and seven pictures of a cut.
- **"Watch it" plays a fight on its own district's ground,** and a won fight ends on its mark.
- **The table under the map** keeps each fight's district and mark: point at a mark.
- **Nothing in a district's drawing moves.** The far shapes, the ground and the mark are still shapes.

## A playthrough as an episode on one planet

The eighth sitting. It lays the route out as the game's campaign design lays out an episode (`docs/design/campaign.md`, 2.2 and 2.3). It changes no fight's chance, no card and nothing the run draws.

- **One planet a fighter.** Each seed has a ring: the seven districts in an order of its own, the same on every playthrough, and it wraps. The line under the map gives it in order ("This planet, going round: the desert, the mountains, ... and round again") and says where you stand.
- **The route runs along the ring.** Each stop is one district further on. Where a stop has two or three places, the upper one lies one district back and the lower one a district ahead. So a route never goes backwards: from one stop to the next, a fight lies in the same district, one on, or two on. A hall passed on the way is off the ring, so the fight after one can be up to four districts on. Choosing a fight is choosing how far round to go.
- **The boss waits on its home ground,** and the route is laid so that its last stop is that home. Pointing at the boss says so ("The boss, in the city, its home ground").

| Kind | Home |
| :--- | :--- |
| The Shell | The mountains |
| The Slip | The forest |
| The Crowder | The city |
| The Marksman | The plains |
| The Anvil | The desert |
| The Bulwark | The ocean |

- **No kind's home is the village.** That is the toy's choice: it keeps the village as the home an Escalation threatens (the design's defence of a town), so no boss is given it.
- **A middle fight takes the name that fits its district,** from the same eight names as before. So for a given seed a middle fight may now carry another of the eight names than it did. Nothing else about a seed changed: by the same clicks, the same routes, fights, results, cards and fighters as the seventh sitting's build, on 960 playthroughs (3,005 fights) compared with the names, districts and marks set aside.
- **The first mission and the rival lie on the ring too.** A hall does not: it is where it is (see Districts), and while you stand in one the line under the map says so ("You are at the dojo, in the village, off the route").
- **A file from before the ring** (the seventh sitting's, or one edited by hand) loads with a note. Its route is as it was, its boss is said to be on home ground only if it is, and the route follows the ring from the next playthrough.
- **The five stops carry the campaign design's roles,** as headings over the map: Cold open, Rise, Twist, Escalation, Climax. They are headings only. What each stage's places offer by role (a horde, a duel, a defence of a town) is the game's stage kinds, and is not in the toy.
- **"Next time."** When a playthrough ends, the message says who is coming and where ("Next time: the Anvil, in the desert"), as the design's cliffhanger card does. It is the next route's boss, already drawn. It is said whether the playthrough was ended by hand or by the automatic play, before the line that the next playthrough begins, and a long message stays up longer so it can be read.
- **The game has no map screen:** there the next places lie along the ring the players are on, and they choose by flying. The toy's map is a stand-in for that.

## Coins, the rival and the transformation tree

All the numbers here are Game Design's toy-scale guesses (`docs/design/character-toy-campaign-numbers.md`), there for Orb to react to. None of it is balance.

**Coins** buy choices inside a run. They never buy unlocks.

| Won by | Coins |
| :--- | ---: |
| A fight won with a chance of 70 in 100 or better | 3 |
| A fight won at 40 to 69 | 4 |
| A fight won under 40 | 5 |
| Any fight won from the brink, the rival and the boss included | 2 more |
| A fight lost | 1 |
| The rival beaten | 6 |
| The boss beaten, or lost | 8, or 3 |

| Spent on, at a place on the route | Coins |
| :--- | ---: |
| "Dismiss all three" | free the first time at that place, then 3, then 5 each time |
| A fourth card, once at each place | 6 |
| A part bought back from the shelf, at a place that teaches its track | 2 and the part's own price; a whole shelved grab is one item, at 2 and its dearest part |

- **At most 10 coins go on into the next playthrough.** The message at the end of a playthrough says how many were left behind.
- **A fourth card that was bought stays** through a later dismiss or buy-back at that place: the place deals four again.
- **"Try a place" is free practice,** with no coins. A card taken there is kept and counts in fights, and the practice Dojo deals tree branches too, so practice walks round the campaign's prices and "one branch a visit". It is Orb's first button, kept for trying things out; whether it should be shut during a playthrough is a question for Orb.
- **The count is on the page** beside "Play the route", in The run, and on the cards' header.

**The rival** is one recurring opponent: the fight marked R in a middle column, from the second playthrough on.

- **It learns only when you beat it.** At the end of a playthrough in which it was beaten, it takes one answer to your heaviest track, the one using most of its budget, if you use more than half of that budget. Every fighter's finishers sit at exactly half untouched, so a track at exactly half is spared too (Game Design confirmed: "half or less").
- **An answer bites only while that track is still your heaviest,** alone or tied with another. Each one that bites adds 2 to its fight number. Change your build and it misses. The line under the automatic rule says what it has learned and whether each answer bites now.
- **It keeps three answers;** a fourth replaces the oldest.
- **Your chance against it is never under 35 in 100** (other fights can go down to 15).
- **Beating it pays 6 coins and two cards.** If an answer bit, the cards are for the track it had countered.
- It reads build tracks with budgets only, never the beam or any look (Game Design): the look is the player's own, and a rival that punished a look would push players off the looks they like.

**The transformation tree.** Each level you have reached has two branches to chase, Size and Perk, each taken once. The Dojo deals one branch card a visit, beside its other cards. A level's look was a third branch until the twelfth sitting; it now comes with the level, and the tree shows it ticked. The Transformations section on the right shows the tree.

| Branch | What it gives |
| :--- | :--- |
| **Look** | Not a card any more: it comes with the level. It opens that level's look to change: the rest of its hair shapes, its motions and the bright glow, and cards that change its aura and body pieces |
| **Size** | One size step for the final form: 8.6% bigger, then 12.9%, then 15%, each step adding half of what the one before did. Level 1 shows 4/7 of the rise, level 2 6/7, level 3 all of it. It costs 1 point of the fighting style budget. Step 1 comes from level 1's branch, step 2 from level 2's, step 3 from level 3's |
| **Perk** | One track you name on the card costs 10% less energy from that level up: the mirror of strain. At most two perks on one track. In the toy's one-roll fights a perk at a level you have reached is worth 1 on the fight number, which Game Design confirmed for the toy |

## The build: budgets, strain and the shelf

Game Design's rules (`docs/design/character-toy-budget.md`) and Combat's parts and prices (`docs/combat/character-toy-lists.md`):

- **One budget a build track:** fighting style and size 10, grabs 14, special energy attack 10, signature 8, each finisher 6. Every part has a price from 1 to 4. The sheet shows "uses 7 of 14" on each row.
- **A card is never hidden for costing too much.** It says "over by 1".
- **Up to two points over is carried strained:** that track's moves would cost 10% more energy a point. The sheet says so, and offers ways to ease it.
- **More than two over: make room first.** The card lists what can be shelved in that track. A part or technique you shelve is kept on **the shelf** (a row on the sheet) and can be bought back with coins at a place on the route that teaches its track, if it fits inside the budget (the place then deals its cards again); between stops the sheet offers what to shelve to free its place. A size step, a leaning or a lock is given up, not shelved.
- **Grabs** are one catch, one hold and one release. The ankle wheel needs the leg catch or the dive catch; the building send needs the wheel. Up to three grabs.
- **The special energy attack** is a base (two mines, four traps, four thrown shots) and up to three techniques. One way of moving and one way of multiplying at most, and the techniques' trade-offs may not stack past Game Design's bounds.
- **The signature and the finishers** are a kind and a few parts. A re-roll of a part is free; locking a part costs 1; every kind costs the same.
- **The fighting style** costs a point for each leaning moved away from its base style. **Size** shares its budget: a step is 1, and it comes only from the Size branch of the transformation tree, at the Dojo.

## The look

- **Energy:** one recipe draws the aura, the beam and the blast. A new aura can mean a new beam, unless you tick **Pin the beam**.
- **Hair:** six styles (Spiked, Curls, Tied tail, Long and loose, Short crop, Braid). Each has its own options at base, and its own list of six shapes it can take at a transformation level.
- **Hair levels stack.** A level's shape is a change laid on the level before, not on the base. Base, then "spikes stand taller" at level 1, then "sweep to one side" at level 2, gives tall spikes that are swept; "gather into one crest" at level 3 gathers those tall swept spikes. "Same shape" carries the level before on unchanged, and so do "As at level 1" for colour, glow and motion. Every shape composes with every other in any order, and each style has one shape that lowers and loosens what the others raised or gathered (spikes settle, curls drop, the tail is tied back, long hair is let down). That shape does not take back added length, volume, curl or spikes, and a lifting motion still lifts. The sliders at a level are steps against the level before. A number a style starts with never falls to nothing: spiked hair keeps a spike, curls keep a curl. When a level's change has nothing left to draw, because the hair is already at the most, the strip says so under that head.
- **The row of four heads** under the fighter shows base to level 3 side by side. Click one to dress that level; what it adds is written under the row, and the fighter in the middle shows that level as far as the run has reached.
- **Each transformation level** also has one change to the aura and up to three body pieces: glowing ki armour, crystals growing from the shoulders, forearms or brow, marks, shining eyes, a mantle, a broken ring behind the head.
- **Size** is how big the last form gets: up to 15% bigger in three steps, each step adding half of what the one before did. **On screen only.** Size in the fight is possible and comes after the alpha.

## Unlocks

Some hair options are earned by playing; the rest are open from the start. The "Unlocks" section on the right lists every reward and what it opens.

| Earned by | Opens |
| :--- | :--- |
| Winning your first fight | Teal hair |
| Beating the boss once | White hair; the rare aura pieces: shapes, behaviours, materials and tints (they open anyway from playthrough 4); the title "Boss-Breaker" |
| Beating the boss twice | Silver hair; the exotic aura pieces |
| Beating the boss three times | Gold hair; the title "Champion of the Route" |
| Reaching transformation level 1 | Green hair; a second hair shape at each level |
| Reaching transformation level 2 | Violet hair |
| Reaching transformation level 3 | Pink hair; the mythic aura pieces; the title "Thrice-Changed" |
| Winning a fight from the brink | The title "the Unbowed" |
| Beating the rival once | The title "the Rival's Answer" |
| Taking a perk at every level | The title "Keeper of the Tree" |
| Reaching a level | The rest of that level's hair shapes, its motions and the bright glow; cards that change that level's aura and body pieces |

Open from the start: all six styles; the common aura pieces (shapes, behaviours, materials and the nine common tints); every face, outfit and stance option; four titles; black, brown, chestnut, red, copper and blue hair; and at each level one shape for each style (the one its starting ladder uses), that ladder's motion and a soft glow. **A level's sliders open with its Look branch too,** because they can draw what the locked shapes draw; a slider can always be moved back to nothing. **Every aura piece follows the same ladder by its tier** (Game Design's answer for the fourth sitting): shapes, behaviours and materials as well as tints. The playthrough number alone opens nothing, except that the rare tier opens from playthrough 4 for a newcomer who has not beaten the boss. Cards and mutations deal only from open tiers, and a new fighter's aura is one of four presets of the toy's own, each designed from common pieces with common settings: Blue jump-sparks; Golden cloud, green rain; Ember crackle; Glacier crown. Nothing is swapped when a fighter is made (Game Design: a swap makes a look nobody designed, and a preset is a starter the team designs and shows). **The Temple's third card is, one visit in five, a glimpse:** one piece from the next tier up, and taking it opens that piece for good.

- **A locked option shows a padlock** in the hair controls, and pointing at it says how to earn it. Cards never deal a locked option (with the preview on, nothing counts as locked), and a hair card always changes something that is drawn. A new fighter starts with open options only.
- **"Unlock everything (preview)"** opens all of it for trying things out. It does not change what has been earned, and turning it off leaves hair that already uses an option as it is.
- **What is earned belongs to the campaign's record,** not the fighter. A loaded look is never refused for holding a locked option.
- When something is earned, the message after the card or the boss says what it opened.

## Appearance: the body, the face, the outfit, the stance and a title

On the Fighter tab, in the cards beside the fighter. All of it is look: drawn or shown, never in a fight.

- **Body:** a skin tone and a body shape. Ten skin tones run deep to light by plain colour words (Deep, Dark brown, Brown, Warm brown, Tan, Olive, Golden, Beige, Light, Very light), and one more, Slate, is the grey stand-in the toy used before. Six shapes (Slender, Lean, Medium, Broad-shouldered, Stocky, Heavyset) change only the widths of the shoulders, trunk, arms and legs; the height is the same for all, because size belongs to the transformations. Everything is open from the start. A random starter draws evenly from the ten skin tones (never Slate) and from the six shapes, and draws them last, so neither steers any other pick. Legal passed the words (RL-350) on those conditions, and no tone that is not a human skin tone is added without going back to Legal; checks hold each. Outfits, a level's body pieces and the aura's own figure all follow the shape.
- **An earlier fighter keeps the grey stand-in:** a file with no body part loads as Slate at the Medium shape, so it looks as it did.
- **Legs named "Plain" wear plain shorts,** whatever the outfit's colours, so no figure reads as unclothed: dark on most tones, grey on the two deepest and on Slate, so they read on any skin.
- **Every tone is drawn to read:** the face's lines (brows, mouth, a closed eye) are dark on a light skin, and on a dark one a few shades lighter than the skin itself, in its own hue, never near white, so an open mouth is not a pale ring (Legal, RL-351). They still read at 3 to 1 or better against every tone; the two deepest tones get a lighter edge so the figure stands out on the dark stage; the white of the eye gets an edge on a light skin, and every iris a thin dark rim; freckles and a beauty mark are dark wherever dark reads. A check holds the numbers.
- **Face:** eyes (six shapes, seven colours), brows, a mouth and one mark (a scar, freckles, a stripe of face paint, a beauty mark, or none).
- **Outfit:** a top, legs and one extra (sash, scarf, wristbands, half cape), in a main and a trim colour from twelve. They are simple shapes of cloth over the stand-in body, with no emblem.
- **Stance:** six ways to hold the arms. The pieces a level adds to the arms (ki armour, crystals, the marks) follow the stance, and so does the aura's own figure. The forearms are drawn after a level's chest pieces, so arms folded over the chest lie over the armour, not under it. The small figure firing the beam keeps the plain arms.
- **Title:** shown after the name, as in "Sam, the Wanderer". Four are open; six are earned by deeds (see Unlocks), and one still to be earned shows a padlock.
- **Roll a new look** rolls the face, outfit and stance afresh and keeps the skin tone, the body shape and the title. The tone and the shape do not steer what it rolls. It rolls from a small stream made from the seed and the look worn now, so it never changes a fight or a card.
- **A new fighter's look is rolled from a small stream of its own,** so the run's seeded stream is as it was before this sitting.
- **Every pick is taken,** and a loaded file's look is kept. An unknown piece in a file falls back to what that seed rolls.
- **Legal passed every word (RL-347), on conditions the file holds and the checks watch:** no outfit colour is drawn as orange (Rust is a red-brown); a scar is one plain line; face paint is one stripe; clothes carry no emblem, letter or pattern; and the hair-and-aura check on the toy's own rolls counts the new standing or grown shapes (brushed up, grows out, the braid rides high, grows longer, wound into a crown).
- **Cleared to send, and not yet:** Legal cleared the fourth sitting's version for friends (RL-351, all 120 starters). This version re-picks the four starting presets, and a preset is a shown look, so it does not go to friends until Legal has looked at `img/50-presets-by-level.png` (each preset at base and at levels 1 to 3; the toy's `preset` hook sets each one up).
- **Brows are drawn over the fringe** (not over a veil), so they show under any hairstyle. A title picked with the preview switch on is kept when the switch is turned off, as hair is.

## Where this lives in the game

For the people building the game. A folded section at the foot of the side panel, **Where this lives in the game**, lists every id the fighter on show holds and marks each one. It stays folded until someone opens it, and Legal passed it for the friends' copy on conditions the checks hold (RL-352, RL-353).

| Mark | Meaning |
| :--- | :--- |
| In the game today | In the game's own data, and a match uses it |
| Posed, not yet used | Animation's poses are in the game's data; nothing in a match sends them yet |
| Written, waiting | Written down, and not in a match yet: in a parked file, or in the game's data with its switch off or nothing using it |
| In the energy catalogue, not yet in the game | In the energy toy's catalogue that this toy copies; the game's own catalogue is shorter |
| New to the game | The game has nothing for it yet |

- **No id was renamed.** The ids a saved fighter holds that the game already has (the energy pieces, the base fighter, the comeback rule, the style's limb and path names) were the game's own from the start. Every other id is the toy's, and is marked. So a file saved by any earlier version loads as before; a check counts every id the fourth sitting's toy had, place by place.
- **Where a toy id answers to one of the game's,** the row shows both: the four throws by their send (`release_across` is `across_toward`, `release_turn` is `across_away`, `release_drive` is `down`, `release_sky` is `up`), the mines and lobs by their shot kind, and the energy finisher's first kind by the Protagonist's own finisher.
- **Animation's pose ids** are shown where there are any: the catch, the clinch's seats, set, cave and pummels (the ones a match sends), the carry and the lift (posed, not sent), and each throw's load, release and follow.
- **The sample blows are the game's own strikes.** The game gives every strike a limb and a path, the same six and six the style's leanings use. The toy carries the 73 strikes the game's pools hold for the Protagonist, the right stick's nine among them; the six that let energy go at arm's length are left out. For each sample blow it shows one strike of that limb on that path with its three poses. Fourteen of the thirty-six pairs have no strike, and say so. The words a friend reads ("rising knee") are unchanged, and a check pins them to the fourth sitting's.
- **The energy pieces the game's catalogue holds are marked "Written, waiting".** Their ids are the game's own, but the game's switch for made looks is off, so no match draws them yet. The check trips when that switch is turned on.
- **Two techniques are already in the game:** every mine the game lays sets off the next within three body heights, and stays in the air where it is laid. The toy's Chain and Hanging mine say so; their own numbers are still new.
- **The melee finisher's first kind is only written down.** The Anti-hero's finisher shape in the game's data is this one (press until the loser gives way, then the last blow by hand), but the finisher built for him today is another move, so the toy does not point at it.
- **The count above the list is one for each id held,** the same ids the saved file marks. The five sample blows are shown and not counted: a fighter holds leanings, not blows.
- **The saved file carries the same marks** in a block named `game`: the fixed note, the five states, and each id with its state. It is written afresh at every save, shown in the text box with the rest, and never read on loading.
- **Where each mark was read from** (the page itself names no file, because it goes to friends):

| What | Read from |
| :--- | :--- |
| Energy shapes, behaviours, materials, colours, sliders | `data/look/energy-catalogue.json`; the switch is `enabled` in `data/look/look.json` (off) |
| The throws' sends | `data/anim/throws.json`; the grapple is on in `data/director/interrupts.json` (`grapple.enabled`) |
| The clinch's poses, and which of them a match sends | `data/anim/clinch.json` (`poses`); `data/anim/grip_feed.json` (`grips`, `set_pose`, `cave_pose`) |
| Pose ids | `data/anim/waves/*.poses.json`; Animation's list for the toy is `docs/animation/character-toy-poses.md` |
| Strikes, the Protagonist's pools, each strike's limb and path | `data/combat/recipes.json` (`pieces`, `pools.protagonist`), `data/combat/stick.json` (`pools.protagonist`), `data/anim/waves/protag*.keysets.json`; switched on in `data/director/alchemy.json` (`recipes.enabled`) and `data/input/timing.json` (`switches.rightStick`) |
| Shot kinds (mine, lob), the mine's chain, and that a match lays mines | `data/fight/shots.json`; `data/director/interrupts.json` (`blast.mine`) |
| Finishers | `data/combat/finishers.json` (the authored profile, `select.byFighter`, `shapes`) |
| The base fighter and its comeback rule | `data/fighters/PROTAGONIST/fighter.json` |
| The style's leanings (parked) | `docs/combat/pending/movegen/identity.json` |
| The thrown grab, the ring that binds, the net that yanks, the traps, the lobs' forms (parked) | `docs/combat/pending/energy/energy.*.json` |
| The dive catch (parked, the Anti-hero's) | `docs/combat/pending/grabs.antihero.wave4.json` |

The checks read those files, so a mark that goes out of date fails the check and names what changed.

## Any mix is the player's own

Orb's decision of 2026-12-01 (`docs/ep/vision.md`: "lift the block"): a player may combine any hair colour, style and aura at any level. Hair colours, styles and auras are separate choices, and what a player makes of them is theirs.

- **The toy takes every pick you have unlocked** (see Unlocks; the preview switch opens the rest). No mix of colour, style and aura is refused, and a loaded file's look is kept as it was saved. An option still to be earned shows a padlock.
- **Legal's whole-look check stays on what the team ships or shows:** presets, the default fighters, marketing and store pages, and anything named (RL-332). It is not a rule on a player's own mix.
- **What the toy itself picks is still checked** (Legal's reading in RL-332: the game chose it, the player did not). The whole look Legal checks is gold, white or silver hair, standing up or grown longer, with a matching flame-like aura (RL-310, RL-317). A random starting fighter never has it, and a card the toy rolls never newly creates it: such a roll is quietly drawn again. Nothing on screen mentions it, and it never touches a look you made yourself. The rule is data (`guard` in the catalogue), and the same check (`lint` in the engine) is what a preset or a default fighter would be run through.

## The Moves tab

**Your fighter's small figure wears their own look:** the skin tone, the outfit's colours (a coat's skirt, a sash, a scarf, wristbands, a half cape), the hair at the level on show, seen from the side, and a soft glow in the aura's colour that grows with the level. Before a move it stands in the fighter's stance, and the body's shape sets how thick its limbs and trunk are. The practice dummy stays plain grey.

**Ground** (under the move buttons) sets which district the stage stands on; the signature ends on the mark it leaves there (see Districts). Tick **Slow** to read each beat. Each button plays one move, put together from the parts the sheet lists: the fighting style (five blows drawn from its leanings), each grab (its catch, its hold, its release), the special energy attack with its techniques, the signature, and the two finishers. Change a part and the same button plays differently. The caption says what each beat is, and says so where a kind of move has no use for one of its parts. The figures wear the fighter's hair colour and size. A thrown body tumbles and lands in a heap; a spinning blow turns. The poses are the toy's own stand-ins, a few numbers each; they are not the game's animation.

## Other controls

- **Playthrough and Feat done** can be set by hand, to skip ahead. Turning them back locks the levels again. Moving the playthrough draws that playthrough's route afresh (so the rival is on it from the second), and drops a route already begun.
- **How to play** and **Send feedback** are at the top of the page.
- **Seed, New run, Undo:** the same seed and the same clicks give the same cards and the same fights. Undo steps back one click.
- **End the fight with:** energy finisher, melee finisher or a plain last hit. The player chooses; any attack may end a fight. The next fight you win on the map ends that way. Against a kind of opponent with a finisher on one of its sides, the choice changes your chance.
- **Save and load** (closed until you click it): Save file, the file chooser, Use this text and Copy. The file carries the fighter, the route, the shelf and every finished playthrough.

Adding `?seed=7` to the address opens on that seed; `?tab=fighter` or `?tab=play` opens on that tab.

## The save format

The look spec's made fighter (a look and a build under one name), plus the campaign's own record:

```json
{
  "schema": "fighter.made/1", "id": "made_00001", "name": "Unnamed fighter", "base": "PROTAGONIST", "beamFrom": "aura",
  "look":  { "schema": "look.profile/1", "id": "lp_0a1b2c3d", "parts": {
               "energy": { "v": 1, "trail": 0.25, "layers": [ ] },
               "hair":   { "v": 1, "picks": { "style": "hair_spiked", "parting": "part_none", "colour": "hc_black", "highlight": "none" }, "tune": { "length": 1, "volume": 2, "spikes": 3 },
                           "forms": [ { "level": 1, "shape": "spiked_fan", "tune": { "length": 0, "volume": 1, "spikes": 0 }, "colour": "same", "glow": 1, "motion": "motion_flicker" } ] },
               "_forms": { "v": 1, "levels": [ { "level": 1, "aura": "form_aura_swell", "layers": [ "form_layer_ki_chest" ] } ] } } },
  "build": { "schema": "fighter.build/1", "base": "PROTAGONIST",
             "picks": { "style": { }, "grabs": [ { "catch": "catch_leg", "hold": "hold_wheel", "release": "release_building" } ],
                        "special": { "base": "special_spark_mine", "tech": [ "tech_seeker" ] },
                        "signature": { "frame": "sig_held_line", "parts": { "path": { "v": "path_level", "lock": false } } },
                        "finisherEnergy": { }, "finisherMelee": { }, "beam": "beam_lance", "rally": "second_wind" },
             "tune": { "health": 0, "speed": 0, "damage": 0, "beam": { "width": -1, "reach": 1, "sweep": 0 }, "size": { "steps": 1, "table": [1000, 1049, 1074, 1086] }, "perks": [ { "level": 1, "track": "grabs" } ] } },
  "toy":   { "seed": 1, "playthrough": 2, "feat": true, "level": 1, "coins": 7, "looks": [true, false, false], "rival": { "counters": ["grabs"], "beaten": 1 }, "shelf": [ ], "map": { }, "history": [ ] }
}
```

- **Since the twelfth sitting** the campaign's record holds `wish`, the six ids the toy's own player goes after, and each playthrough in the history holds `got`, how many of the six were held at its end. Loading keeps a wish only by ids from the toy's own lists and draws it again for the seed otherwise; a file from before has no `got`. A file's `looks` are no longer read: every reached level has its look. Nothing about asking is kept once a stop is left.
- **Loading checks the build and refuses it with a plain reason:** an unknown id or key, a decimal, a number outside its band, a part without the part it needs, techniques that can't share a move, a size table that doesn't match its step, perks that are not one a level and at most two a track, or a track more than two over its budget. A file from the earlier toy, with no perks and the older even size steps, is brought up to date with a note. Size and perks are the build's; coins, the rival's answers and which Look branches are taken are the campaign's record.
- **A look is never refused or changed on loading:** an unknown piece falls back, and nothing else is touched. A file from before hair levels stacked (its hair is marked version 1; the toy now writes 2) is read as it stands, and a note says its levels 2 and 3 may look different, because each level now builds on the one before.
- **A loaded file has earned what its own record shows.** The list of what is earned is worked out again from the level, the fights and the bosses in the file. The preview switch comes back on only if the file plainly says so, and the page says when it has.
- **The look fits the landed look profile's shape** (`tools/schemas/vfx-look-profile.schema.json`): energy, body (the skin tone and shape), hair, face and outfit under its own names, the stance under its `poses`, and the toy's own two blocks under keys that start with an underscore (`_forms`, `_nameplate`), which that profile lets through. A check holds the list of keys.
- **Saved while cards are open at a place on the route,** the file steps back to before that place.
- **A fight on the route may carry a `kind`** (the kind of opponent), and a fight that has been fought carries its `kind` and a `tale`: two to four beats, each a word for the beat, a track or the ending, and the ids of the parts it names. Loading keeps a kind only where a kind can be (never the first mission, the rival or a place), and a step on the current route takes the kind its place holds. A tale is kept whole or not at all: every beat's word, track and ids must fit each other, and the tale must end as the fight did. A place's name in a file is one of the toy's own names, or it is given one. A file from before kinds loads with a note: its route is as it was, and kinds turn up from the next playthrough.
- **Every place may carry a `district`,** one of the seven ids, and a won fight a `mark`: how deep (cut, graze, over) and the kind of signature that left it. Loading keeps only known ids. A named fight is put where its name says, on the route and in past playthroughs, whatever the file says; a hall is on land; a place is visited, never won, and never marked. A mark is kept only on a won fight in a district, and its depth must agree with its kind of signature (a ground vent always cuts). A step on the current route is its place: its kind, its name and its district. The title of a card that was taken is the file's own words: it is shown as plain text in the table's tooltip, cut to 120 characters. A file from before districts needs no note: its named fights are where their names say, its other places have no district until the next route, and it plays on the same.
- **A block named `game` rides in the file** for the people building the game: where each id in the fighter lives in the game on the day the toy was made (see "Where this lives in the game"). It is written afresh at every save and never read on loading, so changing or removing it changes nothing.
- What the toy found out about the format is in `docs/ep/proposals/character-toy-to-game.md`.

## How it is put together

- **One file, three data blocks.** `id="catalog"` is the energy toy's catalogue, unchanged. `id="toy"` is this toy's catalogue: places, tracks, parts, prices, budgets, hair, the size curve, the check on the toy's own rolls, the campaign's numbers and the aura-to-beam table. Changing a price or adding a part is an edit to that block only.
- **The engine (`id="engine"`) touches no page element,** so the same code runs in the page and in a plain script that checks it.
- **Seeded.** One stream of random numbers a run. Every card, every fight roll and every choice of the automatic rule draws from it in order.
- **A card holds the whole fighter as they would be.** Pointing at it shows that fighter; taking it swaps them in.
- **Nothing is worked out in a fight.** The beam from the aura, the size table, and the budget sums all run when a fighter changes or a file is loaded.

## Copied from the energy toy

From `prototype/energy-toy/index.html` at commit 31e7813d (VFX's; not edited):

- **The energy catalogue:** unchanged.
- **The shaders** (`VERT`, `COMMON`, `LAYERS`, `COMPOSITE`): unchanged except for three marked additions. `uArmL` and `uArmR` let the figure's arms follow the stance, and `uBody` and `uHip` its widths follow the body's shape; the small figure firing the beam keeps the plain figure. `uBeam` and `beamBody` let the beam's outline show the family, width and reach the aura picked. `uFig` and `figBig` let the large figure grow with its feet on the ground.
- **The recipe code** (`rangeOf`, `pick` (now `pickOk`), `newLayer`, `randomLayer`, `mutate`, `clean`): `Math.random` became the run's seeded stream; a tint is picked from those the run's rewards have opened; `mutate` no longer renames the look and reports which layer it removed; `clean` returns the look profile's `trail` and `layers`.
- **The drawing code** (buffers, `pack`, the brightness limiter): unchanged except for the two uniforms, the easing toward a new look, and a loop that keeps the rest of the page alive if the picture can't start.

## Checked

Run the checks yourself with `node prototype/character-toy/check.mjs` (plain Node, no dependencies, about two minutes). Run it inside the repo: the last section reads the game's own data files, and fails with a plain message if they are not there.

- **The engine, with no browser:** six seeds of 150 clicks at the three places, run twice: the same clicks gave the same cards and fighter; every card that can be taken gives a build that passes the check; making room always worked; export then import gave the same fighter and run at every step.
- **Combat's and Game Design's sums:** the base fighter spends what Game Design says; the ankle swing is 10; with the bearhug it is 15, one over, carried strained; all three of Orb's grabs (19) are refused; Orb's three mine wishes on a spark mine are 10 of 10; two ways of moving, two ways of multiplying, and low glow with wide trip and chain are refused.
- **The campaign:** four seeds of twelve playthroughs by the automatic rule, run twice, identical; three playthroughs by hand; every playthrough runs from the first mission to the boss; nothing to do with transforming on playthrough 1; every stored fighter is valid; a save made with cards open steps back.
- **Every player pick is taken** (with the preview on, so locks are out of the picture): every hair colour with every style, and every shape, motion and glow at every level, over a gold flame aura, by the controls and by a loaded file. Nothing is refused or changed.
- **The toy's own rolls are clean:** 3,000 random starters, and every card dealt to forty fighters over sixty visits and three automatic playthroughs each: none lands on the look Legal checks. A player who has made that look themselves is still dealt three cards everywhere.
- **Sloppy and hostile files:** refused with a reason, or loaded into a state that works.
- **Stacking:** the chain base, taller, swept, crest gives what it should at every level, in both orders; "same" carries on; colour, glow, motion and the sliders carry up; a later shape undoes an earlier one; all 1,296 three-level chains of shapes stay in range.
- **Unlocks:** what is open at the start; a locked pick is refused with its reason; 400 new fighters start with open options only; a first fight won opens teal and a lost one opens nothing; level 1 opens green; no transformation level opens a pale colour; no option sits under two rewards; cards never deal a locked option; play earns every reward; the preview switch; a loaded look keeps a locked option.
- **Feedback and sharing:** the feedback file and the text hold the notes and nothing they should not; the notes are in the fighter's file; a loaded file's notes and nickname are not read back in; a long nickname or long notes are cut; the first-screen card and the feedback box hold Legal's words; the card shows on every opening and nothing moves behind it; no internal name or path outside those words.
- **Nothing online, nothing kept, nothing about the machine:** the file has no script, style, font, image, link, form or call that points outside itself; it uses no browser storage; it never reads the clock, the page's address or the device. In the browser, the page opened from disk reports no request at all.
- **Coins, the rival, the tree and the level locks (the overhaul's second sitting):** about 760 fights each paid what the table says; the purse never under zero and never over 10 after a playthrough; one rival a route from playthrough 2, in a middle column; it learns only from a playthrough in which it was beaten, keeps three answers, never learns a track used at half or under, and drops its oldest answer for a fourth; its answers lower the chance by exactly the bite while the track is still the heaviest, down to its floor of 35; beating it pays from the track it countered; the dismiss prices of 0, 3 and 5; one fourth card a place for 6; practice outside the route free; a shelf part bought back only at a place that teaches its track; a save made in the middle of a fight hands the fight's coins back; the Dojo deals one branch a visit, each of the nine once, and no other place deals one; size step k comes from level k's branch; a perk card can be re-named and refuses a wrong track; perks checked on loading; an earlier file loads onto the new size curve; hair locks by level (the ladder's shape, the second shape on reaching level 1, the rest with the Look branch, colours by rewards only); look cards never touch a level whose Look branch is not taken; the same seed played by the rule gives the same result.
- **Accessibility's points on the first sitting:** no text under 12 pixels in the page's styles; a win and a loss in the route table carry a tick and a cross, not only green and red; the caption under the selected hair level is full-strength text.
- **The face, outfit, stance and titles; the new hairstyles; tints (the third sitting):** all 75 face, outfit and stance picks taken, said in words and saved; a pick outside its list refused; an unearned title refused with its reason, an earned one taken, the preview opening them, a loaded file keeping what it holds; a sloppy file falling back; an earlier file loading with its seed's own look; 300 starters with known ids, trim apart from the main colour and no title; the rule earning every title in 11 playthroughs on one seed; six hairstyles with six shapes each, the braid's and the short crop's shapes stacking and undoing; tints opening by Game Design's rewards and the playthrough-4 floor, and no card bringing an uncommon tint before then; a whole grab bought back at 2 and its dearest part; the rule meeting the rival; the aura's figure following the stance.
- **Legal's and Game Design's rulings for the fourth sitting:** no skin tone outside the human range but the one grey stand-in, and none named by a word Legal ruled out; the stand-in never drawn for a new starter; the body drawn last and read by nothing else, with a changed tone and shape leaving a fight and a deal the same on 150 seeds; every aura piece opening by the tints' ladder; 400 new fighters with common pieces only; the Temple's glimpse on about one visit in five (157 of 900), always its third card, always one piece from the next tier, opening that piece for good when taken, never dealt elsewhere or with every tier open; the shoulder guard drawn as plates, not a ring.
- **Real ids and pose names (the fifth sitting), with its review's points:** the map covers every id a build can hold and nothing else; every id the fourth sitting's toy had is still in each list it sat in (394 places, 386 ids); the sample blows' words are the fourth sitting's on 40 seeds, each blow given a strike of its own limb and path, and reading them does not move the run; on 30 seeds the saved file marks every id in the build, the aura and the look, nothing that is not an id, the count above the list equals the file's marks, and a changed or missing block loads the same fighter. Legal's conditions: the section folded when the page opens; no file, folder, codename, date, time or version in the section or the block; the block holds the fixed note, the five states and plain ids only. Against the repo's files: the energy lists equal the game's catalogue, and its switch is still off; every pose named is in the landed pose files, and so is every pose the page shows for a sample blow; the grapple is on, the four throws' sends exist and play those poses, the clinch lists exactly the poses the grip feed sends, and nothing unsent is marked as in the game; a match lays mines and they chain; the authored finishers run and the Protagonist's is the one named; the base fighter and its comeback rule match; the leanings' names equal the Protagonist's row of the parked identity table; the parked kits still hold the thrown grabs, the traps and the lobs' forms, and neither they nor the identity table has landed; the blow table equals the strikes the game's pools hold for the Protagonist, limb by limb and path by path, each with its three poses, with the switches that throw them on.
- **The first five minutes (the ninth sitting), with Legal's condition and the review's points:** the page's own order for the sheet cut out of the page and run on 180 sheets (20 seeds: a new fighter, three steps into a first playthrough, and five more playthroughs): every row with a place, the build's rows in the order the cards name them in one block under "Your build", the look's in one block under "How you look"; the beam's controls above the rows. The guide's own function cut out of the page and run in 16 states: its five prompts word for word where they belong, silent before the first screen's button is pressed (Legal, RL-371), after it is hidden, on a second playthrough, for a fighter who has finished one, at a lost boss, and off the Campaign tab for the two prompts that point at the map. By the page's source: the first screen still put up when the page opens and the guide drawn when its button is pressed; the guide following the page, shown and hidden by what it has to say; its hide switch set once by its button and never set back; no numbering; the buttons and the place it names being what the page and the route call them; a message at the foot of the window; the right-hand column's eight sections in a friend's order, four open and four folded, the team's section among the folded. The shelf's row is read from the engine's source, since the automatic rule never shelves. Each of the 29 ways the build was broken to try these rows was caught by a row.
- **A playthrough as an episode on one planet (the eighth sitting):** the five roles being the campaign design's own, read from the repo; every kind with a home of its own, none of them the village; the ring being the seven districts once each, the same on every playthrough of a seed and different from seed to seed; on 180 maps the boss on its kind's home, every fight where its column and row put it on the ring, each middle fight carrying a name of its district, all eight names turning up; 798 links between fights at neighbouring stops, none going backwards (staying, one on and two on all seen); the ring unchanged at every step of six playthroughs and equal to the seed's alone; the boss's words saying its home ground and no other place's; the ring's line in words (the key's own title on the page) in order with where you start, and the words for where you stand after every step, a hall said as off the route; "Next time" naming the next boss and its home at each of 180 endings; reading any of it moving nothing; forty clicks by hand on ten seeds giving the run the seventh sitting's build gives (kinds, chances, results, cards, coins and the fighter), by fingerprints taken from that build; a route laid before the ring loading as it is with its note, its boss not said to be at home, and the next route following the ring; the fingerprints of twelve first routes and sixteen later ones, taken afresh from the seventh sitting's build without a middle fight's name, unchanged. The rows on the page read its source: the roles over the map, the key as the ring in order, "Next time" closing the playthrough that ended, by hand or by the rule, a long message kept up longer, the note clear of the headings, and the how-to's whole line. Each of the 36 ways the build was broken to try these rows was caught by a row.
- **Districts and the signature's mark (the seventh sitting), with Game Design's rule for the automatic play's ending and the review's points:** seven districts, each fight's name in exactly one; each district one of the game's biomes, its variant equal to the game's own name for a signature there (read from the repo); the three depths by the kind of signature and its path, on all twelve pairs, with the Moves tab's words for each over each ground; every place in a district on 1,980 places, a named fight where its name says, each kind of place in one district a map and never over the ocean, the drawn districts reaching all seven and moving from one playthrough to the next, the district said once in a place's words, beside its name; a district changing no chance, and a state with every drawn district changed playing the same; reading a district, a mark or the tally moving nothing; a mark on every won fight and on no other step, of the depth and the kind of signature the fighter had, said, word for word, in the sentences the table above gives; the rival's note saying its own sentence, then the mark, then the coins; the tally equal to the districts cut, counted afresh after every fight; the fight's note saying the mark when won and never when lost; a save and load keeping districts and marks; a file's unknown district dropped, a named fight kept where its name says on the route and in past playthroughs, a hall never over the ocean, a place never won or marked, a mark dropped from a lost fight, or when its depth, its signature or its shape is not the toy's own, or when a ground vent is said not to cut; a step on the route being its place whatever the file calls it, and keeping no mark where its place has no district; a fight won where there is no district leaving no mark; the tally on the page equal to a loaded file's with more than 200 playthroughs; a file from before districts read and played on the same; the routes, streams and cards of the sixth sitting's fingerprints unchanged (as they then stood; see the eighth sitting); the automatic rule ending each fight as Game Design's rule says (the weak ending, a plain hit in place of the resisted one, or its own pick, which is still drawn), and, by hand, a kind's finisher sides told rightly under each ending, won and lost. The rows on the page read its source: a shape and a ground for every district, a picture of its own for every district's cut, the map's shapes, key and tally, the Ground row and its being put away under a watched fight, the mark at the end of a signature and of a watched fight, drawn over a move's craters and where a ground vent burst, its caption clear of it, and that nothing in a district's drawing reads the clock; the run in headless Chrome is what saw them work. Each of the 68 ways the build was broken to try these rows was caught by a row.
- **Kinds of opponent, the ending and the fight's beats (the sixth sitting), with Game Design's changes and the review's points:** six kinds, each build track the strong side against one and the weak side against another, at a half in a middle fight and a quarter against the boss, as the page's words state; the first mission and the rival without a kind, every other fight and the boss with one; at least two kinds among each map's middle fights on 180 maps; the boss's kind the same for a seed and a playthrough whatever was played before; twelve seeds' first routes, streams and first Dojo cards, and sixteen routes drawn at playthroughs 2 and 3, equal to fingerprints taken from the fifth sitting's build (retaken in the eighth sitting from the seventh's build, with kinds, districts and the middle fights' names set aside); every fight's chance equal to the stated sum under each ending, a finisher's side counting only under its ending and a plain last hit neutral; each fight rolled at the chance the map showed for its ending, and its record saying that chance; looking at a chance, a place's words or a tale moving nothing; the words for a place giving the chance and the ending only for a fight still ahead; 486 fights by the rule, each told in two to four beats that end as the fight did, tell the brink when there was one, say "landed" only in a win and "not enough" only in a loss, name only the kind's own sides with the bigger first, name only parts the fighter had and say them by name, never say "no answer" in a loss and never praise a track the rival had answered; the boss said as "this time", not "against"; a fight entered twice told the same; a save with the boss's note open stepping back to before the fight, feat and unlocks included; a save and load keeping kinds and beats; a file's tale with any of fifteen faults dropped whole, on a won and on a lost fight; a kind in a file kept only where a kind can be; a file's words never kept as a place's name; an earlier file loading with its note, fought by the plain sum, and given kinds on its next playthrough; and Legal's condition on the cloud (RL-360), which is a row on wordings, not on the drawing. The rows on the page read its source: they hold that the map's kind and chance, the ending's redraw, "Watch it" and its ways of ending are there and wired; the run in headless Chrome is what saw them work. Each of the 59 ways the build was broken to try these rows was caught by a row.
- **The 4.1 fixes:** the toy holds four named presets of its own, every piece in them common and every setting in the common range; nothing swaps a piece after it is picked; 400 new fighters each wear one preset exactly as designed, and all four turn up; on the five tones that take a lighter face line it is a lighter shade of the skin's own colour, not near white, and still 3 to 1 or better.
- **The fourth-sitting review's points:** "Roll a new look" unchanged by the tone and shape on 120 seeds; every tone's face lines at 3 to 1 or better, its plain shorts apart from the skin and its body apart from the dark stage; no shape's trunk showing under the waist or rising over the shoulders; the bust cut flat at the hem; shoulder crystals over raised fists; the Moves figure's shorts on both thighs, flat wristbands, the eye clear of the hair, a braid joined by its cord, and a lighter outline for the deepest tones.
- **Skin tone and body shape; the Moves figure; folded arms (the fourth sitting):** eleven skin tones running deep to light across a broad range, six shapes, the medium shape being the figure as it was; all 66 pairs taken, said in words and kept by a save and load, none locked; 2,200 starters drawing evenly from each list, with a seed's stance and outfit as they were before; an earlier or broken file keeping the grey stand-in; rolling a new look keeping the body; the forearms drawn after a level's chest pieces; the aura's figure and the Moves figure taking the shape and the look; plain legs wearing plain shorts.
- **The third-sitting review's points:** a saved look holds only parts the look profile allows; the rival's title is earned in the click of the win and kept by a save, and a loss earns nothing; a file earns the brink title from the fights it records; the mythic tints stay open once earned; the sheet never says "Title: No title", gives closed eyes no colour and a bare fighter no outfit colours; a name of spaces is no name; all 75 picks kept by a save and load; rolling a new look leaves the next fight and its cards unchanged on 200 seeds; a wound braid lets down and grows; no stance folds an arm back onto itself; Legal's conditions on colours, scars, paint and emblems.
- **The second-sitting review's points:** a fight fought again after a save and load comes out the same on 60 seeds; a place deals the same three cards, and the same second set after the free dismiss; coins spent on dismisses and a fourth card come back; a base already carried is not sold back; a new deal keeps a bought fourth card; an untouched fighter is not bitten; an answer to a track tied for heaviest bites; three answers to one track are said once; a fourth answer replaces the oldest; perks read in level order; a file's Look branches are held to its level; a level's sliders open with its Look branch; the Dojo's words on the map promise only what it can deal; the purse's, the rival's and the tree's numbers are pinned to Game Design's.
- **The first-sitting review's points:** hair drawn longer than base reads as grown even when a slider was swallowed by the floor, and no card then lands on the look; no chain of shapes leaves a style's own number at nothing; a high tail that comes loose falls; 317 hair cards each change the drawn hair; the starter's re-roll takes three built fighters off the look; an earlier toy's file loads with its note and the toy's own files with none; a file with no list of what is earned loads with what its record shows; the preview switch comes on only from a plain true; no review number or repository path is in the file.
- **In headless Chrome through the team's capture tool:** no errors; a fight, a reward, automatic playthroughs, a move played, a look back and a save and load all ran.
- **Four reviews by readers** (2026-11-30): the first sitting (eight readers, 23 points confirmed), the hair, guard, size and save code (six readers, 12 points), the campaign, budgets, Moves and stricter guard (eight readers, 26 points), and the Moves tab after its polish (four readers, 11 points). All confirmed points were fixed. **A thirteenth review** (2026-12-03, four readers) read the ninth sitting: the page, and the checks and this write-up. Of 16 points 12 were confirmed and fixed: the guide pointing at the map from the Fighter and Moves tabs; "It costs you only the reward", which is not true of any lost fight and least of all the boss; a message landing on the guide just as its prompt changed; step numbers that went backwards as the prompts came round; "What you fight with" over the size row and the shelf, and the beam's controls left under the last look row; and check rows that read the guide and the sheet as text and passed with the guide never shown. Not confirmed, and under rough edges: that folding the unlocks hides the preview switch. **A twelfth review** (2026-12-03, six readers) read the eighth sitting: the rules, words and files; the page; and the checks and this write-up. Of 30 points 26 were confirmed, several seen by two readers, and they were fixed: a file from before the ring loading with no note under a page that described a ring route; "You are in the village" at a hall reading as a step backwards; "Next time" said after the next playthrough had begun, never by the automatic play, and at the tail of a message hidden after five seconds; the note covering the role headings; a reason given for the village that the campaign design does not bear out; notes and comments left saying the seventh sitting's rule; and no row holding that the ring stays the same through a run, that a played run is what the build before gives, or that a boss away from home is not said to be at home. **An eleventh review** (2026-12-03, eight readers) read the seventh sitting: the rules and every sentence a district or a mark can make, files and Legal's conditions, the page and its drawing, and the checks and this write-up. Of 38 points 32 were confirmed, several seen by two readers, and they were fixed: one named hall said to be in several districts, and over the ocean; "It is in the village" reading as the last thing named; a scorch left on the sea; the page's rule leaving out that a ground vent always cuts; a file moving a past named fight, winning a place, or giving a ground vent a mark it cannot make; the tally falling after a load of more than 200 playthroughs; a scorch too faint to see, the mark drawn under a move's craters and under its own caption, buildings lost against the far shapes, the district's disc taking the place's colours, and the city's and the village's cut drawn alike; and rows that could not fail. Not confirmed: that the mark contradicts the tale (the tale is about the opponent, the mark about the ground; it is under rough edges). **A tenth review** (2026-12-03, ten readers) read the sixth sitting: the rules of kinds and the chance, the fight's beats and every sentence they can make, the page, files and Legal's conditions, and the checks and this write-up. Of 41 points 39 were confirmed, many seen by two readers, and they were fixed: Game Design's two changes, which arrived while the readers were reading; a save with a fight open keeping the feat of a fight that could then be lost under another ending; the rival's tale praising the track it had answered; a lost fight said with "has no answer"; "The boss, against the Slip"; a playback that outlived its fight, held the tabs, came back under the Moves tab, or played on a fighter looked back at; the map's note covering the place pointed at; a file putting a kind on a place or the first mission, a tale with holes in it, or its own words as a place's name; and check rows that could not fail, and rules that had no row. Two points on small text and on pointing with a mouse were not confirmed; the second is under rough edges. **A ninth review** (2026-12-02, ten readers) read the fifth sitting against the game's own data and code: whether each mark is true, the pose ids and the blow table, the engine and the saved file, the page, and the checks and this write-up. Of 35 points 28 were confirmed, several seen by more than one reader, and they were fixed: the strikes do play in matches today; the game's switch for made looks is off; the Anti-hero's built finisher is another move; three parts marked new are written in parked files; two techniques are already what every mine does; the brace is not sent; the right stick's nine strikes were missing; the count above the list counted rows; and seven checks could not fail or tested the wrong thing. **An eighth review** (2026-12-02, ten readers) read the fourth sitting: the body's rules, the geometry of the six shapes, every skin tone and the face on it, the drawing order and the shader's figure, and the Moves figure. Of 26 points 25 were confirmed, several seen twice; they were fixed. **A seventh review** (2026-12-02, ten readers) read the third sitting: the appearance's rules and drawing, the new hairstyles, tints and Game Design's answers, and the page. All 41 points were confirmed, many of them small drawing faults and several seen twice; they were fixed, or are listed under rough edges and in the report as questions. **A sixth review** (2026-12-01, ten readers) read the second sitting: the purse, the rival, the tree, the level locks and the page. All 25 points were confirmed, several of them the same fault seen from two sides; they were fixed, or are listed under rough edges and in the report as questions for Orb and Game Design. **A fifth review** (2026-12-01, ten readers) read the overhaul's first sitting: stacking rules, stacked drawing, unlocks, the share flow and other browsers. Of 35 points 33 were confirmed, and they were fixed or, where they cannot be settled without a browser this PC does not have, listed under rough edges below. The fixes after the fourth review, the second feat and the clinging lob's correction have had the engine checks, every move played to its end on 36 fighters, and the stills, not a further review. The rule on one hair-and-aura combination, which the second and third reviews covered, was lifted for players' own mixes on 2026-12-01 at Orb's decision and kept only as a check on the toy's own rolls; that change has had the engine checks, not a review.
- Stills are in `img/` on Orb's PC only (git-ignored). They are procedural shapes, and are not for publishing.

- **Sitting 10 (a designer's read):** 1,350 dealt cards read at a glance in 40 kinds, each with a sign of its own, the budget shown equal to the budget's change, and a look called a look; the page's own row of choices pressed seven ways on a stand-in page (the chosen one marked, a colour named in words, a locked choice still answering, a row with nothing to choose switched off with its reason); no slider left, and no hair setting with more than eight steps; every colour a control offers has its colour written down, and only the titles stay a drop-down; a picture for each of the seven districts and three halls, flat shapes only and nothing fetched, on all 1,980 places of 180 maps, with no letter written over a place; the tabs' keys pressed seven ways; a click on the fighter read at two sizes of fighter and two of stage. Each row was shown to fail on a page broken for it (27 breaks, all caught).
- **Sitting 11 (the fighter in the middle):** the page's own drawing of the six cards run on a stand-in page in 84 states (one card open at a time, three to each side, every row of the appearance in exactly one card, a folded card saying what is chosen), and pressed (a heading opens and folds, a click on a folded card opens it, a choice changes its own row); 360 folded lines read against the fighter's own picks and colours; 72 line ends tried against the page's own reading of a click, at two sizes of fighter and three widths of hair, and 240 heads of hair measured so that no line ends inside the hair; a level picked under the fighter (the Hair card opens, the fighter shows no level the run has not reached, and looking back moves nothing); when the fighter is in the middle and when it is not; a click on a part; the right-hand column opened and closed seven ways. 51 deliberate breaks of the page were each answered by a failing row.
- **Sitting 12 (sooner), with Game Design's rulings:** a level bringing its look on nine fighters, with every shape, slider and the bright glow of that level open and the next level's shut; 675 Dojo cards with no Look branch among them; a loaded file's looks following its level; the tree's reward earned by a perk at each of three levels and by nothing less; an open level offered first at all 60 places tried, never on a first playthrough and never without the feat; 540 asks in practice, each three cards of the one thing, other kinds first, with no glimpse or wildcard and the level's card kept, the same ask giving the same cards; 80 stops on the route where asking was free and once only, a dismiss brought more of the same thing with nothing seen before, the fourth card was of it too, and nothing about it was kept once the stop was left; the switch tried both ways on a second engine; Game Design's line held on 60 seeds against the same rule wanting nothing; the wanted build on 60 seeds (six named picks, none the starter's, the same for a seed, read from a file by id only); 320 playthroughs by the rule with looks and levels together and nothing it wanted given up, the build held by playthrough 5 on 39 of 40 seeds; 1,248 deals after asking, in practice and on the route, through three dismisses, a fourth card and the same thing asked again, with no card back that did not say so and none tagged that was new, counting the place's usual three as seen (Legal's findings, RL-418 and RL-419: before these fixes a dismiss could bring back a card already seen, "Try a place" kept no list, the usual three were not on it, and asking again started it over); ten first playthroughs by hand matching fingerprints from the eleventh sitting's build; the page's own asking row cut out and run in seven states. the line that a place has no more, tried on visits that ran a place out, each searched again for 1,500 tries from the state before and found truly out, and not searching again on the next dismiss (Legal's RL-421: the toy used to give up after 80 tries and now and then missed a card). Forty-two deliberate breaks of the build were each caught by a failing row. One of them is the toy's own player taking the first of two cards in place of the stronger: with that it is up to 2.7 build points behind, beats the boss 66% of the time against 71%, and nine in ten reach level 3 a playthrough later, which breaks Game Design's line on level 3. So that part of the rule is doing real work. Two older rows on loaded files leaned on a test file with no named fight won in it; they now say what they meant, that a named fight is where its name says.

## Known rough edges

- **Asking is plainly good now,** so everyone will ask. The old trade, ask or be surprised, is gone on purpose (Game Design, 10.4).
- **The toy's own player wants six headline picks and nothing finer.** The parts inside a signature or a finisher, and a style's leanings, still change for as long as it plays.
- **The asking row and the lines under the rule have been seen in headless Chrome only.**
- **The lines stay off the fighter by a sum, not by looking.** A line's end is placed outside the parts a click can find and outside the width the hair is reckoned to have. A body piece that sticks out further than the arms (shoulder crystals at the biggest size) could come close to a line's end.
- **The right-hand column, opened from its buttons, lies over the cards on the right.** It is put away before those cards can be used.
- **With the Hair card open on a level, the left column is taller than a small window:** the cards under it scroll, and the fighter and the row of levels stay where they are.
- **The keyboard goes through the middle first** (the picture's two buttons, the name, the levels), then the left cards, then the right.
- **The fighter-in-the-middle layout was looked at in Chrome only,** at 1,280 by 800, 1,920 by 1,000 and 1,000 by 800. Not Firefox, Safari, a touch screen or a controller.

- **The guide is five prompts for the first playthrough.** It does not teach coins, the rival, opponents' kinds or transformations; How to play does.
- **The unlocks are folded,** and with them the "Unlock everything (preview)" switch that some messages point to. It is one click away, under Unlocks.
- **A fight is still one roll.** The kind of opponent weighs it and the beats tell it; neither plays it. It stands in for a fight so the route can be played, and says nothing about the game's balance.
- **The automatic rule does not read a fight's chance** when it chooses where to go. It does pick its ending by the kind (Game Design's rule, the seventh sitting).
- **The beats pick what to tell by rule, not by chance:** the kind's two sides first, the bigger first, then the fighter's heaviest other track. Two fights against the same kind with the same build read alike.
- **"Watch it" is there only while the fight's note is up.** The table's marks keep the words, not the playback. A beat that was shrugged off is one short lunge, the same for every part.
- **What a kind does is read by pointing at a fight,** and a fight's chance shows on the map only once it is lit. There is no way to read either without a mouse.
- **A district is a picture and a word, not a rule.** It changes no chance and no card. Whether a district should colour what its places teach is a question for Game Design: it would change what a seed deals and cut across the ladder that opens tints.
- **Two buildings stand on every ground,** the ocean included, because several moves use them. The far shapes are flat outlines.
- **A district's shape on the map is small,** about 17 pixels across at the usual window; the key under the map shows each at 28 pixels and names it.
- **A hall is off the ring.** Its district is drawn, on land, and it moves from one playthrough to the next; only the fights lie in order.
- **The roles are headings.** A Twist does not turn anything yet, and an Escalation threatens no home. The stage kinds that would fill them are the game's.
- **A planet is only an order of seven districts.** It has no name, no size and no wear: what a signature cut on an earlier playthrough is counted in the tally, not drawn on the map.
- **The mark is said for every won fight,** as if the signature were always thrown. The fight is one roll; it does not know. The tale says what the signature did to the opponent and the mark what it did to the ground, so one note can say the opponent shrugged the signature off and that it cut the district.
- **A long note under the map** (a boss against a kind with a finisher side) runs to four lines; while a place in the bottom row is pointed at, the note moves to the top of the map so it does not cover it.
- **The stick figures are rough.** A held body is one limp pose, and a body swung round a thrower swaps sides in one frame at each edge-on moment.
- **The hair is procedural:** tapered locks with a lit and a shaded side on a plain front-facing stand-in body. It shows six styles that read apart and change by level; it is a proof of concept, not a hair design.
- **The techniques' damage and arming factors** were the stand-in's reading of Combat's words; Combat has since confirmed them.
- Some energy behaviours (a crest that floats over the beam, rain shed from it) still run the beam's old full length.
- Hair, body pieces and size are drawn on the large figure only, not on the small one firing the beam.
- Typed text (the fighter's name, the nickname, the notes) is not screened, only cut to length, and it comes back to Orb in the files friends send. In the game, typed names are one of the flags with Legal.
- **Only Chrome has run it.** Edge should behave the same. Firefox and Safari have not been tried: glowing hair may draw slowly there, a saved file may need the browser's own "allow download" answer, and the aura's speed guard (it softens the aura once if the page runs slowly) can fire on a screen that simply runs at 30 frames a second.
- **An iPad most likely cannot open the file** from its Files app as a working page, and touch has not been tried: a card is previewed by pointing at it, and the stories behind the marks in the playthrough table are tooltips. The toy is for a computer with a mouse.
- **The place pictures are stand-ins.** Ten small flat pictures drawn in code, one a district and one a hall. They say which kind of place a stop is; they are not the game's art, and two fights in one district share a picture.
- **A click on the fighter is read by height and width, not by the drawing,** so a long coat's skirt counts as legs and very wide hair may be missed at its edges.
- **With the fighter pinned, a short window leaves little room for the controls:** the stage keeps 44% of the window's height.
- **In a narrow window** (under about 1,370 pixels) the hair controls drop under the strip of heads, and under 1,100 the right-hand column moves to the bottom, so "on the right" in How to play means "below".
- **On the big stage, very tall hair is drawn shorter once size steps are bought,** so it stays inside the panel; the strip shows the full height.
- **A save made while standing on a stop** steps back to before it: the same cards are dealt again, a fight's coins are handed back, and so is what the place's dismisses and fourth card cost. What a fight earned besides coins (the feat, an unlock, a title) is handed back too. Fought again with the same ending, the fight comes out as it did. With another ending it is the same roll at that ending's chance, so it can come out differently; Undo then another ending does the same. That is a way to try a fight twice, left in because the toy is for trying things.
- **A part bought back from the shelf is kept by such a save,** and so is its price.
- **Looking back at an old playthrough, the tree is put away:** it would show today's branches, not that day's.
- **A new fighter's aura is plainer than the energy toy's presets,** which hold rare and exotic pieces: Game Design's ladder starts everyone on common ones, and the toy's own four presets are designed within that.
- **A short crop counts as standing only once it is brushed up or grown** (Legal, RL-349); at its fullest it draws as low tufts.
- **The face is small** on the head, and the figure is still simple rounded limbs: a body shape changes widths only, and there is no height, age or build of the face to choose. The outfit is flat shapes, not drawn cloth.
- **Pale cloth on a light skin, and dark cloth on a deep one, sit close in colour** (Sand or Cream on Golden to Very light; Charcoal on Deep). The cloth's shaded edge keeps them apart; the colours are not re-picked by skin, because the mix is the player's own.
- **A level's chest armour is still drawn under raised fists** where they cross it; its shoulder crystals are drawn over them.
- **The Moves tab's figure is small,** so its hair is a side-on sketch of the large figure's, and its outfit is colours and a few shapes, not the large figure's pieces. During a move it takes the move's poses, not the stance.
- **Each style's "undo" shape** clears what other shapes raised or gathered, not the length or volume they added.
- **The marks are a snapshot.** They say where each id stood on the day the toy was made; the check, not the page, is what notices a change in the game.
- **A sample blow shows one strike of several.** Which one is by its place in the row, not a roll, and the game's generator would choose by its own rules.
- **Whether nothing fires a lob, and whether the carry is never sent, is read from the game's code, not its data,** so no check can hold those two marks; the grip feed's check would notice a carry being added.
- **Most of the build is still new to the game:** twelve of the fourteen techniques, the signature's and the finishers' parts, the beam families and three of the six catches have no id in the game to answer to, so they keep the toy's ids and are marked new.
- **A finisher in the game is chosen by fighter, not by build.** A made fighter on the Protagonist's base would get the Protagonist's own finisher whichever kind its build holds, until the build is read.

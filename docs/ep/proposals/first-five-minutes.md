# A friend's first five minutes, walked on paper

Orb's stand-in, 18 December 2026, about 2 am, for the EP. **A recommendation, from Orb's chair: my estimate of where a newcomer would stall, not a test.** Made with AI assistance. Read, not run, and no pictures taken: the tester guide (`docs/qa/tester-guide/guide.md`), the README and READ-ME-FIRST in Orb's copy 454c53c0, `ui/data` on main (the mode list, the How to play card, the words, the options), `docs/ui/menus-rail.md`, `docs/ui/horde-ui.md`, the Pile-On data (`data/fight/horde.json`) and the play page for Orb's copy. Nobody has pressed a button for this page. Where a thing can only be settled with a pad in hand, it says so.

**The friend I have in mind:** an adult who plays games, has a controller, has read Orb's note because Orb asked, and has nobody beside them. They were told it is rough. They will forgive a crash sooner than not knowing what to press.

**Assumed:** the friends' build carries Pile-On for one, as Orb passes it, and Pile-On is what Orb wants seen first (section 2 of `alpha-from-orbs-chair.md`). If Orb ticks otherwise, items 1 and 3 change and the rest stand.

## The walk

| Minute | What the friend does | What they meet |
| :--- | :--- | :--- |
| 0 | Unzips, double-clicks | Windows' blue "protected your PC" box. The guide covers it |
| 0 to 1 | Reads the first screen | Eight modes, six marked Coming. The guide tells them to choose Against the computer |
| 1 to 2 | Sets up the match | A dense page: players, devices, fighters, difficulty, planet size, five switches, the flashing notice, and the gold **I understand, start** |
| 2 | Waits | The world is built. How long is not on record |
| 2 to 3 | The first match begins | The How to play card opens: seven pages, written for a one-on-one |
| 3 to 5 | Plays Pile-On | WAVE 1 OF 8, enemies, a rest, WAVE 2 OF 8. No health bar. Then, without warning they can read: **Down in wave 2** |
| 5 | The result card | Play again, Save this match, Main menu, Send feedback |

## The stalls, ranked by how many of three friends each would stop or mislead

"Stop" here means stall, misread or come away with the wrong idea, not give up. The counts are my guess.

### 1. The guide sends them to the wrong fight (3 of 3)

- **What they see:** the guide's "What to play" says one match on Easy against the computer, then one on Medium, each "6 to 11 minutes". Its "first two screens" describes the list with Against the computer and Two players, one PC. Pile-On is not in it.
- **Why it fails:** a careful friend does what the page says. They spend their first twenty minutes in the one-on-one, which has stances, finishers and beam struggles to learn, and may never open the mode Orb grinned at.
- **Smallest fix:** re-cut the guide's two sections for the build that is actually sent: Pile-On first, one run on Easy, then whatever they like.
- **Brief.** Owner: QA (the guide), with Legal for the words. Scope: `docs/qa/tester-guide/guide.md`, "The first two screens" and "What to play". Acceptance: every screen name, row name and button the guide quotes exists in the candidate's packed words; the first thing it asks a friend to play is the mode the EP names; Legal has read the changed lines.

### 2. The first-run card teaches a different game, and three of its buttons are refused (3 of 3)

- **What they see:** at the first match the How to play card opens. Page one lists eight things to do in one sentence. Page two lists 21 controls. Pages three and four are stances, a rival's finishing move and launching. Nothing says waves, rest, or what puts you down. In the run the corner legend, as far as I can find, shows its usual rows.
- **Why it fails:** in Pile-On the game refuses the big blow, the beam and the grab ("Not in this mode"), so the card and the legend teach buttons that answer with a refusal. A newcomer remembers two or three things from a card. This one gives them the wrong three.
- **Smallest fix:** when the first match is a Pile-On, the card opens on one Pile-On page of four or five lines, and the Controls page and the corner legend leave out what this mode refuses.
- **Brief.** Owner: UI, with Narrative for the lines, Controls for which rows a mode refuses, Legal for the words. Scope: `ui/data/howto.json` (a page keyed to the mode), the legend's rows by mode. Acceptance: in a Pile-On, no row on the Controls page or in the legend names an action the mode refuses; the Pile-On page says how to hit, how to guard or dodge, that there are eight waves with a rest between, and what "down" means; the card closes in three presses or fewer; with any other mode the card is as today.

### 3. Six of eight rows say Coming, and the one to play isn't first (3 of 3 slowed, none stopped)

- **What they see:** the list of modes. On main six rows are `coming`. With Pile-On on, its row is fourth.
- **Why it fails:** a friend presses every row, and five dead rows in the first minute say "unfinished" before the game has had a chance. The lit row at the top is the one-on-one.
- **Smallest fix:** in the testers' package, list only rows that work, with Pile-On first and lit. `modes.json` already carries a `testers` flag for each row.
- **Brief.** Owner: UI. Scope: `ui/data/modes.json` and the list's order in the testers' package only. Acceptance: with the testers' package switch on, every row shown starts a match; the first row is the mode the EP names and it has the focus; with the switch off the list is as today.

### 4. Nothing they can read says how close they are to being down (3 of 3)

- **What they see:** no health bar, by design. Their fighter's body shows damage. Then the run ends: "Down in wave 2. You were down before the wave ended."
- **Why it fails:** a newcomer in a pile of bodies is not studying their own fighter's bruises. On paper the only other signs I can find are a sound and, with Captions switched on, the words "wearing down". Captions are off unless the player turns them on. So the loss comes as a surprise, and "I don't know why I lost" is the sentence that ends a first session.
- **Smallest fix:** the player's own plate carries a word that steps as they wear down, in the game's existing words (it already has "wearing down" and NEARLY BEATEN). Words on the plate, not a bar, and nothing on the fighter.
- **Brief.** Owner: UI, with Game Design for where the steps fall. Scope: the player's plate in Pile-On. Acceptance: the plate's word changes with a cut at each step, with Captions on or off; over twenty seeded runs the plate read NEARLY BEATEN for at least two seconds before every down; nothing is drawn on a fighter. **To confirm first:** whether the plate already shows NEARLY BEATEN in Pile-On. If it does, this brief shrinks to the middle step and the How to play line that points at it.

### 5. The rest between waves is silent (2 of 3)

- **What they see:** the last enemy of a wave falls. For ten seconds nothing attacks, and in Orb's copy the world swings round. Then WAVE 2 OF 8.
- **Why it fails:** with no words, a rest reads as a stall or as the end. Some friends will put the pad down. The swing, with nothing said, can read as the camera going wrong.
- **Smallest fix:** one banner at the start of each rest, in the wave banner's own place and rules: WAVE 1 CLEARED.
- **Brief.** Owner: UI, with Narrative and Legal for the line. Scope: the wave banner. Acceptance: the line shows for at least a second at the start of every rest and never over a player's body (the banner's existing rule); the last wave keeps its own result card.

### 6. Starting the match from the setup page (unknown until walked; I'd guess 1 or 2 of 3)

- **What they see:** five rows of choices, five switches, two cards and the gold button, with hints along the foot.
- **Why it might fail:** I can't tell from paper where the focus starts, or how many presses lie between arriving and **I understand, start**. If A changes a row instead of starting, a friend presses A three times and nothing begins. The planet-size row and the fighter rows (a name between two arrows, no picture) ask for choices a newcomer can't weigh.
- **Smallest fix:** none until it has been walked. Then, if it is more than a few presses: the testers' package hides the planet-size row and starts on Easy.
- **Brief.** Owner: QA, with UI. Scope: a scripted pad from a cold start to the first tick of a Pile-On, on the candidate. Acceptance: the count of presses is written down, with the screen at each; no press does nothing; the flashing notice is on screen, in full, before the start button can be reached. Legal keeps the say on anything that shortens the path past the notice.

### 7. "Behind you", and what to do about it (1 or 2 of 3)

- **What they see and hear:** two short knocks and a buzz when an enemy behind winds up.
- **Why it fails:** the warning says something is coming. It doesn't say what to do, and the How to play card doesn't mention it.
- **Smallest fix:** the first three times in a run, the teaching row under the legend says what the answer is, in four words.
- **Brief.** Owner: UI, with Controls and Narrative. Scope: the teaching row that already carries the refusal words. Acceptance: shown the first three warned swings of a run, never over a fighter, and the words name an action that works in Pile-On. The warning's sound still waits on Orb's pick; this doesn't.

### 8. The wait while the world is built (unknown; 1 of 3 if it is long)

- **What they see:** loading lines ("Setting the winds and weather").
- **Why it might fail:** nobody has recorded how long this takes on Orb's PC, let alone a friend's. Past about fifteen seconds with nothing moving, a newcomer closes the window.
- **Smallest fix:** measure first. That line is already owed from A1.
- **Brief.** Owner: Performance. Scope: loading time from Start to the first tick, small planet, on Orb's PC and the old PC. Acceptance: both times recorded; if either is over fifteen seconds, the loading screen shows which step it is on and the step changes at least every five seconds.

### 9. Windows' warning (1 of 3 hesitates; the guide already answers it)

- **What they see:** "Windows protected your PC".
- **Why it's here:** it is the first thing that happens and the only stall that is not ours. The guide's four steps are right. Nothing to brief. It belongs in what Orb says to friends when handing over the key.

## Check before anything else: how to stop

The guide's safety section says: to close the game, pause and choose **Quit**, then **Close the game**. `docs/ui/menus-rail.md` lists the pause screen's rows as Resume, How to play, Settings, Send feedback, About, Main menu and New match, with no Quit. The words exist in the data, so the row may simply be missing from that page's table. I couldn't settle it on paper. **Brief.** Owner: QA. Scope: the candidate, with a pad and with a keyboard. Acceptance: from a running Pile-On, the guide's stop path works word for word, and the count of presses is written into the guide. This is not ranked with the others because it is about a friend who needs to stop, not one who is confused.

## Not stalls, but wrong or odd on screen

- **The About page says "The music was generated with Suno."** The music notice in the repo says the placeholder tracks are made by the project's own code and that Suno tracks are a separate folder. If a friends' build plays placeholder music, that line may be untrue for it. Owner: Legal, with Audio and UI. Acceptance: About says what is true of the music in the package.
- **The pack's bodies are named REFERENCE** in data. With Captions on, a caption could read "REFERENCE: down". Owner: UI, with Narrative. Acceptance: no caption or card shows that word.
- **A fighter is a name between two arrows** on the setup page. A newcomer can't choose between names. It waits on Art having portraits it is willing to show; I'd leave it.

## What I did not do

- I pressed nothing. Items 6 and 8 and the stop path are open because of that.
- I did not read the 330,000 characters of the HUD's specification end to end; I searched it for Pile-On. If the plate already carries a state word in this mode, item 4 is smaller than I've written.
- I walked a controller on Windows only. A keyboard, a Steam Deck and a second player are each their own walk.

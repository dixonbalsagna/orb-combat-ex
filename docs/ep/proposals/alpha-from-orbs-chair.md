# The alpha from Orb's chair

Orb's stand-in, fourth cut, 18 December 2026, about 1.40 am, for the EP. **A recommendation: my estimate of what Orb would feel, not Orb's word,** except where Orb is quoted. Made with AI assistance. Read, not run: main to d2371a85c (the brief named 670a3fc52; four commits landed while I read), the play page and smoke record of Orb's copy 454c53c0, Orb's playtests of 14 and 15 December, ADR 0014 and Game Design's rulings of today, the homework folder's file names, and Production Operations' pages of 6 and 13 December. I have not opened a build. The earlier cuts (9 and 13 December) are in this file's history.

The job that sets the friends' date is still the tester-safety readings. It isn't below, because Orb never sees it in play.

**What Orb has said since the last cut, in their own words:**

- 14 December: "the camera is WAY better than last time but still needs a lot of tuning"; "just way too fast and hard to tell what's going on"; "I had a big grin on my face just beating down the hordes of enemies. we're on the right path here"; "music is catchy".
- 15 December: "its looking way smoother, more fluid, more polish needed on attacks"; "there needs to be more stylized effects that sell high speed"; "I want to see the direction change during the fight"; "the cracked ground system needs a full overhaul"; "it just looks flat and depthless even in motion"; "I don't get to admire a view from up high".
- 17 December, on the character preview: "its probably good to get the toy working and looking good so we know what to do in the game's editor".
- 18 December: the four picks (ground, course, view, right stick), and the direction now recorded as ADR 0014: straight fights, no side-step tactics, and nothing in a fight decided by towns or destruction.

## 1. What the last five days closed, and what they opened

**Closed. All of it is in Orb's copy 454c53c0 unless marked; QA's smoke of that copy reads good to play.**

| What a player met on 13 December | Now |
| :--- | :--- |
| A charge on the right stick was lost when a brawl started | Fixed. On Medium the computer also gives ground to a player who keeps charging |
| With the screen split, a player high up could be drawn off the picture | He stays in his box, and flying up the camera tips down to keep the ground (two dials for Orb) |
| Pile-On too fast to follow (Orb, 14 December) | The pack circles calmly and arrives with a breath. A lunge leaves three solid copies and a tracer |
| The course never turned (Orb, 14 and 15 December) | The world swings round the player in each rest between waves. Aiming that swing at a landmark, and the small turns inside a wave, are built and switched off: not in this copy |
| The crater quivered and ridges ran out of it (Orb, 14 and 15 December) | Both fixed |
| Blows from behind with no warning | An enemy behind must wind up first, with a sound and a knock on the pad |
| No Pile-On page | It asks for one or two players and Difficulty, and tells a friend how to join |
| A stall when player two joined | Gone |
| The fully charged blow that ends a match | Built, off everywhere. Orb hasn't played it |

**Opened:**

| What | Where it stands |
| :--- | :--- |
| **Straight fights (ADR 0014, today).** Nothing in a fight is fed or decided by towns, people or destruction | Game Design has ruled the whole list behind one switch, and the two meters leave the HUD. Nothing is built. Orb's copy still plays the old way: against the computer, the hero still leads a duel away from towns |
| **The ground** ("flat and depthless", "a full overhaul") | Orb picked paint first, real pieces later. A ground toy and Art's look targets exist as of today. None of it is in the game |
| **"more polish needed on attacks"** | The lunge's copies and tracer answer part of it. Nothing else has been briefed against those words |
| **The view** | The tilt is in Orb's copy with dials. Orb asked today to see approaches side by side. That comparison doesn't exist |
| **Choosing who you hit by clicking a stick** | Three layouts are in Urgent for Orb's pick. Nothing is built |
| **Two people playing Pile-On together** | I find no record that Orb and Orb 2 have played the calm picture for two. The home-network test has moved twice |
| **Glow, transformations, music for friends** | Asked since 9 December. Still open in Urgent |
| **Orb's sitting** (report channel, three friends, the private page) | Still in Up Next |

## 2. What must be in the friends' build, and what can wait

I still agree with the EP's reading: **friends on one PC only.**

**Must be in:**

| # | What | Why | Needs Orb? |
| ---: | :--- | :--- | :--- |
| 1 | **Pile-On as Orb passes it in 454c53c0,** alone | It is what I'd show first, and it is off on main | Yes: 15 minutes of play, then ten of ticks |
| 2 | **Straight fights, switched on,** with the two meters gone from the HUD and no line on screen or in a fighter's mouth about protecting a city or feeding on wreckage | Orb ruled it today. A friend shouldn't meet a meter that does nothing, a rule the game no longer has, or a computer that walks the fight out of town | No. Orb plays it in the next copy |
| 3 | **The flat grey gone:** a pattern and seams on healthy ground, and the band in front of the fighters given its ground back | It is in every frame, and Orb has named it in three screenshots. I don't think Orb would hand a friend the picture they called depthless | No, to build. Orb judges it in a copy |
| 4 | **The calm picture for two, together,** if Orb and Orb 2 pass it | Friends sit down together. Without it, friends get Pile-On for one | Yes: one evening with Orb 2 |
| 5 | **A list of modes with only working rows** | A friend presses every row. Six of the eight rows on main still say "Coming" | No |
| 6 | **Somewhere to send a report, three friends asked, a private page to download from** | The longest wait, and no session can shorten it | Yes: 17 minutes, then 30 |
| 7 | **An answer on music** | Orb called it catchy. That isn't yet a yes to friends hearing placeholder music made with AI | Yes: one word |

Already in, with nobody doing anything: the right-stick charge, nobody drawn off the picture, the warned blows from behind, the lunge you can follow, the Pile-On page, Play again keeping both players, a report with its log.

**Wanted, not a must:**

- **The new cracks** (step 1 of the ground plan). If they aren't ready, today's cracks go out with the fix that lays them back on the ground when it moves.
- **Stick-click targeting,** once Orb has picked a layout. Today's rule (no surprise targets) is already in.
- **A landmark behind each wave.** It waits on World's fix to what counts as in sight.

**Can wait for the alpha:**

| What | Why it can wait |
| :--- | :--- |
| The fully charged blow that ends the match | Orb plays it before any friend does |
| The small turns inside a wave, and the slow lean | Orb said the course sounds about right and the lean wants care. The lean stays off until Orb has played the rest |
| Real broken pieces for the biggest blows | Last step of the ground plan, and the cheap way to do it is still a question |
| A wider lens up high | Only if the comparison in section 4 makes Orb want it |
| A transformation that changes the body; the Style screen | Each waits on one word |
| Play over a network for friends; a Steam Deck | Not before launch, on what Orb has said |
| Your own fighter in the game | Section 4's note on the editor |
| The campaign screen in the game, and seeking out a building to bring down | Orb said to come back to it later |

## 3. What is left

**Only Orb, shortest first.** About two hours in all, most of it play.

| Minutes | What | Unblocks |
| ---: | :--- | :--- |
| 1 | Music for friends | What a friend hears |
| 2 | Glow a keeper; transformations change the body | The Style screen; what Art and Animation build next |
| 3 | The stick-click layout | Controls builds it |
| 5 | The character preview, tried | The editor question at the end of section 4; UI's requirements |
| 15 | Play 454c53c0 and say how the tilt, the turn, the speed and the blows from behind feel | Which switches the friends' build carries |
| 17 | The sitting's first part: report channel, three friends, the private page | Any friend starting at all |
| 10 | Ticks: what the friends' build carries | The candidate's switches |
| 30 | An evening with Orb 2: the calm picture for two, the two-pad list | Pile-On for two in the friends' build |
| 30 | The rest of the sitting, once the checks are green | The hand-over |

**Sessions, to a friends' build:**

- Straight fights: the switch built, its lint and gates, QA's read of duels with it on and off, a trial row in Orb's copy, then main with new goldens.
- The words sweep that goes with it (section 4, job 4).
- Depth on healthy ground, and the foreground band (section 4, job 1).
- The mode list's dead rows.
- The tester-safety read on the candidate, and whatever it turns up. Two two-player clips still failed in normal mode on the 17th.
- The candidate's rehearsal, Legal's gate page brought up to date, the package.
- Carried from A1 by the EP's ruling of 6 December: the working tree, the frame record and loading times on Orb's PC, three spike notes, Orb's second click on the small and big planets.

**To the alpha itself.** Production Operations' last range, mid-February to the end of March 2027 at low confidence, was made on 6 December. It predates the ground plan, the view work, stick-click targeting and ADR 0014. ADR 0014 takes work out (fighters that care about towns, the two meters, their tuning) and holds some for the campaign. The ground and the view put work in. I'd ask Production Operations to re-cut the rows before anyone quotes that range again. I haven't re-estimated it.

## 4. The five things that would most raise the alpha's quality in Orb's eyes

In the order I'd start them. Each is written so it can be briefed as it stands.

### Job 1. The ground Orb asked for, in the game

- **Lead:** Rendering. **With:** Art, World, VFX, Performance.
- **Orb's words:** "it just looks flat and depthless even in motion"; "the cracked ground system needs a full overhaul".
- **Goal:** steps 1 and 2 of the ground plan drawn by the ground itself, behind a switch, in Orb's next copy.
- **Context:** `prototype/ground-toy/README.md` (the rules as numbers, and where each lives in the toy's code); `docs/art/ground-depth.md`; `docs/research/ground-damage-techniques-2026-12-16.md`; `docs/ep/proposals/ground-speed-view-2026-12-16.md`.
- **Acceptance:**
  - Step 2 first, since it is in every frame: healthy ground shows a pattern of a fixed real size and faint seams, and the band in front of the fighters is no longer pulled to one tone.
  - Step 1: cracks by kind of ground, bigger with a harder blow, fixed to the planet. A check proves a crack's place on the planet is the same from two camera poses, as the still-crater check does for the bowl.
  - A crack grows by its tip advancing. No frame shows a crack part-way between there and not there.
  - A side-by-side on the three places in Orb's screenshots of 15 December.
  - The look gate and both modes of the tester-safety read, taken with the course swinging.
  - Frame cost measured on the desktop and browser builds.
- **Constraints:** it reads the damage the game already records and never writes it; whole-number hashes; nothing in front of the fighters rises high enough to hide them; no fades.
- **Needs Orb:** only to judge it in a copy. Art rules the two things the toy guessed: what soil and sand show, and which side of a crack is lit.

### Job 2. One blow, start to finish

- **Lead:** VFX. **With:** Animation, Audio, Camera, Controls.
- **Orb's words:** "more polish needed on attacks"; "more stylized effects that sell high speed especially if the character is making movements too fast for the player to see".
- **Goal:** the three blows a Pile-On player throws most (the lunge, the heavy that fells a body, the flurry's last hit) each read at full speed, from the press to the body landing.
- **Context:** `docs/vfx/` speed options of 15 December; the dash trails now on; Orb's rules on sound (chunky and low) and on clips (the button drawn, tap or hold).
- **Acceptance:**
  - For each blow, one page listing its beats in ticks: the pose held before it, the travel, the contact shape, the struck body's reel, the sound, the knock on the pad.
  - The contact is a solid shape that holds for a few ticks and then pops off. No flash, no fade, nothing drawn over a fighter as a marker.
  - One full-speed clip per blow with the inputs drawn, for Orb, and the same clip at a quarter speed for the team.
  - A reader who hasn't seen the game (Accessibility's or QA's read) can say from the full-speed clip who hit whom and which way the body went.
  - Both modes of the tester-safety read.
- **Constraints:** no change to what a blow does, only to how it shows and sounds; camera moves ease.
- **Needs Orb:** to watch three clips, about five minutes.

### Job 3. The land behind the fight

- **Lead:** Camera. **With:** Rendering, Art, World, Encounter.
- **Orb's words:** "I'd like to see some approaches that best show off the landscape"; "I don't get to admire a view from up high".
- **Goal:** Orb picks a view from pictures of the game, and each wave of a Pile-On has a landmark behind it.
- **Context:** `docs/art/skylines.md` (what a city, town, harbour and ridge must read as at 3,000, 4,500 and 6,000 units); Camera's tilt figures in the ground, speed and view page; Game Design's rulings of 15 December, sections 4, 8 and 9.
- **Acceptance:**
  - One page, four places, each shown every way from the same spot: level, the subtle tilt, the tilt at each setting of its dial, a wider lens, and anything else Camera thinks shows the land better. Stills from the game through the guarded launcher, with one line under each on what it costs the fighters' size.
  - Art's skyline targets met at the three distances, by day and by night.
  - The swing's aim at a landmark on in Orb's copy once World's sight fix lands, at Game Design's line (an unshown landmark in at least one rest in five).
- **Constraints:** every camera move eases; the world stays a globe; nothing blurs.
- **Needs Orb:** one pick from the page, then the dials in a copy.

### Job 4. Straight fights, proved and worded

- **Lead:** Encounter. **With:** Simulation, Tools, QA, Combat, UI, Narrative, Audio, Legal.
- **Orb's words:** "focus on more balanced, straight-forward fights"; fighters "either heading straight at their opponent or tactically retreating".
- **Goal:** ADR 0014 is true in Orb's next copy and in the friends' build, in what the game does and in what it says.
- **Context:** `docs/decisions/0014-straight-fights-no-sidestep.md`; `docs/design/rulings-2026-12-18.md`.
- **Acceptance:**
  - Game Design's gate in section 1.1 of today's rulings, as written.
  - The HUD without the two meters, with stills before and after.
  - **A words sweep, which the ruling doesn't list:** every line a player can read or hear in a fight (barks, tips, the how-to-play words, mode descriptions, result cards, the tester note) that speaks of protecting a city, bystanders in danger as a rule of play, or growing stronger from wreckage is rewritten or held for the campaign. Narrative lists them, Legal clears the rewrites.
  - A duel beside a town, played by QA: the computer never leads the fight out of it or into it.
- **Constraints:** switched off, not deleted; new goldens behind the switch's own gate; destruction still happens and still looks big.
- **Needs Orb:** to play a duel and a Pile-On in the next copy.

### Job 5. A friend's first five minutes

- **Lead:** UI. **With:** Controls, Accessibility, QA, Audio.
- **Goal:** from double-click to the end of a first Pile-On run, with a pad, with nobody explaining.
- **Context:** `ui/data/modes.json` (six rows "coming"); `docs/controls/stick-click-targeting.md`; Accessibility's checklist; the friend's notes of 16 December on the toys, for what a newcomer trips on.
- **Acceptance:**
  - The mode list shows only rows that work.
  - A scripted pad goes from the first screen to a Pile-On's first blow, and the count of presses is written down.
  - The control guide shows every row at 1280 by 720.
  - Stick-click targeting in the layout Orb picks, with the same choice in the control settings for a keyboard.
  - The result card, Play again and the report each reached with a pad alone.
  - Stills of each screen at 1280 by 720, for Orb.
- **Constraints:** nothing drawn over the fighters; no new words without Legal.
- **Needs Orb:** the stick-click pick.

**A note on the editor.** On the 17th Orb spoke of "the game's editor" as a thing that will exist. The team's plan, which Orb's homework says in so many words, is that the character preview stays a toy through the alpha. I don't read the 17th as a yes to building it into the alpha. I'd keep feeding its requirements to UI so the first screen is ready to build the day Orb says so, and ask Orb the one question when the toy has been tried: in the alpha, or after.

**Beside these five, waiting on one word each:** a transformation that changes the body, and the glow as a keeper. If Orb says yes to the first, it would be my sixth job, because a fighter who looks the same at every tier undersells the game's whole idea of power.

## 5. Where I may be wrong

- **Item 3 of the must list.** Holding the friends' build for the ground is my reading of three screenshots and one sentence, not something Orb has said about friends. If the ground work runs long, I'd ask Orb before either holding the build or sending it flat.
- **Two players.** I looked for a record of Orb and Orb 2 playing the calm picture and found none. They may have played without one.
- **Job 2's blows.** I chose the three from what a Pile-On player does most, not from a count. QA can give the count.
- **I haven't opened a build.** Everything about how the copy feels is from the play page, the smoke record and Orb's words about earlier copies.

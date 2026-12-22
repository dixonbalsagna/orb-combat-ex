# Alpha, as Orb means it now (the stand-in, 2026-12-21)

For the EP, as the first piece of the light checkpoint (docs/ep/reviews/alpha-audit-or-on-track-2026-12-21.md). It takes the alpha Orb defined on 9 November (docs/ep/alpha/alpha-audit-specification.md §4) line by line and marks each against what Orb has said since. I am an estimate of Orb. Nothing here is decided: every "changed" and "dropped" is my reading of Orb's recorded words, and every "open" is a line Orb hasn't spoken to. Quotes are Orb's, from docs/ep/vision.md, the playtest pages in docs/ep/reviews/, or the audit's record of Orb's answers (docs/ep/alpha/audit-2026-11-13/08-orb-answers.md).

Orb's overall words haven't changed: "I want a quality Alpha version" (13 Nov), "a cohesive, stable, and technically solid alpha build" (28 Nov), "no rush" and "take your time to really make this a high quality pre-alpha" (20 Dec).

**The marks:** *kept* = stands as written. *Changed* = Orb's later words replace it. *Dropped* = Orb's later words remove it. *Open* = nobody has asked Orb since it changed around it; not to be taken by silence.

## 1. The definition, line by line

### Who plays

| 9 November | Mark | Now | Orb's words |
| :--- | :--- | :--- | :--- |
| Orb and Orb 2 | Kept | The same | |
| Outside friends, at least two on Steam Deck | **Changed** | Two named friends: one with a Mac and a Windows PC, one on Linux | 20 Dec: "actually I think he's on Mac"; "I have another friend eager to playtest, he is on a linux distro" |
| The Deck itself | **Open** | Nobody has run the game on one. On-track page, answer 2 | 13 Nov, on two Deck friends: "GO". Nothing since |

### Content

| 9 November | Mark | Now | Orb's words |
| :--- | :--- | :--- | :--- |
| Two fighters, full movesets, transformations | Kept | The same two. Full move table is Beta's | 13 Nov: "FULL TABLE ON BETA, KEEP ITERATING WHAT WE HAVE." |
| "Current looks are fine" | **Changed** | Each player picks and saves an aura. Forms change the body, not only the aura | 20 Dec: "allow both players to customize their aura before joining/hosting and save this aura"; 19 Dec: "awesome body transformations without breaking our animations" |
| Four fighters is Beta's bar | **Open** | Orb spoke on 21 Dec of "our first batch of four fighters" and of a director for 3D character models. Not said: whether alpha still ships two fighters in today's look | 21 Dec evening |
| Solo against the computer at every difficulty | Kept | No word since | |
| Two players on one PC | Kept | Split screen is for one screen only | 20 Dec: "the split screen should only be necessary for local play" |
| LAN 1v1 | Kept | | |
| LAN 2v2, couch 2v2 | **Open** | Not mentioned by Orb since November. On-track page, answer 1 | |
| A co-op horde, weak respawning enemies, three at a time | **Changed** | Pile-On, and it's the mode Orb plays most: tougher enemies, waves the host sets, juggles, slams, charge-ups, beams, each player on their own screen over a network | 20 Dec: the seven-item list; "could use tougher enemies"; "I wanted to pinball them around and combo them before slamming them into the ground" |
| Custom planet: a seed and three dials | **Changed** | The game's generator with the host choosing the details for now; the planet preview's options fold in after Orb likes its outputs | 19 Dec: "Players should be able to quickly create a randomized planet with a seed, and additional options and toggles"; 20 Dec: "use the game's generator for now with the host in charge of the planet details" |
| A campaign slice, lowest priority | **Dropped** | No campaign at alpha. The globe, cards and arcs stay a preview | 13 Nov, "No campaign at Alpha": "GO" |

### Pillars in a normal match

| 9 November | Mark | Now | Orb's words |
| :--- | :--- | :--- | :--- |
| Flight on the wrapped globe | Kept | Named the swinging ring; D-pad Up swings it to a partner or locks it | 19 Dec: "Tapping D-pad Up should swing the ring toward my partner. Holding D-pad up should lock the ring to my partner." |
| Stances with the director's exchanges | Kept | As built. Right stick for attacks only; no Escape button | 18 Dec: "Right stick for attacks only"; 19 Dec: "I don't think we need an "escape" function" |
| A beam "escapable by moving off its line" | **Changed** | No side-step as a tactic. Beam struggles are head-on | 18 Dec: "I dont want side stepping to dictate the direction of a fight"; 21 Dec: "satisfying, dramatic, direct beam confrontations" |
| Signatures on RT + RB + flick and RT + flick | **Changed** | As built: the signature is the right-stick beam held to its top; RT + B is gone (7b04bd709, 5d048bdfa) | Orb's beams-on-the-right-stick direction of November |
| Launches | Kept, and grown | An enemy hit in the air always flies by the blow; a hard-hit fighter is a projectile | 20 Dec: "they should be getting launched or at least always have a trajectory derived from the impact"; "I want fighters treated as ballistic projectiles when hit hard enough" |
| The gravity well | **Open** | Orb left it a workshop item, then asked for straight fights | 13 Nov: "KEEP WORKSHOPPING, PLAYER AGENCY MUST BE RESPECTED" |
| Terrain, buildings and bystanders damaged, escalating with tier | Kept, and grown | Buildings also stop you, and break by force. Craters and rubble last | 19 Dec: "I WANT BUILDINGS TO HAVE COLLISIONS"; 20 Dec: "this force should be able to either bounce or crash straight through on impact" |
| Energy, stamina and health; no health bars | Kept | No word since | |
| Hero and villain meters, biome signature variants: backburner | **Dropped** from fights | Pillar 5 leaves the fight (ADR 0014). No wins or computer behaviour from cities | 18 Dec: "emergent, physics-driven energy powered fights should take precedence" |

### The rest

| 9 November | Mark | Now | Orb's words |
| :--- | :--- | :--- | :--- |
| A newcomer on a Steam Deck does seven steps alone | **Changed** | A newcomer on a Mac, a Linux PC or a Windows PC does the same seven steps | 20 Dec: "I want to aim for maximum compatibility" |
| Holds up: frame rate on Orb's PC and a Deck, soak, LAN in step, replays | Kept, less the Deck (open) | Add: two homes stay in step online | 13 Nov: "KEEP IMPROVING PERFORMANCE ON ALL LEVELS" |
| Windows and Steam Deck/Linux; browser for private looks; Mac after Alpha | **Changed** | Desktop download for Windows, Linux and macOS. No browser version. Today's picture is the low setting; a richer one may follow (ADR 0016) | ADR 0016, accepted by Orb 21 Dec |
| LAN only | **Changed** | Online hosted play as well as LAN | 20 Dec: "can I request the next version have some form of online hosted multiplayer?" |
| itch.io restricted page with keys; reports to a Discord server | **Open** | The tester note asks Orb: a private chat for reports, and a direct share or an itch.io key. Unanswered | |
| After Alpha, feature freeze | Kept | See section 4 | |

## 2. The exit lines

| Lines | Mark | What to do |
| :--- | :--- | :--- |
| X-02, X-03 (as cut on 13 Nov), X-04, X-06, X-07, X-14, X-15, X-20, X-23, X-25, X-27, X-28, X-29, X-30, X-32, X-33, X-34, X-35 | Kept | Re-count each. X-04 gains "the body changes". X-29 gains a macOS build |
| X-01, X-18, X-19, X-22, X-24 | **Changed or open** | Rewrite for the two friends' real machines. Deck numbers wait on answer 2 |
| X-05 | **Changed** | Seven modes becomes: the modes Orb confirms in answer 1, on three platforms, plus online |
| X-08 | **Changed** | Add an online row. LAN 2v2 waits on answer 1 |
| X-09 | **Open** | Couch 2v2: answer 1 |
| X-10 | **Changed** | Rewrite from Orb's 20 December list: wave count by the host, tougher enemies, every air hit launches, juggle and slam, charge-ups and beams |
| X-11 | **Changed** | The host's planet details on the game's generator; same seed and choices give the same planet on every platform and on both ends of a network match |
| X-12 | Closed | No campaign |
| X-13 | **Changed** | Drop "dodged by moving off its line" and "both signatures on Orb's inputs". Add: a body through or off a building; the stick-held signature |
| X-16 | **Dropped** | It tests a sidestep. If a beam test is wanted, it's the struggle: the meeting point is readable and the winner is who pushed harder (after Orb's A or B on the clash toy) |
| X-17 | **Changed** | Beams fire only from the right stick. The named RT inputs go |
| X-21, X-31 | **Open** | Depend on how reports and the download reach the two friends |
| X-26 | Kept, and Orb has felt it | A big planet must not sit at "getting ready" |

## 3. Lines the bar doesn't have

Proposed new exit lines, each from an ask of Orb's that nothing measures today.

| # | Line | From |
| :--- | :--- | :--- |
| N-1 | Two homes play a full Pile-On run and a duel online with no mismatch, on any pairing of Windows, Mac and Linux | 20 Dec |
| N-2 | A player's saved aura is on their fighter, and the other player sees it | 20 Dec |
| N-3 | A standing building stops a fighter. No invisible wall anywhere | ADR 0015 |
| N-4 | A hard-hit body goes through, bounces or lands by its force, and more breaks at higher forms | 20 Dec |
| N-5 | Over a network each screen shows only its own player; the partner's big moments show in the inset | 20 Dec: "I want a robust picture-in-picture system" |
| N-6 | The player is never surprised by who their fighter attacks | 7 Dec: "it should not be a surprise or frustrating when the fighter targets an opponent they didn't expect" |
| N-7 | No camera move in a crowd fight that Orb would call untenable; moves ease | 10 Dec: "absolutely untenable" |
| N-8 | Craters, slides and rubble last the match, and no camera move makes the ground quiver | 19 Dec: "camera movements must not cause the terrain to quiver" |
| N-9 | The low setting plays the same match as the richer one | ADR 0016; my rule, accepted by the EP |
| N-10 | Every word a friend meets is plain "what you press and see"; no story. Any spoken line in the copy has come through the voice lab | Waits on answer 3. 21 Dec: "the creative writing is where we're stumbling" |

## 4. The content line: what I think is after alpha unless Orb says otherwise

Alpha has had no line between "in" and "after" since the restart. This is my guess at one, for Orb to move.

| After alpha, by my guess | Why |
| :--- | :--- |
| A campaign; the globe, episode cards and arcs | Orb's "GO" of 13 Nov. The previews keep being workshopped |
| A fighter you make yourself (moves, grabs, hair, forms, size) | It was offered to Orb as a much larger job that touches the fight itself, Orb chose it, and it's a preview today. The saved aura is its alpha-sized piece |
| Co-op attacks beyond the beam at a flying enemy | About 16M. On the co-op page, answer 3 |
| Two-on-two | Answer 1 |
| The richer picture (real light and shadow) | Plans only; the first scene can follow the next pre-alpha copy |
| Music that changes with the fight, and fighter motifs | Asked 21 Dec; Audio is planning. Alpha's music is its own open question: Orb said on 19 Dec "hold the build until there's a real track", then no music for the friend's copy |
| 3D character models, fighters three and four | Asked 21 Dec; Research is reading |
| Story, names, lore | Answer 3 |
| Seeking out buildings, and the hero and villain ideas as events | ADR 0014: held for the campaign |

**Open, and not guessed:** spoken lines. Orb restarted the voice lab on 21 December, so the lines are being tuned now, in blind rounds of twelve that Orb only marks. Whether they are switched on in alpha, or tuned now and switched on after, is answer 3. The still voice panel follows that answer. (My first cut of this page guessed "after alpha"; the restart overtook the guess.)

**In alpha, by my guess, though not built:** the beam struggle re-cut (duels are in, and Orb asked for the polish); the pass over game speed; D-pad Up and the rings; the partner inset; bodies through buildings.

## 5. Two housekeeping proposals

**A day for Orb's state to become main's default.** Not a calendar day: **the commit the next copy for Orb and Orb 2 is built from, once that copy has passed its bar** (QA's quick pass, the side-by-sides, Orb and Orb 2 saying it's good). On that commit every trial row the copy carried is turned on in main in one landing, with its golden window, and the rows are deleted, not left as switches. After it:
- a new feature may still land off, but its row names the condition that turns it on;
- Tools counts the rows that are on in Orb's state and off on main at each check-in, and the number goes on the status page;
- a row older than two copies is either turned on or taken out.

Tools' count (about 50 rows today, 78a50b228) sizes the landing. If it's too big for one window, split by area, but name every window now.

**A lighter change-control.** docs/production/change-control.md has been in force since 13 November, and its ideas log was last touched on 14 November. Every ask since the restart went straight to work. That was right each time, because Orb asked directly. But the rule's fifth step (something comes in, something of the same size goes out) hasn't happened once. I'd replace the six steps with one: when the EP records a new ask of Orb's, it carries one tag, **the next copy**, **alpha** or **after alpha**, and Orb sees the tag on the next homework page. Orb can change it with a word.

## 6. What waits on Orb's three answers

- **Answer 1 (what alpha means):** every Open mark on modes; section 4's guesses.
- **Answer 2 (the Deck):** X-01, X-18, X-19, X-22, X-24, and the Deck speed-test page.
- **Answer 3 (writing):** N-10, whether spoken lines are on in alpha, and every writing page in Orb's folders except the voice-lab rounds.

Then Production Ops can re-base the register against sections 1 to 3, with each director confirming its own rows.

## What I didn't check

I marked lines against Orb's recorded words only. I didn't re-count any exit line, read the register's rows or run anything. "As built" notes come from commit messages. The audit proposed changes to fifteen exit lines on 13 November; Orb answered some on the audit's page and the rest were never put to Orb, so "kept" here means "nothing Orb has said since moves it", not "Orb confirmed it".

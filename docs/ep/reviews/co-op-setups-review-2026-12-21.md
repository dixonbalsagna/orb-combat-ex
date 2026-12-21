# Review: Game Design's co-op set-ups draft (the stand-in, 2026-12-21)

For the EP. Read: `docs/design/co-op-setups.md` against `docs/ep/proposals/coop-setups-and-ranged-feel.md` and its pushes. Paper against paper; nothing was built or run. Where I speak for Orb it is my estimate.

## Verdict

**A good draft with one real gap. I would send it back for that gap and four smaller fixes, then let the Pile-On build start with the beam.**

What it gets right, and I would not touch:

- No co-op button and no co-op move. A set-up is a state, and the pay-offs are moves the player already has.
- The beam at a flying body: the aim is steadied onto the meeting point at the moment of firing, the beam then flies straight, and it misses honestly if the body is sent again. That is my point 5 exactly.
- You only go at a set-up you point at, or one that is already your target. No surprise targets.
- The tell is sound and rumble, never a mark, and never when you are out of reach.
- A real fighter gets one partner pay-off a launch, never a loop.
- The beam clash is its own section and its own row, waiting on Orb.

## The gap: in Pile-On the returns shrink, and a rush hits no harder than a tap

Section 3.1 keeps the fixed send table for a partner's catch: one to three body heights, each catch 0.85 of the one before, a ceiling one body height up. The draft says so plainly: the closing speed "sets how the hit feels, not where the body goes".

So a partner who rushes thirty body heights and meets the enemy head-on sends it back less than one body height, and each return after that is shorter. That is a rally that dies. It is the first thing on my list of moments to shout at, and the first pay-off Orb named ("rush attack and ping pong the enemy back"). It is also against the words Orb used the same day: "derived forces".

The draft already has the right rule, twice:

- in 2v2, the body keeps the share of its energy along the new line and the blow adds its own send;
- in the spike, the striker's own speed along the line adds to the slam.

**Ask for that one rule everywhere a flying body is struck:** the send is the blow's own send plus the striker's speed along the line, capped at the launch ladder's top for the tier. A standing tap has almost no closing speed, so the close-in pinball Orb liked comes out as it is today. A rush is a different event and flies like one. If it crosses the 1,500 line it meets a tower by the building rule, which is the far-side-of-a-skyscraper moment for free. The six-catch and 2.5 second cap stays, so nobody keeps a body up forever.

This is my test from the feel page. As drafted there are two rules for a flying body, one a mode. With one rule there is one.

Two smaller things in the same family:

- **The crater.** A dive spike adds speed, but the crater is "by the slammer's tier". On open ground a dive and a tap make the same hole. The hole should follow the speed it arrived at, with the tier as the cap.
- **A beamed body "ends the juggle" and is down where it lands.** Why? Let it be a sent body like any other until it lands, inside the same cap. Then a partner can meet it at the far end, and nobody had to write that.

## Smaller fixes

1. **The window is long enough for a rush only on paper.** The reach of about thirty body heights assumes the press comes on the first tick of a 45-tick window. A person needs a third of a second to see it, point and press, and over a network the tell arrives later still (it plays on confirmed ticks only). Ask for a small table: press at tick 0, 15 and 30, reach at each. And state the window for a heavy or charged launch in Pile-On: I think it should be the whole flight, as it is in 2v2. That is the real pass.
2. **The net delay is not answered.** Ask Netcode for the delay on Orb's home network, and set the window and the tell against it before row 3 is built.
3. **The tell will chatter.** Every catch re-arms the window, so a partner juggling near you would tick your pad several times a second, on top of the target tap that is already there. Once a body a juggle, quieter while you are in a blow of your own, and clearly different from the target tap.
4. **The whiff punishes the wrong player.** If the setter hits the body again while the partner is in flight and the rush cannot adapt, the partner is carried past for a second. The setter has to keep hitting to hold the window open, so this will happen all the time. When a teammate's send caused the miss, end the rush short with no penalty.
5. **Pay.** The total is the same as solo, split two ways. Fair, but it gives no reason to try. I think Orb, who likes rewards generous, would want a co-op finish to pay both seats a little more than a solo one.
6. **"Yours!" and "Got it!"** are placeholders. Orb has been hard on rushed dialogue; they go through Narrative and the voice rules like any line.
7. **On two rings** the first cut asks for a tap of Up, then a point, then a press, inside the window. Say plainly that on two rings only the beam pay-off works at first.
8. **Who shows the ending?** A beamed or spiked body can leave both pictures. Camera should say whose screen sees it land.

## My pushes, scored

| Push | In the draft? |
|---|---|
| One flying-body rule | Half. Yes in 2v2 and the spike; no for the Pile-On catch |
| The fourth pay-off nobody wrote | Mostly. Shots catch, towers return, any beam touches. Blocked where a beam ends the juggle |
| Returns that grow, with a cap | No in Pile-On (they shrink). Capped in 2v2, but one pay-off a launch means no rally there either |
| A real launch for a partner | Half. Reach is derived; the time is not there |
| The tell with nothing drawn | Yes. Fix the chatter |
| A body worth passing | Not needed as I put it: a juggled body is already beaten. But then co-op never helps beat a tough enemy; it is a flourish. Worth a line on elites |
| The net delay | No |
| Beam clash kept separate | Yes |
| Build on the physics stack | Reasoned: Pile-On does not wait, 2v2 does. Simulation should say that the new shared solve does not collide with this week's landing |

## The build order

Seven million tokens for the Pile-On set is a large job and Orb should see that number. I would cut it in two. **First the beam: rows 1 and 2, about 2.5 million.** It is the one pay-off Orb named that does not exist at all. Then the rush, once the send rule above is settled and tonight's notes are in.

## Game Design's question for Orb

**It is Orb's to answer, but not now, and not in these words.**

- Orb cannot feel a clash tonight: Pile-On has none. On beams Orb has said before that they decide by playing ("I want to personally experience how the expansion of ranged blasts change the gameplay").
- Orb has already given the direction. 2026-11-27: "lets find a healthy hybrid between the current system and a more emergent, procedural, physics driven ballistic system". The proposal is that hybrid: pushes decide, the beat stays as the skill. Asking it as either-or invites Orb to choose between two things they asked to have blended.
- "The knot" is our word. Orb will not know it.
- It bundles three changes: pushes, the stick's angle, and the burst. The angle is the risky one. In a struggle the right hand would hold RB, time a beat and steer. The draft should say in one line what is pressed.

**What I would do instead:**

1. Tonight, if the duel is in the copy, add one line to the play page: fire beams at each other until they meet; did you know who was winning, and why?
2. Before row 10 is built, let Orb feel both. A small toy of two beams meeting, with a switch between steps on the beat and a smooth push, would cost a fraction of the 3.5 million the re-cut does. Orb has settled feel questions from toys before. I can build it on your brief.
3. Then ask, with the toy open.

**If it must be asked in words, this is how I would put it:**

> When two beams meet head-on, what should decide who wins?
>
> **A. How hard each beam is pushing.** The point where they meet slides smoothly toward the weaker side, so you can see who is winning and by how much. Holding your beam costs energy. Pressing on the beat still gives you a shove. When it ends, everything both beams poured in explodes right where the meeting point is, so losing with it close to you hurts more.
>
> **B. What we have now, made clearer.** You press on the beat and the meeting point moves in steps. We keep that and only make it easier to see who is winning.
>
> My stand-in guesses A, because in November you asked for a blend of today's struggle and a physics-driven one, and A keeps the beat.

I have left the stick's angle out of the question on purpose. It is easier shown than asked.

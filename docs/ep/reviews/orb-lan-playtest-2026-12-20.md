# Orb's LAN playtest with Orb 2, copy d0e047ef (20 December 2026)

Orb's words, verbatim:

> LAN test completed, we played a full match on a small planet. I tried hosting on a big planet first, it seemed to take a very long time in the lobby and both of us had a 'getting ready...' type message, gave up and rehosted a small planet, it worked and we played. lots of positives, very chaotic gameplay (in a good way), needs a lot of tuning but felt very fun, missing charge up attacks and beams, could use tougher enemies, more reliable launches (lots of enemies simply drop out of midair when pummelled, they should be getting launched or at least always have a trajectory derived from the impact of the player's attacks), it felt great, the camera felt great even without the new swinging rings improvements, I'm excited to see how this continues. My friend (the professional UX specialist) is excited to get his hands on a playtest, can I request the next version have some form of online hosted multiplayer? I'd also like the next version to allow both players to customize their aura before joining/hosting and save this aura for later use. give me the option, as host, to set the number of waves for pile-on, and make the enemies tougher. also, allow the fighter to continue pummeling a downed enemy -- it felt a little underwhelming to land one or two hits and see the enemy just fall straight to the ground, I wanted to pinball them around and combo them before slamming them into the ground, they should be tougher as well. determine the best way to get beams, charge-up attacks working as well for this version. I want it working well, no rush, just make sure the next pre-alpha playable has these features as well as the option to host over LAN. Would it be prudent to have a separate dedicated server application to run?

## The next pre-alpha playable must have (Orb's list)

1. Online hosted multiplayer, as well as hosting over LAN.
2. Both players customise their aura before hosting or joining, and it is saved for later.
3. The host sets the number of Pile-On waves.
4. Tougher enemies.
5. Keep pummelling a downed or falling enemy: pinball and combo them before slamming them into the ground.
6. Reliable launches: an enemy hit in the air always gets a trajectory from the blow, never just drops.
7. Beams and charge-up attacks working in Pile-On.

## Also

- Hosting a big planet hung at "getting ready" for both players; a small planet worked.
- Positives: chaotic in a good way, very fun, the camera felt great.

## Routing

| Item | Lead | With |
| :--- | :--- | :--- |
| Online play over the internet; whether a dedicated server is needed; cost | Netcode | Legal, Tools, Performance |
| Big planet stuck at "getting ready" | Netcode | World, Performance |
| Aura before hosting or joining, saved | UI | VFX, stand-in (Style screen), Netcode (sent at the hello) |
| Host sets the wave count | Game Design | UI, Encounter, Netcode |
| Tougher enemies | Game Design | Combat, Encounter, QA |
| Pummel a downed enemy; pinball and combos; reliable launches | Game Design | Combat, Encounter, Simulation, Animation |
| Beams and charge-ups in Pile-On | Game Design | Controls, Combat, Encounter, VFX |
| The plan for the next pre-alpha playable | Production Ops | every lead above |

## Orb's answers, 20 December (after Legal's RL-423)

- Make the UX friend an outside tester: **yes**.
- Swap internet addresses with the friend and use Cloudflare's public STUN server: **yes**.
- Music in the friend's copy: **no music** (the friend's copy goes out with music off; this replaces "hold the friends' build until a real track" of 19 Dec for this playtest).
- "Mutate" keeps its name for now ("we might change it later").
- The download of the WebRTC add-on still needs Orb's yes with its file name and size.
- The friend is most likely on a **Mac** (Orb, 20 Dec: "actually I think he's on Mac"). The friend's copy needs a macOS package.
- Download of godot-extension-webrtc_native.zip (1.2.2-stable, godotengine's GitHub release, 37,011,928 bytes): **yes** (Orb, 20 Dec).
- Apple notarization (US$99 a year, shows the holder's legal name): **no**; the friend uses Open Anyway once.

## Orb on the next version (20 Dec)

> I'll talk to him sometime later today, sunday afternoon most likely. I would, ideally, like this next version to fold the online and stuff I brought up in along with all the overhauls and fixes we have been working on since earlier. please take your time to really make this a high quality pre-alpha.

So the next pre-alpha copy carries milestone NP together with everything in flight since 19 Dec: World's building fixes and heap records, the rubble colour and crater bands, see-through buildings and the collapse, fallen fighters lying where they land, buildings that collide (ADR 0015), the camera tilt defaults, the stick-click targeting, taunts and the retired Escape, and the aura card. Quality over speed.

## Orb on the friend's machines and on split screen online (20 Dec, afternoon)

The friend has both a Windows PC and a Mac. So the friend's copy can be the Windows package, the Mac package, or both.

> I forgot to mention -- split screen over network is not necessary, both players have their own screens, the little pointers and minimap guiding the player was enough, the split screen should only be necessary for local play. I want a robust picture-in-picture system though, so both players can be alerted to high stakes or awesome situations the other player is experiencing that might not otherwise be seen.

So:
- Over LAN or online, each screen shows only its own player's picture: no split. The partner pointers and the minimap guide the player to the partner. The split screen is for two players on one screen only.
- A picture-in-picture for both players (online, LAN and local): a small inset that shows the partner's high-stakes or spectacular moments the player would otherwise miss. "Robust" is Orb's word.

## Orb on the partner inset and its voice-line panel (20 Dec, evening)

On the guided match's nudge "Your signature needs Charge. Build it up, then hold the beam to its top": "very bad phrasing".

> we haven't gotten to voice lines yet but I want the PiP to be able to show off at least your co-op partners big hits against enemies, and act as an inset panel when there are voice lines. stylistically, I'd like the inset panel for voice lines to be stabilized, so show the background wherever the fighter was when the line triggered, and their face in the foreground of the inset, no motion, just a stylized inset frame showing the fighter and where they are.

So:
- The partner inset also shows off the partner's big hits against enemies, not only rare high-stakes or spectacular moments.
- The same inset becomes the voice-line panel when voice lines arrive: stabilized, with no motion. The background is wherever the speaking fighter was when the line triggered; the fighter's face is in the foreground; a stylized inset frame around it.

## Orb on fighters hitting buildings (20 Dec, evening)

Replying to "today's solid-buildings rules cover what you complained about: fighters ping-ponging between walls":

> i dont remember this complaint, I want fighters to be able to send their opponents careening into buildings, I want the player to see their fighter take a hit and be sent straight through a skyscraper, the emergent physics system should control so fighters unleash more environment destruction as they power up through transformations, I want fighters treated as ballistic projectiles when hit hard enough, and this force should be able to either bounce or crash straight through on impact

So:
- The "ping-pong complaint" that the wall-hold work and GD's 12-19 §2 cited is not one Orb recognises; it is not a reason for any rule.
- A fighter hit hard enough is a ballistic projectile. It can be sent careening into buildings and straight through a skyscraper.
- On impact the force decides: bounce off, or crash straight through. Emergent physics decides, not a script.
- Destruction grows as fighters power up through transformations (pillar 4: power has weight).
- ADR 0015's collision still holds for walking, flying and being backed against a building; the hard hit is where a body breaks through.

## Orb on a second outside tester, on Linux (20 Dec, evening)

> I have another friend eager to playtest, he is on a linux distro [distribution named in Orb's message; left out here], I want to aim for maximum compatibility

So:
- A second outside tester, on Linux. The friend's copy gains a Linux package; the friend preset refuses Linux today.
- Some Linux distributions don't run ordinary prebuilt programs without help (no standard library paths), so the Linux copy must start on such a system as it is sent, with the fewest steps for the tester, and on other Linux systems too.
- "Maximum compatibility" is Orb's aim: older and newer graphics drivers, X11 and Wayland, and a browser copy as the fallback if the desktop program can't start.

## Orb on the next playtests (20 Dec, night)

> picking and tuning is fine, use the game's generator for now with the host in charge of the planet details. its busy for everyone this week, its a holiday on december 25th, so I'm not expecting a lot of free time on anyone else's part. When my stand-in is confident with the state of planet generation I want to make sure I like the outputs, then we can get that folded in. I'm not expecting this playtest until next week, maybe even the week after when new year's has come and gone. I'm about to head to sleep, I'd like to have an updated LAN co-op playtest for myself and Orb 2 for tomorrow afternoon.

So:
- Aura: picking and tuning from our looks, saved before hosting or joining (no from-scratch creator).
- Planets in the online playtest: the game's own generator, with the host choosing the planet details. The planet toy's options fold in later: first the stand-in gets planet generation to a state it is confident in, then Orb checks the outputs, then it goes into the game.
- The online cross-platform playtest (Windows, Mac, Linux testers) is next week or after New Year, not before.
- Tomorrow (21 Dec), 5 pm: an updated LAN co-op copy for Orb and Orb 2.

## Orb, 2026-12-21: co-op attacks, beam clashes, ranged energy

Orb's words: "one player should be able to knock an opponent into the air, then the co-op partner could opt to rush attack and ping pong the enemy back, or spike them into the ground, or alternately charge up a beam attack and fire it at the airborne enemy. lets look for opportunities for emergent co-operative attacks that can be set up from either player's ring, given an appropriate distance and a fair timing window. further polish needs to be done on how beam clashes are handled, I've only played pile-on with beams disabled recently so I'm interested to see our ranged energy attacks continue to be tuned. collaborate with stand-in to ensure emergent, physics-driven systems that operate on derived forces with intelligent ballistic simulation for ranged attacks and airborne fighters."

Routed: Game Design (paper design, co-op set-ups and pay-offs, beam clash polish, ranged tuning), the stand-in (docs/ep/proposals/coop-setups-and-ranged-feel.md).

## Orb, 2026-12-21 evening: creative direction, alpha, models, music

Orb's words: "Please collaborate with stand-in and compile some homework to put in my urgent folder dealing with the newest features and overhauls I've requested since our push towards alpha. I want you to determine if a new Alpha audit is necessary, or if we are on track. ... the coding work, the game design, the output I've seen from this team is fantastic, I've been thrilled with every playtest, however the creative writing is where we're stumbling and the scope I'm imagining would put a huge workload on myself, which is something I want to avoid. ... I'd like your feedback on bringing a new director into the project, whose focus would entirely specialize in blender 3d modelling for characters. ... I especially don't want our first batch of four fighters to feel wildly different from the final fighter we add to the roster, the quality, style, everything must have consistency. ... if a fight could dynamically alter the score, if each fighter had their own motif that could influence the track, these are things that would absolutely floor me. I want to go beyond chiptunes and synth-heavy 8 bit style tracks ideally."

Routed: the stand-in (homework, alpha read: docs/ep/reviews/alpha-audit-or-on-track-2026-12-21.md), Audio (docs/audio/adaptive-music-plan.md), Research (docs/research/blender-claude-pipeline.md).

## Orb, 2026-12-21 evening: the roster's shape language (tag: after alpha, unless Orb says otherwise)

Art's round 1 offered three: A, heavy ends (thin limbs, huge fists and boots); B, long cloth (lean bodies trailing long, hard-edged cloth); C, big shapes (big heads, short limbs). Orb: "select for hybridizing between these two, these looked better than C", choosing A and B. C is out. Art draws round 1b, the hybrid.

# Going native: what Orb would most want to see and feel (the stand-in, 2026-12-21)

For the EP, on ADR 0016 (no browser version; the game ships as a desktop download). Orb asked for the EP and the stand-in to get the most from the new direction. This is my estimate of Orb's order, not Orb's ruling. Where I quote, the words are Orb's from `docs/ep/vision.md` or a committed review page. Everything else is "I think Orb would want".

Paper plans first, as the EP said. Nothing here should slow the physics stack or the pre-alpha.

## The ranked list

| # | What Orb sees and feels | Owner (with) | Size | Waits for the physics stack? |
|---|---|---|---|---|
| 1 | **Energy lights the world.** A beam at night lights the street it flies down, and buildings throw moving shadows as it passes. A charge lights the block around the fighter. In a beam struggle each face is lit in the other fighter's colour. An explosion lights the cloud above it. | Rendering (VFX, Art) | Large. A first slice is medium: one beam and one aura in one night city scene. | No |
| 2 | **Through the skyscraper, and the wreck stays.** A hard-hit body goes in one side and out the other with glass, steel and concrete following it. Dust hangs in the hole and is lit by the fighters' energy. The rubble lies where it fell for the rest of the match. | VFX (World, Rendering); the body's path is Simulation's | Large | Yes for the body's path. The look can be planned now on VFX's existing ballistic plan. |
| 3 | **The planet is made while you choose your fighter.** No wait at match start, and the big and huge planets become real choices. | World (Simulation, Performance, UI) | Medium | No, but it meets World's owed stepped match start. Plan them as one. |
| 4 | **Auras with a body.** The aura is a volume you can see into, not a flat layer. Rocks and dust lift round a fighter powering up, the ground under them cracks and glows, water is pushed back. | VFX (Rendering) | Medium | No |
| 5 | **Sun, shadow, day and night round the planet.** Towers lay hard-edged shadows across streets. A fighter's shadow on the ground or on a wall shows how high and how deep they are. Fly far enough and you cross from day into night. | Rendering (Art, World) | Medium | No |
| 6 | **Scars you can see from the horizon.** Craters, scorch trails, fallen towers and smoke columns last the whole match, across the whole planet. At the top tiers the deepest wounds glow. Loop the planet and you come back to what you broke. | World (Rendering, VFX) | Large | Partly: it sits on World's wreckage records and on the physics stack's hits. |
| 7 | **Cities that are bigger and busier.** More blocks, more depth, traffic and people who scatter. | World (Rendering, Performance) | Medium to large | No, but it waits for the city frame fix (push 1). |
| 8 | **Chunkier sound and a steady frame.** More layers in a hit before a voice is dropped, lower sound delay, the echo of the place you are fighting in. No hitch on the frame a beam fires. Smooth play on high-refresh screens. | Audio; Performance (Simulation) | Small to medium each | No |

### Why this order

1. **Light is the one change that lifts everything Orb already likes at once:** beams, auras, charges, explosions, cities and the sky. Orb, 2026-10-15: "I want all the visuals to get tightened so the lighting can be fully appreciated when flying around the planet". Today the energy is drawn bright but lights nothing. That is the largest gap between what Orb describes and what the old renderer could do.
2. **The skyscraper send is Orb's newest and loudest wish** (2026-12-20: "sent straight through a skyscraper", bodies as "ballistic projectiles when hit hard enough"). It is second only because its sim half is already moving this week and the look half is planned. Native adds the part the browser could not afford: many more pieces, and wreckage that stays. The taste page asks for destruction that is big and lasting.
3. **The planet in the background is the cheapest big win.** Orb has asked since the greybox to "make the scale of the map seem more like a full planet", and on 2026-12-20 said "lets get this planet generator looking great". World's read of the planet toy's new behaviours was about half a second to a second more on a seven second start. On another thread that cost stops being felt, and the two largest sizes stop being a wait.
4. **Auras:** Orb's own toy result ("extremely satisfied with this two-layer aura") and "rocks levitating around a powered-up individual look cool". It ranks under light because item 1 already gives the aura most of its new presence.
5. **Shadows** answer a problem we have without breaking a rule. Nothing may be drawn over or between the fighters, so a real shadow is the one honest way to show height and depth.
6. to 8. Real wants, but each either leans on work that is not on main yet (6), is blocked by a cost we have not explained (7), or is felt rather than seen (8).

## Rules every plan should carry

- **One look at two strengths.** The low tier is the same picture with less in it, never a second art direction. Each paper plan names its low-tier twin on the same page (for light: today's fake light plus a tint on what is near the energy; for shadows: a flat shadow shape under the fighter).
- **It stays cel-shaded and crisp.** Real light, drawn in bands with hard edges. No full-screen glow haze, no blur, no soft blocks where a crisp beam should be, no fades (the taste page's rejected list). Orb's standing word is no stylistic palette change.
- **Nothing the player needs is in one tier only.** If dust hides a fighter on the high tier it hides them on the low tier too, or on neither. Two players online on different tiers play the same match.
- **The player's saved aura is the same aura on both tiers.** The mix is theirs.
- **Drawing never feeds the sim.** Debris, dust, light and shadow are read from sim state and never written back. Whether a body bounces or goes through is the sim's answer alone.
- **Threads hand over whole results.** The planet build may run on another thread, but the match starts only from a finished planet, and the same seed gives the same planet on one thread or sixteen.
- **Brightness changes go through the existing safety checks, in both modes,** as every look change does. Real light is new brightness, so this is the first thing each plan should cost.

## My pushes

1. **Fix the city frame before, or beside, the new look.** Performance read the city's view update at 11 ms against 1.9 in October. That is the game's own script work on the processor, and a new renderer does not touch it. On integrated graphics machines it is the frame. Rendering's city view-update profile should come ahead of the Forward+ paper plan, not after it, and item 7 should not start until that number is explained.
2. **The look gate cannot see the high tier yet.** The side-by-side takes its pictures from the web build, which can only ever show the low tier. Tools' plan says a native capture for the new tier is a separate, unmeasured spike. Until it exists, no high-tier change can pass ADR 0010 honestly. So Tools' native capture path is the first thing on the critical path for items 1, 4 and 5, and I would route it with them, not behind them.
3. **Who looks at the low tier?** Orb plays on a strong PC and will only ever see the high tier. I'd ask for a standing rule: every look gate for a tiered change shows three pictures (reference, high, low), and the EP checks the low one against the taste page too. Without that the low tier decays unseen.
4. **"Must still run on integrated graphics" needs one real reading.** ADR 0013 says no machine is a target during development, and I am not asking to change that. But the brief names integrated graphics on a Mac and on a laptop, and today every low-tier number is Orb's PC times a multiplier. One reading from a friend's machine, when the friend copy goes out, would turn a guess into a fact. That is Orb's call (it involves another person), so I only flag it.
5. **A check before the thread, not after.** Before the planet build moves to a thread: a CI row that builds the same seed with one thread and with many and compares the planet's hash, and an online row where both sides compare it before tick 0.
6. **Show Orb a picture, don't ask a question.** The fastest way to learn whether I have ranked this right is one pair of stills for Orb's homework: the same night city beam, today and with real light, both tiers. I would not put the eight items to Orb as a list of questions.
7. **Showing the game now means sending a download.** That raises the worth of Tools' owed friend-copy work (the Mac part most of all) above where it sat last week. It is not on my list because it is not something Orb sees in the game, but it is how anyone else will.

## What I am unsure of

- Whether Orb would put the planet (3) above the skyscraper (2). Orb's last two days were about both.
- How far Orb wants light to change the look. My guess is "the same game, lit", not a more realistic one. Push 6 answers it.
- Item 8's sound half: I am reading Orb's wish for lower, chunkier brawl sounds (2026-10-16) as a reason to use the headroom, but Audio should say what the browser was really costing them.

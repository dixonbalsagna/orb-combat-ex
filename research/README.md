# Research and prototyping

Owner: Research & Prototyping director. Spikes are fast, throwaway experiments that answer one risky question each. Each spike folder ends with a one-page `RESULT.md` that gives a recommendation and its evidence.

## Rules for spike code
- Spike code is throwaway. Nothing outside `research/` imports it, and none of it is promoted to production without review (charter anti-goal). If an idea is worth keeping, the owning director re-implements it in their own paths.
- Spikes follow the project rules: deterministic sim (fixed step, seeded RNG), sim separate from rendering, original visuals, and no third-party code or assets without a licence-register row.
- Build outputs are gitignored (see each spike's `.gitignore`).

## Spikes

| Spike | Question | Status |
|---|---|---|
| [engine-spike](engine-spike/) | Godot 4.7.2 or the web stack for the real build (ADR 0001)? | Done 2026-09-29: [RESULT.md](engine-spike/RESULT.md) |
| [band-proto](band-proto/) | Option B: does a fighting ground with real depth (true collisions) feel and read better than the flat plane? | Built 2026-10-01: playable prototype and [README](band-proto/README.md); waiting for Orb to play it |
| [co-op brawler study](../docs/research/co-op-brawler.md) | How could today's versus systems carry two players against AI opponents, as part of a bigger game? | Part 1 committed; [part 2](../docs/research/co-op-brawler-part-2.md) written 2026-10-11 after Orb's answers (recommends "pair and satellite"; study only, nothing built) |
| [world catastrophe](../docs/research/world-catastrophe.md) | Can the engine and budgets do Orb's world-catastrophe boss fight (magma through the crust, a mushroom cloud darkening the sky, an exosphere fight, mass collapse)? | Written 2026-10-16: feasible for all four; prototypes and stills in docs/research/world-catastrophe/; flash clips pass; timings invalid (machine saturated) |
| [readable speed](../docs/research/readable-speed.md) | How can high-speed combat stay readable with nothing on, over or between the fighters? | Written 2026-10-18: 12 recommendations by owner; the beam struggle carried by the beams (Clash.mid) |
| [cinematic storytelling](../docs/research/cinematic-storytelling.md) | How can a directed, emergent camera tell the fight's story and stay readable at high speed, working with the choreographer? | Written 2026-10-19: film, anime, game-camera and perception research; a four-layer camera director (intent, pacing, editing, placement), a shot vocabulary, a variety rule and 19 testable recommendations by owner |
| [flash standards read](../docs/research/flash-standards-read.md) | Does our flash analyser count what WCAG, ITU-R BT.1702 and the others count, or more? | Written 2026-12-01: matches WCAG's numbers; counts smooth camera motion over still patterns as flashes, which the broadcast text treats as an exempt pattern; no pattern test. Synthetic test in [flash-standards](flash-standards/) |
| [Deck first-look read](../docs/research/deck-first-look-read.md) | What can Performance's one-time Deck first look prove, and what does its checklist leave open? | Written 2026-12-01: proves RL-319's rows and gives one X-24/X-26 reading; no spread, Deck state unrecorded, shortcut layout and 9 px text untested; seven questions for Performance |
| [gravity-well prior art](../docs/research/gravity-well-prior-art.md) | How is the pull into a close fight sized in the genre? (A3) | Written 2026-12-01: our close/middle/long bands match the flying genre's; grounded lunges are 1.7 to 3.2 bh and tuned down; studies favour assist on the press over pulling a player's body; three questions for Game Design (does the snap home, a cone, a draw-0 arm) |
| [ground damage techniques](../docs/research/ground-damage-techniques-2026-12-16.md) | Which crack, fault and damaged-ground techniques fit the Compatibility renderer and the web, and can tessellation help? (Orb's playtest items 4 and 5) | Written 2026-12-15: cracks drawn in the ground's own shader from the store's records (procedural, planet-anchored) first; slope and depth materials and a planet-keyed pattern for depth; a damage map next; finer tiles near tier 3-4 marks later. No decals (unsupported), no hardware tessellation. Three leads for item 3's stretching |
| [ground hybrids](../docs/research/ground-hybrids-2026-12-18.md) | Which of approach C's qualities (a broken outline, grooves you can see into) can come before step 4, cheaply and reliably? (Orb's answer of 18 December) | Written 2026-12-18: H1 broken pieces (planet-fixed slabs behind the band) and H2 see-into grooves (closed-form trench in the ground's pixels, mitred joints) with step 1; H3 cut-and-wall held. Sketch and bench in [ground-hybrids](ground-hybrids/) |
| [Blender with Claude](../docs/research/blender-claude-pipeline.md) | How can Claude build the fighters' 3D models in Blender so the twelfth matches the first, and what does that change for Animation, Legal and the order of work? (Orb's possible modelling director) | Written 2026-12-21, paper only: headless Blender scripts are the pipeline (the live MCP link needs an open window: Orb's option only); one base body, length and bulk sliders, clothing made from the body, the game's own shader, Node checks; image-to-3D not for fighters; Blender's GPL reaches our scripts, not the models (flagged for Legal); lock the direction with all twelve as grey shapes first, then a grey-box Grist spike, then the four |
| [AI music tools](../docs/research/ai-music-tools.md) | Which AI music tools and open-weight models give stems or follow a tempo-and-key grid, under terms we can ship? (Audio's adaptive music plan, route 4) | Written 2026-12-21, terms read, no listening: ACE-Step 1.5 (MIT, local; bpm/key settings; adds one named instrument to our audio) is the new candidate; Eleven Music the hosted backup (indie games allowed; stems split from a mix); Udio downloads off; Lyria RealTime shut down 15 Dec; MusicGen and YuE2 non-commercial; Demucs weights' licence unclear; Orb judges a blind listening test |
| [cuts and eases](../docs/research/cuts-and-eases.md) | When may the camera change instantly, and how long should each kind of move ease? | Written 2026-10-23: ease, cut or whip by the size of the change; five reasons for a hard cut plus conditions; ease durations at 60 fps; launches, supers and impacts in games |
| [planet-gen](planet-gen/) | Which planet-generation and biome techniques give the most believable, varied planets, and what they cost? | Built 2026-10-23: JS prototypes of a climate table (A), plate-lite (B) and erosion-lite (C) against today's planet, 6 seeds as maps, globes and fight rings; [study](../docs/research/planet-gen.md): port A first. Round 2 the same day: B tuned, A at 1.8 times today per column, C's rivers curved, floes on the north pack |
| [ring-any-angle](ring-any-angle/) | How can the angle of the fight along the planet change at any moment, and how does that scale from a performance mode to maximum graphics? | Orb picked the turntable, 2026-10-31. `proto-v2.html` is a true 3D planet of planet-keyed tiles swinging round two bars on real gen 2 ground, with five quality levels. Recommends one sim ground at 128 units read on demand, with the view free at each level. No level has run in Godot but the middle. Papers: `docs/world/ring-any-angle/research.md`, `quality-range.md` |
| [rule-of-cool](rule-of-cool/) | What makes the arena feel faster, more responsive and more fun for the least work? | Written 2026-11-01: [pitches.md](rule-of-cool/pitches.md), eight pitches; the two best playable with a pad in `feel.html`, not yet played. [beam-contact.md](rule-of-cool/beam-contact.md): how two beams look pressed together, for VFX, with a test page. [driver-mines.md](rule-of-cool/driver-mines.md): the Driver and big-ring mines, with a pad page in `docs/ep/prototypes/driver-mines-v1.html` and clips |
| [info-hiding](info-hiding/) | How can hiding work when both players share one screen: split-screen, fog of war or picture-in-picture? | **Parked** 2026-09-29 (lean-team directive, ADR 0005). See "Where info-hiding stopped" below. |

### Where info-hiding stopped
- **Plan.** The spike ran as workflow `wf_0016e7a5-2be`, which a usage limit cut short before any agent finished. The plan was:
  - a shared testbed in `info-hiding/core/`;
  - three prototypes: `split/`, `fog/` (variants still, creep and sense) and `pip/` (variants local, dimlocal and radar);
  - a seeded leak benchmark comparing an honest hunter with one that peeks at the hider's part of the screen, using a terrain-matching localiser to find a hider from a glimpse of their surroundings;
  - a judge panel.
- **On disk.** Partial, untested core modules only: `core/world.mjs`, `sim.mjs`, `camera.mjs`, `localize.mjs`. None of the three presentation modes was built.
- **To restart.** Resume the workflow from its journal once the director roster allows. Before resuming, update the scoring to the EP's amendment, which uses Camera's five criteria: fairness, readability, screen cost, netcode fit under rollback (both clients hold full state), and accessibility. Fold in Camera's hiding-camera-options.md and UI & UX's HUD notes if they exist by then.
- **Early observations** (not yet evidence):
  - Today's prototype leaks the hider completely: the hidden fighter is drawn at 22% opacity, and the minimap shows a "?" at its exact position.
  - Online after launch (Orb) removes the shared-screen problem for online play, since each client draws only its own view. The open question is local couch play.

## Open unknowns
This list should shrink every phase. Each item names the spike or owner expected to close it.

| # | Unknown | Closed by | Status |
|---|---|---|---|
| U1 | Engine: Godot 4 or the web stack | engine-spike, then ADR 0001 (Orb confirms) | Answered: Godot 4.7 with GDScript (engine-spike/RESULT.md); waiting for ADR 0001 |
| U2 | Can the worst-case effects scene hold 60 fps, and on what hardware? | engine-spike (frame times, including an integrated-GPU stand-in for minimum spec) | Answered for the spike's scene: at most 3.8 ms p95 on a 2-CU iGPU in every stack. Open for real old laptops and phones |
| U3 | Can a camera frame both fighters at any separation with no pop at the seam? | engine-spike (reference camera plus seam tests) | Answered: yes, except for a ≈0.5 s pan when the fighters pass half the planet apart (design call for Camera) |
| U4 | Can the sim be bit-identical across runtimes (JS, GDScript, C#, desktop, web)? | engine-spike (golden hashes) | Answered: yes, under the portability contract (JS, GDScript on desktop and wasm, .NET). Not checked on ARM or Apple |
| U5 | Can Godot C# export to the web in 4.7? | engine-spike/notes/csharp.md | Answered: no (tested; the .NET export templates contain no web template) |
| U6 | How does hiding work on one screen? | info-hiding | Open |
| U7 | Deformation cost at planet scale (heightfield updates, collision) | engine-spike (upload cost); deeper work later | Partly answered: height upload costs about 0.02 ms per tick. Collision and queries are still open |
| U8 | Rollback with a procedural director: re-simulation cost and hidden-information leaks | Later spike (P2), with Netcode | Not started. Projected GDScript re-simulation cost: 1 to 3 ms a frame on an old laptop (engine-spike RESULT) |
| U11 | Real GDScript tick cost for the full sim (4 fighters, minions, director) | Simulation's GDScript port, measured on a real old laptop | New |
| U9 | Presentation: 2D sprites, 2.5D or full 3D | Orb, with Art; engine-spike covers what each choice changes | Answered by Orb: 2.5D side-on (docs/ep/vision.md) |
| U10 | Planet-scale rendering: zoomed-out planet view, curvature, level of detail | Later spike (P1), with Camera and Performance | Not started |

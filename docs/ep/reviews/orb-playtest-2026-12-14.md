# Orb's playtest, Monday 14 December 2026 (evening)

Build f53caca6 (Orb's copy of 13 December), one player, Pile-On, Xbox pad, one PC. No LAN test tonight; that moves to tomorrow ("get us on track for a great test tomorrow").

Two screenshots, kept out of git because they show fighters: `homework/Files/playtest-2026-12-14/` (read them; never copy them into the repo).

## Orb's words (verbatim)

> in these two screenshots there are ridges on the lefthand side of the image, these ridges extend out from the camera. I don't know what causes these but I have seen these ridges and reported them as a bug before, seems like they are still present in the current version. you can see the light brown ridges extending vertically out of the crater towards the buildings in the background.

> the minimap looks great but in my playtest i couldn't seem to get the trajectory to change, I just followed the exact great circle track around the planet several times before I gave up.

> music is catchy.

> the camera is WAY better than last time but still needs a lot of tuning. especially when i fly high up there seems to be some distortions in the speed lines and how the camera handles movement. I really stressed the "high speed combat" early on in the game's development cycle but right now its cool but just way too fast and hard to tell what's going on. lots of tuning is needed but I had a big grin on my face just beating down the hordes of enemies. we're on the right path here, I don't quite have time for a LAN test tonight but please take my feedback and get us on track for a great test tomorrow.

> go ahead and get back on the sprint to alpha, I'm extremely pleased with what I've seen here tonight. make maximal effective collaborative use of my stand-in.

## The game's own report (Orb filed it in the match)

```
Build: f53caca (2026-12-13)
Seed: 11762653
World: Planet 7, generator 3, 2560 columns around
Setup: Grist (player, xbox) vs Loupe (computer) vs REFERENCE (computer) x7
       split screen; effects: cracks, embers
Match time: 06:39 (in progress)
Screen: 2560x1440, density 1.0, touch off
Platform: Windows
Engine: 4.7.2-stable (official)
Settings: camera_split_line=sooner
Tags: Confusing, Loved it
Notes: very fast, a little hard to tell what's going on, speed needs tuning
```

Report oddities to check (EP, not Orb's): the pack bodies are named "REFERENCE"; it says "split screen" in a one-player match.

## Where each item goes

| # | Item | Owner(s) | First step |
| :-- | :-- | :-- | :-- |
| 1 | Light brown ridges running from the crater away from the camera, toward the background buildings (seen before, still there) | World (crater and ground), Rendering (how the ground is drawn across depth) | Reproduce on seed 11762653, name the cause, find Orb's earlier report |
| 2 | Minimap: the path never changed; the same great circle every lap | Game Design (what should turn the ring in Pile-On), UI (the planet map), Simulation | Say what turns the ring today and why Orb couldn't; propose how the player turns it |
| 3 | Music is catchy | Audio | Keep it; note it for the friends' music choice |
| 4 | Camera far better; still needs tuning. High up: speed lines and the camera's motion distort. Overall too fast to follow | Camera, VFX (speed lines), Game Design (speed), stand-in (what "fast but readable" means) | Measure speed and screen motion in Orb's match; one proposal, small steps Orb can feel tomorrow |
| 5 | Report says REFERENCE and split screen | UI | Check whether either is a fault |
| 6 | LAN co-op test moved to tomorrow | EP, Netcode, QA | Next copy ready and smoke-tested before Orb's evening |

# Orb's playtest, 15 December 2026 (copy 355e8646)

Orb played alone on the evening of 15 December. Their three screenshots are in `homework/Files/playtest-2026-12-15/` (git-ignored; they show fighters, so they are never committed). Orb checks in again on the afternoon of 16 December and asked that the team "collaborate with stand-in to engineer novel solutions to these problems".

## Orb's words, verbatim

> its looking way smoother, more fluid, more polish needed on attacks, I think the zip attacks look alright but they might be a little too fast, at least as it currently stands with no tracer effects, no afterimages, there needs to be more stylized effects that sell high speed especially if the character is making movements too fast for the player to see.  I've attached screenshots; the first screenshot shows that I've gone a full circle around the planet without altering course, I want to see the direction change during the fight. the second and third images are of the same crater, I did not attack or create any more terrain damage, the terrain geometry seems to shake and quiver while my character moves and the camera angle changes. I can also see cracked ground textures morphing and stretching in unintended and undesirable ways, ground textures should be more dynamic and the cracked ground system needs a full overhaul, consult with my stand-in on a modern dynamic system we can use. can dynamic texturing create the illusion of cracks, fault lines, damaged ground, and more? would some form of tessellation be an effective, efficient and emergent method that we could combine with destructibility?
>
> lastly, all three screenshots illustrate the flat, grey texture of the ground. its hard to tell if the camera is intersecting the ground or what the angle really is, it just looks flat and depthless even in motion. as the fighter goes up into the sky, the camera should adjust to fit the ground in the shot dynamically so the player can look over the ground below. this effect should be subtle but it feels like when I fly straight up the ground disappears too quickly, and I don't get to admire a view from up high. lots of work on the perspective, further camera tuning required.
>
> I will check in with you tomorrow afternoon. please collaborate with stand-in to engineer novel solutions to these problems

## The screenshots

1. `1-full-circle-same-course.webp`: the planet map shows a full loop on one great circle. The course never turned during the fight.
2. `2-crater-view-a.png` and `3-crater-view-b-same-crater.png`: the same crater from two camera angles, with no new damage in between. Its geometry shifts and quivers as the fighter and camera move, and the crack strips stretch and morph.

## Routing

| Item | Kind | Lead | With |
| :--- | :--- | :--- | :--- |
| 1. Zip attacks too fast to read; there are no tracers, afterimages or stylized speed effects | Look | VFX | Animation (the poses at speed), stand-in (the style). Within Orb's rules: no dissolves, fades, full-screen blur or markers over fighters |
| 2. The course never changes during a fight | Design | Game Design | Encounter (build), stand-in. Orb's words settle tonight's turn question: the direction must change during the fight. That covers the player's turn and the fight's own swing (Orb's ring-at-any-angle ask of 30 October) |
| 3. Crater geometry quivers as the camera and fighter move, and cracks stretch and morph | Bug | Rendering | World (crater data) |
| 4. Cracked-ground overhaul: a modern dynamic system (dynamic texturing for cracks, fault lines and damage; tessellation with destructibility?) | Research, then design | Stand-in and Research | Rendering, World, Art, Performance. Constraint: the Compatibility renderer and the browser build (WebGL 2) have no hardware tessellation, so any "tessellation" has to be done on the CPU or with meshes subdivided in advance |
| 5. Flat, grey, depthless ground; you can't tell the camera's angle | Look | Rendering | Art (ground material), World, stand-in |
| 6. Flying up: the camera should tilt subtly to keep the ground in shot, so there's a view from up high | Camera | Camera | Rendering, stand-in. Camera moves always ease |

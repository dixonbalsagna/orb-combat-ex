# A beam struggle's end under Reduce flashing: the burst (VFX, 2026-12-25)

**Why.** As a struggle ends, one fighter is thrown, the camera pulls out and several effects go off together. It read 4 as played against 2.5 with every effect hidden, and no single layer brought it under (Tools; Legal RL-530). It happens once, not repeating.

**What changes** (`render/core/particle_view.gd`, told by `render/vfx/vfx_hub.gd`), for one second after a struggle ends, Reduce flashing on: of the sim's sparks, flames, chips and splashes born at the end within 900 units of the meeting point, half are left out, and what is left there is drawn at half strength. The choice is by each particle's own size, so one stays or goes for its whole life. The same particles; only the picture differs. With Reduce flashing off nothing changes.

`particle_view.gd` is Rendering's file.

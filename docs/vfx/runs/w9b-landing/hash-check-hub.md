# hash-check-hub: hash_check's plain sim starts as the game does

VFX, 2026-12-07, the EP's brief; low priority, rides the next window. Test only.

`apply.patch` sha1 `56278c4805e3619efd62a34352dff7a810a56a81`: `render/vfx/tools/hash_check.gd` alone (3 lines in, 1 out), 0 CR, built on main fdc0ed4dc.

**Why:** the game starts every match with its input hub's setup (both seats on the stick's act path). The check's plain sim did not. In a duel the computer turns it on at tick 1, so the hashes agreed anyway; in a horde the seats begin away, nothing turns it on, and every rendered run read "DIFFERS" from tick 60, with or without any effect. Now the plain sim gets `SimInputHub.new().setup()` first, and the planet keys over it.

**Not done by this:** a horde switch-on run still ends "NOT ENOUGH": with both seats the computer no wave starts, so no effect runs. A real horde hash gate needs a scripted pad that joins (it waits on Encounter's answer).

Checks: `docs/vfx/runs/fdc0ed4d/hash-check-hub.txt`.

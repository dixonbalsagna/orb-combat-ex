# Beam detail (UI & UX, 2026-12-06; the EP's brief for Orb)

A row on the Settings screen, in the Display section right after **Effects quality**: **Beam detail**, **Full** or **Simple**.

- **Full** (the default) is the look as it is. Nothing a player sees changes until they choose Simple.
- **Simple** is VFX's cheaper wide beam (`docs/vfx/pending/beam-width-cost2/`); the saved value is `light`. Only the trial's beams change, so **the row is listed only while the beam trial is on** (`UiData.beam_trial()`, `data/director/interrupts.json` `beamPlays.space.enabled`) and is gone with it off: without the trial it would do nothing and read as broken.
- Help words: "How much detail the beams draw. Full is the usual look. Simple leaves out the faint pattern in the beam's glow, so it can run faster on a slow computer and looks a little flatter. The beam's width and its alerts stay the same." (For Orb's read.)

## How it works

- The option is `beam_detail`, values `full` and `light`, default `full` (`ui/data/options.json`). Like every choice row it changes with left and right and accept, by pad or keys, and it is saved with the other settings.
- `restart_check` changes it and reads it back after a restart (its list is 20 settings now; it puts the beam trial on for its run, because the row is listed only then).
- The HUD only carries the value. The host passes it to VFX the way it passes Effects quality: `render/core/main.gd` `_on_option_changed` (Rendering's file; the grant is `beam-detail-grant.patch`). It calls `host.vfx.set_beam_detail("full" or "light")` when VFX has that method, and does nothing when it has not, so the row is safe to land before VFX's park. **The method's name is a proposal for VFX to take or change.** The option's first value reaches it at start, as `vfx_quality`'s does.

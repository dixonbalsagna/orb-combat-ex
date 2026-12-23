# The slide's two data keys and trial rows (Animation, 2026-12-22)

One patch, on **proof/throw** (made on 9b5a4f231; applies at a2cd9227a), on top of the landed slide. Both keys are off, so `main` and a testers' package do not change.

| Path | What | Whose |
| :--- | :--- | :--- |
| `data/anim/slide.json` | `enabled` and `tumbleBrace`, both false | Animation |
| `render/anim/render_anim.gd`, `anim_data.gd` | the switches follow the keys, read before the pose waves are picked. `--slide-proud` and `--tumble-brace` still turn one on; `--no-slide-proud` and `--no-tumble-brace` keep the data from doing it | Animation |
| `render/anim/tools/anim_check.gd` | the switches follow the data; the slide cases put the switches back as they found them | Animation |
| `tools/schemas/anim-slide.schema.json` | the two keys, required | Tools' grant |
| `tools/trial-switches.json` | rows `slide_proud` and `tumble_brace` (two, because either is of use alone) | Tools' grant |
| `net/tools/trial.gd` | the two rows added to `NOT_SIM`; `trial-switches.mjs --check` fails without it | Netcode's grant |

**Checked**

- **Keys off changes nothing.** In Orb's state with both keys forced back off, the staged throws at tiers 2 to 4 draw every joint of both fighters the same as 9b5a4f231, tick by tick.
- **Keys on, from the data alone** (the rows applied by `orb-state.mjs`, nothing set by the run): the throws play the slide; `anim_check --set=sp` 0 failed.
- **Keys off:** `anim_check --set=sp`, 0 failed.
- **Whole anim_check, Orb's state with both rows on** (on 9b5a4f231): `ANIM CHECK: 0 failed`.
- At a2cd9227a: `validate.js` 0 errors; `trial-switches.mjs --check` 61 rows ok; its self-test ok.

**Not checked:** the built trial program reading the keys back (`desktop-local-build.mjs --trial` not run); the two `--no-` words by hand; the flash modes; a look-gate side by side.

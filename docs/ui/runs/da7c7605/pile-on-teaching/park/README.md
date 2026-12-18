# pile-on-teaching: a Pile-On page, no refused rows, "behind you" (UI, 2026-12-18)

First-five-minutes items 2 and 7. **Everything is behind `pile_on_teaching`, off**: with it off, and in every mode but Pile-On, nothing changes. The words are drafted in `docs/ui/pile-on-teaching.md` for Narrative and Legal; none is shown until they have read it and the EP turns the switch on.

**Cut on main after `first-five-small` landed** (c82eb9f68); it uses `UiData.name_mode`.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `pile-on-teaching.patch` | 0ad4d05c1bdc | UI's: `ui/data/mode_pages.json` (new), `ui/core/ui_data.gd`, `ui_event_hub.gd`, `ui/widgets/ui_howto.gd`, `ui_hints.gd`, `ui/data/features.json`, `terms.json`, the pseudo twins, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md` (section 99), `docs/ui/pile-on-teaching.md` |
| `grant-tools-mode-pages-schema.patch` | 80341a870f5a | **Tools':** `tools/schemas/ui-mode-pages.schema.json` (new), its row in `tools/schemas/map.json`, and three invalid cases in `tools/fixtures/cases.json` (the validator wants at least three per schema). Land with or before the first patch |

## What changes (switch on)
- **A Pile-On's first run:** the How to play card opens on a Pile-On page (seven lines, Narrative's wording), then Controls; two presses reach the end. The full How to play lists the page first. Any other mode: the card is as today.
- **Controls page and legend:** no Action (the grab, A: `horde_grab`) and no Beam line in a Pile-On. Controls' list, 2026-12-18: the sim refuses exactly three presses, the beam with the energy family held, the right stick's beam (`horde_sig`) and the grab; **Big blow (B) is the heavy blow and stays** on the page and in the legend. The legend's own beam wording while Energy is held is not a row of this list and is not removed (open for Controls).
- **"Behind you. Dodge or guard."** in the legend's teaching row (Dodge and Guard lit) for the first three warned swings from behind per seat per run (the sim's `horde_wind`, source "behind", text P1 or P2). Never for the computer's seat.

## Open before the switch goes on
- Narrative and Legal read the page and the line (`docs/ui/pile-on-teaching.md`).
- The page's fourth line names the plate's words WEARING DOWN and NEARLY BEATEN, which Game Design ruled (rulings 12-18 section 8) and which the plate does not show yet: the plate waits for Encounter's exact stage read. Keep the switch off until the plate has them.
- Controls has given the refused list (above); whether the legend's beam wording under Energy should go too is open.

## Checks
CHECKS

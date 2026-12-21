# Parked: your aura, before hosting or joining

UI & UX, 2026-12-20, on the EP's brief from Orb's LAN playtest, with the stand-in's `aura-before-a-match-lessons.md`. **Re-cut** with Narrative's words as Legal cleared them (RL-431, RL-432) and wired to VFX's preview. It applies on main on its own (1b9461948). The page: `docs/ui/aura-step.md` (in the patch).

## The patches (`git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR)

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `aura-step.patch` | UI | `ui/core/ui_aura.gd` (new, with its `.uid`), the network screens, the switch `aura_pick` (off), words, checks, pseudo-locale, the page | 404ce7da92a9 |
| `grant-trial-row.patch` | **Tools** (`trial-switches.json`), **Netcode** (`trial.gd` NOT_SIM) | the row `aura_pick` for Orb's build. **Lands only with VFX's drawing and Netcode's hello** | 3865bf31b1ec |

## What the player sees

A third button beside Host and Join, "Your aura: …", with a picture of it. Its card: five pattern tiles, six color swatches, eight numbered saved slots, Random (lit first), Undo, Save this look, Done. Host and Join still go straight on.

## The picture: VFX's preview

The card and the small panel use `VfxAuraPreview` (`render/vfx/look/aura_preview.gd`) when the build has it, found by path, so this park lands without it and picks it up when VFX's parks land (`find-maker`, then `aura-choice`; both apply on main). Seen on a web export with both applied: it fits the card, and the Rainbow swatch reads pink, cyan and yellow.

**The line under it, for Legal.** With VFX's preview: "In a fight your aura shows when you charge or attack." (the cleared line less its first two words, since it is no longer rough). Without it, the sketch keeps "Rough preview. In a fight your aura shows when you charge or attack."

## Gates

| Gate | Result |
| :--- | :--- |
| `ui/tools/hud_check.gd` (main's render files) | 9,262 checks, 0 failed |
| `ui/tools/frame_cost_check.gd` | 14 checks, 0 failed |
| The aura rules with VFX's two parks applied | 20 checks, 0 failed |
| `node tools/validate.js` | 0 errors |
| Data job (41 steps) | same as main (`runs/`) |

Not run: the whole `hud_check` with VFX's parks, Orb's state, a real pad or finger, a real network link.

## For Netcode, VFX and Rendering

- **Netcode:** send `hud.aura_of(0)`; run what arrives through `UiAura.clean()` (the same as `VfxAuraChoice.clean()`). Not in the sim, not in a hash.
- **Rendering:** `VfxLookProfile.wear(slot, pattern, colour)` for both players at match start. The HUD also emits `aura_changed`.
- **Before a copy goes to anyone outside:** VFX's flash reading of the mixes (RL-431).

## Words

Narrative's (`docs/narrative/aura-card-words.md`), cleared (RL-431, RL-432). `aura_pick` stays off until a fight draws the chosen look and QA has checked the line.

## Left out of this first cut

"Change more" (layers, sliders, Mutate), names, a bigger Random button, slots for a second player on one PC. No pictures are in this park: they show a figure.

## Netcode's card words

`grant-netcode-cards-after-aura.patch` is Netcode's `big-planet-link/grant-ui-cards.patch` rebased to apply after `aura-step.patch` (theirs does not). Same lines, plus `reset()` clearing the two new percentages.

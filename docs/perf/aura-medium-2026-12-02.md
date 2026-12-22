# The aura at Medium, main against VFX's aura-medium (L13)

Performance and Platform, 2026-12-02, in the EP's quiet window. Main 63c83c91 against main + `docs/vfx/pending/aura-medium/apply.patch` (0bc9b100: no jitter at Medium). Built-in graphics, 1280x720 web, Medium, **Reduce flashing on** (the shipped default), the clash scene, one fighter wearing a look. 10 of 10 runs valid. Records: `runs/63c83c91/aura-medium/`.

## Answer

**One aura reads within the budget at Medium both on main and with the patch.** The patch helps the sparks look only.

Added to a held picture by one aura, mean (two rounds; look off reads 12.59 ms):

| Look | Main | With aura-medium | Saved |
| :-- | --: | --: | --: |
| blue_jump_sparks | +0.42 ms | **+0.18 ms** | 0.24 |
| black_plasma_waves | +0.35 ms | +0.33 ms | none (0.02) |

- **Budget** (Look Profile spec, section 6): 1.0 ms added at the middle. It also has to hold the beam and any blast; **they were not on screen with the aura.**
- **The slow end (95th) can't be judged:** the two look-off readings differ by 1.6 ms (13.5 and 15.1), more than the 1.5 allowed.
- One extra draw call (226 against 225); the look's script is 0.05 to 0.06 ms a frame, unchanged.
- **The look change is VFX's and Orb's to judge** (ADR 0010). Whether 0.24 ms on one look is worth it is not a performance call at this margin.

## Limits

- The two heavy looks only, one wearer, one PC, the web build. Not the other two looks, High or Low.
- A held picture (one frozen tick drawn 360 times with sync off), as in November. The November figures had Reduce flashing off, so they don't compare one to one.
- The next-jobs line asks for the reading "with the aura trial on": this used the page's look word on one fighter, not the trial build's own setup.

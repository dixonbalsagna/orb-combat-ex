# roof-seen (Camera, 2026-12-11): the 12-tick seen window in the --roof read

Game Design's ruling §8(c): a roof contact counts as seen if it is inside the picture on the contact tick or within the next 12 ticks. The line stays at 90%.

**The patch** changes `render/camera/tests/pile_calm_check.gd` only, and **applies on top of `docs/camera/pending/roof-look/`**, which stays frozen. Apply roof-look first, then this.
- `SEEN_TICKS` = 12.
- A contact outside the picture on its tick is watched for 12 more ticks, at its own point: the body's x at contact, the hit height and the house's face depth.
- The `--roof` row is now judged on seen. The summary line prints both the on-tick count and the seen count, and a contact line says how many ticks later it was seen.

## The read (`--roof --roof-wide`: 22 runs, 41 roof sends, 28 contacts; roof and packland on in memory; the cap and the lean aren't built yet)

| | On the contact tick | Seen within 12 ticks |
| :--- | ---: | ---: |
| Calm camera with the roof look | 9 (32%) | **9 (32%)** |
| Calm camera, no look (main's rig) | 1 (4%) | 1 (4%) |
| With the look, contacts inside GD's cap (at most 10 bh below and aside) | 9 of 10 | **9 of 10 (90%)** |
| With the look, contacts beyond the cap | 0 of 18 | 0 of 18 |

**The window adds nothing today.**
- With the look on, a miss is one the look couldn't reach: the player is already at the keep box's top edge (0.12) through the hold, so the picture can't go lower.
- Checked on the near miss (seed 1004, 6.2 bh aside and 10.0 bh below) with a 60-tick probe: the point sits at 1.07 of the height for the half-second hold, then falls away as the view eases back.
- Without the look, the picture doesn't move toward the contact at all.

**The cap's projection is only an estimate.** With the cap, the 18 deeper sends become other sends: nearer roofs, or no roof. The joint read (cap, lean and look together) is the real number. Inside the cap the sample is 10 contacts, right at the line.

## Checks

- `pile_calm_check` (default, as CI runs it), on 0d11afa38 + roof-look + this: **41 passed**.
- The window's code was proved live by a probe copy that printed the watched point each tick. That copy is not part of the patch.

## Apply (after roof-look)

    git -c core.autocrlf=false apply docs/camera/pending/roof-seen/roof-seen.patch

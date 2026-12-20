# pile-charge: the charged strike on the body in Pile-On

EP ask, 2026-12-20, on Encounter's charge (3ce1cd569). Design and check: `docs/animation/pile-charge.md` (in the tree, not in the patch).

`pile-charge.patch` applies on 3ce1cd569 (`git apply`, no grant needed): `render/anim/anim_fighter.gd`, `render/anim/render_anim.gd`, `render/anim/tools/anim_check.gd`. No data changes. Behind `charge.enabled` (the cue is never sent with it off); `--no-pile-charge` is the before.

It applies with `juggle-on-rows.patch` in either order.

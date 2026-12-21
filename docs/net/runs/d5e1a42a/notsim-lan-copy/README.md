# notsim-lan-copy: Netcode's one NOT_SIM line for the LAN co-op batch (Netcode, 2026-12-21)

For the EP's single landing of the online and controls chain (Orb's LAN co-op copy; the list is in Netcode's scratch, `chain/order.txt`).

Several patches in that batch each add a word to `NetTrial.NOT_SIM` in `net/tools/trial.gd`. They rewrite the same line, so only one could land. This one cut adds all three. It goes last in the batch, in place of:
- Rendering's `docs/rendering/pending/collapse/grant-netcode.patch`, and Netcode's `collapse-line`: `"building_collapse"` after `"crater_bands"`, with its comment;
- UI's `docs/ui/pending/aura-step/grant-trial-row.patch`'s `trial.gd` part (the batch applies that grant with `--exclude=net/tools/trial.gd`): `"aura_pick"`;
- Netcode's `partner-inset-line`: `"partner_inset"`. It does nothing until Tools' partner-inset row lands, and then that row needs no Netcode line.

| Patch | sha1 | File |
| :--- | :--- | :--- |
| `notsim-lan-copy.patch` | `f64cbe5058def7a47293b59503fbacbb0552123e` | `net/tools/trial.gd`: the three words and their three comment lines |

**Why each is not the sim:**
- **The collapse** is drawn by `render/` alone, from the sim's own event.
- **The aura** is a UI choice carried in the hello (`NetHandshake` aura), drawn by VFX, never hashed.
- **The inset** is drawn by `render/` from Netcode's confirmed moments, which nothing hashes.

So two PCs that differ in them play the same match, and the trial needn't turn them on for the net checks.

**Checked:**
- It applies last on main 2fd696494 with the other 64 patches of the batch (65 of 65, 0 failed), and the data job passes 48/48. That includes `trial-switches --check` with the `aura_pick` row.
- 0 CR bytes, counted with node.

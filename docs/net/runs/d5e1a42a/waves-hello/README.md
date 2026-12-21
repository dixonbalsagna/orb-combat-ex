# waves-hello: the host's wave count over the network (rulings-2026-12-20 section 4)

Game Design's ruling: the host sets the waves (setup key `"waves"`, a whole number 1 to 12, default 6; UI's Waves row writes it, Encounter's slice C reads it in horde.gd). The joining player sees it before the match, and it is part of the match's setup, sent at the hello and in the hash. Netcode's part is small, because the hello's offer already carries the host's whole setup and the match key already holds it:

- **NetOffer.check** refuses an offer whose `"waves"` is not a whole number from 1 to 12 (a float like 6.0 counts as whole, as the seed's check does), before anything is built: the joiner's card says "files", the log says "the waves". `"waves"` joins the setup keys the log may name.
- **NetLan._matchInfo** adds `"waves"` to what the joiner's warning card gets, when the host set one.
- **Checks.** lan_cards_check: a joiner builds a host's 3 waves, its warning card has the 3, and both match keys hold `"waves":3`; an offer of 99 is refused. lan_check's hostile offers gain 0, 13, 2.5 and "6" (each refused as "the waves"), and 1, 12 and 6.0 pass.

A mismatched pair can't start: the joiner builds from the host's setup, and the match keys are compared as before. Nothing in the sim changes; the count reaches the sim hash through Encounter's read.

## Landing order

On main **after** `docs/net/pending/aura-hello/aura-hello.patch` (and so after UI's aura-step and big-planet-link). It touches `net/lan.gd` and `net/tools/lan_cards_check.gd` next to the aura's lines. It does not need UI's Waves row or Encounter's slice C to land: with no `"waves"` in a setup, nothing changes.

| File | sha1 | Owner | What |
|---|---|---|---|
| `waves-hello.patch` | `871a5b0cd7972690a85521401def471e8f03d3a1` | Netcode | `net/offer.gd`, `net/lan.gd`, `net/tools/lan_cards_check.gd`, `net/tools/lan_check.gd` |

## Results

Run on main f75599b43 + UI's aura-step + big-planet-link + aura-hello + this park, one headless Godot at a time, below normal priority. Records in `docs/net/runs/f75599b4/waves-hello/`.

| Run | Data | Result |
|---|---|---|
| `lan_cards_check` | main | 0 failed; both waves rows ok (3 waves built, shown and keyed; 99 refused as "the waves") |
| `lan_cards_check --negative-control` | main | PASS |
| `lan_cards_check` | Orb's state (`tools/orb-state.mjs`) | 0 failed; both waves rows ok |
| `lan_check --ticks=1200` | main | 0 failed; 14 hostile offers refused (the four wave counts among them) |
| CI data job, node steps | main | 48 of 48 ok (the tree held this park and aura-hello) |

The chain (UI's aura-step, big-planet-link, aura-hello, this) also applies on main cae626ba3. 0 CRLF.

## For others (through the EP)

- **UI:** the joiner's warning card gets `match_info.waves` when the host set one; showing it is UI's line (and Legal's, if it is new words).
- **Encounter / Tools:** once slice C reads `"waves"`, a short Pile-On rollback trial (`waves: 1`) may be worth a NetTrial setup; Netcode will cut it then.

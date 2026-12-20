# The juggle's ceiling (Pile-On)

Encounter, 20 December: Game Design's `docs/design/rulings-2026-12-20.md` §2, "A juggle doesn't lift the fight" (from Camera's read: juggles carried the fight high, and only 35 of 123 slams landed in the picture). It applies after the charge park (`docs/director/pending/np-c-charge/`). Everything is behind slice B's switch (`juggle.enabled`), off on main and in Orb's state, so with it off nothing changes.

## What it does (`sim/director/horde.gd`)

- **Each broken body has a ceiling:** `juggle.ceilingBh` (1 bh, Combat's first value) above where it broke, or where it last touched the ground. The base moves at each landing: a plain landing, the first landing's bounce, or the lie before a ground hop.
- **A catch made at or over the ceiling keeps its speed and goes level along its line.** An up strike does too. Under the ceiling, sends rise as before. The slam, the pop and the break's own send are unchanged: a break's send starts at the base, and a slam goes down.
- **The fighters have no ceiling.** It's read only for broken pack bodies.

The rule is judged at the send, as GD wrote it ("sends rise only while it's under its ceiling"), and as Combat confirmed. A plain send made just under the ceiling tops out about 1.45 bh over the base, and a heavy up strike about 2.6 bh, around a standing fighter's head height. In the seeded runs no juggled body rose more than 1.18 bh over its base.

## The patches

Apply in this order, after the charge park:

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-juggle-ceiling.patch` | `sim/director/horde.gd`; `sim/director/tools/horde_check.gd` (T45) | Encounter's |
| `grant-horde-data.patch` | `data/fight/horde.json`: `juggle.ceilingBh` 1, and a sentence in `_juggle` | Encounter's file in practice; the number is Combat's |
| `grant-tools-horde-schema.patch` | `tools/schemas/fight-horde.schema.json`: `ceilingBh` in the `juggle` block | **Tools' (a grant)** |

## The rows (horde_check T45)

- **Staged,** on a body broken 12 bh up (its ceiling 75 units over its base): under the ceiling a plain catch rises (vy 197.4). 1.5 bh over it, a plain catch goes level at its whole speed (210.2), and so does an up strike (193.8).
- **QA's read** ("sends that rise above the ceiling, 0"), on two seeded two-seat runs with the juggle on (T41's pad):
  - seed 5: 110 catches, 1 made at or over the ceiling, none rising; the highest a juggled body rose over its base was 1.18 bh.
  - seed 9: 117 catches, none at or over it; the highest was 1.15 bh.
- T39 to T44 still pass.

## Gates

Gated on c92e01b45 (f0c230c2f with the slam-honesty and charge parks) with these three. On today's main, 349281e6c (the slam park landed, and Simulation's juggle change), the charge's three and these apply clean in order and give the gated files byte for byte.
- `git apply`: clean. 0 CR bytes. No leaked paths.
- **The switch off changes nothing.** The same 12 AI matches as the charge park's: every gameplay hash matches clean main, line for line, on main's data and in Orb's state, with no script errors.
- horde_check `--only=t39,t40,t41,t43,t44,t45`: 22 checks, 0 failed on main's data; 23, 0 failed in Orb's state (`--trial`). The same on today's main, with Simulation's juggle change: 22, and 23, 0 failed.
- The full horde_check: 442 checks, 0 failed on main's data; 444, 0 failed in Orb's state.
- The data job: 43 steps, 0 failed (and on today's main).

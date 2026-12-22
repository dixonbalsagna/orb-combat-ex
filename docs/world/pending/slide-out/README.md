# A fast body slides out (parked switched off)

World, 22 December 2026, on the Executive Producer's ask. Combat traced every dead stop to the third contact as the body lands (`contact.gd`, `forceTumble`): the 0.3 s tail then ran at any speed. It applies to main with or without the trench parks.

**The switch:** `data/biomes/contact.json` `tumble.endBelow`. **0 (main): off, exactly as before.** 900 (Orb's state): past the journey's caps a fast body skids on, unable to leave the ground or bounce, and the 0.3 s tail starts only under 900 u/s. The tumble's 1.2 s limit waits the same way. A wall, a slam, a building or water still stop it at once. The bound: 3 s past the journey's 4 s (`tumble.holdSeconds`).

**The files**
- `slide-out.patch`: the code, the switch (off), its schema, its check and its doc.
- `grant-tools-fixture.patch` (Tools' file): the self-test's copy of `contact.json` needs the two new keys.
- `grant-netcode-trial.patch` (Netcode's file, `net/tools/trial.gd`): wanted in the same push as the row below, or `trial-switches.mjs --check` fails.

**The Orb-state row** (`tools/trial-switches.json`, the Executive Producer's to add)

```json
{"id": "slide_out", "what": "A body still moving fast when its bounces run out slides on and slows down instead of stopping dead.", "owner": "World (docs/world/ground-contact.md, A fast body slides out)", "file": "data/biomes/contact.json", "path": ["tumble", "endBelow"], "from": 0, "to": 900}
```

**The check:** `sim/world/tools/slide_out_check.gd`, listed in `tools/world-checks.json`. It runs both ways whatever the data says (at 900, and off), with the trench off and on where the trench is there. Negative control: `-- --negative-control`.

**When 900 goes on in main:** goldens move (6 of the golden matches and the planet match, which then needs a new seed) and are re-blessed once with the other rows.

**Not changed by it:** today's skid can catch on its own furrow ([ground-contact.md](../../ground-contact.md), "Known fault of today's trench").

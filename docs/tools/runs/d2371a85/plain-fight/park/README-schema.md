# plain_fight's schema; the schemas park re-cut (Tools, 2026-12-18)

The EP's word: Orb's rule is **switched off, not deleted**, so location.json, relief, byPersonality, walk.ai's hero and villain shares, `stats.care` and `branches.witness.care` all STAY in data and schemas. **The removal half is retired:** `docs/tools/pending/city-ai-lint/schemas.patch` is dead; do not commit it (the EP can delete that folder; its lint.patch landed).

## `schema.patch` (item 1; on d2371a85c, `git apply --check` clean, 0 CR bytes; frozen until committed)
- `tools/schemas/director-plain-fight.schema.json`: `data/director/plain_fight.json` has `enabled` (boolean) and `schema` (`"director.plain_fight/1"`), both required; keys starting with an underscore are comments; nothing else.
- `tools/schemas/map.json`: the row.
- `tools/fixtures/virtual/data/director/plain_fight.json` (`enabled: false`) and 7 self-test cases (valid when on, `enabled` and `schema` required, `enabled` type, unknown key, a note key ok, the version const).
- Checked: `validate.js --self-test` 10626 of 10626; `validate.js` 0 errors with a file `{"schema": "director.plain_fight/1", "enabled": false}`.
- **One catch for Encounter: the validator requires every data file's schema to carry a version field**, so `plain_fight.json` must be `{"schema": "director.plain_fight/1", "enabled": false}`, not the bare `{"enabled": false}` quoted. A bare file fails with `missing required property "schema"`. If Encounter's park has more keys, or another version string, its schema replaces this one. This lands before or with the data file (a data file with no schema row only warns).

## Items 2 and 3: nothing to cut yet
- **`forms.json` `guardFill`** (GD section 6): no park or data has the key on main or in a pending folder, so no schema is cut; send it when Combat's park exists.
- **walk.ai's value for plain_fight** (the lean off): same, waiting for Encounter's key.

## Item 4: already parked
`docs/tools/pending/plain-fight-lint/`: the trial row `plain_fight`, its `trial.gd` match arm (assumes `DirPlainFight.setForce(v)`; needs the EP's grant) and the lint that reads `DirPlainFight.on()` guards (`if not sw:`, the else of `if sw:`, `if sw: return`, a ternary, a local name; anything else takes the `# city-ai:` comment).

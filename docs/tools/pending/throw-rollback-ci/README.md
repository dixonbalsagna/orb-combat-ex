# throw-rollback-ci: Netcode's rollback check of the throw, in the short network job (Tools, 2026-12-22)

Patch: `throw-rollback-ci.patch` (sha1 c7c9bff5c16f), only `ci.yml`. **It replaces** `docs/net/pending/throw-rollback/grant-tools-ci.patch` (a73b41b35beb) and lands with Netcode's `throw-rollback.patch`.

Netcode's four lines unchanged, in `net-7` (3.8 to 5.3 min, budget 30) and not in `godot-roll-render-c` (up to 19.5, which also takes the throw's own check in `ground-throw-ci`; both patches added at the same spot and the second would not apply). Both jobs run main's data.

Checked: the three workflow lints and budgets; applies on 0783d710b, and on proof/next (9fd936e93) beside `ground-throw-ci`.

(Netcode's README has its two sha1s the wrong way round: 2c31a2676b73 is `throw-rollback.patch`, the CI patch is a73b41b35beb.)

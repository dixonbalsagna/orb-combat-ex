# Narration tripwire (Tools, 2026-12-18)

The EP's brief, Accessibility's suggestion for Legal RL-410 condition (d): a step in CI's data job that fails if `tts_speak`, or any `accessibility_*` call or property, appears in `ui/`, `render/` or `audio/`. The failure message names the rule: narration on the setup page must speak the flashing notice in full first and hold "I understand, start" until it finishes.

`git apply docs/tools/pending/narration-tripwire/narration-tripwire.patch` (checked against main at d49cdce97, 0 CR bytes). It adds:

- `tools/lint-narration.mjs` (the check; `--list`, `--json`), `tools/lint-narration-selftest.mjs` (25 checks), `tools/narration-tripwire.json` (the allow list, empty), `docs/tools/narration-tripwire.md`.
- Two steps in `ci.yml`'s `data` job after the city-AI lint (self-test, check). No new job, so `deploy.needs` is unchanged.

Run on the shared tree today: no hit in 526 files of `ui/`, `render/`, `audio/` (a planted `tts_speak` in `ui/` fails with exit 1 and prints the rule). Also green with it applied: `validate.js --self-test` 10626/10626, ci-budgets, check-scripts-table, check-workflows, check-workflow-paths, check-workflow-shell.

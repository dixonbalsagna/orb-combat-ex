# CI fix: the virtual ai.json gets grabCharge.holdCount (Tools, 2026-12-17)

Cause: hold-count's grant made `grabCharge.holdCount` required in `tools/schemas/director-ai.schema.json`; the validator self-test reads `tools/fixtures/virtual/data/director/ai.json`, which had none, so "the unmutated data has no errors" and `director-ai-grabcharge-sees-missing` failed (2 rows). Plain `validate.js` reads the real file, so it passed.

Fix (one line, `tools/fixtures/virtual/data/director/ai.json`): add `holdCount` (the real file's easy window, medium since, hard since) and bring `holdOther.medium` to the real file's [0.67, 0.33, 0], the only other drift in `grabCharge`.

Checked on 3f1aaf8d2: `node tools/validate.js --self-test` 10609 of 10609 (was 2 failed); `node tools/validate.js` 0 errors; patch applies on the shared tree, 0 CR bytes. Apply: `git apply docs/tools/pending/virtual-ai-holdcount/virtual-ai-holdcount.patch`. Frozen until the EP commits it.

Lesson taken: a grant that adds a required key also updates the virtual fixture (tools/fixtures/virtual/data/...) and I run `validate.js --self-test`, not only `validate.js`.

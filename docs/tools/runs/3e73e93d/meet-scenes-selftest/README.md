# meet-scenes-selftest: goes in the same commit as VFX's meet-scenes (Tools, 2026-12-21)

`meet-scenes` adds seven posed scenes to `AI_SLOTS` in `flash_worst.gd`. The flash self-test compares that table with Rendering's `flash_capture.gd`, so CI's flash self-tests would go red (1 of 105). This patch leaves the posed scenes out of the comparison. It applies with or without `meet-scenes`.

Checked: flash self-test 105 ok both with and without VFX's two patches.

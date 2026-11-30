Stream-carve review (Encounter, 2026-11-30). sc0: main b612d92a + the five trial switches (beam_trial on, beam_segments off). sc1: sc0 + stream-carve.patch 9c8c29a6 + grant-encounter-stream-carve.patch 5bdf5e32.
ident_*: zz_carve_ident.gd (scratch probe, copied here as .txt): computer against computer at Medium, seeds 1001-1004, 300 s each, the gameplay hash every 300 ticks; identical on both trees (277 lines).
beam_trial_*: beam_trial_check --ci rows; identical on both trees (31 rows; the one FAIL is the switch-off row, expected with the switches on).

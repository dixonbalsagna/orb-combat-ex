# The check and test scripts (A-CODE-04; written by `node tools/check-scripts-table.mjs --write`, 2026-12-16)

366 scripts (`*_check.gd`, `*check.gd`, `*_test.gd` outside docs/). **334 run in CI**, 21 more run in the landing gate only, 11 are deliberately not run (reason given), **0 unreviewed** (their owners have not said yet; the number may only go down: `unreviewedMax` in tools/check-scripts.json).

| Folder | Scripts | CI | Gate only | Not run | Unreviewed |
| :--- | ---: | ---: | ---: | ---: | ---: |
| audio/tools | 21 | 20 | 0 | 1 | 0 |
| net/tools | 13 | 13 | 0 | 0 | 0 |
| render/anim/tools | 5 | 4 | 0 | 1 | 0 |
| render/camera/tests | 21 | 21 | 0 | 0 | 0 |
| render/tools | 32 | 12 | 20 | 0 | 0 |
| render/vfx/tools | 2 | 2 | 0 | 0 | 0 |
| sim/core/tools | 27 | 27 | 0 | 0 | 0 |
| sim/director/tools | 63 | 54 | 1 | 8 | 0 |
| sim/input/test | 53 | 53 | 0 | 0 | 0 |
| sim/world/tools | 117 | 117 | 0 | 0 | 0 |
| tools/flash | 1 | 0 | 0 | 1 | 0 |
| tools/l10n | 1 | 1 | 0 | 0 | 0 |
| tools/userdata | 1 | 1 | 0 | 0 | 0 |
| ui/tools | 9 | 9 | 0 | 0 | 0 |

## Every script

| Script | Status | Reason |
| :--- | :--- | :--- |
| audio/tools/babble_check.gd | CI |  |
| audio/tools/beam_sound_check.gd | CI |  |
| audio/tools/beat_check.gd | CI |  |
| audio/tools/brawl_check.gd | CI |  |
| audio/tools/carry_check.gd | CI |  |
| audio/tools/chunk_check.gd | CI |  |
| audio/tools/coop_check.gd | CI |  |
| audio/tools/horde_sound_check.gd | CI |  |
| audio/tools/host_check.gd | CI |  |
| audio/tools/moments_check.gd | CI |  |
| audio/tools/scene_check.gd | CI |  |
| audio/tools/score_check.gd | CI |  |
| audio/tools/sets_check.gd | CI |  |
| audio/tools/snap_check.gd | CI |  |
| audio/tools/status_check.gd | CI |  |
| audio/tools/tone_check.gd | CI |  |
| audio/tools/tug_check.gd | CI |  |
| audio/tools/warm_async_check.gd | NOT RUN | Audio's answer (2026-11-14): its timing rows fail under load, so a shared runner would give false failures; run by hand on a quiet machine when the warm-up changes. |
| audio/tools/warm_check.gd | CI |  |
| audio/tools/web_policy_check.gd | CI |  |
| audio/tools/world_check.gd | CI |  |
| net/tools/addr_check.gd | CI |  |
| net/tools/delay_check.gd | CI + gate |  |
| net/tools/desync_check.gd | CI + gate |  |
| net/tools/discovery_check.gd | CI |  |
| net/tools/enet_check.gd | CI |  |
| net/tools/lan_cards_check.gd | CI |  |
| net/tools/lan_check.gd | CI |  |
| net/tools/rollback_check.gd | CI + gate |  |
| net/tools/spectator_check.gd | CI + gate |  |
| net/tools/swing_check.gd | CI |  |
| net/tools/transport_check.gd | CI + gate |  |
| net/tools/two_pc_check.gd | CI |  |
| net/tools/word_check.gd | CI |  |
| render/anim/tools/anim_check.gd | CI + gate |  |
| render/anim/tools/bake_check.gd | CI |  |
| render/anim/tools/capsule_check.gd | CI |  |
| render/anim/tools/socket_check.gd | CI |  |
| render/anim/tools/water_tile_check.gd | NOT RUN | Animation's (docs/animation/water-tile-check.md, the EP's brief of 2026-11-20): on the GW1b stack its `dry` row fails by itself (4 of 161 places up to 31.9 units from the drawn ground) and its `lake` and `shore` rows are findings of World's open lake and shore faults (GW2), so a CI line would be red from the first run. Run by hand with --strict; wire it when Animation and World have cleared the dry row (Tools, 2026-11-21). |
| render/camera/tests/chase_rush_check.gd | CI |  |
| render/camera/tests/cross_ko_check.gd | CI |  |
| render/camera/tests/cut_register_check.gd | CI |  |
| render/camera/tests/flight_shots_check.gd | CI |  |
| render/camera/tests/launch_shots_check.gd | CI |  |
| render/camera/tests/own_pane_check.gd | CI |  |
| render/camera/tests/peak_retry_check.gd | CI |  |
| render/camera/tests/peak_shot_check.gd | CI |  |
| render/camera/tests/pile_calm_check.gd | CI |  |
| render/camera/tests/reduced_pan_cap_check.gd | CI |  |
| render/camera/tests/reset_frame_check.gd | CI |  |
| render/camera/tests/split_share_check.gd | CI |  |
| render/camera/tests/split_vision_check.gd | CI |  |
| render/camera/tests/struggle_far_check.gd | CI |  |
| render/camera/tests/struggle_view_check.gd | CI |  |
| render/camera/tests/swing_fight_check.gd | CI |  |
| render/camera/tests/swing_places_check.gd | CI |  |
| render/camera/tests/swing_read_check.gd | CI |  |
| render/camera/tests/swing_real_check.gd | CI |  |
| render/camera/tests/swing_shot_check.gd | CI |  |
| render/camera/tests/target_frame_check.gd | CI |  |
| render/tools/after_check.gd | GATE |  |
| render/tools/cover_water_check.gd | CI |  |
| render/tools/crater_still_check.gd | CI |  |
| render/tools/cue_check.gd | GATE |  |
| render/tools/depth_check.gd | GATE |  |
| render/tools/dev_keys_check.gd | GATE |  |
| render/tools/drawn_check.gd | GATE |  |
| render/tools/drawn_place_check.gd | CI |  |
| render/tools/feet_check.gd | GATE |  |
| render/tools/flash_check.gd | GATE |  |
| render/tools/flash_reg_check.gd | GATE |  |
| render/tools/flight_check.gd | GATE |  |
| render/tools/fore_line_check.gd | CI + gate |  |
| render/tools/ground_check.gd | GATE |  |
| render/tools/ground_link_check.gd | GATE |  |
| render/tools/horde_draw_check.gd | GATE |  |
| render/tools/hud_words_check.gd | GATE |  |
| render/tools/lake_water_check.gd | CI |  |
| render/tools/lane_check.gd | GATE |  |
| render/tools/match_recorder_check.gd | CI |  |
| render/tools/open_check.gd | GATE |  |
| render/tools/outline_check.gd | CI |  |
| render/tools/pane_check.gd | GATE |  |
| render/tools/patch_check.gd | GATE |  |
| render/tools/props_check.gd | CI + gate |  |
| render/tools/rebake_reach_check.gd | CI + gate |  |
| render/tools/shadow_share_check.gd | CI + gate |  |
| render/tools/shape_check.gd | GATE |  |
| render/tools/sky_check.gd | GATE |  |
| render/tools/stage_check.gd | GATE |  |
| render/tools/sweep_check.gd | CI + gate |  |
| render/tools/tile_check.gd | CI |  |
| render/vfx/tools/effects_check.gd | CI |  |
| render/vfx/tools/hash_check.gd | CI |  |
| sim/core/tools/ballistic_check.gd | CI |  |
| sim/core/tools/beam_segments_check.gd | CI |  |
| sim/core/tools/box_turn_check.gd | CI |  |
| sim/core/tools/brink_act_check.gd | CI |  |
| sim/core/tools/ceil_check.gd | CI |  |
| sim/core/tools/cross_check.gd | CI |  |
| sim/core/tools/cross_end_check.gd | CI |  |
| sim/core/tools/cross_rules_check.gd | CI |  |
| sim/core/tools/fall_flight_check.gd | CI |  |
| sim/core/tools/field_static_check.gd | CI |  |
| sim/core/tools/fights_check.gd | CI |  |
| sim/core/tools/flee_check.gd | CI |  |
| sim/core/tools/fork_check.gd | CI |  |
| sim/core/tools/frame_check.gd | CI |  |
| sim/core/tools/horde_body_check.gd | CI |  |
| sim/core/tools/horde_build_check.gd | CI |  |
| sim/core/tools/kick_check.gd | CI |  |
| sim/core/tools/launch_tier_check.gd | CI |  |
| sim/core/tools/loop_check.gd | CI |  |
| sim/core/tools/memo_check.gd | CI |  |
| sim/core/tools/places_check.gd | CI |  |
| sim/core/tools/power_check.gd | CI |  |
| sim/core/tools/rec_check.gd | CI |  |
| sim/core/tools/replay_xproc_check.gd | CI + gate |  |
| sim/core/tools/size_host_check.gd | CI |  |
| sim/core/tools/two_states_check.gd | CI + gate |  |
| sim/core/tools/well_check.gd | CI |  |
| sim/director/tools/a_press_check.gd | CI |  |
| sim/director/tools/ai_inputs_check.gd | NOT RUN | Encounter's (X-17 for A2, 2026-12-01; the EP): a candidate-day check, taken by hand on the candidate's export with the candidate's data (about 4.5 minutes plus the import), not a CI line. It reads that the computer uses only inputs a player has; its last line is the verdict. |
| sim/director/tools/aim_throw_check.gd | CI |  |
| sim/director/tools/arc_check.gd | CI |  |
| sim/director/tools/arrive_check.gd | CI |  |
| sim/director/tools/bark_reads_check.gd | CI |  |
| sim/director/tools/beam_ai_check.gd | CI |  |
| sim/director/tools/beam_front_check.gd | CI |  |
| sim/director/tools/beam_move_check.gd | CI |  |
| sim/director/tools/beam_trial_check.gd | CI |  |
| sim/director/tools/blur_loop_check.gd | CI |  |
| sim/director/tools/brink_fair_check.gd | CI |  |
| sim/director/tools/carry_round_check.gd | CI |  |
| sim/director/tools/carryon_check.gd | CI |  |
| sim/director/tools/chase_tap_check.gd | CI |  |
| sim/director/tools/city_push_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): tests the computer's lean (launch.json walk.ai) and the turn on impact (swing.json slam), whose switch is off on main and in Orb's full state; run it before the switch is turned on, and delete it with the feature if that is cut. |
| sim/director/tools/driver_check.gd | CI |  |
| sim/director/tools/ending_check.gd | CI |  |
| sim/director/tools/ending_team_check.gd | CI |  |
| sim/director/tools/flee_brink_check.gd | CI |  |
| sim/director/tools/flick_keep_check.gd | CI |  |
| sim/director/tools/flight_strike_check.gd | CI |  |
| sim/director/tools/floorlift_check.gd | CI + gate |  |
| sim/director/tools/full_send_check.gd | CI |  |
| sim/director/tools/grab_charge_check.gd | CI |  |
| sim/director/tools/hold_answer_check.gd | CI |  |
| sim/director/tools/horde_check.gd | CI |  |
| sim/director/tools/horde_lone_check.gd | CI |  |
| sim/director/tools/knock_wall_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): tests a knock-back that aims at a wall (launch.json knockBack.wall) and the town visit (town.visit), whose switch is off on main and in Orb's full state; run it before the switch is turned on, and delete it with the feature if that is cut. |
| sim/director/tools/launch_cone_check.gd | CI |  |
| sim/director/tools/launch_cost_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): too long for CI (its limit is 1,800 s); it proves the launch memos change nothing, so run it when they change. |
| sim/director/tools/launch_cuts_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): tests the launch cuts (launch.json aimCuts), whose switch is off on main and in Orb's full state; run it before the switch is turned on, and delete it with the feature if that is cut. |
| sim/director/tools/loader_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): to retire (30 to 40 minutes); it compares the parity templates with a frozen copy of themselves, and the game plays the dynamic ones. Waits on Combat's answer. |
| sim/director/tools/location_check.gd | CI |  |
| sim/director/tools/match_end_check.gd | CI |  |
| sim/director/tools/morning_fixes_check.gd | CI |  |
| sim/director/tools/neutral_aim_check.gd | CI |  |
| sim/director/tools/outside_check.gd | CI |  |
| sim/director/tools/own_ending_check.gd | CI |  |
| sim/director/tools/pace_check.gd | CI |  |
| sim/director/tools/phrase_check.gd | CI |  |
| sim/director/tools/plane_check.gd | CI |  |
| sim/director/tools/planner_reads_check.gd | CI |  |
| sim/director/tools/press_answers_check.gd | CI |  |
| sim/director/tools/press_decides_check.gd | CI |  |
| sim/director/tools/push_mode_check.gd | CI |  |
| sim/director/tools/reads_check.gd | CI |  |
| sim/director/tools/refusal_reasons_check.gd | CI |  |
| sim/director/tools/relief_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): tests the hero's relief (launch.json relief; it holds Legal's RL-219 conditions, so it stays while the feature does), whose switch is off on main and in Orb's full state; run it before the switch is turned on, and delete it with the feature if that is cut. |
| sim/director/tools/ring_check.gd | CI |  |
| sim/director/tools/shot_dodge_check.gd | CI |  |
| sim/director/tools/sigvariants_check.gd | GATE |  |
| sim/director/tools/snap_rules_check.gd | CI |  |
| sim/director/tools/stance_check.gd | CI |  |
| sim/director/tools/stick_check.gd | CI |  |
| sim/director/tools/stick_lunge_check.gd | CI |  |
| sim/director/tools/stray_beam_check.gd | CI |  |
| sim/director/tools/strike_stages_check.gd | CI |  |
| sim/director/tools/sure_reach_check.gd | CI |  |
| sim/director/tools/swing_landmark_check.gd | CI |  |
| sim/director/tools/swing_legal_check.gd | CI |  |
| sim/director/tools/walk_check.gd | NOT RUN | Encounter's answer (2026-12-12, docs/director/tools/README.md): tests the wall push (launch.json walk), whose switch is off on main and in Orb's full state; run it before the switch is turned on, and delete it with the feature if that is cut. |
| sim/director/tools/wave1_levers_check.gd | CI |  |
| sim/input/test/agency_input_test.gd | CI + gate |  |
| sim/input/test/aim_test.gd | CI + gate |  |
| sim/input/test/b_no_beam_layouts_test.gd | CI + gate |  |
| sim/input/test/b_no_beam_test.gd | CI + gate |  |
| sim/input/test/beam_aim_test.gd | CI + gate |  |
| sim/input/test/beam_trial_rumble_test.gd | CI + gate |  |
| sim/input/test/brake_grapple_test.gd | CI + gate |  |
| sim/input/test/brake_ready_test.gd | CI + gate |  |
| sim/input/test/charge_lost_test.gd | CI + gate |  |
| sim/input/test/charge_test.gd | CI + gate |  |
| sim/input/test/chord_pick_test.gd | CI + gate |  |
| sim/input/test/dash_handover_test.gd | CI + gate |  |
| sim/input/test/dodge_held_test.gd | CI + gate |  |
| sim/input/test/fast_settle_test.gd | CI + gate |  |
| sim/input/test/flight_strike_b_test.gd | CI + gate |  |
| sim/input/test/full_send_haptic_test.gd | CI + gate |  |
| sim/input/test/grab_charge_rumble_test.gd | CI + gate |  |
| sim/input/test/haptics_test.gd | CI + gate |  |
| sim/input/test/hold_toggle_test.gd | CI + gate |  |
| sim/input/test/horde_refusals_test.gd | CI + gate |  |
| sim/input/test/hub_test.gd | CI + gate |  |
| sim/input/test/impact_haptics_test.gd | CI + gate |  |
| sim/input/test/inert_knock_test.gd | CI + gate |  |
| sim/input/test/join_test.gd | CI + gate |  |
| sim/input/test/layout_test.gd | CI + gate |  |
| sim/input/test/left_hand_test.gd | CI + gate |  |
| sim/input/test/mode_test.gd | CI + gate |  |
| sim/input/test/pad_first_press_test.gd | CI + gate |  |
| sim/input/test/pad_return_test.gd | CI + gate |  |
| sim/input/test/params_cache_test.gd | CI + gate |  |
| sim/input/test/press_read_test.gd | CI + gate |  |
| sim/input/test/push_stick_test.gd | CI + gate |  |
| sim/input/test/quick_read_test.gd | CI + gate |  |
| sim/input/test/refusal_cue_test.gd | CI + gate |  |
| sim/input/test/refusals_test.gd | CI + gate |  |
| sim/input/test/remap_test.gd | CI + gate |  |
| sim/input/test/stage_cue_test.gd | CI + gate |  |
| sim/input/test/stage_haptics_test.gd | CI + gate |  |
| sim/input/test/stall_keep_test.gd | CI + gate |  |
| sim/input/test/stance_test.gd | CI + gate |  |
| sim/input/test/stick_feel_test.gd | CI + gate |  |
| sim/input/test/stray_beams_input_test.gd | CI + gate |  |
| sim/input/test/strike_gate_test.gd | CI + gate |  |
| sim/input/test/strike_hub_test.gd | CI + gate |  |
| sim/input/test/strike_read_test.gd | CI + gate |  |
| sim/input/test/struggle_test.gd | CI + gate |  |
| sim/input/test/t1_latency_test.gd | CI + gate |  |
| sim/input/test/take_back_claw_test.gd | CI + gate |  |
| sim/input/test/target_tap_test.gd | CI + gate |  |
| sim/input/test/touch_full_test.gd | CI + gate |  |
| sim/input/test/touch_glue_test.gd | CI + gate |  |
| sim/input/test/touch_test.gd | CI + gate |  |
| sim/input/test/warn_behind_test.gd | CI + gate |  |
| sim/world/tools/after_check.gd | CI |  |
| sim/world/tools/arena_check.gd | CI + gate |  |
| sim/world/tools/b_check.gd | CI + gate |  |
| sim/world/tools/beam_grid_check.gd | CI |  |
| sim/world/tools/blastcheck.gd | CI + gate |  |
| sim/world/tools/blockcheck.gd | CI + gate |  |
| sim/world/tools/box_turn_world_check.gd | CI |  |
| sim/world/tools/brunt_check.gd | CI + gate |  |
| sim/world/tools/burial_check.gd | CI + gate |  |
| sim/world/tools/bury_check.gd | CI |  |
| sim/world/tools/bystanders_check.gd | CI |  |
| sim/world/tools/cache_warm_check.gd | CI |  |
| sim/world/tools/calm_read_check.gd | CI |  |
| sim/world/tools/campaign_check.gd | CI + gate |  |
| sim/world/tools/climate_check.gd | CI + gate |  |
| sim/world/tools/collateral_check.gd | CI + gate |  |
| sim/world/tools/control_check.gd | CI + gate |  |
| sim/world/tools/crater_flatten_check.gd | CI |  |
| sim/world/tools/craters_check.gd | CI |  |
| sim/world/tools/deepencheck.gd | CI + gate |  |
| sim/world/tools/default_gate_check.gd | CI |  |
| sim/world/tools/demostart_check.gd | CI + gate |  |
| sim/world/tools/density_check.gd | CI + gate |  |
| sim/world/tools/depthreads_check.gd | CI + gate |  |
| sim/world/tools/dials_check.gd | CI |  |
| sim/world/tools/directcheck.gd | CI + gate |  |
| sim/world/tools/epoch_check.gd | CI + gate |  |
| sim/world/tools/everywhere_check.gd | CI |  |
| sim/world/tools/far_check.gd | CI + gate |  |
| sim/world/tools/far_people_check.gd | CI |  |
| sim/world/tools/far_streets_check.gd | CI |  |
| sim/world/tools/farmap_check.gd | CI + gate |  |
| sim/world/tools/farsites_check.gd | CI + gate |  |
| sim/world/tools/field_cache_check.gd | CI |  |
| sim/world/tools/field_check.gd | CI |  |
| sim/world/tools/field_crack_check.gd | CI |  |
| sim/world/tools/field_crater_check.gd | CI |  |
| sim/world/tools/field_load_check.gd | CI |  |
| sim/world/tools/field_lot_check.gd | CI |  |
| sim/world/tools/field_plan_check.gd | CI |  |
| sim/world/tools/field_records_check.gd | CI |  |
| sim/world/tools/field_scorch_check.gd | CI |  |
| sim/world/tools/field_subcap_check.gd | CI |  |
| sim/world/tools/field_trench_check.gd | CI |  |
| sim/world/tools/field_water_check.gd | CI |  |
| sim/world/tools/fill_check.gd | CI + gate |  |
| sim/world/tools/fire_check.gd | CI + gate |  |
| sim/world/tools/floor_check.gd | CI + gate |  |
| sim/world/tools/floor_rise_check.gd | CI |  |
| sim/world/tools/gen2_state_check.gd | CI + gate |  |
| sim/world/tools/globe_check.gd | CI |  |
| sim/world/tools/ground_check.gd | CI + gate |  |
| sim/world/tools/ground_props_check.gd | CI |  |
| sim/world/tools/host_check.gd | CI + gate |  |
| sim/world/tools/hover_start_check.gd | CI |  |
| sim/world/tools/interior_check.gd | CI + gate |  |
| sim/world/tools/isect_check.gd | CI + gate |  |
| sim/world/tools/lake_dig_check.gd | CI |  |
| sim/world/tools/lake_first_build_check.gd | CI |  |
| sim/world/tools/lake_places_check.gd | CI |  |
| sim/world/tools/lake_pool_check.gd | CI |  |
| sim/world/tools/lake_shore_check.gd | CI |  |
| sim/world/tools/lakes_check.gd | CI + gate |  |
| sim/world/tools/land_check.gd | CI + gate |  |
| sim/world/tools/landmark_spare_check.gd | CI |  |
| sim/world/tools/landmarks_check.gd | CI |  |
| sim/world/tools/lane_check.gd | CI + gate |  |
| sim/world/tools/lot_reach_check.gd | CI |  |
| sim/world/tools/memory_model_check.gd | CI |  |
| sim/world/tools/meteor_crater_check.gd | CI |  |
| sim/world/tools/minecheck.gd | CI + gate |  |
| sim/world/tools/node_warm_check.gd | CI |  |
| sim/world/tools/noise_check.gd | CI + gate |  |
| sim/world/tools/overlap_check.gd | CI |  |
| sim/world/tools/pack_land_check.gd | CI |  |
| sim/world/tools/places_cache_check.gd | CI |  |
| sim/world/tools/planet_cache_check.gd | CI |  |
| sim/world/tools/planet_check.gd | CI + gate |  |
| sim/world/tools/planet_world_check.gd | CI + gate |  |
| sim/world/tools/planner_cost_rows_check.gd | CI |  |
| sim/world/tools/power_world_check.gd | CI |  |
| sim/world/tools/props_check.gd | CI + gate |  |
| sim/world/tools/props_wet_check.gd | CI + gate |  |
| sim/world/tools/relax_check.gd | CI |  |
| sim/world/tools/relief_cap_check.gd | CI |  |
| sim/world/tools/repeat_check.gd | CI + gate |  |
| sim/world/tools/ringpick_check.gd | CI + gate |  |
| sim/world/tools/rivers_check.gd | CI + gate |  |
| sim/world/tools/roof_send_check.gd | CI |  |
| sim/world/tools/sea_level_check.gd | CI |  |
| sim/world/tools/sea_rules_check.gd | CI + gate |  |
| sim/world/tools/shore_level_check.gd | CI |  |
| sim/world/tools/sites_check.gd | CI + gate |  |
| sim/world/tools/size_check.gd | CI |  |
| sim/world/tools/skate_check.gd | CI + gate |  |
| sim/world/tools/stagecheck.gd | CI + gate |  |
| sim/world/tools/step_check.gd | CI |  |
| sim/world/tools/store_check.gd | CI |  |
| sim/world/tools/store_near_check.gd | CI |  |
| sim/world/tools/store_near_rows_check.gd | CI |  |
| sim/world/tools/street_axis_check.gd | CI |  |
| sim/world/tools/struggle_dir_check.gd | CI |  |
| sim/world/tools/struggle_meet_check.gd | CI |  |
| sim/world/tools/surface_check.gd | CI + gate |  |
| sim/world/tools/surface_follow_check.gd | CI |  |
| sim/world/tools/switchon_check.gd | CI + gate |  |
| sim/world/tools/through_check.gd | CI |  |
| sim/world/tools/tier_ratio_check.gd | CI |  |
| sim/world/tools/touch_clear_check.gd | CI |  |
| sim/world/tools/town_cache_key_check.gd | CI |  |
| sim/world/tools/upper_floor_check.gd | CI |  |
| sim/world/tools/wall_check.gd | CI + gate |  |
| sim/world/tools/wall_hold_check.gd | CI |  |
| sim/world/tools/water_read_check.gd | CI |  |
| sim/world/tools/water_warm_check.gd | CI |  |
| sim/world/tools/world_default_check.gd | CI |  |
| sim/world/tools/wrecks_check.gd | CI + gate |  |
| tools/flash/record_check.gd | NOT RUN | Tools (2026-12-01, match-flash-read): run by tools/flash/match-flash-read.mjs, against a saved match file, inside a scratch copy of that match's build; there is no match to replay in CI, and the driver's own self-test (match-flash-read-selftest.mjs, a CI line) checks how it is read. Run by hand when a saved match is read. |
| tools/l10n/overflow_check.gd | CI |  |
| tools/userdata/userdata_check.gd | CI |  |
| ui/tools/bark_check.gd | CI |  |
| ui/tools/difficulty_check.gd | CI |  |
| ui/tools/frame_cost_check.gd | CI |  |
| ui/tools/hud_check.gd | CI + gate |  |
| ui/tools/load_check.gd | CI |  |
| ui/tools/pseudo_switch_check.gd | CI |  |
| ui/tools/read_ahead_check.gd | CI |  |
| ui/tools/restart_check.gd | CI |  |
| ui/tools/text_size_check.gd | CI |  |

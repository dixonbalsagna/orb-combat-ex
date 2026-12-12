## gapTicks medium 113 to 125, flight on (original setup, same seeds)
| Cell | runs | gap read | run mean (range) | body lost % mean (range) | over 45 (alone) | wave 1 to 8 (s) | two or more in fight % mean / worst | none in the fight % mean / worst | downs | wind-ups a minute | script errors |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 113 mixed alone | 10 | 113 | 7:40 (7:28 to 7:48) | 47 (44 to 50) | 8 of 10 | 35 38 42 45 49 56 58 67 | 95 / 87 | 1 / 2 | 0 | 70 | 0 |
| 125 mixed alone | 10 | 125 | 7:27 (7:14 to 7:40) | 41 (40 to 43) | 0 of 10 | 33 38 40 44 49 53 55 65 | 95 / 87 | 1 / 2 | 0 | 64 | 0 |
| 113 mixed two | 10 | 90 | 6:25 (6:16 to 6:35) | 27 (24 to 32) | - | 29 31 34 38 40 43 46 54 | 92 / 79 | 1 / 4 | 0 | 116 | 0 |
| 125 mixed two | 10 | 100 | 6:20 (6:09 to 6:28) | 25 (22 to 28) | - | 29 31 34 37 40 42 45 52 | 92 / 84 | 1 / 3 | 0 | 111 | 0 |
| 113 mash alone | 10 | 113 | 6:21 (6:19 to 6:24) | 57 (55 to 60) | 10 of 10 | 21 28 33 38 41 46 49 56 | 96 / 92 | 1 / 1 | 0 | 66 | 0 |
| 125 mash alone | 10 | 125 | 6:20 (6:18 to 6:24) | 52 (48 to 55) | 10 of 10 | 21 29 32 37 41 46 49 56 | 96 / 91 | 1 / 1 | 0 | 61 | 0 |
| 113 mash two | 6 | 90 | 5:20 (5:18 to 5:23) | 29 (27 to 34) | - | 18 25 27 30 32 36 38 45 | 93 / 84 | 1 / 1 | 0 | 98 | 0 |
| 125 mash two | 6 | 100 | 5:23 (5:16 to 5:28) | 29 (26 to 33) | - | 18 24 27 30 33 36 39 45 | 93 / 83 | 1 / 2 | 0 | 96 | 0 |

Per run, body lost alone, mixed pad:
- 113: 47 46 44 50 48 47 48 46 44 46 (mean 47)
- 125: 43 41 41 40 42 42 42 41 40 40 (mean 41)

## The masher against the mixed pad (flight on)
| gapTicks | players | mixed run | mash run | mash faster by (limit 20%) | mixed lost % | mash lost % (at least the mixed) | masher downs |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 113 | alone | 7:40 | 6:21 | 17% | 47 | 57 | 0 |
| 113 | two | 6:25 | 5:20 | 17% | 27 | 29 | 0 |
| 125 | alone | 7:27 | 6:20 | 15% | 41 | 52 | 0 |
| 125 | two | 6:20 | 5:23 | 15% | 25 | 29 | 0 |

## The house-count control (a start-town house felled on purpose at tick 120)
| Setup | house | floors | distance from seat 0 (bh) | houses standing in the start town before / after | its own alive flag after | world structuresLost before / after | town at tick 121 / 600 | structuresLost at 121 / 600 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| original setup | house | 2 | 0.7 | 43 / 42 | false | 0 / 1 | 42 / 42 | 1 / 1 |
| LAN setup | house | 2 | 0.7 | 43 / 42 | false | 0 / 1 | 42 / 42 | 1 / 1 |

## Every structure that falls, per run (the control house left out)
| Cell | runs | fall a run: mean (range) | houses / towers / other a run | in roof reach of the start % | from the start spot, bh: median / 90th / farthest | from seat 0, bh: median / 90th | from the nearest pack body, bh: median / 90th | sender tier at the fall: 1 / 2 / 3 / 4 % | top tier a seat reached: 1 / 2 / 3 / 4 runs | by wave 1 to 8 (all runs) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| fl rc easy heavy one | 6 | 8.5 (6 to 13) | 7.5 / 1.0 / 0.0 | 67 | 26.2 / 45.4 / 178.2 | 7.6 / 13.2 | 6.6 / 13.7 | 53 / 47 / 0 / 0 | 0 / 6 / 0 / 0 | 6 14 7 9 9 3 1 2 |
| fl rc easy mixed one | 6 | 8.0 (7 to 9) | 7.0 / 1.0 / 0.0 | 73 | 26.2 / 45.4 / 45.4 | 7.95 / 14.2 | 5.449999999999999 / 12.7 | 44 / 56 / 0 / 0 | 0 / 6 / 0 / 0 | 3 6 7 8 11 6 5 2 |
| fl rc medium heavy one | 6 | 8.3 (7 to 11) | 7.3 / 1.0 / 0.0 | 58 | 27.799999999999997 / 174.2 / 178.2 | 7.25 / 17.6 | 5.4 / 15.8 | 58 / 42 / 0 / 0 | 0 / 6 / 0 / 0 | 12 12 5 2 3 8 2 6 |
| fl rc medium heavy two | 6 | 8.2 (8 to 9) | 7.2 / 1.0 / 0.0 | 73 | 26.2 / 45.4 / 45.4 | 7.3 / 11.6 | 5.5 / 9.9 | 88 / 12 / 0 / 0 | 0 / 6 / 0 / 0 | 16 16 9 4 2 2 0 0 |
| fl rc medium mash one | 4 | 0.0 (0 to 0) | 0.0 / 0.0 / 0.0 | 0 | NaN / - / - | NaN / - | NaN / - | 0 / 0 / 0 / 0 | 0 / 4 / 0 / 0 | 0 0 0 0 0 0 0 0 |
| fl rc medium medium one | 4 | 0.0 (0 to 0) | 0.0 / 0.0 / 0.0 | 0 | NaN / - / - | NaN / - | NaN / - | 0 / 0 / 0 / 0 | 0 / 4 / 0 / 0 | 0 0 0 0 0 0 0 0 |
| fl rc medium mixed one | 10 | 7.0 (2 to 11) | 6.2 / 0.8 / 0.0 | 51 | 29.4 / 174.2 / 178.2 | 8.2 / 19.8 | 6.25 / 19.6 | 34 / 66 / 0 / 0 | 0 / 10 / 0 / 0 | 3 5 10 9 15 10 5 13 |
| fl rc medium mixed two | 10 | 7.4 (4 to 8) | 6.4 / 1.0 / 0.0 | 73 | 26.2 / 45.4 / 45.4 | 7.15 / 10.2 | 4.9 / 9.2 | 80 / 20 / 0 / 0 | 0 / 10 / 0 / 0 | 13 10 16 14 10 6 2 3 |
| ship rc easy mixed one | 6 | 8.5 (8 to 11) | 7.5 / 1.0 / 0.0 | 53 | 29.4 / 170.5 / 178.2 | 9.4 / 17.2 | 8.8 / 16.6 | 51 / 49 / 0 / 0 | 0 / 6 / 0 / 0 | 2 7 10 11 4 8 3 6 |
| ship rc medium heavy one | 6 | 8.0 (8 to 8) | 7.0 / 1.0 / 0.0 | 65 | 26.2 / 161.2 / 178.2 | 7.5 / 15.9 | 9.05 / 18.5 | 81 / 19 / 0 / 0 | 0 / 6 / 0 / 0 | 11 15 13 6 1 2 0 0 |
| ship rc medium heavy two | 6 | 8.0 (8 to 8) | 7.0 / 1.0 / 0.0 | 75 | 24.1 / 45.4 / 45.4 | 7.15 / 11 | 7.1 / 26 | 100 / 0 / 0 / 0 | 0 / 6 / 0 / 0 | 14 23 10 1 0 0 0 0 |
| ship rc medium mixed one | 10 | 6.8 (3 to 8) | 6.0 / 0.8 / 0.0 | 60 | 26.2 / 174.2 / 178.2 | 7.8 / 15 | 6.75 / 13.9 | 32 / 68 / 0 / 0 | 0 / 10 / 0 / 0 | 7 3 7 8 6 11 15 11 |
| ship rc medium mixed two | 10 | 8.0 (8 to 8) | 7.0 / 1.0 / 0.0 | 75 | 24.1 / 45.4 / 45.4 | 7.2 / 11.3 | 6.9 / 13.6 | 81 / 19 / 0 / 0 | 0 / 10 / 0 / 0 | 14 22 14 10 12 6 2 0 |

## The start town: houses in roof reach of the start spot (World and Game Design count these; the first set counted the spot's whole place)
| Cell | runs | in reach at the start (median) | standing at wave 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8 start, % (mean) | at the end of wave 2, % (mean; lowest) | standing at the end % (mean; lowest) | runs that lose half | first house lost, s (median, runs that lose one) | half gone, s (median) | houses within 10 bh of the start at the end % (mean) | the whole place at the end % (mean) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| fl rc easy heavy one | 6 | 12 | 100 / 97 / 85 / 75 / 63 / 53 / 53 / 53 | 85 (58) | 53 (50) | 5 of 6 | 40.75 (6 of 6) | 170.5 | 100 | 100 |
| fl rc easy mixed one | 6 | 12 | 100 / 96 / 90 / 86 / 78 / 65 / 61 / 54 | 90 (75) | 51 (50) | 5 of 6 | 66.5 (6 of 6) | 328.5 | 100 | 100 |
| fl rc medium heavy one | 6 | 12 | 100 / 83 / 75 / 74 / 72 / 69 / 63 / 60 | 75 (50) | 60 (50) | 4 of 6 | 8.5 (6 of 6) | 116.5 | 100 | 100 |
| fl rc medium heavy two | 6 | 12 | 100 / 79 / 64 / 54 / 53 / 50 / 50 / 50 | 64 (50) | 50 (50) | 6 of 6 | 5.75 (6 of 6) | 98 | 100 | 100 |
| fl rc medium mash one | 4 | 12 | 100 / 100 / 100 / 100 / 100 / 100 / 100 / 100 | 100 (100) | 100 (100) | 0 of 4 | - | - | 100 | 100 |
| fl rc medium medium one | 4 | 12 | 100 / 100 / 100 / 100 / 100 / 100 / 100 / 100 | 100 (100) | 100 (100) | 0 of 4 | - | - | 100 | 100 |
| fl rc medium mixed one | 10 | 12 | 100 / 98 / 96 / 90 / 88 / 80 / 77 / 76 | 96 (92) | 70 (50) | 3 of 10 | 74 (7 of 10) | 338 | 100 | 100 |
| fl rc medium mixed two | 10 | 12 | 100 / 92 / 87 / 78 / 68 / 63 / 58 / 57 | 87 (67) | 55 (50) | 8 of 10 | 22.25 (10 of 10) | 162.25 | 100 | 100 |
| ship rc easy mixed one | 6 | 12 | 100 / 99 / 94 / 83 / 74 / 72 / 67 / 64 | 94 (83) | 63 (50) | 4 of 6 | 89 (5 of 6) | 239.5 | 100 | 100 |
| ship rc medium heavy one | 6 | 12 | 100 / 85 / 71 / 61 / 57 / 57 / 57 / 57 | 71 (50) | 57 (50) | 5 of 6 | 11 (6 of 6) | 104 | 100 | 100 |
| ship rc medium heavy two | 6 | 12 | 100 / 82 / 60 / 51 / 50 / 50 / 50 / 50 | 60 (50) | 50 (50) | 6 of 6 | 11.5 (6 of 6) | 106.75 | 100 | 100 |
| ship rc medium mixed one | 10 | 12 | 100 / 95 / 93 / 90 / 84 / 82 / 77 / 70 | 93 (75) | 66 (50) | 3 of 10 | 32.75 (10 of 10) | 346 | 100 | 100 |
| ship rc medium mixed two | 10 | 12 | 100 / 91 / 76 / 69 / 64 / 56 / 52 / 50 | 76 (58) | 50 (50) | 10 of 10 | 26.25 (10 of 10) | 204.75 | 100 | 100 |

Script errors by cell: fl_ctl_medium_mixed_one 0; fl_def_medium_heavy_one 0; fl_def_medium_heavy_two 0; fl_def_medium_mixed_one 0; fl_def_medium_mixed_two 0; fl_lanctl_medium_mixed_one 0; fl_lan_medium_heavy_one 0; fl_lan_medium_heavy_two 0; fl_lan_medium_mixed_one 0; fl_lan_medium_mixed_two 0; fl_rc_easy_heavy_one 0; fl_rc_easy_mixed_one 0; fl_rc_medium_heavy_one 0; fl_rc_medium_heavy_two 0; fl_rc_medium_mash_one 0; fl_rc_medium_medium_one 0; fl_rc_medium_mixed_one 0; fl_rc_medium_mixed_two 0; g125_gap_medium_mash_one 0; g125_gap_medium_mash_two 0; g125_gap_medium_mixed_one 0; g125_gap_medium_mixed_two 0; ship_rc_easy_mixed_one 0; ship_rc_medium_heavy_one 0; ship_rc_medium_heavy_two 0; ship_rc_medium_mixed_one 0; ship_rc_medium_mixed_two 0; smoke 0; smoke2 0; fl113_medium_heavy_one 0; fl113_medium_heavy_two 0; fl113_medium_mash_one 0; fl113_medium_mash_two 0; fl113_medium_mixed_one 0; fl113_medium_mixed_two 0

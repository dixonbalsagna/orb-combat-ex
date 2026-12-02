# GB-003: render/camera/tests/launch_shots_check.gd --fights=3 --ticks=3600, headless, tree eed10810 (exit 0)

```
tier 1 up              release 0.006 jolt 0.007 zoom 0.0033 lost 0 (run 0) whips 0 cuts {  }
tier 2 up              release 0.003 jolt 0.003 zoom 0.0063 lost 0 (run 0) whips 0 cuts {  }
tier 3 up              release 0.003 jolt 0.029 zoom 0.0022 lost 0 (run 0) whips 0 cuts {  }
tier 4 up              release 0.007 jolt 0.027 zoom 0.0039 lost 0 (run 0) whips 0 cuts {  }
meteor (old send)      release 0.003 jolt 0.015 zoom 0.0040 lost 9 (run 9) whips 0 cuts {  }
flat 5,000             release 0.006 jolt 0.009 zoom 0.0109 lost 0 (run 0) whips 0 cuts {  }
flat 10,800            release 0.068 jolt 0.016 zoom 0.0071 lost 7 (run 7) whips 0 cuts {  }
flat 26,700            release 0.156 jolt 0.024 zoom 0.0012 lost 6 (run 6) whips 0 cuts {  }
meteor, the curve      release 0.099 jolt 0.026 zoom 0.0035 lost 44 (run 44) whips 0 cuts {  }
through a tower        release 0.011 jolt 0.042 zoom 0.0073 lost 0 (run 0) whips 0 cuts {  }
flat-out chase         release 0.000 jolt 0.007 zoom 0.0074 lost 4 (run 3) whips 0 cuts {  }
in frame, tier 1, 9000 release 0.101 jolt 0.016 zoom 0.0024 lost 7 (run 7) whips 0 cuts {  }
    out of his picture: at most 9 ticks tick 40: opening, 
in frame, tier 2, 6000 release 0.025 jolt 0.037 zoom 0.0109 lost 8 (run 8) whips 0 cuts {  }
    out of his picture: at most 11 ticks tick 43: opening, 
in frame, tier 1, 9900 release 0.064 jolt 0.006 zoom 0.0020 lost 5 (run 5) whips 0 cuts {  }
    out of his picture: at most 8 ticks tick 39: opening, 
AI fight 1             release 0.006 jolt 0.048 zoom 0.0109 lost 0 (run 0) whips 0 cuts { "side_swap": 3, "rush_pin": 1 }
AI fight 2             release 0.029 jolt 0.041 zoom 0.0054 lost 0 (run 0) whips 0 cuts { "side_swap": 3 }
AI fight 3             release 0.030 jolt 0.042 zoom 0.0100 lost 0 (run 0) whips 0 cuts { "side_swap": 4 }
launch_shots_check: 1258 checks passed
```

# render/camera/tests/split_sweep.gd, same tree (split sweep passed, exit 0, 901 s): the real-match jolt lines

```
jolts real match 3                 none over 0.05 screen widths of camera motion, 0.06 zoom or 0.05 divider in a tick
jolts real match 10                2: camera: zip (the cue's window) 2 (worst 0.107 at t=29.07, merged/)
jolts real match 17                none over 0.05 screen widths of camera motion, 0.06 zoom or 0.05 divider in a tick
jolts real match 3 human 1         2: camera: zip (the cue's window) 2 (worst 0.102 at t=12.02, merged/)
jolts real match 10 human 0        none over 0.05 screen widths of camera motion, 0.06 zoom or 0.05 divider in a tick
jolts real match 17 human 1        none over 0.05 screen widths of camera motion, 0.06 zoom or 0.05 divider in a tick
jolts real match 3 pitch 49        1: camera: zip (the cue's window) 1 (worst 0.058 at t=35.48, slam/)
jolts real match 17 full           1: camera: layout change (closing to opening) 1 (worst 0.056 at t=384.12, opening/)
jolts real match 3 pitch 49 full   23: camera: zip (the cue's window) 11 (worst 0.117 at t=203.13, merged/); camera: layout change (closing to opening) 3 (worst 0.069 at t=89.57, opening/); camera: brawl drift (the centre's focus) 3 (worst 0.063 at t=324.93, split/); camera: other 2 (worst 0.071 at t=183.30, split/); camera: rush (the approach and the slam's door) 4 (worst 0.215 at t=260.40, slam/)
jolts real match 10 human 1 full   5: camera: zip (the cue's window) 2 (worst 0.100 at t=40.70, merged/); camera: layout change (split to closing) 1 (worst 0.053 at t=78.78, closing/); camera: other 1 (worst 0.053 at t=213.00, opening/); camera: chase (a launch or knock-back in progress) 1 (worst 0.051 at t=250.72, solo/launch)
jolts real match 3 full (rig sees slot 0 as the human) 7: camera: rush (the approach and the slam's door) 2 (worst 0.257 at t=28.75, slam/); camera: zip (the cue's window) 3 (worst 0.175 at t=80.00, merged/); camera: layout change (opening to split) 1 (worst 0.056 at t=191.83, split/); camera: chase (a launch or knock-back in progress) 1 (worst 0.061 at t=197.50, split/)
jolts real match 3 full (rig sees two humans) 7: camera: rush (the approach and the slam's door) 2 (worst 0.257 at t=28.75, slam/); camera: zip (the cue's window) 3 (worst 0.175 at t=80.00, merged/); camera: layout change (opening to split) 1 (worst 0.056 at t=191.83, split/); camera: chase (a launch or knock-back in progress) 1 (worst 0.061 at t=197.50, split/)
jolts real match 10 pitch 49 full (rig sees two humans) 22: camera: rush (the approach and the slam's door) 7 (worst 0.411 at t=87.65, slam/); camera: layout change (closing to opening) 2 (worst 0.064 at t=122.60, opening/); camera: zip (the cue's window) 8 (worst 0.240 at t=197.15, slam/); camera: other 1 (worst 0.056 at t=240.70, split/); camera: layout change (opening to split) 1 (worst 0.055 at t=356.87, split/); camera: brawl drift (the centre's focus) 1 (worst 0.052 at t=374.98, split/); camera: chase (a launch or knock-back in progress) 2 (worst 0.064 at t=415.05, split/)
split sweep passed
```

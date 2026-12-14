# Run the two parting scenes, and the two ticks (Rendering, 2026-12-13)

Headless, no pictures. Everything needed is in this folder.

| File | What it is |
| :--- | :--- |
| `parting-scenes.patch.txt` | both scenes, the as-drawn measure with its check, and the two-player read (a copy of `docs/rendering/pending/parting-scenes/parting-scenes.patch`; once that lands, skip step 2) |
| `at_ticks.gd.txt` | the same read, and it prints where each player is at the ticks you name |
| `readings.txt` | what main and the held patch gave |

1. Make a scratch copy of main, then run this from the repo: `node tools/orb-state.mjs <copy>`
2. In the copy: `git apply <this folder>/parting-scenes.patch.txt`
3. Apply your own patch, and copy `at_ticks.gd.txt` to `render/tools/at_ticks.gd`.
4. Import the copy once, then run either of these with `bash tools/godot-run.sh --headless --path . --script ...`

**The two ticks:**

    res://render/tools/at_ticks.gd -- --scene=pileon2scatter --from=1 --to=2 --ticks=900 --at=786,810,840,890 --without=calm_panes

**The whole reading,** which the gate will use again (clockwork, then messy):

    res://render/tools/two_player_read.gd -- --scene=pileon2apart --from=1 --to=9 --ticks=1920 --without=calm_panes --each
    res://render/tools/two_player_read.gd -- --scene=pileon2scatter --from=1 --to=17 --ticks=1920 --without=calm_panes --each

`--without=` adds the same camera with that switch off, on the same match. Camera 1 is the one that ships in your copy; camera 2 is the one without.

## What the two ticks gave

Player one, 220 body heights up, seed 1 of the messy scene. 100% is the right edge of the screen. The captured pictures agree.

| Tick | | The camera's sum | Drawn |
| :--- | :--- | ---: | ---: |
| 840 | the held patch | 82% | **104%, off the screen** |
| | main | 75% | 91% |
| 890 | the held patch | 82% | **103%, off the screen** |
| | main | 70% | 84% |

Main loses them too, at other ticks: 103% at 786 and 106% at 810. A fixed camera should have them inside at all four, and its own sum should give the drawn place.

**The fight is still the same one.** On `106995a8d` it matches this record on every tick from 1 to 900.

## Measure with `DrawnPlace`, not with your own sum

If `screen_pos` is corrected, the two agree and "the camera's sum misses a drawn body by" goes to about 0 in `two_player_read`. If a check only uses `screen_pos`, it would pass either way.

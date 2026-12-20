# Parked: the caption for a spoiled charge

UI & UX, 2026-12-20, on the EP's brief. **Lands with or after Audio's `horde.spoil` cue**: my check that each caption rule names a class Audio has fails without it. No grant.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `charge-caption.patch` | UI | one rule, one word, one check, pseudo-locale, the captions page | fe017d905057 |

With Captions on: **{name}: charge lost** (class `horde.spoil`), priority 68, one second, naming the player whose held strike a pack blow spoiled. It sits under "fully charged" (70) and over the juggle's two (64, 56). **Behind the charge switch:** no cue with `charge.enabled` off. The full-charge tick already captions as "{name}: fully charged".

Audio's plan writes it "[charge lost]"; on screen it takes the captions' own form, without brackets and with the name, as "{name}: beam charging" and "{name}: wearing down" do.

## Gates

`ui/tools/hud_check.gd` 9,245 checks, 0 failed; `frame_cost_check.gd` 14, 0 failed; `node tools/validate.js` 0 errors; data job 43 steps, 0 failed. Applies in order with every pending UI park. **Run with a stand-in cue** in the scratch tree, since Audio's is not built; rerun `hud_check` once it is. Not seen in a match or as a still.

## Words for Legal

"{name}: charge lost". Against the captions' rules as Legal has applied them (RL-380): plain words of our own, no death word, no franchise phrase.

# A web scene that plays the headless match (`plain`)

**Question (Animation, seed 99, `fdc0ed4dc`).** The web build played a different match from the headless tools for the same seed, so a web before and after did not show the frame `lead_scan` had found.

**Answer.** The web build is not different. The capture hook's `ai` scene writes into its match: forms readied at ticks 300 and 1500, fighter 0's tier set at 900, fighter 1's stage at 1200. Every computer-against-computer scene in the hook (`ai`, `transform`, `collapse`) writes something, so there was no way to ask the web build for a plain match. Animation's command was not seen; that it used `ai` is an inference, which its tick 1675 fits.

## Measured (both fighters' positions, every tick, seed 99)

Headless set up as `lead_scan.gd` does it. On `fdc0ed4dc`:

| Compared | Ticks | First difference | Largest gap |
|---|---|---|---|
| headless plain, web plain | 2500 | none | 0.000 |
| headless with the `ai` writes, web `ai` | 2500 | none | 0.000 |
| headless plain, web `ai` | 2500 | tick 302 | 3077 units (76 at tick 1675) |

On `94eca3c06` with this park's hook:

| Compared | Ticks | First difference | Largest gap |
|---|---|---|---|
| headless plain, web `plain` | 2500 | none | 0.000 |
| headless plain, web `plain` after skipping 2000 | 500 | none | 0.000 |

**So web stills can be trusted to show a headless finding** when the scene stages nothing and has the same seed and match setup. Before and after pairs already taken with `ai` still compare like with like; they just show the `ai` match, not the headless one. The page played by hand (menus, intro, its own seed) was not measured: take stills through the capture hook.

## Patches: land both in one commit

| File | sha1 | Changes |
|---|---|---|
| `web-plain-match.patch` | 00c758a7f5d5 | `tools/flash/selftest.js` (one check), `docs/tools/clips.md` (how to use it) |
| `grant-rendering-plain-scene.patch` | a24cf47f4e07 | `render/tools/flash_capture.gd` (Rendering's): `plain` added to the film scenes, one line and a comment |

`plain` is a film scene, so the flash lists, the nightly and CI's runs do not change. Nothing in the game or the sim changes. The self-test passes with both patches (104 checks) and fails the new check with the old hook.

## Use

```
MSYS_NO_PATHCONV=1 node tools/flash/capture-web.mjs --dir <site> --path "/play/?flashcap=1" --scenario plain --seed 99 --skip 2460 --ticks 12 --out <folder> --session <name>
```

`MSYS_NO_PATHCONV=1` is for Git Bash only. A match with more than the seed (a fighter pair, setup words, a switch the headless tool turns on) needs the same on the web side.

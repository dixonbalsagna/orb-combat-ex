# A shot whose replay no longer plays: the rule (A-MARKET-07)

Owner: Community and Marketing. 2026-12-01. **Agreed with Tools, with amendments** (2026-12-01; `docs/tools/runs/shot-check-storage/park-README.md`); the check reads it (2860c362). Moves X-27 and X-34. Related: `docs/marketing/shot-list.json`, `docs/marketing/shot-archive.json`, `docs/tools/clips.md`.

## The rule in one line
**A shot is a script, not a file.** The scene, seed and window (an event, not a tick count, where one exists) are what we keep and re-make at every milestone. A saved replay is a record of one build: it is kept with that build, never edited, and never the only copy of a shot we want again.

## Why a replay stops playing
`sim/core/replay.gd` refuses a replay before its first tick when any of these differ: the intent version (`intent`), the combat and roster data (`data` hash), or the build id (`build`). The build id is the build stamp's own `id` when it names one (the web page's: the commit and the build's cache key), else the commit and its date. So two desktop builds of one commit share an id, and two web builds with different cache keys do not. The same id with different patched code is not refused; different data is, by the data hash. A replay can also play and drift: the clip tool compares the recorded checkpoints and says when it is not the match that was played.

## What happens to each kind of shot

| Shot kind | When it stops working | What we do | What the archive does |
|---|---|---|---|
| **Recipe** (scene, seed, event or tick in `tools/clips/clips.json`) | The scene or event is renamed or removed, or the moment moves | Tools re-cuts the recipe on the new build, windowed by event where possible. The shot keeps its id. If no scene can make it, its status goes back to `needs-recipe` and it stays in the list | A new entry for the new commit. Old entries stay as they are |
| **Replay** (a saved match cut with `--from-match`) | Refused: intent, data or build differs | Do not migrate or edit the file. Keep the replay with its build folder as a pair. If the moment is wanted again, add a recipe shot for it and re-play it from its script on the new build | The old entry gets `playable_now: false`, `reason` (exactly `intent`, `data` or `build`) and `checked` (the date it was tried, YYYY-MM-DD). The clip made at the time stays |
| **Replay that plays but drifts** (checkpoints differ) | The clip says it is not the match that was played | The clip is not used as "what happened". It may stay as a picture of the new build | The entry gets `matches_played: false` |

## Rules that apply to all
1. **Nothing is deleted or overwritten.** A milestone adds an entry; the old one is marked, not removed. The shot's line "what changed" says why the picture differs.
2. **A refused replay is never dropped from the list.** The shot stays; its status says what it waits for.
3. **Staged and played are labeled** (`staged` in the list). A staged shot is always a recipe; a played moment is a replay kept with its build.
4. **Public limits do not move:** no shot showing a fighter is public while their art is in progress, the AI line is always shown, and a re-cut clip is a new asset that Legal and Orb see again.
5. **A file that cannot go in git** (a clip showing fighters) is recorded by checksum and commit; the picture stays in the git-ignored clips folder. The archive entry says `storage: "local"` and carries `source_commit`, `sha256` and `bytes`.

## Who does what
- **Tools:** re-cuts the recipe; keeps the build folders; keeps the check that reads `playable_now`, `matches_played` and `storage`.
- **Community and Marketing:** writes the archive line and keeps the list true.
- **Simulation:** owns the refusal sentences a player reads (not changed by this rule).

## What the check requires (`tools/marketing/check-shot-list.mjs`)
- A local entry: `storage: "local"`, a full `source_commit`, `sha256` and `bytes`; nothing is read from git for it.
- `playable_now: false` needs `reason`: exactly `intent`, `data` or `build`. `playable_now` and `matches_played` are true or false.
- A replay shot (`how.replay`) with no `waits_for` needs **both** `how.build` and `how.stand_in`, and the stand-in is a recipe shot of the list.
- **To add (Tools):** `playable_now: false` also needs `checked`, a date.

## Open
1. Kept builds and replays live in `homework/Files/builds`, which is git-ignored and backed up by nothing. Where they live long term is Orb's call (F-MARKET-03).

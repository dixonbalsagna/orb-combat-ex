# The scene comparison for G21 (Tools' plan, 2026-12-21)

For the EP, after Legal's RL-451 and the first complete Windows probe (run 50748280300). **Paper only: nothing here is built.** Made with AI assistance. It replaces the open design in `linux-picture-check.md` for Windows and Mac too (RL-451: "the design carries over") and is one tool for all three programs.

## 1. What has to be true (RL-451, RL-298 (3))

A reading of the program's own frames counts for G21 only if **the match's scenes (about one a second of play) are compared with the same scenes drawn by the reference build**, and the comparison **fails on a missing building or a beam's effect**. It is shown to do so by its controls: a reference with buildings hidden, one with the beam's effect off, and a recording with a building-sized block painted out **must fail**; two captures of the same reference **must pass**. The browser build is the reference. Nothing is uploaded or kept (RL-449): pictures are compared on the runner and only numbers leave it.

## 2. What the probe already gives (facts from runs 50744886785 and 50748280300)

- A real match records on a hosted Windows runner: **4.4 frames a second** written under software Direct3D, 1152x648, about **225 KB a frame**. The analyser reads **about 10 frames a second** (372 s for 3,634 frames).
- The movie writer keeps the game's time: **one frame is one tick** (2,100 ticks printed, 2,094 frames after the card closed). So frame = start + tick, with a small constant offset to find.
- The friend's "Against the computer" is **Pile-On**: wave 1 sends 36 bodies; with the fixed pattern the player felled 4 in 35 s and lost 76 of 1,600 health, so **the run does not end by itself for a long time**. Its own end is a **12:00 backstop** (`data/fight/horde.json`, "a run that stalls ends there as Time"), 720 s, **43,200 ticks**.
- The program writes a **match file** (`render/core/match_recorder.gd`: `{kind "orb-solo-match", tick, replay, ...}`, reasons report, save, over, quit) that **replays to the same final hash**; Netcode's commit shows the web and native builds play the same matches bit for bit. So the reference can be made by replaying that file in the browser build.

## 3. The length: the whole match the friend would play first

You asked for the whole match; this is what it costs, so you and Legal can confirm.

| Part | Whole match (43,200 ticks) | Notes |
| :--- | :--- | :--- |
| Recording on the Windows runner | about **2 h 45 min** (43,200 / 4.4) and **9.7 GB of frames** | a hosted Windows runner's temp drive is small (about 14 GB free, not measured today): frames must be **read and deleted in chunks**, never all at once |
| Flash analyser | about **70 min** if run per chunk | each chunk of 1,800 frames plus 120 frames of overlap (the two-second memory), the worst second kept across chunks |
| Reference replay in a browser | **720 captures** (one a second) at 1152x648 under software drawing: **an hour or two, not measured** | the existing clip kit (`tools/clips/make.mjs --from-match`) and the guarded launcher (`capture.mjs`) |
| Compare | minutes (720 pairs at 64x36) | |
| **Total** | **4 to 5 hours on one hosted runner** | under GitHub's 6-hour job limit with little room; free on a public repository, but **it holds one of the shared concurrent-job slots** for those hours |

A cheaper whole-match shape exists and is a better first build: **record the whole match but compare and analyse in chunks as they arrive**, and make the reference capture a second job that starts from the saved match file (a small file of inputs, not pictures; the Linux reading already keeps one for a day). That halves the wall-clock risk and lets a failed reference not cost the recording.

**What I cannot say yet:** whether a match can end earlier. Reaching the end card (and "Save this match") needs the 12:00 backstop or a win or a loss; the recorder also has a `quit` and a `save` reason, so **the pause menu may write the match file partway**. That has to be tried on the runner (it is a probe, a few minutes): it would let a reading end at any minute. If it does, "the whole match the friend would play first" can be defined as **the first N waves**, and N decided by you and Legal.

## 4. The design

1. **Record** (exists): the Windows driver, now sending real scan codes. Add: **chunked reading** (analyse and delete each chunk, keep the numbers) and **saving the match file** at the end (Down and Enter as the Linux kit did on the end card, or the pause menu's save if the probe shows it works).
2. **Reference**: replay the match file in the browser build of the **same commit and the same friend's state**, 1152x648, Reduce flashing locked, capturing the picture at ticks 60, 120, 180 ... The replay's own checkpoints must all match, else the verdict is **"could not compare"** (never a pass). On a Windows runner Chrome is already there; the browser's own drawing there is software too (ANGLE over Direct3D or SwiftShader), **so both sides are software drawn, which the Linux design's worry (a graphics card against software) does not have**.
3. **Align**: frame = start + tick; the start is searched around the recorded `matchFrom` (clip.json) on twelve seconds spread over the match and **must be clearly best**, else "could not compare".
4. **Compare** (`tools/flash/picture-check.mjs`, new): both pictures shrunk to 64 by 36; a second **differs** when a connected patch of tiles (not a lone tile) differs beyond a threshold; the verdict is the count of differing seconds and the largest patch, with the three worst pairs **named by tick and never kept**. Numbers only.
5. **Controls** (once per version of the tool, on a **90-second window that holds a building and a beam**, not on a full match, so they cost minutes): two captures of the reference **pass**; a reference with **buildings hidden**, one with the **beam's effect off**, and the recording with a **building-sized block painted out must each fail**. I need Rendering's or VFX's **word for "buildings hidden" and "beam effect off"** on the web build (a capture word, or a data switch in the scratch copy); that is the one outside dependency.
6. **Calibration**: the threshold is set from the controls on the runner itself, and written into the tool with the run it came from; until then the verdict says **"not calibrated"** (as the Linux design did).
7. **A self-test in CI** holds the compare on made pictures (identical passes; a missing block fails; a dimmed copy and a slightly shifted one are told apart by the stated thresholds) with no browser and no program.

## 5. Order of work, and what each step needs

| Step | Needs | Size |
| :--- | :--- | :--- |
| a. chunked analysis and the match-file save in the driver; probe whether the pause menu saves partway | nothing | one session; one dispatch |
| b. `picture-check.mjs` and its self-test | nothing | one session; no runner |
| c. the reference job (replay and capture) | step a's file; the guarded launcher | one session; two dispatches to size it |
| d. the controls on a window | Rendering's or VFX's words for buildings hidden and the beam's effect off | one dispatch each |
| e. one whole-match run end to end, then a repeat | a friend build's record for the expected pack hash (Orb's PC) | 2 runs of 4 to 5 hours each |

I would start with b (no runner, no dispatch) and a (one short dispatch), which fit the hold on dispatches until Orb's LAN copy is built.

## 6. Open points and risks

- **Hosted job length**: 4 to 5 hours of a 6-hour limit; if the reference takes longer than guessed it will not fit, and the answer is the first N waves, or a second job for the reference.
- **Disk**: not measured on the Windows runner; chunking makes it a non-issue only if the chunks are deleted as read.
- **The browser's drawing against the program's**: both software here, but not the same code path; the first controls run says how big the honest difference is. If it is larger than a missing building, the tool cannot tell them apart and I will say so instead of loosening it.
- **One reading, one program**: each of the three programs needs its own recording and its own reference (its inputs differ in timing), though the tool is the same.
- **Mac**: unchanged, and still the riskiest step (the key presses); the comparison itself is platform free.
- **Legal**: the match file is inputs only, no picture; the Linux reading already keeps one for a day under RL-299/RL-348. I ask nothing new unless you want it confirmed for Windows.

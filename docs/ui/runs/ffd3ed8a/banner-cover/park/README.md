# Park: the wave banner gives way to a player's body (UI, 2026-12-11)

Brief (EP, three parts): no banner words over a fighter in Pile-On; find how often it happens; park the smallest UI fix; hud_check gets rows that fail on today's main; the words may not blink; WAVE n OF 8 and LAST WAVE are read for at least a second; other banners and one-on-one stay as they are.

`git apply docs/ui/pending/banner-cover/banner-cover.patch` (checked against main at `ffd3ed8ab`: applies clean, 0 CRLF, no local paths). Pseudo-localization needs nothing: no player-facing words change.

## What it does

Only Pile-On's wave banner (`cover` on its dict), only the two seats' own bodies (`UiHints.body_box` from the host's anchors against the words' rectangle, `UiCenter.banner_box`). The HUD sets `hub.banner_covered` each frame (a view fact; the sim is never written). Every change is a clean cut: no fade, slide, plate or blur.

- **In the banner's first second** a body in the words' place holds them back: not drawn, clock waiting. They come back 0.3 s after the body has left (`BANNER_CLEAR_HOLD`) with their whole 2.4 s. Held back at most once. A held banner is never dropped: it shows as soon as the place is clear.
- **After the words have been shown for a second** (`BANNER_READ_MIN`) a body in their place ends them at once. They do not come back.
- **After a cut the slot stays taken** (EP, round 2). The banner's place is shared with the hint line and the beam chip. After a cut the hub keeps `banner_cut` until the body has been clear of the words' place for 0.3 s; the hint line (`UiReads.hint_sig`) waits meanwhile, so a filled plate does not take the place over the body. Same clean cut, no fade. The beam chip (a warning) and a world card are not held; a hint already up when no banner is, with a body moving in, is as it was (below).
- So WAVE n OF 8 and LAST WAVE are always shown for at least a second, they never blink, and the result cards, plates, layout and the banner's size, place, colour and time do not move.
- `UiHud.banner_cover_any` (default off) counts the pack's bodies as well. It is the measuring switch for the count below, not a feature.

Design change from the draft you saw: my first rule held a banner back only in its first 1.2 s and let it stay after that. The count showed the real case (Rendering's roof-look record) is late: the player rides up under the words about 1.8 s into a 2.4 s banner (age 64 to 144 ticks in every case found), so that rule would have left it untouched. Hence the second half above.

## How often (runs/count.txt; the probe is runs/banner_probe.gd.txt, scratch, not for the repo)

Pile-On with the calm camera, the roof look, roof send and pack landing on, Encounter's roof-row pad on seed 1 and the host's setup (as Rendering's record), 9 seeds (1 2 3 1000 to 1005), 7,200 ticks each (3 to 4 wave banners a run), planet map at its largest. The probe replays the body boxes against each banner's words, tick by tick, and applies both rules offline.

| view | players | banners | a player's body in the words' place today | rule: hides at start | rule: cut after a second | never read | shown under a second |
| :-- | :-- | --: | :-- | --: | --: | --: | --: |
| 1280x720 | one | 27 | 5 (19%), 39 ticks each | 0 | 5, at age 88 | 0 | 0 |
| 1280x720 | two | 35 | 0 | 0 | 0 | 0 | 1* |
| 1280x800 | one | 27 | 3 (11%), 40 ticks | 0 | 3, at age 85 | 0 | 0 |
| 1280x800 | two | 35 | 0 | 0 | 0 | 0 | 1* |
| 1920x1080 | one | 27 | 5 (19%), 28 ticks | 0 | 5, at age 95 | 0 | 0 |
| 1920x1080 | two | 35 | 0 | 0 | 0 | 0 | 1* |

- Every hit is the **first wave** (the first roof send, about 2 to 4 s into the run) and lasts 14 to 52 ticks, at banner age 64 to 144. None of the later waves' banners (18 per view) was touched. The globe map at its largest does not move the banner (`banner_c` is the same with and without it), so it changes nothing here.
- **Two players: a player's body never met the words** (0 of 35 at all three sizes); both seats play Encounter's pad in these runs, so this counts both.
- \* One banner shown under a second in each two-player run: a count of the last banner before the run's end (not checked beyond that; the rows prove the rule shows at least a second).
- **The two rules, over the six views (186 banners).** Players only (what I park): 0 held back at the start, 13 cut after a second, none unread, none blinking. Any body (the pack too): 4 held back at the start and 28 cut, with a body in the words' place in 32 banners against 13 for the players (for example 1280x720 one player: 8 overlapped, 2 held, 6 cut; players only 5 cut). The extra ones are pack bodies, short (about 5 ticks each in the two-player runs) and never the player's own figure, so I park players only; the switch stays for a future count.
- **One-on-one has no such fault.** 101 banners and chain-enders over the same nine seeds (both AI, 1280x800): 0 had a body in a typical banner's place during their life; 0.37% of all ticks have a body there at all. Left out of the park.
- An earlier set on Camera's own gate pad (seeds 1 and 1000 to 1011, 1280x800, runs/count.txt last block) found 0 of 48 and 0 of 52 for players, 1 of 48 for any body: that pad barely reaches the roof contacts that make the dip. Rendering's scene is the one that does.

## Checks

- **hud_check rows** (`_banner_cover_rules`, 14 rows at 1280x720 and 1280x800 each, 28 checks): on main 16 of the 28 fail (runs/rows-main.txt: main has no `banner_covered`, so those names stand in as false for the run); on the fix 28 pass (runs/rows-fix.txt). The three new hint rows are: a hint waits behind the words while they are up; after the cut, with the body still there, neither the words nor the waiting hint are drawn; once the body has been clear the hint is drawn and the words do not come back. On the first park the middle one fails at both sizes (its 28 checks gave 26 passes: runs/rows-first-park.txt), as asked. Rows: a player low in the picture leaves the words alone; a body under the words takes them away and holds their clock; they come back whole and run their full time; LAST WAVE waits as long as the player stays and is never dropped; once back, a crossing body does not hide them again in their first second; a body crossing 24 times never makes them blink; a body crossing after a second ends them in one cut; a pack body does not hold them (the measuring switch does); the second player counts after they join and not while away; another banner (TIER 2) is drawn as ever; `banner_c` and the result cards' place do not move. Four rows pass on main as well, by design (they guard what must not change: a player low in the picture, a body crossing 24 times, another banner, the banner's and cards' place).
- **Full hud_check on the fix:** 9,077 checks, 0 failed, 0 script errors (runs/hud-check-full.txt; main was 9,049, plus 28).
- Content screen on this folder: no content hit; the run exits 1 only because a partial `--root` lacks the files its must-contain rules look for (tools/site-interim*). The EP's full-tree run is the one that counts.

## Stills (git-ignored, `img/`, from the demo at 1280x800 with stand-in figures)

`hud_demo` gains `--bodyup=now|late` (my figure stands under the words now, or goes there once the words have been up 1.2 s and stays) and delays `--horde=` by 20 frames, because the mock feed's first frames reset the hub and took the banner with them (found while taking these; the park carries the fix). `before-under.png` (main) shows WAVE 3 OF 8 across the figure; `after-under.png` the same moment with the words held back; `after-clear.png` the words with the figure low; `before-late.png` and `after-late.png` the late case (main leaves the words over the figure; the fix has cut them and the slot stays empty, where the first park let the demo's own "Press any key to play" plate take it). `before-late-hint.png` (the first park) and `after-late-hint.png` (this park) are the EP's case: a real in-play hint waiting behind the words (the launch hint's line, `--hintwait`), the words cut by the figure at 1.2 s; the first park draws the hint plate across the figure straight away, this one draws nothing in the slot while the figure is in it. `hud_demo` also gets `--hintwait`.

## How often the other case happens (a hint already up, a body moving into its place)

Left as it is (EP, item 2). Counted in the same Pile-On runs, final code, one player (runs/count.txt, last lines): a player's body meets the hint's place in **1.2 to 1.9% of ticks** (0.8 to 1.4% after the first 10 s) and **enters it once every 17 to 25 s** of play (62, 44 and 52 entries in 1,080 s at 1280x720, 1280x800 and 1920x1080).

How often a hint is up in Pile-On is the smaller half. The in-play hints are the ones `ui_hud.gd` raises, each **once per profile** (`taught_*`): the launch line (up to 6 s), the full-charge line (up to 2.5 s), the first-miss line; the demo's "Press any key to play" shows only while nobody is playing. So a player sees a hint for a total of roughly 10 to 15 s in all, and a body walks into its place at that rate once in 17 to 25 s: about one such overlap in a profile's life (a chance of about 25 to 35% per 6 s hint, 10 to 15% per 2.5 s one), lasting a moment. I count it as not worth a job. Not checked: whether the opening tutorial's beat hints run in Pile-On (they are Narrative's and not raised in the runs).

## Decisions and risks

- **Decision (mine, for the EP to veto):** the words are cut short, not blinked back, when a body arrives after their first second. A cut at 1.5 to 1.8 s of a 2.4 s banner takes up to 0.9 s off the words.
- **Risk:** the beam chip and a world card can still take the slot over a figure after a cut (a warning and a fold card: not held). Neither shows in the Pile-On runs counted; a banner of another kind arriving in the held slot would draw too.
- **Risk:** the probe measures box overlap (the host's `UiHints.body_box`, a head-to-feet rectangle), not the drawn figure's pixels; the two agree in the stills.
- **Not done:** no live-game still of the fix (the demo's stand-in figures stand in); a look gate pass on the real scene is Rendering's to take if the EP wants one (nothing is drawn that was not drawn before; the only change is that the words are sometimes not drawn).

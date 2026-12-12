# overflow-ratchet: the longer-language layout check can fail now (Accessibility, 2026-12-12)

`tools/l10n/overflow_check.gd` was a report that always ended 0 and ran nowhere. It now holds what it finds against a recorded list, and fails on a new overflow or on a listed one that has been fixed and left in.

## Apply

```
git apply docs/accessibility/pending/overflow-ratchet/overflow-ratchet.patch
git apply docs/accessibility/pending/overflow-ratchet/ci-line.patch
```

| Patch | Files | Owner |
| :-- | :-- | :-- |
| `overflow-ratchet.patch` | `tools/l10n/overflow_check.gd`, `tools/l10n/overflow_known.json` (new), `docs/accessibility/l10n-plan.md` | Accessibility |
| `ci-line.patch` | `.github/workflows/ci.yml`: one step after the pseudo-locale switch step | **Tools** (needs a grant) |

**For Tools:** `overflow_check.gd` is one of the 11 unreviewed scripts in `tools/check-scripts.json`. With the step in CI that should be 10: lower `unreviewedMax` and re-write the table (I did not run that here).

## How it behaves

- The list has one line a case: `what | screen size | longer` (fits in English, not in the pseudo-locale) or `... | english` (does not fit even in English). Cards and banners are named by their English words.
- It ends on `OVERFLOW: N failed` for `gate.mjs --verdict`, so a run that quits early fails too. It also fails with no pseudo files, no list, or nothing laid out.
- After a change meant to alter the list: `... overflow_check.gd -- --write`.
- 1280x800 is added to the sizes, and each case now sets the window to its own size (a headless window is 64 by 64). Neither changes what overflows: the same 32 as before.
- A new or removed feature switch or string can change the list, and then CI asks for it to be re-recorded. That is the point of it.

## What is on the list: 45 lines

- **32 screen layouts** fit in English and not in the longer text (the count the report already gave).
- **4** start menu lines at 360x640 do not fit even in English.
- **9** wound cards and banners (8 longer, 1 already in English): the old count of 32 never included these.

## What a player would notice first

**At 1280x720, 1280x800 and 1920x1080 nothing overflows.** All 32 are phone-shaped screens, and phones are parked (ADR 0011):

| Of the 32 | Screens | What a player meets |
| --: | :-- | :-- |
| 4 | 390x844 (upright phone, or a narrow browser window) | **The start menu**, one or two players. The first of the 32 anyone would see |
| 28 | 2532x1170 (a phone in landscape) and 360x640 | **How to play**, all seven pages, with and without touch. It opens by itself before a first match |

**On a computer, one line of the 45 matters,** and it is not among the 32: the wound card **"A finishing move can end it."** does not fit at 1024x576 (a small window) in the longer text. It tells the player the fight can be finished, so I would fix it first (UI, S).

## Results

`runs/results.txt`: on main at d9ef55dd7, 45 recorded, 45 found, 0 failed; with one line taken out and one made up, 2 failed; with one pseudo string made 14 times longer, 20 failed; with no list, 1 failed. Also run once from a fresh copy with both patches applied: exit 0.

## Not covered

- Not seen on screen: "does not fit" is what the widgets' own `plan()` says.
- Settings help cut with "..." and type that shrinks to fit (How to play is at x0.67 at 1280x720 even in English) are printed, not held by the ratchet.
- The plates, the control legend, the prompt row and the stances table are not reached by this check.
- Run on Windows only; the first CI run is its first on Linux. The game bundles no font and uses the engine's own, so I expect the same widths.

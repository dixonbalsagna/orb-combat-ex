# Parked: one loading bar that never goes back

UI & UX, 2026-12-21, base 8f7bffde2. Apply after `body-captions` and `online-first-time`, in that order.

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `loading-one-bar.patch` | UI | f305c5fac8ba |
| `grant-rendering-loading-share.patch` | Rendering (`render/core/main.gd`) | 04af862192c1 |

## Measured today (Small planet, Orb's state, headless, a busy PC)

| | Before | After, both patches |
| :--- | :--- | :--- |
| Goes back | once, 92% to 5% | never |
| Full and not moving | 12 of 20 s | never |
| Words | "Raising the continents" returns at the match's start | planet lines, "Setting up the match", "Almost ready" |

**Big was not measured to the end**: it takes over the 3-minute limit on the PC as loaded. It runs the same three jobs.

Without Rendering's grant the bar still never goes back, and creeps through the panes instead of following them; the network friend's percent still falls back once.

One piece of the panes' build takes most of its time and reports nothing (the bar creeps through it). Splitting it is Rendering's, if wanted.

## New words for Legal

`prompt.load_match`: "Setting up the match". `prompt.load_finish`: "Almost ready".

## Gates

| Gate | Result |
| :--- | :--- |
| hud_check, the loading and network rules only | 1,129 checks, 0 failed |
| `validate.js`; `pseudo.mjs --check` | 0 errors; current |
| The five parked patches, one after another on a fresh tree | all apply |
| hud_check, full (plain and Orb's state); `pane_check`; `lan_cards_check` | **not run**, held for the EP's call |

**The long run (2026-12-21), all the next-copy parks and `up-partner-picture` together:** main's state passed `hud_check`, `frame_cost_check` (on its second go: the first failed one wall-clock row on a full PC), the LAN cards check and its negative control, pane, text size, loading, overflow and D-pad. Orb's state passed the same but the negative control and overflow, which were not run there; its three `hud_check` rows that failed are the remap screen under `up-partner-picture`, fixed by `remap-partner-view`.

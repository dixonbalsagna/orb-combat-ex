# Parked: names for the stick clicks, taunts and partner view, and the Auto-target rows

UI & UX, 2026-12-19, on the EP's brief. **Lands right after Controls' clicks park** (`docs/controls/pending/w13-target-clicks/`, main patch, schema grant, `needs-ui.patch`, `needs-netcode.patch`) **and `docs/ui/pending/partner-view/`** (its patch and Camera's grant). Built on main c703251a8 with those six applied; re-tested 2026-12-19 after the words: all nine patches apply in order on c09238e93 and give the tested files byte for byte. The page: `docs/ui/target-clicks-ui.md` (in the patch).

## The patches (`git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR; all three together)

| Patch | Owner | What |
| :--- | :--- | :--- |
| `target-clicks-ui.patch` | UI | the rows, names, help, the removals, checks, pseudo-locale, the page |
| `grant-tools-fixture.patch` | **Tools (a grant)** | `tools/fixtures/virtual/data/input/actions.json` gets the ten action ids; without it `validate.js --self-test` fails on the new Remap names |
| `grant-rendering-host.patch` | **Rendering (a grant)** | `render/core/main.gd`: the Auto-target pick goes to `hub.set_auto_target` |

## What it does

- **Auto-target** and **Auto-target, player 2** in Settings, shown only while `switches.targetClicks` is on. Greyed with "One opponent" in a one-on-one. The stick clicks' flips show in the row and are saved.
- **Remap names** for the new action ids (the six briefed, and `target_prev`, `target_next`, `target_call`, which had none; next target is on L3). **No row for `target_partner`** (Head for partner) until it is built; its name stays for the "control is already" message.
- **Words:** Narrative's table as Legal cleared it (RL-420). Up stays "Partner view", "Shows your partner for a moment.", until a build swings. The Auto-target and taunt lines sit behind switches that stay off until QA confirms each line is true.
- **Removed:** the legend's six Escape rows, Remap's Escape words, How to play's Vanish line and its Escape button row.
- An empty Remap row can now be given a control without an index error.

## Gates

| Gate | Result |
| :--- | :--- |
| `ui/tools/hud_check.gd` | 9,255 checks, 0 failed |
| `ui/tools/frame_cost_check.gd` | 14 checks, 0 failed. The one failure the first cut saw is explained: a fault in the check, already fixed on main (c09238e93), not from this park |
| `node tools/validate.js` | 364 files, 0 errors; `--self-test` passes with the Tools grant |
| Data job (41 steps) | same as the tree without this park (`runs/`) |

Not run: the Orb state for the whole `hud_check` (no trial row turns these switches on), a still of the rows on screen, a real pad.

## Words

Cleared by Legal (RL-420) and applied; listed in `docs/ui/target-clicks-ui.md`. The dodge line in How to play now ends "Sprint off to get away."

## Still Rendering's (Controls' README)

`hub.set_target_clicks_live(<more than one enemy>)` at match start, and `hub.take_view_events()` to the camera and the strip. Until the first is wired, both clicks in a one-on-one flip the saved setting, though the row is greyed there.

2026-12-20: `target-clicks-ui.patch` re-cut (ffd88be5bba2): its two `terms.json` hunks carry one line of context, so it applies whichever side of the aura, Waves and Netcode word changes it lands. The files it produces are the same, byte for byte.

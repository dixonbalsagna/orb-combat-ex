# Parked: the partner inset, UI's pieces (rulings 2026-12-20 section 8; Camera's plan)

UI & UX, 2026-12-20, on the EP's brief. Everything behind `features.json` `partner_inset` (off), UI's mirror of Camera's `partnerInset`. Nothing touches the sim. The page: `docs/ui/partner-inset.md` (in the patch).

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `partner-inset.patch` | UI | the setting, the captions, the name plate and Up chip, How to play's line, checks, pseudo-locale, the page | 8ec9544e6cc0 |
| `grant-tools-caption-schema.patch` | **Tools'** | `tools/schemas/ui-sound-captions.schema.json`: one optional key, `unless_line` | 586b39be2c0c |

**Order:** after the whole UI stack (`target-clicks-ui`, `sig-off-face`, `auto-target-words`, `online-cards` and the rest), with Tools' grant. Applies clean in that order on main 1d3a2bba7 (26 patches), 0 CR.

## What it is

- **The setting:** "Partner inset: All / Big moments / Stakes only / Off" (Legal's words, RL-445), default All, after Panel cut-ins. Listed only with the switch on and a partner in the picture. The help (a draft for Legal) says Panel cut-ins comes first and the calmer one wins.
- **The captions:** "{name}: needs you" (priority 94) and "{name}: big moment" (74), up 3 s, for Audio's classes `inset.stakes` and `inset.awesome`. The knock-out is said once, in either order. Show-offs have none.
- **The frame:** the partner's name in a plate (14 px or more, follows Text size, never cut, the partner's lane colour on its border) and the player's own binding for Up with the word "Up", at the strip's end nearer the partner. The chip is a hint: gone with Show prompts off. Both come with a cut and go with the strip, no fade.
- **How to play:** one line on the Controls page, with the layout's own glyph, only with the switch on and a partner.

## What UI needs from the others (the interface; none of it exists yet)

1. **Camera:** the frame's `end` (-1 or 1): the end of the strip nearer the partner. The plan names `partner_slot`, `moment` and `up_hold` but not this. Without it the plate defaults to the right end.
2. **Rendering (the host):** `hud.inset_fn = func(): return frame.panel`; and on `option_changed("partner_inset", v)` pass `v` to the strip as `camera_panels` is passed. Optionally `hud.partner_fn`; left alone, a network match in a Pile-On has its other seat as the partner.
3. **Audio:** the cue's `group` = `inset.<partner slot>` (the cue is heard at the listener, so the nearest fighter would be the wrong name). And one thing to agree with Camera and GD: GD says a stakes moment that gets no inset still plays its cue and caption; Audio's plan says the host calls only for strips it opens.
4. **Tools:** the schema grant.

## Gates

`ui/tools/hud_check.gd` 9,327 checks, 0 failed (the whole stack, with a scratch-only stand-in for Audio's two classes: my check that every caption rule names a class Audio has fails without their file); `frame_cost_check.gd` 14, 0 failed; `node tools/validate.js` 0 errors; the data job 44 steps, 0 failed. New checks cover the setting's rows, the partner of a picture, the captions and the knock-out once, the plate at three sizes and three Text sizes, the frame's gates, the hint, How to play's line. **Not seen on screen** (it needs Camera's strip); the look gate is Camera's stills, and Accessibility's read in the four Color-blind modes and Larger text comes after.

## Words (Legal, RL-456: cleared; its two wording fixes are in)

The setting's help (above); "Up" on the chip; the How to play line: "Your partner's strip shows when they need you or do something big. Tap this to swing toward them; the strip stays open until the swing ends." (it promises the swing of section 9.7, which is not built: the line stays hidden until the switch is on).

# The partner inset: UI's pieces (UI & UX, 2026-12-20; GD rulings-2026-12-20 section 8; Camera's plan docs/camera/partner-inset-plan.md)

All behind `features.json` `partner_inset` (false), UI's mirror of Camera's `partnerInset` switch: the host turns it on with the switch. Nothing here touches the sim. Legal cleared the setting's words (RL-445) and the caption words; the help and How to play lines are drafts for Legal.

| Piece | Where | What the player sees |
| :--- | :--- | :--- |
| The setting | `options.json` `partner_inset`, listed after Panel cut-ins (`UiSettings.rows`) | "Partner inset: All / Big moments / Stakes only / Off", default All. Listed only while the switch is on and the picture has a partner (`UiSettings.partner_here`, set as Settings opens from `UiHud.partner_slot()`). The help says Panel cut-ins comes first and the calmer one wins. The host passes the value to the strip as it does `camera_panels`. |
| The captions | `sound_captions.json` rules `inset_stakes`, `inset_awesome` | "{name}: needs you" (priority 94) and "{name}: big moment" (74), up 3 s, naming the partner the cue is about (the cue's `group` is `inset.<partner slot>`: the cue is heard at the listener, so the nearest fighter would be the wrong one). A knock-out is said once: `horde_down` takes the stakes line down (`replaces`), and a stakes line is not offered while the same fighter's "down" line is up (`unless_line`). Show-offs have none. |
| The name plate and the Up chip | `ui/widgets/ui_partner_inset.gd`, layer `_l_inset` in `UiHud` | In the strip's frame, at the end nearer the partner: the partner's name in a plate (14 px or more, follows Text size, never cut, the partner's lane colour on its border) and, below it, the player's own binding for Up (the layout's glyph, following a remap) with the word "Up". The chip is a hint: not drawn with Show prompts off. It thickens its border while a tap of Up is holding the strip. Both come with a cut when the strip is fully open and go with it: no fade. |
| How to play | `howto.json` Controls page, the `partner_view` row | One line with the player's own glyph: "Your partner's strip shows when they need you or do something big. Tap this to swing toward them; the strip stays open until the swing ends." Only with the switch on and a partner. |

## What it reads (the interface)

- **The strip's frame**, `UiHud.inset_fn: () -> Dictionary`, the host's `frame.panel` (SplitRig `_panel_frame`): `kind` "partner", `open`, `rect` (screen pixels), `slant`, and, for this kind, `partner_slot`, `moment`, `up_hold` and **`end`** (-1 or 1: the end of the strip nearer the partner, which the plan does not name yet; the plate and chip go there).
- **The setting**: `option_changed("partner_inset", "all"|"big"|"stakes"|"off")`. The strip leaves out show-offs for "big", and everything but stakes for "stakes" (Camera's).
- **Audio's cue** (docs/audio/partner-inset-plan.md): classes `inset.stakes` and `inset.awesome`, with `group` = `inset.<partner slot>`, and played for a stakes moment even when the inset is dropped (GD: "a stakes moment that gets no inset still reaches you"). Audio's plan says the host calls only for strips it opens: the two need to agree.
- **The partner**: `UiHud.partner_fn` if the host sets it, else the other seat of a network match in a Pile-On. Local split play and duels have none.

## Not done here

The drawn strip and its border (Camera, Rendering); the setting's pass to the strip and the host's frame hook (a host line, Rendering's); the voice panel (not built, rulings section 8). Not seen on screen: it needs Camera's strip.

## Until the swing is built (2026-12-21)

A tap of Up does not swing toward your partner yet (rulings section 9.7). So, with `features.json` `partner_swing` off: the strip has no Up chip, and How to play says only "Your partner's strip shows when they need you or do something big." Turn `partner_swing` on with the swing.

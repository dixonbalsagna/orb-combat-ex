# Plan: the mood drives the fight again (chains, blitzes, aggression)

Encounter, 2026-12-05, on the EP's brief after Simulation's window 7 report and Game Design's `rulings-2026-12-05.md` ("Nothing reads the mood", (b)). This is a proposal only, with no patch. It changes fights, so it takes its own window and a full read.

## 1. What read the band, and when it stopped

**Short answer: the director never read it.**
- No change dropped `bandBonus` or its readers. The slice that was meant to read them was parked on the day the outputs landed, and it was never built.
- `S.mood.aggression` has had no reader in the Godot game at any point in its history.

| When | Commit | What happened |
| :--- | :--- | :--- |
| 2026-09-29 | `26479d5c` | The GDScript port, bit-identical to the JS core. The computer's chain press is the prototype's rule, `0.62 − 0.14 × combo`, clamped to 0.05–0.6 (`prototype/index.html` line 546, now `DirExchange.openWindow`). It has no stance and no mood, and it's still the rule today. |
| 2026-09-30 | `872d879e`, `d8ad4b81` | Combat's `data/combat/styles.json`: `chains.chainP` by stance and band, `chains.blitz` in Tense and Frenzied, and style weights ×1.5 or ×2.5 by mood. These are Game Design's numbers from `balance-targets.md` section 12. Per `variety-pass.md` it's "not read by the sim until Encounter's style slice", and nothing in `sim/` loads it today. |
| 2026-09-30 | `4123f3a4` (M1) | Simulation's mood outputs: `S.mood.band`, `S.mood.aggression` (base + perAct × (act − 1) + `bandBonus`[band], at most `max`), and `S.mood.crowd`. Per `mood-style.md`, they're "consumed afterwards by Encounter's Q4 slice (aggression), and by World and Rendering (the crowd state)". |
| 2026-09-30 | `b1a7663e` (ADR 0008) | The control scheme: held states, perfect blocks, players' own presses. "Encounter revises the Q4 plan." `variety-pass.md` section 9 parks the Q4 batch. The revision went to the agency pass and then the brawl (`melee-press-feel.md`: each press is a blow), and the mood reads were never re-specced. |
| 2026-12-04 | `3673327c` (brink-act) | It touched only the producer: the brink raises the act to its top, so act 4's aggression holds. Still computed, still unread. |

**What reads the mood on this build** (all render or UI side, or the mood value itself, never the band or aggression in the director):

| Reader | What | Effect |
| :--- | :--- | :--- |
| `render/core/sky_drive.gd` (`955ce1b1`) | `S.mood.band` | The dynamic sky's frenzy tint |
| `ui/core/ui_event_hub.gd` | the `mood_band` event | A "MOOD" line in the feed |
| `sim/director/swing.gd` | `S.mood.v` (the value, not the band) | The swing's timing tension, when the swing is on |
| nobody | `S.mood.aggression`, `S.mood.crowd`, `crowd_state` (about 1.4 a minute) | none |

**For scale today** (window 6, d493a7f1, Medium, computer against computer, 60 matches; from Encounter's w6 brawl-tail records):
- 10.0 exchanges a minute, 3.7 of them brawls;
- 3.25 chain windows a minute;
- 0.66 completed chains a minute.

Brawls took most of the melee from chain windows. So the old chain band (15 to 35 per 100 melee exchanges) and the blitz target (2 to 6 a minute in Tense and Frenzied) were set for a fight that no longer has that many windows.

## 2. The rewire

There are three reads, all pure: no new state, and a keyed draw where a new one is needed. Each one is the identity at act 1 Calm, so the opening of a fight plays as now and only the escalation changes.

### R1. Chains: the computer's window press reads `chainP` by held state and band

- **Where:** `DirExchange.openWindow`. Replace `0.62 − 0.14 × combo` with:
  - `chainP = clamp(byStance[held][band] + perComboAbove1 × (combo − 1) + heat, floor, cap)`, and 0 under `minKi`;
  - `held` is the attacker's held state, mapped as Press → AGGRESSIVE, Guard → DEFENSIVE, Dodge → EVASIVE, Escape → ESCAPE.
  - The `S.rng.next()` draw count stays the same.
- **Keys:** `data/combat/styles.json` `chains.chainP` as it stands, which is Combat's file and already has a schema.
  - The director loads that block, or it moves to `data/director/` if the EP prefers a director file.
  - `heat` only applies to fighters with a heat track. With none on the roster, it's 0.
- **Players are untouched** (ADR 0008): a player still continues a chain by pressing. The Simple layout's auto-press, if it has one, reads the same `chainP`.
- **Expected, for a computer attacker pressing** (from the per-link chances; the first window is combo 1):

| | First link | Expected links in one window | Chains a minute (today's 0.66, scaled by the first link) |
| :--- | ---: | ---: | ---: |
| today | 0.48 | 0.68 | 0.66 |
| Calm | 0.50 | 0.71 | about 0.69 |
| Tense | 0.60 | 0.96 | about 0.83 |
| Frenzied | 0.75 | 1.46 | about 1.03 |

- **To watch:** Frenzied's longer chains (each link 0.75, 0.60, 0.45, 0.30) push against the length band (2-link chains in 55 to 75%, 4+ in at most 10%). A computer holding Guard or Dodge chains less than today (0.20 to 0.45).

### R2. Blitzes: a fast chain in Tense and Frenzied, and its brawl form

- **R2a, chain windows:**
  - At a chain's first link in Tense or Frenzied, a keyed draw (`"chain.blitz"`) against `styles.json` `chains.blitz.chance`: Tense 0.25, Frenzied 0.50, +0.05 per act above 1, capped at 0.60.
  - A blitz runs links at `blitzGap` (10) instead of `linkGap` (18) and forces "continue" until `minLinks` (3). Its cue is `blitz`, which is already in Animation's cue list.
  - **Expected:** about 0.2 to 0.3 a minute in Tense and 0.5 to 0.6 in Frenzied. That's well short of 2 to 6, because the windows are rare now.
- **R2b, the brawl's blitz (needed to reach the target):**
  - At the start of a computer's string in a brawl in Tense or Frenzied, a keyed draw (`"brawl.blitz"`). New keys: `levels.<level>.brawl.blitz {tense, frenzied, perAct, cap}`.
  - A blitz string is at least 4 lights with no guard between them, under the same `blitz` cue.
  - **Against a player the pace match still rules** (Orb's "adaptive to what the player is trying to do"): the blitz never taps faster than his pace. It reads as length, no let-up and the cue. Against a computer, it taps at `blitzGap`.
  - First values are for Game Design to set from a read. Strings run at tens a minute, so per-string chances near Tense 0.08 and Frenzied 0.15 should land in 2 to 6 a minute.

### R3. Aggression: tempo, never worth

`S.mood.aggression` is in permille, 1000 at act 1 Calm and up to 1800. The director spends it only where it already chooses when:

| Read | Rule | At act 4 Frenzied (1800) |
| :--- | :--- | :--- |
| The computer's lull before its attack beats (`DirAI`, the `GAP_URGE` clock) | lull × 1000 / aggression | ×0.56: it comes back sooner |
| The computer's brawl `guardShare` and `walkOut` | × 1000 / aggression | about half the guards and walks |
| Blow worth, wear, perfect blocks, finishers | not read | unchanged |

**Expected:** more exchanges a minute late in a fight, with brawls that guard less as the mood climbs. Because the mood is fed by exchanges, there's a **feedback loop**: more exchanges, a higher mood, more aggression. The `max` of 1800 and the decay bound it, and the read must watch the Frenzied share.

**Match length will shorten.** Game Design should pair the window with its length lever (L4) rather than ride a window already tuned.

### Not in this plan

- `styles.json`'s style weights by mood (×1.5 Tense, ×2.5 Frenzied) belong to the unbuilt style slice.
- Beam clash shapes by mood belong there too.
- They're listed so the next slice can pick them up.

### The read, in its own window

- Chains per 100 melee exchanges, and chain lengths by band.
- Blitzes a minute in Tense and Frenzied, from R2a and R2b separately.
- Exchanges a minute and the brawl guard share by act.
- Match length (median and p10, both arms) and the Calm, Tense and Frenzied shares.
- The scripted-player pace (R2b against `paceMatch`).
- The golden moves; Simulation certifies once.

## 3. The crowd side (scope only)

Every crowd-side reader is read-only from the render side; the UI and audio never write the sim (`ui-hud-must-not-write-sim`). These already exist:
- **States:** `S.mood.band` (0 Calm, 1 Tense, 2 Frenzied), `S.mood.crowd` (0 excited, 1 nervous, 2 fleeing), `S.mood.act`, `S.mood.aggression`.
- **Events:** `mood_band` {kind, amount, n}, `crowd_state` {kind}, `act_change` {n, kind}.

| Side | Would read | Scope |
| :--- | :--- | :--- |
| Audio | `mood_band` and `crowd_state` (and act) | A music intensity layer by band. A crowd ambience by crowd state: watching, uneasy, scattering. Bystanders bounce or scatter, never die (Legal, 2026-11-07), so the ambience never implies harm. |
| VFX | the band, and the `blitz` cue | Blitz speed lines and rhythm accent (`finishers.json`'s cue list). Aura or embellishment scaled by band, inside the Reduce-flashing default and the look gate. |
| UI | `mood_band` and `act_change` | The feed already names the band. Any mood or act indicator is Orb's taste and the look gate's call. No markers over the fighters. |
| World (sim side, so goldens) | `S.mood.crowd` | `mood-style.md`: civilians combine the global crowd state with local danger. That's World's rule and World's slice, not the director's. |

# How a target change is felt and heard (target spec, step 2)

Orb's stand-in, 2026-12-09, for the EP's brief, against main f0824e807. **This is my estimate of Orb's taste; Orb hasn't judged any of it.** It is for the briefs to Audio, Controls, Animation and UI. It covers Pile-On with the kept target on (`docs/director/pending/w11-kept-target/`), and the same table is meant for Team Battle later. Every number is a first value for its owner to correct.

## 1. The idea

You should know who you will hit by **looking at your fighter**, the way you know where a person is looking. The body does the telling. Sound and rumble only back it up, and only when a change could be a surprise.

- **A change that comes with your own blow is carried by the blow.** The swing, the lunge and the hit already point at the new enemy, so nothing is added on top.
- **A press that moves you from one living enemy to another gets its own small knock.** This is the one place a surprise can happen, so it is the one that is always heard and felt.
- **A change you didn't cause is never silent** (your partner fells your target, or it leaves).

## 2. The three cues

**The body cue (Animation, Combat).** Always plays, on every change, and is never rate-limited.
- Your fighter's head and chest turn to the new target within about 6 ticks: quick and eased, with no flip that skips frames.
- The new target squares up to you: one short pose of its own, 12 ticks at most. It never interrupts that enemy's wind-up, and one enemy squares up at most once in 60 ticks.
- With nobody, your fighter drops to a ready stance and keeps facing where it faced. It never turns by itself, except the turn your own press makes: a swing at the air or a refused shot turns it to the nearest enemy, and the picture always shows the facing the game uses (2026-12-09).

**The change knock (Audio).** One sound for every player and every fighter.
- Low, short and round, like a knuckle on a heavy door. Its weight sits under about 500 Hz. Under 120 ms, with no ring.
- About **10 dB under a landed light blow**, which is roughly half as loud to the ear. It must never compete with a hit.
- It comes from the new target's side, panned at most about 60%, so it is never in one ear only.
- Caption: `[new target]`.

**The change tap (Controls).** One pulse on the low motor only, under 60 ms: **clearly felt, and never stronger than a light blow's rumble**. It never takes a hit's rumble away; where the two fall together, the hit plays. This replaces my first measure, "a third of a light blow", here and in the table below: a light blow is already near the weakest a pad can play, so a third of it can't be felt (2026-12-09). Only the pad of the player whose target changed. Keyboard players have none, which is why the body cue and the knock must each work alone.

## 3. Each cause

"Blow" means a landed light blow, the measure for strength. The cue names are Encounter's: `horde_target` with its cause, `horde_blow air` from `kept`, and `press_refused horde_none`.

| Cause | Sound | Rumble | Body cue | Why |
| :--- | :--- | :--- | :--- | :--- |
| `point`, from one enemy to another | The change knock (10 dB under a blow) | The change tap (a third of a blow) | Turn, and the target squares up | You chose it, but a stick held to move can choose by accident. This must always be noticed |
| `point`, from nobody | None of its own | None | Turn, square-up | The swing that follows carries it |
| `press`, from nobody | None of its own | None | Turn, square-up | The same. It fired nearly once a second in Encounter's runs (263 in 20,000 ticks), so a sound here would chatter |
| `press`, the enemy on you (your target was far) | The change knock | The change tap | Turn, square-up | One living enemy to another |
| `fall`, your own blow felled it | None. The knock-out's own sound carries it | None. The hit's rumble just played | Turn to the next one, and it squares up. To nobody: the ready stance | About 685 times in 20,000 ticks in Encounter's runs, twice a second. Anything added here chatters |
| `fall`, someone else felled it, or it left | The change knock | The change tap | The same | You didn't cause it |
| `leash` | A soft low "let go": one falling thump, 15 dB under a blow | None | Ready stance | Rare, and you flew away yourself. It only confirms |
| `escape` | None. The escape has its own | None | The escape's own move, then the ready stance | You pressed it |
| A kept press dropped (`air` from `kept`) | **None, and no `[miss]` caption** | None | The felling blow's follow-through holds a beat, then the ready stance. **No extra swing** | It happens on about two knock-outs in three for a masher. A whiff here would read as a miss you didn't make. See the question below |
| A shot refused (`horde_none`) | The refusal knock that exists, at its present level | The existing refusal kind (two dull knocks) | Your fighter turns to the nearest enemy, as the rule already does. The shooting hand drops | A press that did nothing must say so |

UI: the refused shot gets its word ("No target") in the place refusals are worded today, never over the fighter. Legal reads the words.

## 4. Rate limits

- **The change knock and the change tap: at most one each per player in any 30 ticks** (half a second). A change inside the gap gets its body cue and nothing else.
- **A change you didn't cause skips that gap** (it is rare), but two knocks are never closer than 15 ticks.
- **The refusal knock for a shot: at most one in 30 ticks,** so holding RB and mashing between waves doesn't rattle.
- **The body cue has no limit.** If two changes land in the same tick, the fighter turns once, to the last one.
- **A row for the checks** (Audio and Controls, over Encounter's four seeded runs): no player hears more than 2 change knocks in any second, and 0 changes play without a body cue.

## 5. What must never happen

1. **Nothing drawn on, over or around a fighter:** no marker, arrow, ring, outline, glow, tint or name tag. (The outline is question 4 of the target spec; my provisional answer there is no.)
2. **No flash, screen tint, dissolve, fade, freeze or slow motion** for a target change.
3. **No camera cut or snap.** The picture eases over (Camera's part, step 3), and never during a hit's freeze.
4. **No sound brighter or louder than a hit:** no click, beep, chime, ring or rising note, and nothing metallic or tinny. Orb asked for chunky and low (2026-10-16).
5. **No per-fighter or per-player version of the knock,** and no voice line on a change.
6. **No whiff sound, `[miss]` caption or wasted swing for a kept press dropped.**
7. **No change shown by sound alone or by rumble alone.** The body cue is always there.
8. **No text to read mid-fight,** apart from the refusal word where refusals already show.

## 6. One question for Orb

**After a knock-out, if you had already pressed attack again and nobody is within a step, what should your fighter do?**
- **(a) Settle: no swing, no sound.** My pick. You won the exchange, so it shouldn't look like a miss.
- **(b) Throw the swing at the air,** with today's quiet whiff. It shows every press, but it would play after most knock-outs.

## 7. What the owners need from each other (for the EP to route)

- **From Encounter:** `horde_target` says the cause and the new target only. This page also needs to know whether there was a target before the change, and, for `fall`, whether this player's own blow felled it. The listeners can work both out from the same tick's cues, or Encounter can add them to the cue. Encounter's choice.
- **Not checked by me:** the 10 dB, the third of a blow, 30 ticks and 6 ticks are judged on paper. Audio's tone check and a pad in the hand decide.

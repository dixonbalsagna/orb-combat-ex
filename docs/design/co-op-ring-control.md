# Co-op: you steer your own ring (Game Design)

21 December 2026, second cut, on paper. It replaces `rulings-2026-12-19.md` §9.7 where the two differ. Numbers marked *first value* are for tuning.

**Orb (21 December, `docs/ep/vision.md`):** no picture-in-picture is needed "as long as the camera snaps responsively and appropriately so the player's direction is aligned with their co-op partner". Players should "never feel lost from their co-op partner, but they also have the freedom to choose to separate".

## The rules in short

You both start locked, on one ring, as today. Up is the only control:

| | Tap Up | Hold Up |
| :--- | :--- | :--- |
| **Together, on one ring** | Your view leans toward your partner. No ring turns | You break away |
| **Apart, your lock on** | Your ring turns to them now | You let them go: your ring stops following |
| **Apart, your lock off** | Your ring turns to them once | Your ring turns to them, then keeps following |

1. **Distance never parts the rings.** Only a hold does.
2. **Whoever presses does all the turning.** Your press never moves your partner's picture.
3. **A turn never makes a blow miss,** so it's no side-step. Solo doesn't change.

## 1. Every tap answers

**While you're together, a tap changes only your view.** You're both on the same line, so your partner is always ahead of you or behind you, and there's nothing to turn.

- **Your view leans to your partner's side** over 0.5 s, holds about 1.5 s, and eases back (Camera's proposal, accepted). It starts on the press.
- **You and your opponent both stay in the picture,** so it leans less when your opponent is on the other side.
- **The pointer shows at the edge on their side for the same 1.5 s,** even if they're already in your picture. So a tap answers even when the view has nowhere to lean.

While you're apart, the same lean comes with the turn.

## 2. Where your partner is, with no picture

- **The planet map carries it.** It shows both rings, yours bright and your partner's fainter, with your dot and their diamond. Both red lines are drawn, so you watch the paths branch and meet. On two PCs each map faces its own player.
- **The pointer at the screen's edge stays,** with their name. When they're off your ring, it sits on the side they'll be on after you tap.
- **They're drawn where they truly are,** so when they're near you see their fight across the land.
- **The partner picture is shelved** in all its uses, big moments included (`rulings-2026-12-20.md` §8). The panel for voice lines is a separate thing.

## 3. How the turn moves

**The speed is fixed, not the time** (Camera, `docs/camera/ring-snap.md`). It turns at the fastest speed that has passed its flash reading, and never over 98° a second. The world moves within two ticks, is at full speed in 8, and lands softly over 24. It's never a cut, except for players who chose one.

| Turn | 30° | 45° | 90°, the most there is |
| :--- | ---: | ---: | ---: |
| At 60, today's limit | 0.8 s | 1.0 s | 1.8 s |
| At 98, once it has its reading | 0.6 s | 0.7 s | 1.2 s |

(*Arithmetic.*) With Reduce flashing on, which is the default, October's ceiling is 65. Every other rule here holds at either speed.

**With your lock on, a tap turns the ring when you let go,** since a hold means something else. Your view still leans at once.

**The enemy in front of you stays in front of you.** You're the pivot, so you don't move. Your opponent rides round at the same distance, and a blow, a shot or a juggled body does what it would have done anyway. During a beam, a struggle or a set piece the press is kept, and the turn runs when it ends.

**Enemies standing on the ring don't skate:**
- **More than 2 body heights from you,** they lift off as the turn starts, ride it in the air, and land as it ends.
- **Closer than that, or in the middle of a blow,** they step round on their feet (Animation). At 2 body heights that's about 3 of ground on a 90° turn.
- **The limit on sweeping a standing body (75 units a second) doesn't apply to a turn you pressed for.** With an opponent standing 5 body heights away, it would stretch 90° to about 8 s.

## 4. Breaking away

3,800 units isn't the freedom Orb means: you'd choose to leave, and nothing would happen until you were 50 body heights apart. **You leave when you hold Up, even side by side.**

- **You see it happen.** Your ring turns about 45° (*first value*) toward the best landmark between 30° and 60°. Your partner drops away to one side, and your ring peels off theirs on the map.
- **You choose when, and the director chooses where,** as it does for all depth.
- **Your opponent comes with you.**
- **Nothing pulls you back.** The automatic rejoin at 2,100 goes.

**Together again:** once your ring runs through your partner, by a tap or by your lock, fly to them. Within about 8 body heights (*first value*) your ring settles onto theirs. If each ring runs through the other player, they're already one line, and they join at any distance. Then you're both locked, as at the start, and a hold means "leave" again. After a parting, being close doesn't join you until you've been 15 body heights apart (*first value*), so a partner standing next to you can't undo your leaving. A tap can.

**A join must never mirror your picture.** Two rings can meet running opposite ways, and as I read `rings.gd`, a join then turns a fighter's left into right. Each screen keeps its own side. Simulation and Rendering say what that costs.

## 5. One locked, one not (Orb's ruling, 21 December)

Asked whether a locked player's ring should keep following a partner who breaks away, "so whoever wants to stay together never gets lost", Orb said: **"exactly!"** It fits Orb's words of 19 December: holding Up "should lock the ring to my partner", and both players "should be able to independently turn this off and on".

**The locked player's ring follows their partner. The partner's ring is their own.**

**What the locked player sees:** your partner peels away on the map, and your own picture doesn't move. Then, between blows, the land wheels round calmly behind you, your opponent stays in front, and your partner is straight along your ring again. You press nothing.

**It never drags you out of a blow.** It waits while you're giving or taking one, while one is winding up at you, and while you're in the air from one. If a blow starts during a turn, the turn eases to rest and finishes afterwards.

**It doesn't turn often** (*first values*):
- only once your partner is both 20° and 10 body heights off your ring;
- at most once every 6 s;
- at 30° a second, the calm speed, because nobody pressed for it.

**If your fight gives it no gap,** the map and the pointer still show your partner, and a tap turns you at once. **To stop following, hold Up.**

## 6. One screen or two PCs

The rules are the same. On two PCs each player has their own picture and map. On one shared screen:
- the screen splits first, then the ring turns, and only the presser's half moves;
- it stays split until you're back on one ring, even when you're close;
- there's one map, with both rings.

## 7. The first version Orb can play: the 2v2 over LAN

It's two fights on one planet, each of you against your own opponent (Simulation's order, `docs/architecture/rings-coop-sizing.md`).

**In it:** tap and hold, the lean, the turn at 60° a second, breaking away on the hold, following (§5), joining, shots and beams crossing between the rings, and both rings on the map. **Left out:** the shared screen and the faster turn.

**What Orb should be able to judge:**
1. Does a tap feel quick, and does it always answer?
2. Does leaving feel like your choice, and can you see it happen?
3. When your partner leaves and you're locked, is the following comfortable, or tiring?
4. Did you ever lose each other?
5. Does coming back put you side by side, ready to fight?

**What it can't tell us about Pile-On,** which is what Orb plays:
- how a crowd looks riding a turn, when here it's one opponent;
- whether splitting the pack is fair, since leaving there can leave your partner with most of it;
- whether following ever finds a gap between blows in a crowd;
- whether you lose each other more easily in the chaos;
- how it runs with a full pack on two rings.

**Two rings go on in a mode only after Simulation's phantom-hit test passes for it.**

## 8. Second: Pile-On on two rings

It's several times larger, and Simulation's spike comes first. These rules wait for it:
- **The pack splits by who it's after.** An enemy you're hitting or holding comes with you. A body you've passed to your partner stays theirs.
- **New arrivals go to whoever has fewer.** Waves, rests and the count stay one for both.
- **While you're apart, no rest swing or tip turns a ring** until Orb has played it without them.
- **Following also uses the rests between waves.**
- **Passes between rings** come last (`co-op-setups.md` C10).

## 9. QA's rows, for the 2v2

| Row | Line |
| :--- | ---: |
| Taps with no visible answer within 2 ticks on your own PC, plus the input delay | 0 |
| A 90° turn with nothing holding it | At most 1.9 s at 60, 1.3 s at 98 |
| Ticks your ring turns because of your partner's press | 0 |
| Following turns that start or keep turning during a blow, apart from easing to rest | 0 |
| Following turns a minute, and the longest your partner stays off your ring | At most 10; reported |
| Blows that land or miss differently because of a turn | 0 |
| Standing bodies more than 2 body heights from you that slide during a turn, unless in a blow | 0 |
| Pictures mirrored by a join | 0 |

**Owners:** Simulation the rings, the turn, the lift and the join. Encounter where a break-away aims. Controls Up. Camera the lean and the turn's shot. Rendering each PC's own ring, with the other ring's bodies in place. UI the map and the pointer. Animation the steps. Netcode both rings in the match state.

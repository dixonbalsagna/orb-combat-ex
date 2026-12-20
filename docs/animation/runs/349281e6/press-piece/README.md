# press-piece: draw the director's piece at a broken body

EP ask, 2026-12-20, after Encounter's slam-honesty fix (cf0fbb346).

`press-piece.patch` applies on cf0fbb346 (`git apply`, no grant needed: render/anim and docs/animation only).

- At the cue `horde_blow` "start", `render_anim` reads `DirHorde.pressPiece` for that seat, and the blow draws that piece. Animation's own pool pick (`_pool_pick`, from 1b9da65de) is removed, so the director's last-two record is the only one and it holds on screen.
- At a body that wasn't broken at the press, `pressPiece` is "" and the brawl's own pieces play, as before. The older rows also stand while the pieces aren't baked yet.
- Check: `_test_horde_juggle` throws blows at broken bodies through the director with the juggle on and compares what is drawn with `pressPiece` (8 of 8 match, 5 different pieces). On the old code it fails (5 of 8 wrong).
- All 27 pool entries of both seats resolve to a key set. None is a rising blow or a stomp, and no ground or slam entry is aimed at the head, so the rulebook rows (s05, s09) hold without a second filter.

# Orb's homework answers, 19 December 2026

Orb's words, verbatim, typed into the homework pages.

**Stick clicks (docs/controls/stick-click-targeting.md):**
1. > I don't think we need an "escape" function, please go with the recommended setup that disposes of the "escape". escaping should be done strategically.
2. > I think I want the D-Pad dedicated to taunts. Three different taunts assigned to L/R and Down, then reserve Up for a function I can't think of off the top of my head. If it comes down to it that function could be a fourth taunt but I want to workshop our options.
3. > that makes sense, go with this recommendation. (Clicks do nothing in a one-on-one.)

**Three choices for the alpha:**
1. Glow: > go with recommended, I want lots of player freedom, but I also want a sense of progression so the campaign feels worth replaying
2. Transformations: > I want maximum character customization, lets consider easy ways to incorporate awesome body transformations without breaking our animations and current mechanics
3. Music for friends: > hold the build until there's a real track

**Heavy wind-ups:** > these jpeg stills really don't help me imagine it, I need live demonstrations to make a informed judgment. I can't intuitively imagine what "2 frames before" and "6 frames before" really means.

**Character preview:** > this all looks a lot better to me, I want to make sure the pacing feels right, I simulated about 97 playthroughs in a few seconds, and though I was impressed by how different the moveset has evolved, I want to make sure players don't feel coerced to play 100 games and can reach satisfying levels of customization much sooner. Lets make sure we keep this in mind as we rebalance rewards the player can achieve in the campaign mode.

**Ground preview:**
1. > one stray crack always seems to run off much longer than any other cracks, other than that it looks good
2. > yes aside from the single stray escaping crack
3. > under most circumstances yes
4. > if we can minimize the draw time with some creative novel solutions we should engineer this
- Crack speed: > fastest setting still looked a little slow, I want those cracks to hit hard with rocks and debris popping up from them to really sell the impact.

## Routing

| Answer | Lead | With |
| :--- | :--- | :--- |
| Stick clicks: layout 1 (L3 next, R3 nearest, both auto); no Escape on a button; escaping is strategic | Controls | Game Design (what becomes of the Escape action) |
| D-pad: three taunts on Left, Right and Down; Up reserved, to workshop | Controls | Game Design, Animation, Narrative, Audio |
| Glow keeps; a Style screen with freedom plus progression that rewards replay | Stand-in | UI, VFX, Game Design |
| Transformations change the body too, without breaking animation | Stand-in | Animation, Art, Game Design |
| Friends' build held until a real music track | EP | Audio |
| Wind-ups: live demonstrations, not stills | Animation | Tools (clips show inputs) |
| Campaign rewards: satisfying customisation much sooner than 100 games | Stand-in | Game Design |
| Ground: the one stray long crack; harder, faster cracks with rocks and debris; broken outline worth engineering if cheap | Rendering | Stand-in (toy), VFX (debris), Research |

**D-pad Up (later the same evening):**
> "call your partner for the D-pad Up" sounds like a good use, pressing it once should align your movement towards your co-op partner, holding it should lock you into your co-op partners slice so you can both meet up. both players should be able to use it to coordinate where they go on the world, though if it works as a toggle or a one time adjustment to the camera, I'm not sure, there could be some simple ways to implement this I haven't imagined

Routing: Game Design rules tap and hold, and whether each is a toggle or a one-time turn, with simple options for Orb to try. Then Controls binds it, Camera handles the split's "slice", and Encounter handles the sim side.

**D-pad Up, revised after GD's §9 (same evening):**
> I would rather the up DPad be a camera control, possibly along with a voice line and/or a PiP popup for both players, instead of causing the fighter to move anywhere. tapping once should align the player to their co-op partner, and holding for a moment should toggle a lock-on where the player's camera will keep their camera aligned on a course with their co-op partner until cancelled.

Routing: Game Design re-rules §9 (camera only; no fighter movement; the hold is a toggle). Then Camera, Controls, UI (picture-in-picture), Narrative and Audio (voice line).

**D-pad Up, Orb's goal (later, after asking for the swinging ring's name):**
> Tapping D-pad Up should swing the ring toward my partner. Holding D-pad up should lock the ring to my partner. Both players should be able to independently turn this off and on, the beginning of the match should default to locked. While both are on, the normal swinging ring rules apply simultaneously to both players. When both are off, Each player's ring should be completely decoupled from the other.

Routing: Game Design re-rules §9 (supersedes §9.6's lead-only control). Simulation reads what decoupled rings cost (the course is shared today). Camera, Controls, UI and Encounter wait for the ruling.

**Two rings: things must cross (Orb, same evening, on "nothing crosses between the rings"):**
> unless I misunderstood, I heavily disagree with this. if both players are fighting independent battles and their rings are intersecting in such a way one could see the others' fight in the background, I absolutely want stray shots and flying bodies to cross. it would add to the spectacle, enhancing the rule of cool, it would provide emergent scenarios where one or both players would decide to use their Up D-pad to start fighting together... I absolutely want players to be able to cross paths emergently

Routing: Game Design re-rules §9.7's "nothing crosses" (stray shots, beams and flying bodies cross between rings; players can cross paths). Simulation designs cross-ring contact.

# ADR 0015: Buildings have collision

- Status: accepted (Orb, 2026-12-19; words in docs/ep/reviews/orb-playtest-2026-12-19.md, item 17).
- Context: early in development Orb said "no walls". Orb has now explained that this meant the invisible walls at the edges of the screen in classic fighting games, where a player is pushed to the edge and can't back up further. Taking the fight round the whole planet already removes that. Buildings are currently culled out of the way.

## Decision

1. **Buildings have collision.** Fighters are impeded by standing buildings: being backed against a building is a real, visible wall, not an invisible one.
2. **No invisible walls anywhere.** The edge of the screen never stops a fighter; the planet still wraps.
3. Earlier readings of "no walls" that removed or culled buildings to keep fighters free are superseded.

## Consequences

- Game Design rules how collision interacts with knockbacks (a fighter knocked into a building still smashes it, per pillar 4), flight, the camera and the turning course.
- Simulation, Encounter and World build it behind a switch; QA reads duels and Pile-On with it.
- Building culling becomes a camera concern only (a transparent model when a building blocks the view), never a gameplay one.

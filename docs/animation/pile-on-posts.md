# Pile-On: posts and wind-ups

Orb, 2027-01-01: enemies "sort of spin in a circle around the player". The swarm's design (docs/design/swarm.md) puts posts where the circle was. This page is how a body looks at a post and when it winds up.

The one rule: **waiting is compact; a wind-up is the only thing that sticks out.** Nothing rests on colour or small detail.

## Before this
Between blows no enemy of any kind had a pose of its own: all three wore the base stance. Wind-ups existed by kind, level only, drawn for 12 to 18 ticks.

## Switch
`data/anim/horde.json` `posts.enabled` (off: today's picture). Render only.

## Waiting

| Kind | At close, off, over the shoulder | Above, below | Far | Moves |
|---|---|---|---|---|
| small (fodder) | gathered at the chest (close), forearms up (off, shoulder) | curled, knees up | loose, one hand calling | restless: twice as quick, rocking in and out |
| fast (speedster) | tipped forward like a sprinter, fists under the chin | curled | loose | even |
| bruiser | squared and sunk, knees wide, fists at the chin | curled | squared | slow |

Coming in or backing off leans the body the way it goes. The post is read from where the body is round its player, so it follows whatever the sim does. Cue `horde_post` (text: close, off, shoulder, above, below, far) names it outright.

## Wind-ups
24 ticks (a bruiser 32). A big shape on the first tick, the whole one by the sixth, then held, tightening and trembling in place (no tremble under Reduce motion).

| | Shape |
|---|---|
| small | both fists as high as they reach, feet wide |
| bruiser | one fist far back and high, the other arm straight out, feet far apart |
| fast | low like a drawn bow: a long flat line from fist to hand |
| fast, from above | tipped over, one fist and one heel hauled up behind, a hand reaching down |

A wind-up from below uses the level one.

## The proof
`anim_check -- --set=posts`: no hand further than 24 units from the chest at any post; every wind-up's outline (the hull round the joints) is at least 1.15 times the biggest post's on its first tick and 1.35 times whole, and 8 units longer.

## Not done
- Not seen on screen in a match.
- A sound for "from above" is Audio's.
- Styles (slice 2) are not here.

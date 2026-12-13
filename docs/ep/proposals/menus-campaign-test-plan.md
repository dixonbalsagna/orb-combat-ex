# Menus and campaign: the blind test

**Draft by Orb's stand-in, 10 December 2026.** Made with AI assistance. A short plan for watching someone who has never seen the menus use the prototype. It tests the screens, not the fighting: in the toy a fight is a card with two buttons, "I won" and "I lost".

## Who, and with what

- **Who:** someone who has not seen these menus. An experienced tester is ideal for one sitting, but they are one person and an expert. Two or three ordinary players as well will tell us more about first-timers.
- **With what:** the campaign toy (step 2), on a PC with two controllers plugged in. Nothing is explained beyond the toy's own first card.
- **Who watches:** one person, silent, with this page. No recording unless the tester offers. Notes carry no name.
- **How long:** about fifteen minutes.

## The five tasks

Read each task aloud exactly as written, then say nothing until they finish or give up.

| # | Say this | It passes when |
| :-- | :--- | :--- |
| 1 | "Start a fight against the computer, as any fighter you like." | They are in the fight within 30 seconds, with at most one wrong turn and no question asked |
| 2 | "You've played the campaign before. Carry on from where you left off." | Two presses of A from the first screen, inside 10 seconds. They never open a list to look for their save |
| 3 | "Without pressing anything: which places have been damaged, where is the next fight, and where is your friend?" (on the campaign screen) | Three right answers, each inside 10 seconds, by pointing at the map. Then: "Which episode is next, and who is waiting there?" |
| 4 | "Your friend has just picked up the second controller. Get them into your game." | Player two is in within 20 seconds, and player one never goes back to the first screen to look for a two-player option |
| 5 | "Start a brand new story with a new fighter, and get as far as the first fight." | They reach the first fight inside 90 seconds, and when asked can say which planet they are on and where the story starts |

## The floor: what a perfect run costs

Counted by script on the toy, 13 December (`node prototype/campaign-toy/tools/time-tasks.mjs`). Nobody played it: these are the fewest presses a person who already knows the way would need. A press is one button or one step of the stick. Counts start on the screen after the toy's own first card.

| Task | Presses | Screens | Holding a direction |
| :--- | ---: | ---: | :--- |
| 1. A fight against the computer, any fighter | 4 | 3 | none |
| 2. Carry on from where you left off | 2 | 3 | none |
| 3. Read the map | 1 to reach it, then none | 2 | none |
| 4. A friend joins | 0 by you, 2 by your friend | 1 | none |
| 5. A new story, to the first fight (you fly to it) | 6 | 6 | 1.6 seconds |
| 5. The same (you pick the fight on the map) | 7 | 7 | none |
| Extra: finish the sample episode, three fights, all won | 5 | 9 | 4.3 seconds |

**How to use it.** A real tester who takes three times the presses on a task, or visits a screen twice, has shown where the screen is unclear. The floor is not a pass line; the pass lines are the ones in the table above.

**What counting changed.** Tasks 1 and 5 first cost 6 and 9 presses, because "Start" was the last row on Set up the fight and on New story, with the first row lit. Both screens now open with Start lit, so pressing A straight through gives a fair fight or a new story, and Up changes a fighter, a planet or a length. That is the primer's fourth habit, and the toy was breaking it.

**What the count can't say.** Flying to a first fight takes under two seconds of holding the stick. That may be too short to feel like flying somewhere. Only a person can say.

## What the watcher writes down

- The time to finish each task, or where they gave up.
- Every hesitation of three seconds or more: which screen, and which row was lit.
- Every wrong turn and every press of B.
- Anything read aloud, and every question, word for word.
- What they call things. If they say "the map" and we say "the planet", theirs is the better name.

## Afterwards, three questions

1. "What did you expect that button to do?", for each place they hesitated.
2. "Was there anything you looked for and couldn't find?"
3. "What would you call this screen?", pointing at the campaign screen.

## Reading the result

- A task **fails** if it misses its line in the table.
- A screen **fails** if two testers in three hesitate at the same place, even when every task passed.
- Nothing from this prototype goes into the alpha build until tasks 1 to 4 pass with three testers in a row who had not seen it before. Task 5 depends on the character creator and may trail.

## From Orb's friend

*Held for the transcript. If the experienced tester's first play of the character toy shows a habit (for example, where they looked first, or what they never noticed), the matching task above gets a line to watch for it.*

## Open points

- **Legal:** the character toy went to friends under conditions Legal wrote for it. This toy needs the same read before anyone outside the PC sees it.
- **The toy has to hold, for these tasks:** the first screen, Set up the match, the campaign screens (whose story, the planet, episode over), the join card for player two, and pause with the map. That is step 2's scope.

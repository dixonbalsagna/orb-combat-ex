# Menus and campaign: the screen map

**Draft for Orb, by Orb's stand-in, 10 December 2026.** Step 1 of the menus-and-campaign prototype (Orb, 10 December: "prototype the menus and campaign screen... I want to make sure this is solid before it is fully implemented in our alpha build"). Paper only. Nothing here is in the game, and nothing here is decided: it is a map to argue with. Made with AI assistance.

What exists today is taken from UI's inventory of 10 December (`docs/ui/menu-inventory.md`), not from running the game. The campaign's rules are Game Design's (`docs/design/campaign.md`). Where I say "I'd", that is my guess at what Orb would want, not Orb's word.

## 1. The whole path, on one line each

```
QUICK FIGHT    Home > Set up the match > (making the planet) > intro > FIGHT > Match over > Home
CAMPAIGN       Home > Whose story > The planet > FLY > fight > fly > fight ... > Episode over > The planet
CARRY ON       Home (Continue is lit) > The planet (Continue is lit) > FLY
ANY TIME       Start = Pause > Settings, How to play, Send feedback, Main menu, Quit
```

A returning player should be flying two presses of A after the game opens. A new player holding A the whole way should end up in a fair first fight.

## 2. Every screen

"Today" says whether the screen is in the game now. "You decide" is the one question the screen asks. A row marked **a moment** is something I think should play over the game and never stop it.

### Before you play

| # | Screen | Today | You decide | Notes |
| :-- | :--- | :--- | :--- | :--- |
| 1 | **Read this first** (the flashing-effects notice) | Yes, as a card on the set-up screen | Go on, or not now | Legal's words, unchanged. It must come before anything moves |
| 2 | **Title** | No separate screen. The list of modes is the first thing you see | Nothing | I'd keep it that way. A title screen's only real job is to learn which controller is player one, and the first button pressed can tell us that on Home |
| 3 | **Home** (the list of modes) | Yes | What to play | Eight rows today, and six of them say "Coming". I'd show only rows that work. When a story is in progress, **Continue** is the first row and is lit, with the fighter, the planet and the episode beside it |
| 4 | **Set up the match** (a quick fight) | Yes | Who plays whom: each player's controller and fighter, and the computer's level | It also carries five comfort switches and the notice, so it asks more than one thing. Fighters are a name between two arrows, with no picture. Whether the comfort switches move to Settings is already an open question for Orb |
| 5 | **Pick a fighter** | No separate screen. It is two rows on Set up the match | Which fighter | For a quick fight I'd give it pictures before giving it a screen of its own. The campaign needs none for player one: the story belongs to a fighter (row 8) |
| 6 | **Making the planet** | Yes | Nothing (B cancels) | In the campaign the planet can be made while you look at the campaign screen, so this wait should never be seen there |
| 7 | **Play over a network** (host, join, type a code, wait) | Network builds only | Host or join | Left as it is. Not part of this prototype |

### The campaign

None of this is in the game. The campaign's rules run in tests behind a switch that is off, nothing saves campaign progress yet, and the character creator is a toy outside the game.

| # | Screen | Today | You decide | Notes |
| :-- | :--- | :--- | :--- | :--- |
| 8 | **Whose story** | No | Which fighter's story to carry on, or start a new one | From Orb's idea of 31 October, still under consideration: the campaign is played with a custom fighter, and the save belongs to that fighter. One row for each saved fighter (name, planet, episode), then **New story**. With one save and nothing else, this screen is skipped |
| 9 | **New story** | No | Which fighter starts it, and which kind of story | Make or pick a fighter (the creator), then Game Design's three doors: the main story's next chapter, a side-story arc of three episodes on a new planet, or one side episode. In the alpha, where there may be one kind only, this is one press |
| 10 | **The planet** (the campaign screen, with the stylized map) | No | Which episode to play. Nearly always: Continue | The screen Orb asked for. The episodes are rows on the left; the map on the right shows this story's own planet, where each episode is, the route flown, the damage carried over, and where a partner is. Three directions for it are in `menus-campaign-map-directions.md` |
| 11 | **Episode card** ("Episode 12.5", who is waiting and where) | No | Nothing new | **A moment.** I'd show it beside the lit row on screen 10, then play it as the episode opens. It should not be a stop of its own |
| 12 | **Choosing the next fight** | No | Which fight, by flying to it | **Not a screen.** Game Design's rule: the next fights are places on the ring you are flying, each shows itself in the world, and a small marker at the screen's edge points to it. I'd keep that. Whether the map may also do this job is the one question for Orb (section 4) |
| 13 | **Arriving at a fight** | No (a quick fight has its intro, which any press skips) | Nothing | **A moment.** Two or three lines at the edge of the screen, over play |
| 14 | **Taking a reward** | No | Which of three | **Not a screen.** Three marks on the ground after a fight; fly through one |
| 15 | **Story card between fights** | No | Nothing (any press skips) | **A moment**, at the screen's edge while you fly on |
| 16 | **Player two joins** | Partly: "Player two: press any button to join" exists in a quick fight | Player two only: which fighter | A small card in player two's own corner, their last fighter lit, A to fly in. Player one's game never stops. Which fighters a guest may bring needs a ruling (section 4) |
| 17 | **Pause** | Yes | Resume, or one of the side doors | In the campaign it adds the map, read-only: where you are, where the fights are, where your partner is. Also the computer partner's one order (stay close, or go ahead) and **Leave the episode** |
| 18 | **A fight lost** | No | Nothing | **A moment.** A friend flies in and you play on as them (Game Design's rescue) |
| 19 | **Episode over** | No | Next episode, or back to the planet | "Next time": who is coming and where. What changed on the planet, as places only. What you earned. A lost episode ends on "To be continued" and says what the next one opens with |

### After, and around

| # | Screen | Today | You decide | Notes |
| :-- | :--- | :--- | :--- | :--- |
| 20 | **Match over** (a quick fight) | Yes | Play again, or leave | The only results screen today. Its panel covers player one's name plate (UI's note) |
| 21 | **Settings** | Yes | One option at a time | About 100 rows over seven tabs; Controls alone has 39. Out of this prototype's scope, but a blind tester will tell us if it is too long |
| 22 | **Remap controls, How to play, About, Send feedback** | Yes, in the older look | Reading, or one small job | How to play's "Reading the fight" page describes things the game no longer draws (UI's note) |
| 23 | **Close the game?** | Yes | Close, or stay (Stay is lit) | Good as it is |

## 3. What the map changes about this picture

- **Screens that ask something:** Home, Set up the match, Whose story, New story, The planet, Pause, Episode over, Match over, Settings. Nine.
- **Moments that ask nothing and never stop play:** the episode card, arriving, rewards, story cards, the rescue. Five.
- **Choosing the next fight** stays in the world, by flying.

The campaign adds only three real screens to the game (8, 10 and 19), plus two small ones (9 and 16). That is the whole build for UI if the directions hold.

## 4. What I could not settle (for the EP to route)

1. **For Orb, the one question:** on the campaign's map, do you also want to choose your next fight inside an episode, or should the map only show you where the fights are while you choose by flying to one?
2. **Game Design:** is the save one per custom fighter (Orb's 31 October idea), and does "Whose story" then come before the three kinds of story?
3. **Game Design:** when player two joins in the middle of a fight, which fighters may they bring: their own saved fighter, any roster fighter as a guest, or both?
4. **Game Design:** what does **Leave the episode** do: come back at the start of the fight you left, or does the episode air as lost?
5. **Game Design:** does every episode start at the fighter's home, or where the last one ended? The map draws this either way, but it changes what "Continue" shows.
6. **UI:** may Home hide the rows that are not playable, rather than show "Coming"? The testers' build already hides two.

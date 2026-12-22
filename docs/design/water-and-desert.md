# How much sea and how much desert, with the plates on

Game Design, 22 December 2026, on the Executive Producer's ask. The numbers for World's fix B ([planet-with-bones.md](../world/planet-with-bones.md)). **Counted on paper** with Research's port of the planet, 12 planets, Medium size ([water.mjs](runs/water-and-desert/water.mjs), seconds to run). Nothing ran in the game. *First values.*

## 1. The water setting

| | Dry | Less | **Normal** | More | Ocean |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **`landShare`** | **0.95** | **0.88** | **0.80** | **0.65** | **0.50** |
| Land it gives (least to most of 12 planets) | 91% (89 to 94) | 84% (78 to 88) | 76% (70 to 84) | 58% (52 to 66) | 43% (39 to 49) |
| Land at that step on today's planet | 86% | 81% | 75% | 62% | 48% |
| Fights that would be over a third sea, with no starting rule | 4% | 7% | 13% | 23% | 33% |
| Dry spots that pass the sea rule | 95% | 91% | 84% | 69% | 55% |
| Sea on the starting side, with the rule | 6% | 11% | 16% | 32% | 45% |

*A fight here is 300 body heights long. Research's 9% at 0.8 is for 200.*

- **Normal stays the planet we've been playing.** It's also the value `plates-b.json` should hold.
- **The ends go further than today's,** so each shows its word. Orb asked for a planet "with barely any water": Dry leaves 9% sea. Ocean is mostly sea on all 12 planets. At 0.55, some were still mostly land.
- **The sea rule ([rulings](rulings-2026-12-22.md) §6) is the same at every step.** Even on Ocean all 12 planets have fair starts. The place picker's half-land flight holds too: 31% of flights pass, and every planet has one in its first 16 tries ([rings.mjs](runs/water-and-desert/rings.mjs)).
- **If Ocean fails World's checks** with few towns or a cold climate, pull it back to 0.55.

## 2. Desert on a normal planet

**Desert 10% of the land, and no more than 12. Desert and savanna together 25%, and no more than 28.** That's today's planet (11 and 25).

**Forest matters more.** At 0.8 with today's climate numbers, desert goes from 11 to 15%, but **forest, jungle and wetland fall from 28% to 16%.** Trees are something to be thrown through, and sand's holes are shallower than soil's and have no hard edge. So **forest, jungle and wetland: 25%, and no less than 22.**

| Of the land, at Normal | Desert | Savanna | Forest, jungle, wetland |
| :--- | ---: | ---: | ---: |
| **What I want** | **10%** | **15%** | **25%** |
| Today's planet | 11% | 14% | 28% |
| Plates at 0.8, climate as it is | 15% | 17% | 16% |
| The same, mountains taking less of the wind's rain (`rainOro` 0.35 to 0.15) | 10% | 14% | 25% |
| The same, wetter everywhere instead (`moist.bias` 0.17 to 0.21) | 11% | 17% | 20% |

**The first way reaches it.** World picks the way and the number. It has to apply only with the plates on, because today's planet reads the same numbers.

**The other steps follow by themselves.** Don't correct them. With `rainOro` 0.15, desert is 16% on Dry, 13% on Less, 5% on More and 3% on Ocean. Dry with a Hot climate gives 25% desert and 17% savanna, which is close to Orb's "large desert world".

## 3. In this order

1. World's fault A first, or a second match on the same planet keeps the old ground under a new setting.
2. The water steps, then the climate.
3. Then count again: Research's table, and my figures in [where-a-fight-starts.md](where-a-fight-starts.md), which were taken at 0.6.

| Row | Pass |
| :--- | :--- |
| Land at each step, 12 planets, in the game's own ground | Within 3 points of the table |
| Each step against the one before | More sea on every planet |
| Desert; desert and savanna; forest, jungle and wetland, at Normal | 8 to 12%; 22 to 28%; 22% or more |
| Planets with a start that passes the sea rule, every step | All |
| Dry with Hot | Desert at least 20% of the land |

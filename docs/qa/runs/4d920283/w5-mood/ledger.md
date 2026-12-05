# The impulse ledger (Simulation's mood_ledger.gd; the masher added by ledger_make.js), seeds 1-12. Points a minute.
| | Easy CPU 14 Nov | Easy CPU window 4 | Easy CPU window 5 | Easy masher window 5 | Medium CPU window 5 |
| :--- | ---: | ---: | ---: | ---: | ---: |
| matches | 12 | 12 | 12 | 12 | 12 |
| mean length, s | 350 | 478 | 262 | 181 | 357 |
| calm / tense / frenzied % | 35.4 / 48.5 / 16.1 | 60.5 / 37.2 / 2.3 | 48.6 / 44.3 / 7.0 | 5.7 / 9.3 / 84.9 | 44.1 / 50.1 / 5.8 |
| act 2 / 3 / 4, median s | 97 / 168 / 258 | 161 / 293 / 410 | 95 / 135 / 188 | 73 / 92 / 129 | 112 / 172 / 239 |
| brawlLight, points a minute | 127.2 | 60.5 | 116.6 | 246.3 | 97.8 |
| flurryClose, points a minute | 8.0 | 5.5 | 6.8 | 70.7 | 6.3 |
| (both aggressive, +1 a tick), points a minute | 31.8 | 38.8 | 35.7 | 49.0 | 30.2 |
| strike, points a minute | 13.4 | 9.9 | 6.4 | 28.8 | 5.2 |
| chainLink, points a minute | 6.2 | 7.0 | 5.3 | 21.3 | 4.0 |
| parry, points a minute | 13.2 | 9.4 | 13.0 | 9.7 | 20.7 |
| beamLands, points a minute | 13.0 | 12.5 | 18.1 | 13.1 | 7.7 |
| regionBroken, points a minute | 5.6 | 4.5 | 7.5 | 12.8 | 7.3 |
| brawlHeavy, points a minute | 6.3 | 10.5 | 8.2 | 6.7 | 9.9 |
| finisherStart, points a minute | 4.1 | 2.7 | 6.3 | 9.9 | 6.0 |
| heavyStrike, points a minute | 5.3 | 9.3 | 5.7 | 1.9 | 8.5 |
| brawlMedium, points a minute | 3.9 | 7.8 | 4.0 | 2.5 | 7.5 |
| clash(decisive), points a minute | 5.9 | 2.3 | 3.7 | 0.0 | 7.7 |
| landmarkFall, points a minute | 5.9 | 2.5 | 5.0 | 1.4 | 3.2 |
| knockback, points a minute | 2.5 | 1.1 | 1.4 | 5.3 | 2.5 |
| clash(double hit), points a minute | 3.2 | 0.0 | 2.8 | 0.9 | 0.2 |
| guardBreak, points a minute | 2.6 | 2.9 | 2.5 | 0.0 | 3.0 |
| buildingLaunch, points a minute | 1.0 | 0.5 | 0.6 | 0.5 | 1.3 |
| buildingChain, points a minute | 1.1 | 0.8 | 0.4 | 0.0 | 0.6 |
| all gains, points a minute | 260.5 | 188.8 | 249.7 | 480.9 | 229.6 |
| decay, guarded rate and clamps, points a minute | -250.3 | -181.4 | -236.7 | -460.1 | -220.0 |

# The same on 4d920283 with data/fight/mood.json rates.proportional.on = true (a scratch copy; nothing else changed), against as shipped.
| | Easy CPU as shipped | Easy CPU decay on | Masher as shipped | Masher decay on | Medium as shipped | Medium decay on |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| matches | 12 | 12 | 12 | 12 | 12 | 12 |
| mean length, s | 262 | 262 | 181 | 181 | 357 | 357 |
| calm / tense / frenzied % | 48.6 / 44.3 / 7.0 | 14.2 / 66.9 / 18.9 | 5.7 / 9.3 / 84.9 | 3.9 / 15.4 / 80.7 | 44.1 / 50.1 / 5.8 | 17.7 / 59.9 / 22.4 |
| act 2 / 3 / 4, median s | 95 / 135 / 188 | 95 / 135 / 188 | 73 / 92 / 129 | 73 / 92 / 129 | 112 / 172 / 239 | 112 / 172 / 239 |
| brawlLight, points a minute | 116.6 | 116.6 | 246.3 | 246.3 | 97.8 | 97.8 |
| flurryClose, points a minute | 6.8 | 6.8 | 70.7 | 70.7 | 6.3 | 6.3 |
| (both aggressive, +1 a tick), points a minute | 35.7 | 35.7 | 49.0 | 49.0 | 30.2 | 30.2 |
| strike, points a minute | 6.4 | 6.4 | 28.8 | 28.8 | 5.2 | 5.2 |
| chainLink, points a minute | 5.3 | 5.3 | 21.3 | 21.3 | 4.0 | 4.0 |
| parry, points a minute | 13.0 | 13.0 | 9.7 | 9.7 | 20.7 | 20.7 |
| beamLands, points a minute | 18.1 | 18.1 | 13.1 | 13.1 | 7.7 | 7.7 |
| regionBroken, points a minute | 7.5 | 7.5 | 12.8 | 12.8 | 7.3 | 7.3 |
| finisherStart, points a minute | 6.3 | 6.3 | 9.9 | 9.9 | 6.0 | 6.0 |
| brawlHeavy, points a minute | 8.2 | 8.2 | 6.7 | 6.7 | 9.9 | 9.9 |
| heavyStrike, points a minute | 5.7 | 5.7 | 1.9 | 1.9 | 8.5 | 8.5 |
| clash(decisive), points a minute | 3.7 | 3.7 | 0.0 | 0.0 | 7.7 | 7.7 |
| brawlMedium, points a minute | 4.0 | 4.0 | 2.5 | 2.5 | 7.5 | 7.5 |
| knockback, points a minute | 1.4 | 1.4 | 5.3 | 5.3 | 2.5 | 2.5 |
| landmarkFall, points a minute | 5.0 | 5.0 | 1.4 | 1.4 | 3.2 | 3.2 |
| guardBreak, points a minute | 2.5 | 2.5 | 0.0 | 0.0 | 3.0 | 3.0 |
| clash(double hit), points a minute | 2.8 | 2.8 | 0.9 | 0.9 | 0.2 | 0.2 |
| buildingLaunch, points a minute | 0.6 | 0.6 | 0.5 | 0.5 | 1.3 | 1.3 |
| all gains, points a minute | 249.7 | 249.7 | 480.9 | 480.9 | 229.6 | 229.6 |
| decay, guarded rate and clamps, points a minute | -236.7 | -233.8 | -460.1 | -456.4 | -220.0 | -218.6 |

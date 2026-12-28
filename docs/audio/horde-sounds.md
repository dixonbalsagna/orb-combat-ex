# The horde's sounds (Audio and Music, 2026-12-06)

Sounds for the horde's first size (`docs/sim/pending/horde-first-size/README.md`; Encounter's cues in `sim/director/horde.gd`). **Heard only in a horde match.** With the horde switch off the sim sends none of these cues and the match sounds as before. All of it is made by code that AI wrote; **nobody has listened to it.**

Code: `audio/audio_horde.gd`. Numbers: `audio/data/horde_cues.json`. Check: `audio/tools/horde_sound_check.gd`. No outside audio: the new sounds are our own synthesis, the rest are the brawl's existing ones at their own pitch and level.

## Cue to sound

Chunky and lower (Orb): the pack's frequent sounds are quiet, short and capped, so a crowd never piles up; what a player must not miss is louder and ranks higher.

| The sim says | Sound | Why it is that |
| :--- | :--- | :--- |
| `horde_wave` | `horde.wave`: a low two-note horn, 0.9 s, in the middle of the screen | the wave starts; the UI's wave line says which |
| `horde_arrive` (fodder, bruiser, speedster) | the entrance's whoosh at the body: higher for a fodder, lower and a little louder for a bruiser, highest for a speedster | quiet and capped at 3: bodies arrive about twice a second late on |
| `horde_wind` | the wind-up's gather at the pack body, by its kind | the tell for a blow coming; quiet, capped at 3 |
| `horde_wind`, "behind" | a louder, lower gather with a knock under it, ranked above the hits | **the one the player cannot see.** It is a caption too |
| `horde_pack` "miss", "dodged" | the brawl's whiff (the dodge a little louder) | the pack's blow found nothing |
| `horde_pack` "blocked" | the brawl's perfect-block thud | the strong block, timed: the brawl's own sound for it |
| `horde_pack` "hit", "guarded" | **silent on purpose** | the blow's own damage already makes the hit or the blocked sound |
| `horde_blow` "start" | a quiet whoosh at the player, higher for a light blow, lower for a heavy | the swing's answer on the press, before it lands |
| `horde_blow` "air", "whiff" | the brawl's whiff | a swing at nothing, or one that came up short |
| `horde_blow` "off" | **silent on purpose** | the dodge or guard that called it off has its own sound |
| `horde_fall` "dropped" | **the finish**: `horde.fell`, a deep crunching thud under the last light's own knock; a bruiser heavier, a speedster higher (below) | a body felled by a light blow |
| `horde_fall` "sent" | a medium thud, low, with a whoosh under it | a medium blow sends it 1 bh |
| `horde_fall` "launched" | the heavy hit, low | a heavy blow launches it; the launch's own sounds come with it |
| `horde_fall` "sent", the second time | **silent on purpose** | the same word comes again when the body lands and goes away; it has fallen once |
| `horde_worn` "half", "quarter" | `horde.heart`: two low thumps, 0.4 s; the quarter louder and lower | the player's body wearing down; each said once |
| `horde_last` | the same thumps, lowest and loudest, on the brink's caption line | the last legs: one more blow puts them down |
| `horde_down` | `horde.down`: a falling tone with a thud, 0.7 s | a player goes down |
| `horde_up` | `horde.up`: a rising swell, 0.6 s | a downed partner is up again at the wave's end |
| `horde_join` "fresh", "back" | the beam trial's rising surge, quiet | a pad took a seat |
| `horde_leave` | its falling surge, quiet | a pad let go |
| `horde_rest` | the ring's low settle, quiet, in the middle of the screen | the breather between waves |
| `horde_lone` | **silent on purpose** | the pack thins quietly, as the rule says; a sound would read as danger, and the wave line shows the new count |
| `horde_over` "cleared" | the horn and the swell, higher | the run is won |
| `horde_over` "down" | the fall and the settle, lower | every player is down |
| `horde_over` "time" | the settle, lowest | the backstop |

No sound is silent without its reason in the data (`horde_cues.json`, the `silent` keys), and the check reads them.

## The finish (a light that fells)

With the tougher pack a weak enemy takes three lights, so the third has to read as a finish and not as more of the same (the stand-in's ask, 2026-12-11). The first two are the brawl's light hit. The one that fells is that hit plus `horde.fell`, one voice in the falls' class and cap: two falling tones (118 to 46 Hz and 190 to 78 Hz), a soft low noise, a sub rumble and a little rubble, three takes so a run of knock-outs does not sound stamped. **Retuned 2026-12-12 beside the chunky light** (the build Orb plays: `chunk_cues` on, the plain light's heard centroid 555 Hz, not the thin light's 1,020): the first version was tuned beside the thin light and its mids put it above the chunky one. The new one has less drive, no mid noise and a stronger low body, and sits 2 dB hotter (`horde_fall` "dropped" -1 dB, was -3). Beside the chunky light the felling blow's heard centroid is 440, 452 and 405 Hz (fodder, bruiser, speedster) against the light's 555; beside the thin light 834, 769 and 661 against 1,020.

Measured as the blows play on main's data, thin light (`horde_sound_check`, "the felling blow"; the table is the first version, before the retune):

| | Peak | First 250 ms | Audible |
| :--- | ---: | ---: | ---: |
| A light that fells nothing | -8.4 dB | -26.0 dB | 65 ms |
| Fells a fodder (was) | -5.7 dB | -23.5 dB | 124 ms |
| **Fells a fodder (now)** | **-3.2 dB** | **-19.1 dB** | **210 ms** |
| A heavy launches a fodder | +1.4 dB | -11.2 dB | 881 ms |

So the finish is about 7 dB over the lights before it and stays about 8 dB under a launch (a bruiser: 10 dB over, 6 dB under; a speedster: 7 over, 8 under). The levels are one number each in `horde_fall` "dropped". Nobody has listened to it.

After the retune, beside the chunky light (first 250 ms, fodder / bruiser / speedster): 6.1 / 8.0 / 6.2 dB over the plain light (was 4.4 / 6.8 / 4.5), peak 1.7 / 0.4 / 1.2 dB under 0 dB, still under a launch's. The check compares each sound with the light the state really plays, so it holds on main's data and in Orb's state. Nobody has listened to the new one either.

## The roof send (a felled body down through a house)

World's roof send (`data/biomes/roof.json`, off on main; Game Design, rulings 2026-12-11 §1 and §1c). The sounds are behind the same switch: off, a house sounds as it always did and nothing new is rendered. They are read off the building events: a `building_hit` on a house by a body carrying the roof send's mark.

| What happens | Sound | In place of | Voices |
| :--- | :--- | :--- | :--- |
| The body goes through the roof | `horde.roof.crash`: a low thump, three timber knocks, a splintering and a clatter of tiles (0.5 s, three takes) | that house's `build.hit` | the building hit's class, cap 2, rank 57 |
| The house stands, holed (tiers 1 and 2, the first send) | `horde.roof.settle`: from 0.3 s after, two groans of the frame, a few tiles dropping, one beam landing (1.2 s, two takes) | that house's `build.crack` | the crack's class, cap 2, rank 44 |
| The house comes down (the second send, or tier 3 up) | the crash, then the buildings' own `build.fall` | the crash is in place of `build.hit`; the collapse is unchanged | as before |

Measured on a staged send (`horde_sound_check`, "the roof send"):

| | Peak | Loudest 250 ms |
| :--- | ---: | ---: |
| Today's hit and crack on a house | -4.7 dB | -22.0 dB |
| **The crash** | **-7.5 dB** | **-21.5 dB** |
| The settling | -17.0 dB | -27.9 dB |
| **Second send: crash and collapse** | **-3.7 dB** | **-15.6 dB** |
| A heavy's launch and a building's fall (the ceiling) | +0.6 dB | -10.9 dB |

The crash is heavier than what it replaces with less of a spike, and its heard centroid is lower (694 Hz against 756). The levels are one number each in `horde_roof`. The two captions are the ones a building hit and a cracked wall already had. Nobody has listened to it.

## The fall flight (a felled body flies on in another slot)

Simulation's fall flight (GB-019, `docs/sim/fall-flight-api.md`; `data/fight/horde.json` `flight.enabled`, off on main): a felled body moves into a flight slot (5 to 8) in mid-flight, on cue `horde_carry`, so its place can refill at once.

- **`horde_carry` is silent on purpose.** It is the same body on the same flight, so nothing new sounds.
- **What is held by slot goes with the body** (`audio_horde.gd` `begin`): whether this body's fall has been heard (so its landing stays silent), and its footfall timer. This happens before any event of the tick is read, because the sim renames the tick's events to the new slots.
- **Nothing else follows a pack body.** The whoosh of a medium's send is a one-shot placed where it starts, pack bodies have no voice, and Pile-On refuses beams, so no loop is attached to one.
- **The case that would have gone wrong:** a body lands in a flight slot, and on the same tick another is carried into it. With nothing handed over, the old landing sounds (far above the screen) and the new fall is lost.

Checked (`horde_sound_check`, "the fall flight"): one fall flown twice from the same start, left in its place and carried, makes the same sounds at the same places until it lands (a medium's send and a heavy's launch, three seeds each); the same-tick case, staged and in a real match, with a control; all nine slots.

## The flurry's half (a light that counts half on a grunt)

Game Design's rulings 2026-12-11 section 7 (Encounter's `gb020-flurry`; `data/fight/horde.json` `blow.flurry.enabled`, off on main until the look gate): a light, or a bolt, that lands on a bruiser or a speedster within 12 ticks of the same seat's last light on that body counts half, and the blow's cue says so: `horde_blow` text `half`, its actor the seat, its source the body's keys. Game Design asked for a lighter hit: the spark smaller and the sound duller.

- **The cue has no voice of its own.** The light's hit is the brawl's (`impact.light`, from the damage event), and a second voice on top would be louder, not lighter. So `audio_horde.gd` keeps this tick's halves, and `audio_brawl.gd` asks (`take_half`) for each plain light hit it makes whether it is one of them: the seat's light on the body with those keys. If so it plays `horde.half` at the level and pitch the `half` rule names (-3 dB, pitch 0.9, on top of the light's own flurry climb), in the plain light's own class, cap and rank. Each half lightens one hit; a guarded light and a medium are never lightened.
- **The sound.** `horde.half` is new, four takes: two soft low tones (165 to 78 Hz and 98 to 50 Hz) and a low noise, with the click and every bright part left out, and short. **Retuned 2026-12-12 beside the chunky light:** heard centroid 404 Hz against the chunky light's 555 (and the thin light's 1,020); 28 ms audible against 81 (65); 8.0 dB under the plain light's peak and 10.4 dB under its first 250 ms (7.0 and 7.9 beside the thin light). The first version's 540 Hz was no duller than the chunky light. In a run (the brawl's rattle from the fourth light), each half is still at least 2 dB under the plain light of its place.
- **Behind the flurry.** With the flurry off the sim sends no `half`, so nothing changes; the sound is warmed only when `blow.flurry.enabled` is on. With the horde cues' `enabled` false, no light is lightened.
- **Not done: bolts.** A bolt that counts half says `half` too, but a bolt's hit is not the brawl's light hit (it goes through the shot's own damage and the blast rules, and I did not follow how a bolt on a pack body sounds today), so its sound is not lightened and the cue is left unused for it. If Orb wants bolt halves lighter too, that is a second small piece of work.

Checked (`horde_sound_check`, "the flurry's half", and a real masher match with the flurry on): the rule and its sound; a half is one voice, smaller, duller and no longer than the plain light, over three seeds; a half for another body or another seat, a guarded light and a medium stay plain; one half lightens one hit; the cue alone is silent; a run of eight lights; the file's `enabled` false; and a masher's 76 halves in 409 grunt lights, each heard as one lighter hit.

## A held X is the flurry (Game Design, rulings-2026-12-20 section 2b)

Written ahead of Combat’s build (`blow.held.enabled`), and not yet heard in a real match. It sounds as one on one’s burst does: the small-blow knock, then the full light as the blows slow, the pitch settling about three semitones.

- It needs the burst’s `start` and `end` cues, as one on one sends them (actor the seat, `end`’s `k` the blows thrown). Pile-On’s hit path sends no `blow` cue, so `audio_brawl.gd` reads the gaps off the hits.
- From the third blow a grunt says `half`. In a held run that no longer swaps in `horde.half`, which would have left six of the eight opening blows about 9 dB under a tap. A tap’s half is unchanged.
- A catch in the air keeps the juggle’s climb, so the count is still heard.
- A held blow must send no `horde_blow` `start` or `air`, or each adds a swing’s whoosh.

Without the burst’s `start` cue nothing here changes. Checked in `brawl_check` (staged).

## A blow from the rear third (only with Pile-On's `play.rear` on)

Game Design's rulings of 13 December, section 5: blows from the rear third are rare (about 5 a minute a player at Medium, never closer than 8 s at one player), and every one is warned 30 ticks ahead. The warning is made to be heard at that rate. With `play.rear` off the `*/behind` sound above plays exactly as before.

| | |
| :--- | :--- |
| **Sound** | `horde.behind`: two short knocks, 0.13 s apart |
| **Over the fight** | Its own bus (`Alert`); effects, voices, music and wind dip 9 dB for a third of a second (6 dB with two players) and are back before the blow |
| **Whose** | With two players the second's is about five semitones higher. A voice each, so one never cuts the other's |
| **Where** | The attacker's side, the pan held at 60%; never cut by distance |
| **Caption** | `[attack from behind]`, class `horde.behind`, as before. It does not say which player |

Everything is in `audio/data/horde_cues.json`, block `rear`. `pick` chooses the sound: `knocks` (the default) or `layers` (the old warning with both its layers, louder, the same dip). The choice between them is Orb's and is still open.

## The knock and a bruiser's guard (Game Design's rulings of 20 December)

- **The knock** (`horde_knock`, every blow that doesn't break): no sound of its own. The blow's own hit is the sound; the knock is where the body goes.
- **A bruiser's guard** (`horde_guard`, from the third wave): the blow that meets it sounds as the fight's blocked hit, lower (`impact.guard`, pitch ×0.8, 1 dB under), in the blocked hit's voices, with its `[blocked]` caption. A heavy goes through and sounds as itself. A guarded bolt keeps its bolt sound.

## The juggle (Game Design's rulings of 20 December; only with `juggle.enabled` on)

| Moment | Sound | Cue |
| :--- | :--- | :--- |
| A body breaks open | `horde.break`, a short low crunch over the blow that did it; lower for a bruiser. Caption `[broken open]`, 2 voices | `horde_break` |
| Each follow-up blow on it | the fight's own hit, half a semitone higher and 0.5 dB louder for each, up to the sixth (3 semitones, 3 dB). The flurry's quieter rattle does not apply to them | `horde_juggle` |
| First bounce, left alone | the felled thud, quiet and a little higher | `juggle_land` "bounce" |
| It lands and lies | the felled thud | `juggle_land` "lie" |
| Off a wall or a slope | the felled thud, small and higher | `juggle_rebound` |
| A slam lands | `horde.slam`, a deep hit with grit, and the crater's own crash after it, 6 ticks later and as loud as any crater (started together, the crash was 15 dB over the hit and buried it); a little smaller for a down strike's. Caption `[slam]`, 2 voices, ranked just under the rear warning | `horde_slam` |
| The send, the drive down, the body put down | no sound of their own | |

The step and its stop are the `juggle` block of `horde_cues.json`. Nothing here dips the rest of the mix.

## The aimed finish (Game Design's rulings of 20 December, section 2a; only with `juggle.finish.enabled` on)

The blow that ends a juggle goes where it is pointed. All six ways other than the spike (the sixth goes back past you) get the spike's weight from the sounds the pack already has. The spike is as it was.

| Moment | Sound | Cue |
| :--- | :--- | :--- |
| The finishing blow | the fight's own hit and launch, and `horde.slam` under them: up 1.0, up and away 0.97, into a building 0.95, across 0.9, down and away 1.1, back past you 1.05. Past the cap or a shot, 2 dB under. Class `horde.finish`, 2 voices, no caption | `horde_finish` |
| It comes down and stops | `horde.fell`, low (0.85), a bruiser heavier. None if it is still in the air when the count ends it | `horde_fall` "down" |
| It digs a hole | the crater's crash, 6 ticks behind the body, as after a slam | the crater |
| It goes along the ground | the skid tear, from the first tick of the slide however slow | the slide |

The sim counts a finished body when it stops and moves it off the field on the same tick, so the tear never sees it stop and gives it no heap. The thud is the stop. The same was true of its cry: the pain grunt went to the nearest fighter left, so your own fighter cried out when an enemy you threw landed. A hurt body that has left the field now says nothing (`audio_cues.gd`).

## Charged strikes (rulings of 20 December, section 5; only with `charge.enabled` on)

B and the right stick's strike are held and thrown at their release. The fight's stage flashes are seen but were silent, because their sound is in the co-op set, which is off.

| Moment | Sound | Cue |
| :--- | :--- | :--- |
| The press | none, so a tap sounds as it did | `horde_charge` "start" |
| Level 1 (12 ticks) | the fight's charge hum | `stick_stage` 1 |
| Level 2, when the hold can go higher | a quiet, low tick | `stick_stage` 2 |
| The top: level 3, or the most the fighter's power allows | the fight's full-charge tick, once a hold. Caption `[charged]` | `stick_stage` |
| A stage the energy will not pay | the dull knock | `stick_stage` "capped" |
| Release | the hum is cut; the blow is the sound | `horde_charge` "release" |
| A level 2 blow lands | the heavy, 1 dB louder and a semitone lower | its damage |
| A level 3 blow lands | the heavy, 2 dB louder and two semitones lower, with a second, much lower hit under it (class `hit.under`, 1 voice). The limiter takes back most of a louder hit, so the low one is what makes it different | its damage |
| Spoiled | the hum is cut; `horde.spoil`, a short falling fizzle and a thump, 5 live ticks later so the blow that spoiled it is heard first. Caption `[charge lost]`, ranked under the rear warning | `horde_charge` "spoiled" |

With the co-op set switched on, its own stage ticks and knock play instead of mine, and only the hum is added. Every number is in the `charge` block of `horde_cues.json`. The hum is under a second long, so a very long hold goes quiet after the full tick.

## A beam through the pack (rulings of 20 December, section 5; only with `beams.enabled` on)

The beam's front passes the bodies one at a time, a few ticks apart (measured: mostly one a tick, up to about half a second from the first to the last). Each one used to make its own heavy hit, and a felled one a launch thud besides.

| Moment | Sound |
| :--- | :--- |
| The first body a beam takes | `horde.sweep`, one tearing rush, 5 live ticks later so the beam's own blast (usually the same tick) is heard first. Louder for each further body on that tick (1.5 dB, up to three) and for the beam's stage (0.5 dB, up to stage 5) |
| Each body after it | a small thud (`horde.fell`, quiet and a little higher), 2 voices |
| A body it breaks open | the crunch, as for a blow |
| A body it fells | no fall or landing sound of its own |

No caption of its own: the beam has `[beam]`. A fighter caught in a beam keeps the fight's sounds. Every number is in the `sweep` block of `horde_cues.json`.

## The partner inset (rulings of 20 December, section 8; only when Camera's strip opens one)

Camera's strip shows your partner's big moment. The host calls `AudioCues.partner_inset(S, kind, partner_slot)` once for every stakes moment (the partner in danger), whether or not a strip opens, unless it is in your own picture, and for an awesome moment (a big one) only when its strip opens; never for a hold, an Up hold, a show-off or the voice panel. The strip is render-side, so with its switch `partnerInset` off nothing calls it and nothing changes.

| Kind | Sound |
| :--- | :--- |
| Stakes | `inset.stakes`: a low swell that falls and settles into one soft heavy thump (about 0.55 s) |
| Awesome | `inset.awesome`: a low, warm rise that opens up, a fifth above itself (about 0.5 s) |

- In the middle, not panned to the partner. One voice each. UI's caption line is by the cue's class (`inset.stakes`, `inset.awesome`) and names the partner from the cue's group, `inset.<partner slot>`, because the nearest fighter would be wrong. 11 dB under a heavy hit at its peak (about 11 dB over its loudest quarter second), rank 52.
- Never over a tell: a one-shot sound of rank 66 or more (the rear warning, the brink call, a perfect block, the wave's horn, a knock-out) holds it until 20 ticks after the last one, checked every tick, and it is dropped after 90. A loop, like the wind bed, is no tell.
- At least 3 s between two cues of one kind.
- The cue sounds from that tick's consume, not from the call, because the tick's own tells are only known there. Every number is in the `inset` block of `horde_cues.json`.

## Captions (to agree with UI through the EP)

The sounds that carry meaning and are not already shown get a line; Accessibility watches H2 and H6. Captions are matched on a sound's voice class, so the lines are rows in `ui/data/sound_captions.json` and words in `terms.json`. A ready draft is in the park (`grant-ui-horde-captions.patch`), data only, for UI to read and run `hud_check` on.

| Class | Line | Priority | Why |
| :--- | :--- | ---: | :--- |
| `horde.down` | {name}: down | 96 | a player goes down; no other sound says it |
| `horde.up` | {name}: back up | 84 | the same, getting up |
| `horde.behind` | Attack from behind (with its side) | 82 | **the case a sound-off player cannot see** |
| `horde.worn` | {name}: wearing down | 72 | the body's stages are pictures (VFX, Animation) and these thumps |
| `coop.brink` (the last legs) | {name}: nearly beaten | 95 | the brink's own line, so one line says it |
| `miss`, `block.perfect` | Miss, Perfect block | 22, 58 | the brawl's existing lines |

**No line, and what shows it:** the wave (the wave line), the breather (its line), the end (the result card), a join and a leave (the join note), arrivals, wind-ups, swings and falls (seen, and too many to read), and the silent ones above.

## Not decided here

- **The music.** `AudioScore` reads a horde match as any match; no horde music or sting is added. If Orb wants the waves to have a tune, that is a brief.
- **Counts.** In the check's real match (200 seconds, a pad that presses four times a second, which is more than most players) a minute held about 250 swings, 117 arrivals, 141 falls, 49 plain wind-ups and 38 from behind. That is a busy ear, with the hits on top. If it is too dense once heard, the levels and caps are one number each in the data.

## To listen for, once a horde match can be played

| # | Do | Listen for |
| --: | :--- | :--- |
| 1 | Start a horde match and fight a wave. | A horn as the wave starts. Do the arrivals, wind-ups and falls make a crowd you can hear, or a clutter? |
| 2 | Stand with your back to a wave's pack. | The knock that says "from behind". Is it clear without being annoying? |
| 3 | Let the pack hit you until you wear down. | Two soft thumps at half and quarter, a slower one at the last legs, a fall when you go down. |
| 4 | Clear a wave. | The settle. Then the horn again. |
| 5 | Any of them | Anything tinny, or lost under the music? |

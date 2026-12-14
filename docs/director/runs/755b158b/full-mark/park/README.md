# A full B that was stopped came back as your next punch

Encounter, 2026-12-13. **Real, fixed and tested.** Mine alone, no grants. Run record: [runs.md](../../runs/755b158b/full-mark/runs.md).

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/full-mark/full-mark.patch

## What happened

1. You hold B from a distance and let go, so you fly in.
2. Something stops you on the way: a hit, or your own dodge.
3. You press Y, or tap B, and it lands within 40 ticks (two thirds of a second) of letting go.
4. It landed as the B you'd already lost.

| B let go | Next press | Should do | Did | With the fix |
| :--- | :--- | ---: | ---: | ---: |
| Full | Y | 23.0 | **92.1** | 23.0 |
| Full | B tapped | 55.2 | **92.1** | 55.2 |
| Short of full | Y | 23.0 | **55.2** | 23.0 |

A hit and a dodge gave the same numbers. The flight leaves a mark saying "this one arrives as a B". Only the start of a brawl took it off, so a flight that never arrived left it on.

It needs the `grabCharge` switch. That's on in Orb's copy and off on main.

## The fix

The mark goes when the flight ends, however it ends: stopped, arrived, or met halfway. Three calls in `sim/director/bands.gd` and one small function in `brawl.gd`.

## Can the computer get it?

**On main, no.** The switch is off, so the mark is never written.

**In Orb's copy, possible by the code, never seen.** In 12 computer matches of two minutes in Orb's state, 8 of them on Hard, no charge outlived its brawl, which is the first thing it needs. The Hard ones began 20 charges, so that's a small sample. All 12 play the same with and without the fix.

## Rows, in `grab_charge_check`

Six: a full B stopped by a hit or a dodge, then Y or a tapped B; and a B let go before full, stopped either way, then Y. Each must land inside the 40 ticks and do what the same press does with no charge before it. All six fail on `20c679aa0` and pass with the fix, on main's data and in Orb's state.

## Order

This first, then [stick-charge](../stick-charge/) (its patch applies on this unchanged), [charge-causes](../charge-causes/), [own-ending](../own-ending/).

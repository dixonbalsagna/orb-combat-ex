# ring_check: the runs (Encounter, 2026-12-12)

## As it was (swing_check), on 8e1433514

| Check | Time | Main's data | Orb's state | Orb's state, Pile-On off | Plan | Stale or a fault |
| :--- | ---: | :--- | :--- | :--- | :--- | :--- |
| `swing_check` | 97 s | ok | **2 red** | ok | keep | not read yet |

- `swing_check`, orb: 2 row(s) failed
    - planet 7: swings ran (0, of which 0 big, on 0 ticks)
    - planet 11: swings ran (0, of which 0 big, on 0 ticks)

## Repaired and renamed, the same commit with the patch laid over it

| Check | Time | Main's data | Orb's state | Plan | Stale or a fault |
| :--- | ---: | :--- | :--- | :--- | :--- |
| `ring_check` | 103 s | ok | ok | keep |  |

main:

    ok    planet 7 side 1: a -110.1 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 7 side -1: a -101.2 degree turn brings city 2 onto the line (0.000 off)
    ok    planet 3 side 1: a -116.6 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 3 side -1: a 66.2 degree turn brings city 2 onto the line (0.000 off)
    ok    planet 11 side 1: a 68.1 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 11 side -1: a 51.9 degree turn brings city 2 onto the line (0.000 off)
    ok    planet 13 side 1: a 23.7 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 13 side -1: a -69.2 degree turn brings city 2 onto the line (0.000 off)
          planet 7, the ring as main plays it (the landmark swing off)
    ok    planet 7: two runs, one hash
    ok    planet 7: swings ran (7, of which 7 big, on 223 ticks)
    ok    planet 7: no swing was asked under this ring's least, 2 degrees (the least asked was 4.5)
          planet 11, the ring as main plays it (the landmark swing off)
    ok    planet 11: two runs, one hash
    ok    planet 11: swings ran (3, of which 3 big, on 231 ticks)
    ok    planet 11: no swing was asked under this ring's least, 2 degrees (the least asked was 2.4)
          planet 7, the ring as Orb's builds play it (the landmark swing on)
    ok    planet 7: two runs, one hash
    ok    planet 7: swings ran (3, of which 3 big, on 267 ticks)
    ok    planet 7: no swing was asked under this ring's least, 20 degrees (the least asked was 21.6)
          planet 11, the ring as Orb's builds play it (the landmark swing on)
    ok    planet 11: two runs, one hash
    ok    planet 11: swings ran (4, of which 4 big, on 781 ticks)
    ok    planet 11: no swing was asked under this ring's least, 20 degrees (the least asked was 24.0)
    RING: 0 check(s) failed

orb:

    ok    planet 7 side 1: a -110.1 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 7 side -1: a -101.2 degree turn brings city 2 onto the line (0.000 off)
    ok    planet 3 side 1: a -116.6 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 3 side -1: a 66.2 degree turn brings city 2 onto the line (0.000 off)
    ok    planet 11 side 1: a 68.1 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 11 side -1: a 51.8 degree turn brings city 2 onto the line (0.000 off)
    ok    planet 13 side 1: a 23.7 degree turn brings city 0 onto the line (0.000 off)
    ok    planet 13 side -1: a -69.2 degree turn brings city 2 onto the line (0.000 off)
          planet 7, the ring as main plays it (the landmark swing off)
    ok    planet 7: two runs, one hash
    ok    planet 7: swings ran (5, of which 5 big, on 167 ticks)
    ok    planet 7: no swing was asked under this ring's least, 2 degrees (the least asked was 4.5)
          planet 11, the ring as main plays it (the landmark swing off)
    ok    planet 11: two runs, one hash
    ok    planet 11: swings ran (5, of which 5 big, on 356 ticks)
    ok    planet 11: no swing was asked under this ring's least, 2 degrees (the least asked was 4.5)
          planet 7, the ring as Orb's builds play it (the landmark swing on)
    ok    planet 7: two runs, one hash
    ok    planet 7: swings ran (6, of which 6 big, on 483 ticks)
    ok    planet 7: no swing was asked under this ring's least, 20 degrees (the least asked was 21.6)
          planet 11, the ring as Orb's builds play it (the landmark swing on)
    ok    planet 11: two runs, one hash
    ok    planet 11: swings ran (5, of which 5 big, on 604 ticks)
    ok    planet 11: no swing was asked under this ring's least, 20 degrees (the least asked was 22.8)
    RING: 0 check(s) failed

## Broken on purpose (main's data)

Swings under the least are let through:

    FAIL  planet 11: no swing was asked under this ring's least, 2 degrees (the least asked was 0.8)
    FAIL  planet 7: no swing was asked under this ring's least, 20 degrees (the least asked was 7.0)
    FAIL  planet 11: no swing was asked under this ring's least, 20 degrees (the least asked was 0.8)

A plan's read doesn't put the buildings back:

    FAIL  planet 7: the poses are back
    FAIL  planet 3: the poses are back
    FAIL  planet 11: the poses are back
    FAIL  planet 13: the poses are back

Every turn is 8 degrees out:

    FAIL  planet 7 side 1: a -102.1 degree turn brings city 0 onto the line (8.000 off)
    FAIL  planet 7 side -1: a -101.2 degree turn brings city 2 onto the line (8.000 off)
    FAIL  planet 3 side 1: a -108.6 degree turn brings city 0 onto the line (8.000 off)
    FAIL  planet 3 side -1: a 66.2 degree turn brings city 2 onto the line (8.000 off)
    FAIL  planet 11 side 1: a 76.1 degree turn brings city 0 onto the line (8.000 off)
    FAIL  planet 11 side -1: a 51.9 degree turn brings city 2 onto the line (8.000 off)
    FAIL  planet 13 side 1: a 31.7 degree turn brings city 0 onto the line (8.000 off)
    FAIL  planet 13 side -1: a -69.2 degree turn brings city 2 onto the line (8.000 off)

The last one passed at first: the check worked the angle out with the code it was testing (DirSwing._turnFor). Now it does its own sum.

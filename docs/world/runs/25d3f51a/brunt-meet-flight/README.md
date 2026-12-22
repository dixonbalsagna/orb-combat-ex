# brunt-meet-flight (World, 2026-12-22): a launched flight meets any building on its path, and a building falls by what it has taken

Steps 3 and 4 of World's grant for Game Design's rulings-2026-12-19 section 2 (a sent body is a projectile), on Simulation's interface (`docs/architecture/projectile-meet.md`). Steps 1 and 2 (strength, take, holdBody) are on main (1af47f9dc).

    git -c core.autocrlf=false apply docs/world/pending/brunt-meet-flight/brunt-meet-flight.patch

**Apply last, after batch 2 (with the re-cut heap-records), the walls stack (`walls.patch` and its two grants, `box-turn-inband`) and Simulation's `projectiles` (with its tools grant).** Cut on fb9713990 with those. Files: `sim/world/brunt.gd`, `tools/world-checks.json`, `sim/world/tools/meet_flight_check.gd` (+ .uid). 0 CR. World's files only: no grant. **Everything here runs only with the meet on (`S.meetOn`, off on main); off, a match is the same to the bit.**

## What it does (`sim/world/brunt.gd`)

- **B2 lifted.** `checkHit`, with the meet on, sweeps the body's move for any building it meets (aimed or not), reads the face's normal, splits the flight's unboosted speed (the flight's own over the launch's travel) into the speed into the face and the speed in its plane, and calls `SimMeet.meet`. Then it flies the body by what it returns:
  - **through:** on at the speed left (`throughMul`), the building marked as gone through (`MARK_PASS`, so it is met once), the aim cleared if it was the aimed one;
  - **embed:** `holdBody` for the lodge's seconds, speed 0, the flight over;
  - **bounce, glance, stop:** the part in the face's plane at `alongMul`, away from the face at `away`; the flight over.
  - A roof send (aimed down onto a house) keeps its own path.
- **A flight that has met a building keeps its depth** to the end of the flight (stepZ), so the next buildings on that street are on its path. An embedded body hangs at the face for the hold (his speed held at 0), then falls.
- **Strength leaves out the marks with the meet on** (`_mem`): `taken` does that job, so a repeat is not counted twice. Meet off, the marks weaken it as today.
- **The fall rule by what a building has taken** (`take`): a building whose `taken` plus what it now loses reaches its whole mass is spent and comes down, floors or not. Through the base of a skyscraper takes all 15 and fells it; through its upper floors takes the share from there up and leaves it standing, holed.

## Checked (a copy of fb9713990 with the stack and this patch)

- **`meet_flight_check` (new, in `tools/world-checks.json`): 0 failed.** Negative control (every building unbreakable): 10 rows fail. The rows:
  - an unaimed body meets a house and goes through it at sqrt(1 - s/E) of its speed (2,831 of 2,970 in), once, and the next building on the path is met after it with the run of throughs counting (1, 2, 3);
  - **an embed in a low tower** (energy 4.0 against strength 5, 1,800 into the face): held at the face (no speed, stunned 30 ticks, depth held), the tower takes 3.9 and stands, he stays for the hold and then falls and lands;
  - **a bounce off a tall tower** (1,300 in): back at 0.4 (-515 out), the tower dented (1.7 of 15), not felled; a stop under 900; a glance at a shallow angle;
  - embeds of 0.75 of what a low tower has left fell it in **2 hits**; a body through the base of a tall tower fells it; one through its upper floors leaves it standing holed (taken 2.25 of 15);
  - the marks do not weaken a tower with the meet on (5.00), they do off (1.31); meet off, a flight at nothing aimed meets nothing.
  - It runs in the game's default data, which has ground contact on.
- **Meet off is the base's, to the bit:** the golden regenerated from the base without this patch, then `parity.gd` with it: **golden check passed**.
- `meet_check`, `walls_check`, `strength_take_check`, `brunt`, `wall`, `through`, `interior`, `memory_model`, `upper_floor`, `repeat`, `collateral`, `wall_hold`: 0 failed. The CI data job: 47 of 47 node steps ok (the two-fighter ratchet 364), the content screen ok.

## To know

- **A roof or floor is not a face meeting** (as in the juggle): a launched body not aimed at a roof still comes down through it to the street, as today.
- **Depth.** A flight has no speed in depth, so a turned face's across-the-line part is dropped from the velocity out. In the arena (hand-made) the front row stands 190 to 430 units behind the fighters' line: only an aimed launch reaches it (the planet's across-the-line buildings, with the walls on, are met unaimed).
- **The planner still plans the old ladder** (`chainPlan`, the aim): with the meet on, a plan and the outcome can differ (the plan's chain is not flown). That is the director's, a follow-up if it shows.
- **Not on the meet path:** the wall kick, the old ricochet glance, the interior chain, the lodge and the legacy `building_hit` (all the meet-off path's).
- **Tuning for QA:** a low tower falls in 2 hits at 0.75 of what it has left (GD's 2 to 3), a tall tower at its base in 1 through. How a skyscraper stands up to bounces is the numbers (strength 15, the rebound 0.4), not this patch.

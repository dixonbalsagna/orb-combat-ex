# roof-joint-read (Camera, 2026-12-11): the cap, the lean and the roof look together

On main e9152be4e: World's roof cap, Encounter's roof-cap-caller and fold-lean, and Camera's roof-look and roof-seen. Run with `pile_calm_check --roof --roof-wide`: World's roof send, pack landing and §6's row allowance on (roof.json and packland.json in memory; the allowance is on in launch.json). One player, the game's own Pile-On, the gate pad, 22 runs of 60 s.

## The read

| | Roof look on (main) | Roof look off |
| :--- | ---: | ---: |
| Roof sends / contacts | 30 / 26 | 30 / 26 |
| **Seen (in the picture on the contact tick or within 12 after; GD's line 90%)** | **25 (96%)**, all 25 on the tick | 4 (15%) |
| Contact depth below the player | median **5.4 bh** (1.1 to 12.0); aside median 5.2 | same |
| Inside 10 bh below and aside of the player at the contact | 22 of 26 (85%) | same |
| The camera reacts on the tick after a contact | 3 of 26: blows, not the roof (below) | 5 of 26 |

- **The row passes.** Before the cap and the lean it was 32%: the cap brings the roofs up to where the look can frame them. The one miss: seed 1004, tick 376, 12.0 bh below and 7.4 aside, at 1.24 of the height.
- **The cap share is 85%, not 100%.** World's cap is judged from the sender when the send is planned. By the contact (0.3 to 0.5 s later) the player has moved, so 4 contacts sit 10 to 12 bh from them.
- **The shift Rendering saw on the tick after a roof contact isn't a camera reaction to the hit.**
  - The contact makes no shake: World shakes on a collapse only for a house over 200 units, and the houses taken are under that.
  - No pan or zoom step stands out.
  - The 3 contacts where the shake rose on or after the tick each had a blow's hit shake (k 6, `damage.gd`) landing 0.8 to 1.0 bh from the player; the contact was 3 to 8 bh away.
  - In a Pile-On brawl the shake rises on about 6% of all ticks (66 to 77 of 1,200 on those seeds). That predicts about 3 of 26 by chance.
  - So no hold-still fix is parked. The whole-frame shifts are the brawl's blow shakes, which is Rendering's own conclusion about the clip.
  - Whether a calm Pile-On should shake at all on the player's blows is a separate question, for the look gate or Orb. I've changed nothing there.

## The patch (test and doc only)

`roof-joint-read.patch`:
- `render/camera/tests/pile_calm_check.gd`, the `--roof` read: each contact's depth and aside offset, a summary with the depth median, the share inside the cap, and the reaction on the tick after the contact (the shake rising by more than 0.5, or a pan or zoom step over 3 times the mean of the 10 ticks before).
- `docs/camera/pile-on-camera.md`: a "Roof joint read" section.
- It applies cleanly to e9152be4e.

The source check used a probe copy, not in the patch. It printed each shake event's distance from the contact and the player, and the background rate.

## Checks
- `pile_calm_check` (default, as CI runs it), on e9152be4e plus this patch: **41 passed**.
- Content screen: 0 hits of my own. Every contact line and the source probe's lines are in results.txt.

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/roof-joint-read/roof-joint-read.patch

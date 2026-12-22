# Setup page: the rows stay out of the key hints at 1000x600 (parked 2026-12-22)

For the branch after copy2b, on top of `guide-beside/guide-pad.patch`. One patch with the moved-card row in it (EP, 2026-12-22): `git apply docs/ui/pending/setup-hints/setup-hints-and-card-row.patch`. (`setup-hints.patch` and `legend-moved-row/legend-moved-row.patch` are its two halves.)

At 1000x600 the setup page's last rows ("Captions", "Move guide") ran into the key hints at the foot of the left rail, on main too. The setup page now takes the rail's tighter steps as other pages do, and at the last steps the hint strip may use the rail's margin and sit a little closer, so it stays one line.

The row in `ui/tools/hud_check.gd` covers six window sizes, one and two players, keyboard and pad. On main before the fix four of its pages fail.

**The cost.** To fit, the setup page drops its page title at 1000x600 (and at 1024x640 on keyboard). Before, its last row ran to 611 px on a 600 px window. The EP accepted this on 2026-12-22: only those small windows, only the setup page. The menus set no screen-reader name, so none is lost.

The captions-box row in `hud_check` now lets the setup page, and only it, fit where it did not without the box: it has no single card to fall back to.

# Park: the browser-only CI and workflows go (ADR 0016, section 1 of browser-retirement-plan.md)

Tools, 2026-12-21. EP order. **Re-cut 2026-12-21 (the EP's read: `site-interim-selftest` copies `docs/perf/tools/web-head.mjs`, and `site-crumbs.mjs` and `site-pin.mjs` use it):** `web-head.mjs` and `docs/perf/README.md` are NOT touched; only its CI step goes. The Performance grant patch is withdrawn; the file leaves with the interim and breadcrumb code in the cleanup, then with Performance's README words ("the phone emulation checks, placeholder Home Screen icons"). Patches apply in any order after `web-retire-ci` to 3544f66e3 (`git -c core.autocrlf=false apply --whitespace=nowarn`, then `git add -A` so the deletions are staged: the check-scripts table and `lint-horde-default` read git's file list). Checked on the result: every node self-test and check of ci.yml's steps (89 commands, the ones that need a browser, Godot or the network left out) passes, except `linux-usb-kit-selftest`, which times out at 300 s on this busy PC with and without the patches (see the report).

| Patch (sha1) | Whose | What |
| :-- | :-- | :-- |
| `web-retire-ci.patch` (ae3398c0) | Tools | deletes `web-parity.yml`, `web-template.yml`, `flash-pixels-dryrun.yml`; ci.yml loses three steps: the web export phone-head check (`data`), "Web parity's compare self-test" (`godot-parity`), "Audio web_policy check" (`godot-audio-vfx`); banner on `docs/tools/web-template-size.md` |
| `grant-architecture-web-parity.patch` (b88fdc49) | Architecture | deletes `sim/core/tools/web_parity.{mjs,gd,gd.uid,tscn}` and `docs/architecture/web-parity.md`; one comment in `golden_recipes.gd` loses its web_parity.gd mention |
| `grant-audio-web-policy.patch` (f8d634ba) | Audio | deletes `audio/tools/web_policy_check.gd` (+ .uid) |

**Order:** `web-retire-ci` first or with the grants (it removes the CI lines that call the files). A grant alone, before it, would turn CI red on a missing file.

**Left for the later cleanup, on purpose:** `tools/web-template.json`, `site-template*`, `site-pin*`, `site-interim*`, `site-crumbs`, `site-phone-note-selftest`, `bench-web.mjs`, `tools/engine/`: entangled with the interim and desktop-build code (see `site-download-notice`). The `web-templates` input of setup-godot stays (flash-nightly uses the standard templates). `webrtc` and `flash-cases` are not browser checks and stay.

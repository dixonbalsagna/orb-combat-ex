# crumbs-retire: the freeze breadcrumbs path is gone (Tools, 2026-12-21)

Apply `crumbs-retire.patch` on main. The public page is a notice with no game (ADR 0016) and `tools/site.json` had the switch off.

Gone: `tools/site-crumbs.mjs`, its use in `build-site`, `site-pin` and `site-interim`, its checks and self-test blocks. Kept: a refusal of a page that still carries them, and the no-cookie check. After it lands, nothing under `tools/` reads `docs/perf/tools/web-head.mjs`, so Performance can remove it.

Checked: interim site self-test 202, site pin 25, phone note 13, template 113, preview 186, desktop package 277, local build 68, data job 46/46.

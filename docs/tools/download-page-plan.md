# The download page: a plan (paper only, 2026-12-21)

Owner: Tools. For the EP, after ADR 0016. Nothing here is built. Legal's list for a public download is `docs/legal/public-download-needs.md` (P1 to P12 on top of the friend gates G1 to G23); this plan is how the page and the file get there, and what stops the link from appearing early.

## 1. Where the file lives

**GitHub Releases on this public repository** (recommended): free, no new account, one official place (Legal P8: never a mirror we do not control), assets up to 2 GiB each, the tag ties the files to a commit. RL-262 stands: **a CI run never uploads a game program**. A release is a deliberate upload by Orb of packages made on Orb's PC, from a green commit, after Legal rules on the first one's workflow (P9). itch.io is the alternative (a store page: P3's store fields, another account; Orb's call later); Steam waits for the zero-budget rule to change.

## 2. Which builds

Three downloads, one per system, each a **zip of a folder** (program, pck, README.txt, NOTICES.txt, build_info.json), made by `tools/desktop-local-build.mjs` on Orb's PC with a new **public** audience (no testers' report-channel line, the public contact route as the feedback target: P7; online add-on notices in NOTICES.txt: P4). Windows x86_64, Linux x86_64 (this is also the Steam Deck file; the Deck claim stays out until a reading is taken on one), macOS universal. Reduce flashing stays as the Legal-ruled default; the first-start notice stays (P5).

**No installer first.** A zip needs nothing of ours and nothing a tool adds to the download (an installer builder puts its own code in the package and needs a Legal row, P4). Unsigned means SmartScreen and Gatekeeper warn with either, so an installer buys little under zero budget. Revisit if Orb funds signing.

## 3. Checksums and first-run notes

- `SHA256SUMS.txt` is made by the build (as the desktop builds already print) and sits beside the files in the release; the page repeats each hash next to its link.
- First-run words (the friend notes made public, Legal P8): Windows "More info, Run anyway"; macOS "right-click, Open" (or the quarantine command) for the unsigned app; Linux: make it executable and run; NixOS: prebuilt binaries need the usual helper (nix-ld or a steam-run style wrapper); Intel integrated graphics runs the Compatibility tier. No "safe" or "virus-free" claim.

## 4. The page, and the lock that keeps the link off

A static page built the way today's notice is (`site-takedown.mjs` pipeline): no script, no external request, noindex until Legal says otherwise. Content: the notice words (AI disclosure first and plain, "(working title)", free, "as is", contact route, content notes), the three links with hashes, the first-run steps, a link to the privacy page (P7) and the licences page (P4).

**The lock:** `tools/site.json` gets a `download` block (release tag, three file names, three hashes) that stays `null` until Orb's recorded yes. A new check, `tools/check-site-download.mjs` (self-tested, run in the `site` job), refuses a page that has a link unless: the block names a tag and files; every link is the repository's own `releases/download/<tag>/<file>` URL and nothing else external; each hash on the page equals the one the release reports (read from the API, nothing downloaded); and a record `tools/download-gates.json` (the same shape as the flash pass record) holds a ruling id and date for each of Legal's P1 to P12 and for G4 and G21 per program. No record, no link: a green CI cannot publish it early. Until then the page is today's notice.

## 5. Gates before the link (Legal's, in the order that costs least)

1. Orb's three decisions: the licence (P1), the name clash and a proper search (P2), whether to buy an independent flash report (P5, a store matter).
2. Tools and UI build the licences screen, NOTICES.txt and the privacy page; Legal reads each (P4, P7). First-run words made public (P8).
3. The flash pass on the exact candidate: G4 (both modes, the pattern) and G21 on each program offered. **Red today:** no passing full G4 reading; no desktop file read yet (my Windows run is the first piece).
4. No work-in-progress character art on the page or in the build (P6): a list of what ships and what shows.
5. Legal's read of the page, files and screenshots; a lawyer's read before the link goes live (P10).

## 6. What I would build, in order, once the EP says

1. `check-site-download.mjs` and `download-gates.json` with the lock (small; the page stays the notice).
2. The public audience in `desktop-local-build.mjs` (the words, the feedback target, NOTICES.txt content) and its self-test.
3. The download page generator and the first-run words (Legal's text).
4. A dry run: a release created as a draft, never published, for the check to read.

Open questions for Orb through the EP: Releases or itch.io first; zip only (my advice) or an installer later; whether the page stays noindex.

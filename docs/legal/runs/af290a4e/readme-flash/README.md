# Park: the README's flashing and privacy paragraphs after ADR 0016 (Legal, 2026-12-21)

Patch: `readme-flash.patch` (README.md, two paragraphs; `git -c core.autocrlf=false apply --check` passes on main at the time of writing). The README is the EP's file, so this is parked, not applied. A screen, not legal advice. Made with AI assistance.

**Does the flashing paragraph stand as it is?** The substance does; its words need three changes.

- **It must stay.** Although there is no public build, the README is public and the repository is public: it tells readers to open `prototype/index.html` directly (line "playable browser prototype"), and named friends get desktop copies. A reader can still meet the game or the prototype, and the finding is still true (no passing full flash reading exists; G4). The prototype's own page carries no flashing notice (I found none in it), and whether it flashes has not been read: Tools or the EP should check, or the paragraph covers it as the patch words do.
- **"This version" points at nothing.** There is no public version now. The patch says "any copy of this game, or the browser prototype in this repository".
- **The setting is named wrongly.** The paragraph says "Reduced motion"; the setting that matters (and that friend copies lock on) is "Reduce flashing", on by default. "Reduced motion" is a different setting. The patch names the right one, with the cleared claim: lowers some effects, does not remove these scenes.
- **Spelling and wording to the cleared set.** "analyser" becomes "analyzer" (public strings are American); "we recommend not playing" becomes "please do not play", the cleared words (`page-fixed-lines.md`); "this game" at the start becomes "Orb Combat EX".

**The privacy paragraph:** "The web version is hosted on GitHub Pages" is no longer true (no web version). The patch says the project's public page is hosted on GitHub Pages. Not changed, and for the EP to hold: "The feedback button copies a report to your clipboard" and "collects and sends no personal data" are true of the build as the README reads it, but online play shows each player the other's network address (`online-play-terms.md`); the public privacy page is item P7 in `public-download-needs.md`, and this paragraph gets its own row then.

Not touched: "A free fighting game" in the first line (Orb's description of the project; the page-notice rule against "free" is for the notice page, RL-465), and the licence line.

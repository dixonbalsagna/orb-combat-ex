# What the friend's copy needs before it goes

Legal, 2026-12-20 (RL-424). The rules behind each row are in `outside-tester-gates.md` (G numbers) and `online-play-terms.md`. A row is done only with its record. A screen, not legal advice.

**Already done:** Orb's yes to the friend as an outside tester and to swapping addresses with Cloudflare's server (4666f26ee).

## Before the build

| # | Needed | Owner |
| :--- | :--- | :--- |
| 1 | Yes to downloading the add-on, asked with file name, size and source | Netcode asks, EP puts it to Orb |
| 2 | Online path built to `online-play-terms.md` section B, with the flashing warning and "I understand, start" on **both** computers, by Host and by Join, no skip | Netcode, UI |
| 3 | The online privacy words on screen before the first connection (section D) | UI |
| 4 | A "friend online" package preset. Today a testers' package is exactly main, with no network and Pile-On off, so this preset has to say what it turns on. It packs `net/` and only it does; Reduce flashing locked on; no developer keys and nothing that switches in play (a fixed, named list built in is all right, RL-427); both players use the same commit and list | Tools, on the EP's list of switches |
| 5 | **No music: the files left out, not only switched off.** The package takes every resource, so `audio/music/placeholder/` and `audio/music/tracks/` would ship silently today. Exclude both, keep `music.json` off, and show it from the package's own contents | Tools |
| 6 | The add-on's license texts in NOTICES.txt and the licenses screen, version and checksum pinned (section E) | Tools |
| 7 | Tester note, README, folder notices and permission page: the new privacy words (PW-7 to PW-9 in `privacy-words.md`), and the delivery line. Gate G10 rewritten for online play | Legal (words), Tools (in the package) |
| 8 | Which copies: **Windows first, a Mac second** (Orb's word via the EP, 2026-12-20). The Windows rows (W1 to W5) are below; the Mac rows (M1 to M6) apply only if a Mac copy is sent too | Orb |

## On the built copy (the candidate)

| # | Needed | Owner |
| :--- | :--- | :--- |
| 9 | CI green, the EP's local gate, the packed data matching the plan (G1, G2, G3) | Tools, EP |
| 10 | The notice before play with no route round it, Reduce flashing locked, nothing sent except as agreed (G6, G7, G10) | Tools |
| 11 | README.txt and NOTICES.txt carry the flashing notice, the **AI line**, the privacy words and the licenses (G9). The AI line stays as it is, even with no music | Tools |
| 12 | **Flash reading** of this copy in its locked mode, an online match on both sides included, with the pattern read (G4) | Tools, Camera, VFX, Rendering |
| 13 | **Flash reading on the desktop program itself**, naming the package file and checksum, on the friend's kind of computer, on a hidden screen (G21, RL-427) | Tools, Camera, VFX |
| 14 | Accessibility record; a saved report read for names, paths, addresses and codes (G20, G13) | Accessibility; QA, Tools |
| 15 | No deaths shown, no personal details in the repository (G11, G12, G22) | Tools |
| 16 | One real run between two separate internet connections, noting what Windows asks; the screen words and the note checked against what the copy does, pause, Quit and Alt+F4 included | Netcode, Orb or Orb 2, QA |

## Before it is sent

| # | Needed | Owner |
| :--- | :--- | :--- |
| 17 | Read `friend-note.md` and answer its four questions; give the report-channel line (G9, G14) | Orb |
| 18 | The private report channel set up (G15) | Orb, Legal checks |
| 19 | Paperwork signed off (G14, G19) | Legal |
| 20 | The recorded yes to a test build for a named outside tester, asked only when the rows above are green (G8) | EP asks Orb |
| 21 | **The friend's reply**, after reading the note and README, in the report channel: "I have read the note and the README, I am an adult." The note tells them not to play if they or anyone in their family has photosensitive epilepsy (G16). Kept on Orb's private list, never in the repository | Orb, the friend |
| 22 | **Private download:** sent to that one person's account, never a public or "anyone with the link" address. Simplest is a file share to their account; an itch.io key also works but brings the page steps (RL-261, RL-272) | Orb |
| 23 | Blocker: Orb types the names file (.private/testers/names.txt), then one local screen run, before any friend copy goes out (RL-483; the name check has never run). | Orb |

## Added for Windows (RL-443)

The Windows copy is not signed with a publisher certificate. As for the Mac, that is **acceptable** for this private test: one named adult friend, told plainly, on their own PC, starting only the file Orb sent. It is not acceptable for a public release, where a certificate is Orb's call. The note is `friend-note.md`; the README and permission page lines are `friend-readme-words.md` part A.

| # | Needed | Owner |
| :--- | :--- | :--- |
| W1 | A Windows x86_64 package of the same commit and switch list, with the add-on's Windows library and its license texts; music left out as in row 5. Windows is the copy G21 (row 13) is read on first | Tools, Netcode |
| W2 | The README's Windows run steps carry the friend-only lines of `friend-readme-words.md` part A, and the privacy section holds PW-7 (not PW-7M). The remover script and the firewall note beside Orb's own builds are **not** packed | Tools |
| W3 | **Smart App Control:** the friend says what Windows Security shows (On, Evaluation or Off). If On, Windows may refuse an unsigned program with no "Run anyway": come back to Legal before anything is sent. It is the friend's security setting and Orb's call with the friend, never done for them, and not waived | Orb, Legal |
| W4 | Row 16's real run between two connections, on Windows: write down what Windows' firewall prompt says and offers, and whether online play still connects when it is cancelled or only Private is ticked. The note's firewall words (`friend-note.md`) are checked against it | Netcode, Orb or Orb 2, QA |
| W5 | The friend's first start as M6: start, choose Against the computer, see the flashing warning before any fight, close without starting, tell Orb. Then play | Orb, the friend |

## Added for a Mac (RL-426), only if a Mac copy is sent too

An unsigned, un-notarized app is **acceptable** for this private test: one named adult friend, told plainly, on their own Mac, opening only the file Orb sent. It is not acceptable for a public release, where the paid Apple account is Orb's call. The note is `friend-note-mac.md`.

| # | Needed | Owner |
| :--- | :--- | :--- |
| M1 | A macOS package of the same commit and switch list, ad-hoc signed, with the add-on's Mac library and its license texts; music left out as in row 5 | Tools, Netcode |
| M2 | The note (`friend-note.md`) now carries the Mac opening steps, the plain warning, Command-Q and PW-7M. README: the Mac run steps as Tools has them, PW-7M, and report keys as a Mac has them (fn + F9) | Legal (note, words), Tools (README) |
| M3 | On a macOS runner: the headless bench result equals the Windows build record, and the packed switches, lock and notice routes are read from the Mac package. A Windows and a Mac game staying in step has not been tried | Tools, Netcode |
| M4 | A saved report on a Mac holds no account name, computer name or folder path. The note says the game removes them, so show it | Tools, QA |
| M5 | G4 as row 12; G21 on the Mac program (row 13). If a runner cannot draw it, come back to Legal: someone with a Mac reads it, or the friend plays on Windows. It is not waived | Tools, Camera, VFX |
| M6 | The friend's first start: open, choose Against the computer, see the flashing warning before any fight, close without starting, tell Orb (as G23). Then play | Orb, the friend |

Row 16's two-connection run is Windows to Windows, which covers the first copy sent (W4). The first Windows-to-Mac run, if a Mac copy is sent, is then the one on the Mac copy, after M6.

**Not needed for this copy:** the lookalike listen and track terms (RL-304, RL-305), since no music ships; the Linux start test (G23), unless a Linux copy goes.

## A second outside tester, and a Linux copy (RL-452)

A Linux copy is wanted too (NixOS is a target), and "maximum compatibility" is the aim (`docs/ep/reviews/orb-lan-playtest-2026-12-20.md`, last section). The gates in `outside-tester-gates.md` are per candidate commit, so most do not repeat; the rows below are what a second person adds. The note is `friend-note-linux.md`; the README lines are `friend-readme-words-linux.md`; PW-7L is the privacy block.

| # | Needed | Owner |
| :--- | :--- | :--- |
| S1 | **Orb's yes (G8) covers both friends.** Orb's word to the EP names that two named adults get builds (no names in the repository); the approval line's scope reads "Windows, Mac and Linux" (`desktop-build-rulings.md` section 4). It ends after 30 days and is asked again | EP asks Orb |
| S2 | **Each friend has their own private chat with Orb**, never one shared channel, so neither sees the other's name or reports (PW-9 says the people in the channel can read your report and see your name). Each channel is set up as G15 asks | Orb, Legal checks |
| S3 | Each friend's own adult reply in their own chat (G16). Kept on Orb's private list with their name, never in the repository; the names list for the content screen (`.private/testers/names.txt`) gets the second name too (G22) | Orb |
| S4 | **Each friend gets their own private download**, to their own account (PW-8), never a shared link; each takes the deleting promise (the note's paragraph) separately | Orb |
| S5 | **Online matches are with Orb** (or Orb 2). Two outside friends matched with each other would each learn a stranger's internet address (PW-7); that needs both to agree first, each in their own chat, and a new Legal row | Orb |
| S6 | The Linux package: the same commit and switch list as the other friend's copy (matches need the same list), Reduce flashing locked, no music (files left out, not only off), the online add-on's Linux library and its license texts in NOTICES, README with PW-7L and the Linux words page's run lines | Tools, Netcode |
| S7 | **No file is shipped for NixOS** (RL-457): the command is in the README and the note. Nothing from nix is bundled (a bundled library needs its license text and source link first); the older-channel way with a non-free package stays out of the README and is Orb's to decide with the friend | Tools |
| S8 | **G23: the friend's first start is the record.** They start the Linux program, choose Against the computer, see the flashing warning before any fight, close without starting and tell Orb. The record says "a Linux x86_64 desktop", the archive's checksum and the screen size, and no distribution name or machine details | Orb, the friend, Tools writes it |
| S9 | **G21 for the Linux program** on a hosted Ubuntu runner (RL-454) | Tools, Camera, VFX |
| S10 | A real two-connection online run, Linux to Windows or Mac, noting that nothing is asked and whether it connects | Netcode, Orb, QA |
| S11 | Keep the friends' details out of the public repository. **Trimmed on 2026-12-20, which is enough (RL-458):** no name, handle or contact was ever there, so no history rewrite. A platform may be named as a technical target (NixOS, Mac, Windows); what stays in Orb's private notes is which person runs what, their machines and graphics hardware, their channel or driver. A record about a person's test says "a Linux x86_64 desktop" (G23). If a name, handle, contact or address ever gets in, a rewrite is considered, with Orb's yes | EP |

**A browser copy as the fallback** (Orb's "maximum compatibility"): not ruled here. A tester's browser copy is its own row when Tools plans it: a private link only, the testers' web build with the flashing notice before play and Reduce flashing locked, nothing sent, and the G4 reading of that build.

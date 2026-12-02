# The Linux first-start kit (gate G23)

Owner: Tools. Built 2026-11-28; changed 2026-11-30 to the screens a full screen shows (RL-321, RL-324). **Not yet tried on a real Linux machine**, and its words need Legal's read before it goes to anyone.

## What it does

One script for the first person to start the Linux build (RL-280): it **checks the game's file** against the checksum of the build Orb made, **runs the game's own test with no window** and compares the result with the build's, then **opens the game for the person**, who chooses **Against the computer**, reads the flashing warning without starting, and closes it with **Back**, **Quit**, **Close the game**. It asks what they saw. No match is started. It writes one line for the person to send back. It presses no key and records no picture. A game still open after five minutes is closed by the script, and the line says so.

It sends nothing, deletes nothing, and records no name, computer name, system name or folder path.

**Optional since 2026-11-28:** the USB-stick route (`linux-usb-kit.md`) runs this same script as its first part and covers G23, so no friend is needed for it.

## Who runs it

The trusted friend (RL-280), **or Orb or Orb 2 from a Linux USB stick** on their own PC: RL-300 says that meets G23 too, so the friend need not go first.

## Make it

After a build with a Linux package (`node tools/desktop-local-build.mjs --platform linux --audience testers`, or the owner build):

    node tools/first-run/linux-first-start.mjs --record <out folder>/build-record.txt --out <out folder>

This writes `FIRST-START.sh` with that archive's name, checksum and expected result filled in. A kit from one build refuses another build's file.

## What the person does

1. Put the game's `.tar.gz` and `FIRST-START.sh` in one folder.
2. Open a terminal in that folder and run `sh FIRST-START.sh`. (It is one command, not a double click: Linux desktops differ too much to promise that.)
3. When the game opens: **Against the computer**, read the warning, do **not** choose I understand, start, then **Back**, **Quit**, **Close the game**. Then answer the four questions.
4. Send Orb the one line it prints.

## What the line looks like

    G23 first start | archive sha256 <64 characters> | bench <result> (same) | screen 1920x1080 | first screen: list of modes | fight or flashing before the warning: no | warning after Against the computer: yes | closed with Back, Quit, Close the game, no start: yes | game ended: by itself | a Linux x86_64 desktop

That is the record G23 asks for at a full screen (RL-324). On an online build machine the line ends "an online build machine, no person: not a G23 record" instead. The screen size is read from the desktop, or typed by the person when the desktop does not say it. A small screen shows a single start card with the warning first (`first screen: warning with a start button`): say so and tell Orb. `DIFFERENT` after the result, a fight or flashing before the warning, or no warning, is a finding: stop and look.

## Open, for the EP and Legal

- **How it reaches the person.** The build has one route (the restricted page). The kit is made after the archive and holds its checksum, so it cannot sit inside it: it would be a second file on the same page. Legal's to rule.
- **The script's words** are Tools' drafts.
- It is **not** gate G21 (a flash reading of the Linux program): nobody plays until that exists.

## Checks

`node tools/first-run/linux-first-start-selftest.mjs` (CI): reads a build record, and runs the script with a stand-in program in a real archive (right file, wrong file, different result, no desktop, missing file, a game left open, a desktop that does not say its size).

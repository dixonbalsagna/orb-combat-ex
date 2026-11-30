# Checking the Linux version from a USB stick, on the older PC

Owner: Tools. Written 2026-11-28. **Not ready to use yet.** It needs the testers' package, which cannot be packed yet: its words (`tools/site-tester.json`) are still a draft, waiting for Orb to see them and the EP to record the yes, and the report channel line has to be written on Orb's PC. The borrowed shader code that also blocked it has been replaced (c628e9be, 31e7813d; checked 2026-11-30: the third-party check lists no snippet and a web build of 850517e9 holds none of the old hash). The kit also has not yet run through on a real Linux computer, and the picture check that goes with it is not built. On the team's online build machine one short match recorded correctly; a whole counted reading has not been run. The EP decides when to ask Orb.

## What this is for

Before anyone plays the Linux version (friends on Linux or a Steam Deck), two things must happen:

1. **A first start:** a person opens it, sees the flashing warning, and closes it.
2. **A check of its picture:** the game records its own frames, and the team's tool reads them for flashing.

A USB stick lets the older PC run Linux **without installing anything**. Windows on it stays as it is. Doing this yourself, or having Orb 2 do it, covers both, and no friend has to go first.

## What you need

- The older PC, with its screen, plugged into the internet (cable or Wi-Fi).
- **A USB stick of 8 GB or more** to become the Linux stick. **Everything on it is erased.**
- **A second drive with about 20 GB free,** for the game and the recording.
- Time: **leave it overnight.** Drawing on the hidden screen is slow: measured on the online machine, one second of play takes about seven, so three matches of ten minutes are about three and a half hours of recording, and reading them takes about two more.

**Before you start:** if Windows on that PC is encrypted (BitLocker, or "device encryption"), have its recovery key to hand. Do not change any settings in the PC's start-up (BIOS) screens.

## 1. Make the Linux stick (on your main PC)

1. Download **Ubuntu Desktop 24.04** from `https://releases.ubuntu.com/24.04/`: the file `ubuntu-24.04.5.1-desktop-amd64.iso` (about 5.8 GB). It is the same Linux the team's online build machine uses.
2. Check the download. In PowerShell, in the folder it landed in:

```powershell
(Get-FileHash .\ubuntu-24.04.5.1-desktop-amd64.iso -Algorithm SHA256).Hash.ToLower()
```

   It must print `4da4a0c9035da8e68a59a838674f403f0a54472c78a83b4fb7f78d03588f85a7`.
3. Write it to the first stick with **balenaEtcher** (Ubuntu's own instructions recommend it): choose the file, choose the stick, press Flash. Check twice that it is the right stick.

## 2. Put the game on the second drive (the team does this)

A session writes three files onto it: the game's package, `FIRST-START.sh` and `RUN-READING.sh`.

## 3. Start the older PC from the stick

1. **Screen cable:** if the motherboard has its own video socket (beside the USB sockets), use it: Linux supports that built-in graphics better. If not, the graphics card is fine; if the screen then stays black, pick "safe graphics" in the first menu.
2. Plug in the Linux stick, switch on, and tap the **boot menu** key straight away (often F12, F11 or F8). Choose the USB stick.
3. When Ubuntu asks, choose **Try Ubuntu**. **Never "Install".**
4. Connect to the internet (top right corner), then plug in the second drive.

## 4. The one command

Open the second drive's folder, right-click an empty space, choose **Open in Terminal**, and type:

```
sh RUN-READING.sh
```

- **Part 1:** press Enter when it asks. The game opens at its flashing warning. **Press nothing** (no keys, no mouse button, no controller). It closes itself after 20 seconds. Answer whether the warning appeared.
- **Part 2:** it fetches three small programs (a hidden screen and what drives it, held in memory only). Then the game plays **three matches where nobody can see them** and writes every frame to the second drive. The game waits at its warning there too, so the script presses "I understand, start" itself, **only on that hidden screen**, closes the How to Play card and hands your fighter to the computer. At the end of each match it saves the match file with the game's own "Save this match". Wait for "Done"; it takes many hours and shows little.

Then shut down, take both sticks out, and the PC starts Windows as before. Bring the second drive to your main PC.

## What is read and what is kept

| What | Where it goes |
|---|---|
| The game file's checksum, its own test result, whether the warning appeared | one line in `first-start-result.txt` on the second drive |
| The frames of the recorded match | the second drive, then your main PC only. **Never into the project, never online** |
| How many frames, and the name of the graphics drawing them | `reading/record.txt` |
| The team's reading of the frames (numbers) | the project, with "a Linux live system" as the setup |

No name, computer name or folder path is recorded, and nothing is sent anywhere by these scripts. You can erase the recording once the team has read it.

## What it does not show

- The recording is drawn by software on the hidden screen, not by the older PC's graphics hardware.
- It is not a Steam Deck check.
- A picture check goes with it (the same scenes beside the Windows or browser version; a missing building or effect voids the reading). It is designed (`linux-picture-check.md`), **not built**.

## What a counted reading holds (RL-303)

- Three matches or more, each to its end card, with both fighters computer-driven, and between them a beam, a clash or struggle, a signature, a building coming down and a knockout.
- The script records the three matches and saves their files. **Which moments they show is read afterwards** on the main PC; if one is missing, rename the `reading` folder and run again.
- The game's menu picks each match, so a particular one cannot be asked for.

## For sessions

```
node tools/first-run/linux-usb-kit.mjs --record <testers build record> --archive <that Linux .tar.gz> --out <folder on the second drive>
node tools/flash/counted-reading.mjs <drive>/reading --out docs/tools/runs/<sha>/linux-reading.md
```

The kit refuses a package that is not the record's. The lock check for that same checksum is in the build record. The script's steps are tried on real Linux by `.github/workflows/linux-reading.yml` (by hand; nothing kept) and with a stand-in by `node tools/first-run/linux-usb-kit-selftest.mjs` (CI). Run the read in a checkout of the package's commit (match files replay only there). It checks movement, runs the analyser over each whole recording, reads the moments from the match files and writes numbers only. Frame `warningFrame` of each `clip.json` must show the flashing warning (a recording that does not begin on it is a finding). More matches: `ORB_READING_MATCHES=5 sh RUN-READING.sh`; the runner trial uses `ORB_READING_MODE=trial` (one match of a set length, no match file). Rulings: RL-298 to RL-303; background: `linux-reading-options.md`.

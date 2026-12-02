# Checking the Linux version from a USB stick, on the older PC

Owner: Tools. Written 2026-11-28; the recording moved to 1280 by 800 on 2026-11-30. **Not ready to use yet.** It needs the testers' package, which cannot be packed yet: its words (`tools/site-tester.json`) are still a draft, waiting for Orb to see them and the EP to record the yes, and the report channel line has to be written on Orb's PC. The kit has not run through on a real Linux computer, and the picture check that goes with it is not built. On the online machine a short match recorded at 1280 by 800 with the list of modes first (run 46644952530, 2026-12-01); a whole counted match at this size has not been run there. The EP decides when to ask Orb.

## What this is for

Before anyone plays the Linux version (friends on Linux or a Steam Deck), two things must happen:

1. **A first start:** a person opens it, sees the flashing warning, and closes it.
2. **A check of its picture:** the game records its own frames, and the team's tool reads them for flashing.

A USB stick lets the older PC run Linux **without installing anything**. Windows on it stays as it is. Doing this yourself, or having Orb 2 do it, covers both, and no friend has to go first.

## What you need

- The older PC, with its screen, plugged into the internet (cable or Wi-Fi).
- **A USB stick of 8 GB or more** to become the Linux stick. **Everything on it is erased.**
- **A second drive with about 20 GB free,** for the game and the recording.
- Time: **leave it overnight, perhaps longer.** Drawing on the hidden screen is slow: measured on the online machine at 1280 by 800, one second of play took about thirteen to draw, so three matches of ten minutes are about six and a half hours of recording (the older PC may be faster or slower). Reading them takes a few hours more.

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

- **Part 1:** read what it says, then press Enter. The game opens on its **list of modes**. Choose **Against the computer**, read the flashing warning, and do **not** choose I understand, start. Choose **Back**, then **Quit**, then **Close the game**. Then answer its questions.
- **Part 2:** it fetches three small programs (a hidden screen and what drives it, held in memory only). Then the game plays **three matches where nobody can see them**, on a hidden screen of 1280 by 800, and writes every frame to the second drive. The script goes where you went: **Against the computer**, then on the warning screen it presses **I understand, start**, **only on that hidden screen**, and closes the How to Play card. It then plays your fighter with a fixed pattern of key presses (attacks and beams) while the computer plays the other. At the end of each match it saves the match file with the game's own "Save this match". Wait for "Done"; it takes many hours and shows little.

Then shut down, take both sticks out, and the PC starts Windows as before. Bring the second drive to your main PC.

## What is read and what is kept

| What | Where it goes |
|---|---|
| The game file's checksum, its own test result, your screen's size, and your four answers about the first screen, the warning and closing | one line in `first-start-result.txt` on the second drive |
| Stills from launch to the match (about one a second), in each match's `stills` folder, and a sheet of them made on your main PC | kept with the recording, to show no fight before the warning (RL-321); **never into the project, never online** |
| The frames of the recorded match | the second drive, then your main PC only. **Never into the project, never online** |
| The kind of machine (a live system, or not recognised as one; an online build machine is named as such), the size recorded, how many frames, the name of the graphics drawing them, and the two-line settings file the script used | `reading/record.txt` |
| The team's reading of the frames (numbers) | the project, with "a Linux live system" as the setup |

No name, computer name or folder path is recorded, and nothing is sent anywhere by these scripts. You can erase the recording once the team has read it.

## What it does not show

- The recording is drawn by software on the hidden screen, not by the older PC's graphics hardware.
- One size only, 1280 by 800 (RL-324): the smallest full screen a friend is likely to have. Bigger screens are not recorded.
- Player one is a fixed pattern of keys, not a person: it does not do what a person would.
- It is not a Steam Deck check.
- A picture check goes with it (the same scenes beside the Windows or browser version; a missing building or effect voids the reading). It is designed (`linux-picture-check.md`), **not built**.

## What a counted reading holds (RL-303)

- Three matches or more, each to its end card, against the computer, with player one driven by inputs that attack and fire beams (RL-303 (1), RL-308: the testers' build has no key that hands a fighter to the computer), and between them a beam, a clash or struggle, a signature, a building coming down and a knockout.
- The script records the three matches and saves their files. **Which moments they show is read afterwards** on the main PC; if one is missing, rename the `reading` folder and run again.
- The game's menu picks each match, so a particular one cannot be asked for.

## For sessions

```
node tools/first-run/linux-usb-kit.mjs --record <testers build record> --archive <that Linux .tar.gz> --out <folder on the second drive>
node tools/flash/counted-reading.mjs <drive>/reading --out docs/tools/runs/<sha>/linux-reading.md
```

The kit refuses a package that is not the record's. The lock check for that same checksum is in the build record. The script's steps are tried on real Linux by `.github/workflows/linux-reading.yml` (by hand; nothing kept) and with a stand-in by `node tools/first-run/linux-usb-kit-selftest.mjs` (CI). Run the read in a checkout of the package's commit (match files replay only there). It checks movement, runs the analyser over each whole recording, reads the moments and who drove from the match files, and writes numbers only. Frame `menuFrame` of each `clip.json` must show the list of modes and frame `warningFrame` the setup screen with the flashing warning; a fight or anything flashing before it is a finding (G6, RL-321). More matches: `ORB_READING_MATCHES=5 sh RUN-READING.sh`; the runner trial uses `ORB_READING_MODE=trial` (one match of a set length, no match file). Rulings: RL-298 to RL-303, RL-308, RL-321, RL-324, RL-326; background: `linux-reading-options.md`.

**Why a settings file (RL-326).** The engine's movie recorder writes frames at the size the project's settings name (1152 by 648), whatever the screen or window, cropping and shrinking a bigger picture. The script therefore puts `override.cfg` (the two viewport lines, 1280 and 800) beside its own temporary copy of the program, in memory. It is never in the package or the friend's kit, the script refuses a package that already carries one, and it stops before any key if the game does not say it is recording at 1280 by 800 or its window is another size.

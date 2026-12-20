# The friend's README and permission page: the lines that change

Legal, 2026-12-20 (RL-430 for a Mac, RL-443 for Windows), for Tools. The friend's copy is offered **for Windows first** (Windows 11, 64-bit) and for a Mac second. A copy sent privately: no key, no Steam Deck, no itch.io. These come **after** the block swaps already made (PW-8 for PW-5, PW-9 for PW-4, PW-7 or PW-7M). Each "find" line occurs once; the testers' own words stay as they are.

Part A is for the Windows copy, part B for a Mac copy. The same find lines are used in both. Part A says "computer" where part B says "Mac", and has no Steam Deck; the "double-click to unpack" pair and the Terminal line are Mac only (the Windows README's own steps already say Extract All and hold the SmartScreen steps).

## A. A Windows copy

### README, "Who this build is for"

| Find | Replace with |
| :--- | :--- |
| `or give your key or this folder to anyone.` | `or give your download link or this folder to anyone.` |

### README, "What you may do"

| Find | Replace with |
| :--- | :--- |
| `You may play it on your own computer or Steam Deck and tell Orb what you think.` | `You may play it on your own computer, not one from work or school, and tell Orb what you think.` |
| `take the game apart, or reuse its art, writing, sound, code or name.` | `take the game apart, or reuse its art, writing, sound, code or name. A portfolio or a talk counts as public.` |
| `the permission page that came with your key says the same in friendlier words.` | `the permission page in your folder says the same in friendlier words.` |

### WHAT-YOU-MAY-DO.txt (the permission page)

| Find | Replace with |
| :--- | :--- |
| `- play the build on your own computer or Steam Deck;` | `- play the build on your own computer;` |
| `- give the build, its files or your download key to anyone;` | `- give the build, its files or your download link to anyone;` |
| `Tell Orb through the private report channel that came with your key.` | `Tell Orb through your private report channel.` |

### README, "HOW TO RUN (Windows 10 or 11, 64-bit)"

The two steps and the SmartScreen lines stay as they are (RL-204's fixed words, `WINDOWS_WARN` included). Add these lines straight after the `WINDOWS_WARN` line, in this copy only, each indented two spaces like the lines above them:

```
  If Windows says "Smart App Control" blocked this app, or there is no "Run anyway" button, stop and tell Orb. Do not turn Smart App Control off.
  Do not turn off any other Windows security setting or your antivirus, and do not add an exception. If your antivirus removes the file or says it found something, stop and tell Orb.
  The first time you host or join an online match, Windows may show a "Windows Security Alert" about the firewall. That is Windows asking: the game changes nothing in your firewall itself.
  Leave only "Private networks" ticked and click "Allow access". Do not tick "Public networks". If Windows asks for an administrator's password, click Cancel and tell Orb.
  If you click Cancel on the alert, online play may not connect. If it does not, tell Orb; do not change your network type or any other setting to make it work.
  To take that permission away afterwards: Windows Security, Firewall & network protection, Allow an app through firewall, Change settings, then remove Orb Combat EX from the list. This needs your PC's administrator.
```

Why these lines: PW-7 (the Windows privacy block) says "the note that came with the game says how to remove that permission". The note does, and the README repeats it so a friend who reads only the README is not left without. The first two lines are the Windows twins of the Mac's "do not turn off any Mac security setting".

**Do not ship** the firewall remover (`.cmd` and `.ps1`) that Orb's own builds carry: a script run by a friend with no way to ask is a worse step than five clicks in Windows Security. If Tools wants it in anyway, it is a new question to Legal.

### Nothing to change

`[REPORT CHANNEL, given with your key]` is only the placeholder, replaced whole when the package is made. The line Orb writes there should not mention a key: "the private Discord chat with Orb" fits.

## B. A Mac copy

### README, "Who this build is for"

| Find | Replace with |
| :--- | :--- |
| `or give your key or this folder to anyone.` | `or give your download link or this folder to anyone.` |

### README, "What you may do"

| Find | Replace with |
| :--- | :--- |
| `You may play it on your own computer or Steam Deck and tell Orb what you think.` | `You may play it on your own Mac, not one from work or school, and tell Orb what you think.` |
| `take the game apart, or reuse its art, writing, sound, code or name.` | `take the game apart, or reuse its art, writing, sound, code or name. A portfolio or a talk counts as public.` |
| `the permission page that came with your key says the same in friendlier words.` | `the permission page in your folder says the same in friendlier words.` |

### WHAT-YOU-MAY-DO.txt (the permission page)

| Find | Replace with |
| :--- | :--- |
| `- play the build on your own computer or Steam Deck;` | `- play the build on your own Mac;` |
| `- give the build, its files or your download key to anyone;` | `- give the build, its files or your download link to anyone;` |
| `Tell Orb through the private report channel that came with your key.` | `Tell Orb through your private report channel.` |

### README, "How to run (macOS)"

| Find | Replace with |
| :--- | :--- |
| `  1. Unzip it and drag "Orb Combat EX.app" to your Applications folder (or anywhere you like).` | `  1. Double-click the downloaded file to unpack it, then drag "Orb Combat EX.app" to your Applications folder.` |

And add one line straight after the Terminal step (step 4), leaving its lead-in as it is:

```
     Ask Orb before you use this step.
```

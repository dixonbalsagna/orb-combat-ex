# Probe round 10: the match never took a key; fix10 sends them as a keyboard does (Tools, 2026-12-21)

Diagnosis run 50741920618 (commit cc2aa96f9, `diag` true, 1,800 frames, 17 minutes, free). The new prints say it plainly, at every one of 35 samples over 2,100 ticks (35 seconds of game time):

- **Player one pressed nothing: `move=0 attack=0` in every 60-tick window**, though the driver's pattern flew and struck for the whole time. Player one stood at the same place (x 72080, y 2387, speed 0, state free) from the first sample to the last, and lost health slowly (1,600 to 1,526) to the wave.
- The sim itself was alive and normal: Pile-On wave 1 running, 3 bodies sent of 36, none felled, no pause, no end.
- So the picture was quiet because **nobody in it was being played**: the bursts early on were the wave arriving, and nothing more.

**Cause, found by reading what the menus and the match each take.** The driver sent every key as a virtual key with a **scan code of 0**. The menus (the warning, the card, the mode list) work from the key's meaning and took all of them (Left, Enter, Escape). The match reads the **physical key, its place on the keyboard**, which comes from the scan code: with 0 it gets nothing. `xdotool` on the Linux kit sends real keycodes, so that kit never met this.

**fix10** (patch `friend-read-windows-fix10.patch`, sha1 4f9af0ad; applies on today's tree; 0 CR bytes by node count): every key is sent with its **scan code** (from the Windows call `MapVirtualKey`) and the **extended-key flag for the four arrows**, down and up. Nothing else in the script changes; the diagnosis prints stay, so the next run shows `move` and `attack` above zero if this is right. Self-test 38 checks (one new, holding the scan code and the extended flag), data job and the PowerShell parser ok.

Not run on a runner. The next dispatch should be `-f diag=true -f frames=1800` once more (a diagnosis run is not a reading), and if the counts rise and the scene moves, the same commit without `diag` is the first real reading.

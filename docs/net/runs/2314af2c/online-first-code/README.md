# The first online code finds no address (CI, b8dc421f9 and 509fc3b28)

Netcode, 2026-12-22. Two patches, **land together** (the check reads two fields the fix adds).

## What CI showed

The "Online add-on" job, runs 51016901304 and 51027302060, two in a row after a pass on 86540e33b. The very first host code failed with `no_internet`; the later connects in the same run worked. Because the first failed, both runs also skipped the packet checks and the 600-tick match over the link.

It isn't a network blip. The check asks no address server; the two games use the runner's own addresses, and the first code failed within seconds.

## Why (read from source, not reproduced)

Add-on webrtc-native 1.2.2, and the libdatachannel and libjuice commits it pins.

- **The addresses are not late to be found.** They are read from the network cards on the spot, inside the call that starts the connection, and "gathering complete" is set in that same call.
- **They are late to be handed over.** The library passes each address to a queue on its own threads, one at a time; the add-on hands on what has arrived at each `poll()`. "Complete" is read directly, so it can be read first.
- **The first connect of a process is when those threads are new,** so the hand-over is slowest. That is a player's first press of Host.

## Can a player hit it

Yes. With the address server, the public address is the last one found, just before "complete".

- **What they'd see:** on Host, or after pasting a friend's code: "Couldn't find this computer's internet address. Check it's online." with the internet fine. Trying again normally works.
- **Or, on a computer with public IPv6:** a code with only that address, and a friend without IPv6 then gets "no direct connection".
- **How often:** the check below will answer it.

## The patches

| Patch | Files | What |
| :--- | :--- | :--- |
| `game-fix.patch` | `net/webrtc.gd`, `net/online.gd`, `net/tools/lan_cards_check.gd` | Two cures. **No address a code can carry:** wait on, up to the 10 s limit that was already there, instead of failing at once. **Some addresses:** take the list as whole only once gathering has read "complete" for 250 ms. The cards check's `no_internet` row now expects the wait. |
| `check-retry.patch` | `net/tools/webrtc_check.gd` | The very first host code that says `no_internet` is tried once more, and says so. Then the first connect again in 8 new processes. |

**The cost:** a code takes a quarter second longer to make. A computer with truly no internet now waits up to 10 s for its failure card.

## Reading the CI run

The line above the verdict (also on the run's summary page):

`first connect in 8 new processes: N needed a second try; 'complete' was read before any address in M (the latest address came T ms after it)`

- **M** is how often the old code would have failed. **N** should be 0 with the fix in.
- If M is 0, that run didn't meet the slip and says nothing about the fix.
- **T** says how late a hand-over gets on GitHub's machine.
- The line isn't gated, because the gate reads the verdict line by an exact pattern. A child that fails to connect does fail the check.

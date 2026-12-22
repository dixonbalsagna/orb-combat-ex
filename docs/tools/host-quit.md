# Quitting after hosting (Tools, 2026-12-22)

Does the game end cleanly when it is closed after hosting a co-op match? The check is Performance and Platform's; Tools took it over.

```
gh workflow run host-quit.yml
```

- **Where:** a GitHub-hosted Windows runner only. Hosting opens real sockets, and on a PC at home that raises a firewall box, so the script and the driver both refuse anywhere else.
- **What it runs:** the project itself, with the engine's editor build. No build is made: a runner never packs the network code (Legal RL-204, RL-262, RL-374). A fault at quit can differ in a release program, so this is the weaker reading.
- **What it does:** presses Play over a network, Host and Start through UI's menu hook (docs/ui/menu-hook.md), waits 8 s on "waiting for the other PC", presses Back to the list of modes, chooses "Close the game" and answers with the keys.
- **Pass:** exit code 0, after a control run (an object left in Engine meta) has faulted. If the control ends cleanly the reading says nothing.
- A hosted runner may have no sound device, so sound is not covered.

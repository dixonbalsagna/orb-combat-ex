# The friend's README and permission page: the Linux lines (RL-453, RL-457)

Legal, 2026-12-20, for Tools. This is part C of `friend-readme-words.md`, kept in its own file because Tools' self-test reads that page from part A to its end as Windows and Mac pairs. Same rules and the same "find" lines.

## A Linux copy

For the second friend (Linux, x86_64, NixOS or any other). The README "Who this build is for" and "What you may do" pairs and the permission page pairs are **part A's of `friend-readme-words.md`, word for word**: they say "computer", not "Windows" or "Mac". The privacy section holds **PW-7L** (not PW-7 or PW-7M); the friend's report key stays "F9 on a keyboard". Only the run steps differ.

### README, "HOW TO RUN (Linux, x86_64, with a desktop and OpenGL 3.3 or newer)"

The two steps and the `chmod` line stay as they are. Replace the Steam Deck line:

| Find | Replace with |
| :--- | :--- |
| `  On a Steam Deck, add it to Steam as a non-Steam game, or run it from Desktop Mode.` | the lines below |

```
  Check the file before you unpack it: Orb sends its checksum in a separate private message. Run sha256sum on the file and compare. If they differ, do not run it; tell Orb.
  Nothing installs: the game runs from this folder. It asks for no administrator rights, so do not run it with sudo or as root.
  On NixOS, the program cannot find the system libraries by itself. From the folder, run:  nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64
  Or, without flakes, run:  nix-shell -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64"
  Like any nix command, these download what they name from the NixOS project's servers, not from Orb, and install nothing. The first line takes nixpkgs from your own flake registry: if that is not the one your system is built from, the libraries may not match your graphics drivers, and the window may stay black. If your NixOS is too old to know steam-run-free, stop and tell Orb: the other way turns on a package with a non-free license, which is your decision and not a step to take on your own.
  If no window appears, or nothing draws, you may add one of these after the program's name, one at a time, and tell Orb which one worked:  --display-driver x11  or  --rendering-driver opengl3
  If the window stays black, or the program prints a line with MESA-LOADER or libGL error, copy that whole line to Orb, with any user name or folder name taken out, and change nothing on your system.
  If NixOS says a graphics driver is missing, tell Orb what it said; the fix is a setting in your own system configuration, and whether to change it is your choice.
  If the game does not start, or says something is missing, stop and tell Orb what it said. Do not turn off any security feature of your system to make it start.
  This copy has no home-network (LAN) mode: use Play online. Linux does not ask about the firewall, and the game changes nothing in it and opens no port. If online play does not connect, tell Orb. Do not open ports or change your firewall or router to make it work.
```

Notes for Tools: (1) **no file is shipped for NixOS** (RL-457): the command is in the README and the note; (2) if the command changes, both and the checks that read them change together; (3) nothing from nix is put in the package, so NOTICES gets no new text for it; **a library bundled into the package instead needs its license text and a source link in NOTICES first** (as RL-428 did for the online add-on); (4) the checksum is in a message, not in the package: a checksum inside the file it checks proves nothing; (5) the line "This copy has no home-network (LAN) mode" is true only while `lan_play` is off in the friend's list: say if that changes.

## If LAN were ever given to the Linux friend (not today)

The friend's copy proposes no LAN (RL-339 and G19 stand; the friend's two homes are far apart). If Orb ever reopens it, this paragraph replaces the LAN sentence above, and a new Legal row comes first. LAN uses UDP 47100 (the game) and 47101 (finding games); NixOS's firewall is on, so a host would have to allow them in their own configuration. It is their choice on their own system, never a step the game takes, and it may not connect. The simplest advice is to let the other player host: joining needs no change here, and the host list may stay empty if the host's code is typed in. If they do allow the ports, they take them away again afterwards.

> Playing over a home network would need your computer to accept connections on UDP ports 47100 and 47101. Linux does not ask, and the game opens nothing. Whether to allow them is your choice on your own system, and it may not connect. The simplest way is to let the other player host: joining needs no change. If you do allow the ports, remove them again afterwards.

(The commands themselves, a `networking.firewall.allowedUDPPorts` line and a rebuild on NixOS, or `firewall-cmd` on firewalld, belong to the system's owner and are not in the README or note.)

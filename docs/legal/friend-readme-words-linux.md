# The friend's README and permission page: the Linux lines (RL-453)

Legal, 2026-12-20, for Tools. This is part C of `friend-readme-words.md`, kept in its own file because Tools' self-test reads that page from part A to its end as Windows and Mac pairs. Same rules and the same "find" lines.

## A Linux copy

For the second friend (Linux, x86_64, NixOS or any other). The README, "Who this build is for" and "What you may do" pairs and the permission page pairs are **part A's of `friend-readme-words.md`, word for word**: they say "computer", not "Windows" or "Mac". The privacy section holds **PW-7L** (not PW-7 or PW-7M); the friend's report key stays "F9 on a keyboard". Only the run steps differ.

### README, "HOW TO RUN (Linux, x86_64, with a desktop and OpenGL 3.3 or newer)"

The two steps and the `chmod` line stay as they are. Replace the Steam Deck line:

| Find | Replace with |
| :--- | :--- |
| `  On a Steam Deck, add it to Steam as a non-Steam game, or run it from Desktop Mode.` | the lines below |

```
  Check the file before you unpack it: Orb sends its checksum in a separate private message. Run sha256sum on the file and compare. If they differ, do not run it; tell Orb.
  Nothing installs: the game runs from this folder. It asks for no administrator rights, so do not run it with sudo or as root.
  On NixOS, the program cannot find the system libraries by itself. The folder holds a file called shell.nix for that. From the folder, run:  nix-shell --run ./orb-combat-ex.x86_64
  Like any nix command, that downloads the libraries it names from the NixOS project's servers, not from Orb. If it asks for anything else, or fails, stop and tell Orb what it said.
  If the game does not start, or says something is missing, stop and tell Orb what it said. Do not turn off any security feature of your system to make it start.
  Linux does not ask about the firewall, and the game changes nothing in it and opens no port. If online play does not connect, tell Orb. Do not open ports or change your firewall or router to make it work.
```

Notes for Tools: (1) the nix file must be named `shell.nix` so `nix-shell --run` finds it, or these two lines change to its name; (2) it only names the libraries and starts the program: no fetching of anything else, no `sudo`, no change to the system. If it pins nixpkgs by downloading an archive from a named address, the line above says "from the NixOS project's servers" and must then name that address too; (3) nothing from the nix libraries is put in the package, so NOTICES gets no new text for them; **a library bundled into the package instead needs its license text and a source link in NOTICES first** (as RL-428 did for the online add-on); (4) the checksum is in a message, not in the package: a checksum inside the file it checks proves nothing.

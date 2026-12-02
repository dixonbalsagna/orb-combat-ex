Orb Combat EX: the Steam Deck bench
===================================

What it does: starts the game, times the loading, lets the computer play a match against itself
while it counts frames, then starts the game once more to time a second start. It takes about
10 minutes and writes one small text file.

Safety first
  The game has flashing effects and fast, bright scenes. If you or anyone in your family has
  photosensitive epilepsy, please do not run this.
  You do not have to watch the match. Don't leave it playing where someone else could see it
  without knowing.
  To stop at any time: look away first, then press the Steam button and choose Exit game (or
  pause with the menu button, choose Quit, then Close the game). Stopping is always fine.

Set it up (once)
  1. Install the game first, as your tester guide says.
  2. Unpack orb-deck-bench.tar.gz INSIDE the game folder (the folder that has
     orb-combat-ex.x86_64 in it), so you have  <game folder>/orb-deck-bench/.
  3. Plug the Deck into its charger. Close other games.

Run it (in Game Mode, so that the Steam button can always stop it)
  4. In Desktop Mode, open the orb-deck-bench folder, right-click run-bench.sh and choose
     "Add to Steam". Go back to Game Mode and start "run-bench.sh" from your library.

What you press (controller only, no keyboard)
  5. If a how-to card is open, close it. Choose "Against the computer" (A). Read the warning on
     that screen. Then choose "I understand, start" (A).
  6. Put the Deck down and press nothing unless you want to stop. Don't let it sleep.
     The game closes, opens once more by itself, and closes again. Don't choose anything the
     second time. If you quit, it does not open again.

What to send
  7. In Desktop Mode, in the orb-deck-bench folder: send the one file  orb-bench-result.txt
     to Orb, privately, the way your tester guide says. Nothing is sent by itself.

What is in the file: the day you ran it, the game's version, the Deck's system, processor and
graphics names, a short processor test, the screen size and refresh rate, loading times, frame and
drawing figures, how often it paused, when in the match the slowest second began, and whether the
bench's own cache folder was empty at the start. No names, no account, no folder paths. You can read
it before you send it.

How the file judges the frame rate (PROVISIONAL: the real minimum is set before launch)
  - "30 held: YES" means: at most 1 frame in 100 took longer than 34 ms, no whole second had
    fewer than 29 frames, and the match ran at 0.97 of real speed or more.
  - "40 within reach: YES" means: 99 frames in 100 took 25.5 ms or less.
  - "CAN'T TELL" means the screen kept its own timing, so 40 could not be measured.
Either answer is useful. A NO is not something you did wrong.

What it does not touch: your installed game, your settings and your saves. It works from its own
folder and removes that working folder afterwards.
If it was stopped hard, a folder whose name starts with "work." may be left. You can delete it.

If the file says STOPPED, send it anyway: it says where it stopped.

# Sound proof: it measured with the music playing under it

Audio, 2026-12-20, on 13aac01e8. One patch, `proof-music.patch` (`audio/audio_proof.gd`, +4 lines).

**What failed.** In Orb's state `audio_proof` failed 25 rows: the limiter's quiet tone and 24 sound rows. A build with `music.json` `enabled` on starts the music player with the voices, so the menu loop played under every level the proof recorded (the tone came out at -8.5 to -9.9 dB, wanted -13.0).

**Since** the `music` trial switch (c7fe144ff, 2026-11-30). Unseen: CI's Orb-state jobs do not run this proof.

**Not a game fault.** Orb's build sounds the same with or without this.

**The fix.** The proof frees a music player that was already there before it starts; it still tests the music in its own part.

**Checked.** Orb's state: 25 failed before, 0 after. Music off: 0 failed, 39 rows ok. `desktop-package-selftest` 257 ok.

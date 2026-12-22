# Correction, 21 December: the walls stack's "Orb's state" identity was empty

Encounter. This corrects one line in `walls-director/README.md` and, through it, `walls-sends/README.md`: the stack that landed in 544b89802. The original records stay as they were written.

**Withdrawn:** "the 12 AI matches with the walls and the meeting off: 0 of 12 differ from clean main, in main's data **and in Orb's state**". The Orb's-state half proves nothing. In Orb's state a match with nothing named is Pile-On, whose computer seats press nothing, so those 12 matches were 12 idle ones. Two trees agree on an idle match whatever the change does. The main's-data half was played by two computers and stands.

**Read again, with matches that play** (`zz_play_hash.gd`, in the scratch, one run on each side: e6978a402, the commit before the stack, and 544b89802, the stack, both in Orb's state; 7,200 ticks a match, four hashes each):

| Match, the walls and the meeting | Seeds | Hashes |
| :--- | :--- | :--- |
| Duel, computer against computer, off | 4, 11, 12345 | identical |
| Duel on planet 7, off | 4, 11, 12345 | identical |
| Pile-On on planet 7, both seats scripted, off | 4, 11, 12345 | identical |
| The same Pile-On, both on | 4, 11, 12345 | all three differ, as they should: the stack is what runs |

Each match landed at least 672 hits (its damage events), and each Pile-On match broke at least 85 bodies.

**So the claim holds, on this second reading:** off, the stack changes nothing in Orb's state. CI's Orb's-state jobs also passed with the stack in (5d3b26722).

**What changes from here:** every off-hash names its mode (`"horde": false` for a duel), scripts both Pile-On seats, prints the blows landed beside the hash, and fails on a match with too few.

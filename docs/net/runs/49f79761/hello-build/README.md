# Two PCs on different builds are refused at the hello

**Run and green (local, headless): ready to land.** Made with AI assistance. Netcode's files only; needs no other park, and applies on top of Combat's `game-speed` too.

**The hole.** The match key holds the seed, the setup and the data hash. It can't see code, or a data file the hash doesn't fold (`data/biomes/craters.json`, see `docs/net/broken-ground-online.md`). Two PCs on different builds could agree at the start and then play different games.

**The change.** The hello also carries `c`, the commit in the build's stamp (`build_info.json`). Two different commits are refused on both PCs, on the version card the game already has ("Use the same copy on both"), before the joiner builds the host's match. A PC with no stamp is not compared, so development trees and older builds still join; no new PROTO.

| File | What |
|---|---|
| `net/handshake.gd` | `commit`, sent and compared; `commitBlind` for the negative control |
| `net/lan.gd` | reads the stamp onto the handshake; `unknown` or none means not compared |
| `net/tools/lan_check.gd` | four pairs at the handshake (two commits, one commit, either side unstamped) and a negative control |
| `net/tools/lan_cards_check.gd` | the same through the game's own start: each PC reads its stamp, and two commits show the version card on both |

**For whoever builds the copy.** Both PCs need a build of one commit, so hand both players a kit made from the same commit. Two builds whose commits differ only in documents are refused too.

**Run.**
- `lan_cards_check`, on head with `game-speed` and this: 0 failures, the three build rows included.
- `lan_check`, on `9346d5dc7` with this alone: 0 failures (1,168 s).
- Its negative control, on an earlier build with the two check parks as well: the build control passed; the only failures were the `blows-landed` park's own rows. Not repeated with this alone.

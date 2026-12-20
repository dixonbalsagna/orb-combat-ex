# Online play with a friend: Legal's terms

Legal, 2026-12-20 (RL-423), on `docs/net/online-options.md` (6e03f88b4) and Orb's ask of the same day. A screen, not legal advice. Read only: nothing was built or run.

## Plain words for Orb

The recommended plan (your game connects straight to your friend's, you each paste a code, no account and no cost) is all right with Legal. Know three things. First, your friend's computer learns your internet address and yours learns theirs, which shows roughly where each of you is; a free public server run by another company, Cloudflare, sees it too. Second, your friend is an outside tester and is not covered the way Orb 2 is: before they get a copy they need the tester note, their own reply that they are an adult and have read it, the flashing warning before any fight with Reduce flashing locked on, the line saying AI was used, and a private download, never a public link. The usual checks on that copy have to pass first, and some have not yet, including your own read of the note. Third, the game needs a free add-on for this, which we may use if its license texts ship with it. **Your yes is needed on three things:** making your friend a tester (you had decided network play was for you and Orb 2 only); swapping internet addresses with them and using that Cloudflare server; and downloading the add-on (you will be asked with its name and size). If your two homes cannot connect directly, the fallback needs an account somewhere, and you would be asked then.

## The answer: option B is all right on these terms

It can be built and tried between Orb and Orb 2 once Orb says yes to the outside server and the add-on. Handing a copy to the friend also needs section C.

### A. What changes in RL-338 point 5

For the **Online** path only: a direct WebRTC connection between the two games, and one public STUN server. Still not allowed: opening a router port, UPnP, any router change, and any server of ours. A relay (TURN) or a lobby service needs Orb's yes and a new Legal row, because each sees both addresses and needs an account. LAN is unchanged and contacts nothing outside the home network.

### B. The connection and the code

1. Nothing is sent or listening until the player chooses Online and has seen the privacy lines (section D). Leaving closes it all.
2. The STUN server is `stun.cloudflare.com`, which Cloudflare's own page calls free and unlimited. Not Google's: I found no published offer or terms for outside use.
3. The code holds internet addresses, so it is treated as an address. On this path a **Copy** button is allowed (RL-338 point 2 forbids one for LAN). It is never written to any log (the add-on's and Godot's included), report, replay, settings, title or test record. It is covered in clips and screenshots. It goes only in a private message to that one person.
4. The code carries no more than it must: leave out home-network addresses on this path. If Netcode cannot, the words in section D say the code holds those too.
5. A pasted code is input from outside: read only the expected fields, with a size limit; never show or run anything from it. Packets are format-checked, and a bad one ends the match.
6. The repository is public: no real address or code goes into any committed file, including records of a two-home test.
7. If Windows asks about the firewall: private networks only, never administrator rights, and the game changes nothing itself (RL-230, RL-338).

### C. Before the friend gets a copy (RL-339, brought up to date)

The friend is an outside tester (RL-253), so every gate in `outside-tester-gates.md` applies. G19 reopens and G10 is rewritten. Also:

1. Orb's yes.
2. A cleared tester: the note, their own adult reply (18 or older) and the photosensitivity line (RL-322).
3. Both players use the same testers' copy with online added, not Orb's own build: no developer keys and nothing that switches in play (a fixed, named list of switches built in is all right, RL-427), Reduce flashing locked on, and nothing the host sets can turn it off on the friend's screen.
4. The flashing warning on both computers before the first tick, by Host and by Join, with no skip.
5. A flash reading of that exact copy, an online match screen on both sides included (G4, G21). No passing reading exists yet.
6. The AI line (G9), and the add-on's license texts in NOTICES.txt and the licenses screen.
7. Private delivery, to that one person (their own key or a file shared to their account). No public link and no "anyone with the link". No streaming or posting; recordings go to Orb only.
8. The words in section D in the note, the README, the folder notices and the permission page, and the saved report read again: no address or code in it.
9. Tools shows that only this copy's preset packs `net/`.
10. One real run between two separate internet connections before the friend's session, noting what Windows asks of a player without administrator rights.

### D. Privacy words (for UI, the note and the README)

On the Online screen, before the first connection (one sentence corrected by RL-439: it had said "Only", and left out the agreement checks):

> Playing online connects your game straight to your friend's. You will each learn the other's internet address, which shows roughly where you are. To find your own, the game asks a public server run by Cloudflare, which sees your address. The two games send each other the match setup, your fighter's look, your button presses and checks that they still agree, encrypted. Send your code only to your friend, in a private message.

For the note and README the words are now PW-7 to PW-9 in `privacy-words.md` (RL-425), which replace the draft below. The draft went in place of "This game has no accounts and does not collect or send any personal data." (no longer true with online play):

> This game has no accounts and collects no personal data for its makers. If you choose to play online, it connects you to the other player: you will each learn the other's internet address, and a public server run by Cloudflare sees yours when the game looks it up.

QA checks both against the built copy before it goes out.

### E. The add-on: `webrtc-native`, accepted on conditions (LR-030)

The native game needs Godot's `webrtc-native` extension (release 1.2.2). The browser build uses the browser's own and needs nothing.

| Part | License |
| :--- | :--- |
| The extension itself | MIT |
| libdatachannel 0.24.6, libjuice 1.7.4 | MPL 2.0 |
| Mbed TLS 3.6.7 | Apache 2.0 |
| libsrtp 2.8.0, usrsctp | BSD 3-Clause |
| plog | MIT |

Conditions: the official release, unchanged, with version and checksum pinned; every license text and copyright line in NOTICES.txt and the licenses screen (Tools gathers them; I have not seen whether the zip holds them); for the two MPL libraries, a line saying where their source is (their public repositories at those versions); ask Legal before changing any file of theirs; if the files are committed here, the license texts sit beside them; and someone watches for security releases. These licenses cover their files only, not the game's code.

## Not checked

The Mbed TLS license file itself, the release zip's contents, Cloudflare's general terms (I found none written for STUN), and whether the relay's free allowance needs a payment card. The friend's country was not considered; the lawyer check before any public release stands.

## Sources (read 2026-12-20)

- [webrtc-native README](https://raw.githubusercontent.com/godotengine/webrtc-native/master/README.md), [its third-party list](https://raw.githubusercontent.com/godotengine/webrtc-native/master/thirdparty/README.md), [releases](https://github.com/godotengine/webrtc-native/releases)
- License files: [libdatachannel](https://raw.githubusercontent.com/paullouisageneau/libdatachannel/master/LICENSE), [libjuice](https://raw.githubusercontent.com/paullouisageneau/libjuice/master/LICENSE), [usrsctp](https://raw.githubusercontent.com/sctplab/usrsctp/master/LICENSE.md)
- Cloudflare: [TURN and STUN page](https://developers.cloudflare.com/realtime/turn/), [FAQ](https://developers.cloudflare.com/realtime/turn/faq/)

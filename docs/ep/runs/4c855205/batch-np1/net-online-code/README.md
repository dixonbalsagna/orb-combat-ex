# online-code: the codes two players swap to play online (park (a) of the online plan)

Part (a) of `docs/net/plans/online-webrtc.md`: the code itself and its check. Nothing in the game calls it yet. It opens no socket, contacts no server and needs no add-on. Part (b), the link and the cards, builds on it.

| File | sha1 | Owner | What |
|---|---|---|---|
| `online-code.patch` | `935724bee9a734fa3a6239b3481a420d59c49d0f` | Netcode | new `net/online_code.gd` (NetOnlineCode) and `net/tools/online_code_check.gd` |
| `grant-ci.patch` | `b800cdd7fc21c2b8d3b15d92421b11b264a9eed7` | Tools / EP (a grant) | `.github/workflows/ci.yml`: the check and its negative control in "Network checks 1 of 6", after the transport check |

Both are 0 CRLF and apply on main 2189c9d1d. They land together: `tools/check-scripts-table.mjs --check` refuses a new check that isn't in CI.

## What the code is

- **Fields.** Only what the other game needs: the version, offer or reply, the ICE user name and password, the DTLS fingerprint, and the address and port of each candidate on the public internet. A reply also carries 16 bits of the offer it answers.
- **Candidates.** Server-reflexive ones go in, and a host candidate only when its address is public, as a computer's own IPv6 address can be. A candidate on the home network never goes in, and no candidate's related address does either (Legal B4).
- **Letters.** Crockford base32, case-blind. A paste ignores spaces, dashes and line breaks, and reads O as 0 and I or L as 1.
- **Length.** Measured: an offer with one IPv4 address is 102 letters, with IPv4 and IPv6 131, IPv6 alone 121; a reply with one IPv4 address is 105. A code is never more than 200 letters: if the add-on gives more addresses than fit, the last go, IPv6 before IPv4.
- **Reading (Legal B5).** A paste is read in this order, and the first failure is the answer:
  1. its size (400 characters, then 200 letters);
  2. its letters;
  3. a 20-bit check over all the rest;
  4. the version, which fails as `version`;
  5. every field's length and kind;
  6. only padding left after the fields.

  Anything else fails as `code_bad`. An address that isn't on the public internet is refused: loopback, private, carrier NAT, link-local, multicast, unspecified, and IPv4 written as IPv6. So a made-up code can't point the game at a device on the home network.
- **Kinds and tags.** `read(text, kind)` adds `code_kind` when the other kind is pasted. `tagOf(code)` names an offer however it was pasted, so the host can say `code_old` for a reply made for an earlier code.
- **The other game's description.** `toSdp(fields)` builds a whole SDP from a fixed template, so nothing pasted is ever handed to WebRTC as text. Related addresses in it are written as 0.0.0.0 and ::.
- **Nothing prints.** A code is an address (Legal B3), and its callers will never log one. The "never logged" grep over a real run's output belongs to park (b) and the CI run (c).

## Results

Run on main cae626ba3 with the two files, headless, one Godot at a time, below normal priority. The check reads no game data, so the data state doesn't matter. Records in `docs/net/runs/cae626ba/online-code/`.

| Run | Result |
|---|---|
| `online_code_check` | 73 checks, 0 failed |
| `online_code_check --negative-control` | PASS. With the check skipped, 2,932 one-letter changes read as codes; with home addresses let through, the home code reads; with home host candidates carried, the stand-in is in the code. Each break is caught, and with none the rows pass. |
| CI data job, node steps (with the CI grant) | 48 of 48 ok on main 2189c9d1d |

What the 73 checks cover:
- **Round trips:** five rows: offers and replies, one to four candidates, IPv4 and IPv6, both mids, every setup.
- **What encode refuses:** no candidates, five, port 0, an unknown mid, a short password, a host name, and a code past 200 letters.
- **Pastes:** seven written forms of one code read the same, with the same tag.
- **Refusals:**
  - every one-letter change (3,162);
  - 13 bad texts, and three values that aren't text;
  - 26 codes with a good check that are wrong inside;
  - another version (`version`) and the other kind (`code_kind`).
- **Descriptions:**
  - from a description like the add-on's, only the public UDP component-1 candidates go in, IPv4 first; none is `no_internet`;
  - lines that came on their own count;
  - another fingerprint or mid is `sdp`;
  - the rebuilt description has the fields and no home address, and remakes the same code, for an offer and a reply;
  - too many addresses are trimmed to fit.
- **Fuzz:** 3,000 random pastes and 3,000 mutated codes, and none reads.

Addresses in the check and its records are documentation ones (203.0.113.0/24, 2001:db8::/32) and the project's home-network stand-in 192.168.1.20 (RL-338). content-screen passes.

## Not in this park

- Making a code from the add-on's real description, and connecting with it, are park (b) (stand-in) and (c) (CI).
- The `mid` names (`0` for a browser, `data` for libdatachannel) and the setup roles are taken from the WebRTC specs. If the add-on writes another `mid`, a code can't be made (`sdp`), and the CI run of park (c) will show it before any player could.

# Licence register

Owner: Legal and IP Compliance. Every third-party component in the repo or planned for P0, with its licence and what we must do about it. Started 2026-09-28. Not legal advice.

## Rules

1. Nothing goes into the repo or a build (library, tool, font, art, sound, music, template, AI-generated asset) until it has a row here. The director who brings it in asks Legal through the EP. Legal accepts or rejects it.
2. Every row records: name and version, where it is used, licence (SPDX identifier), source, what we must do, whether it ships to players, and status.
3. Pin exact versions and commit the lockfile. "Latest" (`*`) is not a version.
4. Development tools that never ship to players can carry any licence, as long as we do not redistribute them.
5. Licences and obligations here are read from each project's own published terms on the date shown. Re-check when a version changes.

## Part A: third-party components

### A1. Would ship to players (only once the engine is confirmed)

| ID | Component | Version | Licence | What we must do | Status | Source and checked on |
|---|---|---|---|---|---|---|
| LR-001 | Godot Engine (runtime and export templates) | 4.7.2 | MIT | Give players Godot's licence text and copyright notice, plus the third-party licences the engine lists, in a credits or licences screen, or in a file that ships with the game. Godot has calls that produce these (`Engine.get_license_text()`, `Engine.get_license_info()`, `Engine.get_copyright_info()`). Our own game's licence is independent of Godot's. Copyright: Godot Engine contributors (2014 onwards), Juan Linietsky and Ariel Manzur (2007 to 2014). | Candidate. ADR 0001 waits for Orb. 4.7.2 is installed on the dev machine, checksum-verified (EP playbook). | [Godot licence](https://godotengine.org/license/), [complying with licences](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html); checked 2026-09-28 |
| LR-002 | Third-party libraries built into Godot | as bundled with 4.7.2 | Various, mostly permissive (MIT, BSD, Apache-2.0, zlib and others) | Covered by the same licences screen as LR-001. Nothing to add by hand. Check that the screen really appears in each build. | Candidate | same pages as LR-001; checked 2026-09-28; the full list is read from the engine build |
| LR-003 | Godot .NET build (only if C# is chosen) | .NET 10 | MIT | Adds Microsoft's .NET runtime, and any NuGet packages, to the shipped build. Register each package when added. | Not chosen. The .NET 10 SDK is installed on the dev machine. | not checked; verify when C# is chosen |
| LR-004 | Fonts | none bundled | n/a | The prototype's CSS names Barlow, Barlow Condensed, Segoe UI, Arial Narrow and Impact but bundles none of them, so players see system fonts. If a font is bundled later, register it first. Barlow is published under the SIL Open Font Licence (verify when registering). | No obligation today | not checked; verify if a font is bundled |
| LR-004a | Open Sans (Godot's built-in fallback font, `thirdparty/fonts/OpenSans*.woff2`) | as bundled with 4.7.2 | OFL-1.1, "2020, The Open Sans Project Authors" | Covered by LR-001 and LR-002. It is the only font in a build until a font is bundled. Do not sell the font on its own, and keep its notice with it. | Accepted. Read from Godot's COPYRIGHT.txt on 2026-09-29; the fetched text did not show the tag, so confirm on the 4.7.2 source before release |
| LR-005 | Art, audio, music | none | n/a | The prototype draws everything in code and has no audio. | Nothing to register yet | n/a |
| LR-026 | "Hash without Sine" shader functions, David Hoskins | as copied | MIT (from Legal's knowledge; header not reached) | Being replaced by our own `render/shaders/own_hash.gdshaderinc` (Rendering) and the same in the toy (VFX). Close when no copy is left | **Closed 2026-12-13:** no copy left (RL-397) | shadertoy.com (original not reached 2026-11-28) |
| LR-027 | Distance and smooth-minimum shader functions, Inigo Quilez | as copied | MIT | Carry the notice: a comment where used and an entry in NOTICES.txt and the licenses screen, or write our own. Used in `render/vfx/shaders/transform.gdshader` (smin) and `prototype/energy-toy/index.html` | **Closed 2026-12-13:** replaced by the project's own code (RL-397) | https://iquilezles.org (MIT statement read by search, 2026-11-28) |
| LR-028 | Branchless RGB and HSV conversion, Sam Hocevar | as copied | WTFPL (reported secondhand; confirm at the lolengine.net post) | No condition if WTFPL: keep with a one-line source comment. Used in `render/vfx/shaders/energy_head.gdshader`, `meteor.gdshader` | **Open: comment and confirmation owed** (RL-294) | Stack Overflow copy, read by search 2026-11-28 |
| LR-029 | Two-line hash with constants 123.34, 456.21, 45.32 (known from The Art of Code videos) | unknown | **Unconfirmed** | Replace with our own. Used in `render/shaders/sky.gdshader` and VFX's `beam_core`, `beam_scar`, `clash_core`, `cloud_curves`, `dust`, `energy_head`, `meteor` shaders | **Closed 2026-12-13:** replaced (RL-397) | source not confirmed |
| LR-030 | `webrtc-native` GDExtension with libdatachannel 0.24.6, libjuice 1.7.4, Mbed TLS 3.6.7, libsrtp 2.8.0, usrsctp, plog and godot-cpp | 1.2.2 | MIT; MPL-2.0 (libdatachannel, libjuice); Apache-2.0; BSD-3-Clause | Conditions in `online-play-terms.md` section E and the notice block in `webrtc-notices.md` (RL-428): official release unchanged, fetched by the build and not committed, version and checksum pinned (sha256 98e94469…f11f56e5, in `webrtc-notices.md`), all license texts in NOTICES.txt, a source link for the MPL parts, Mbed TLS taken under Apache-2.0 | Accepted on conditions (RL-423, RL-428); Orb said yes to the download (8cb452183); not yet added | [repository and third-party list](https://github.com/godotengine/webrtc-native); read 2026-12-20 |
| LR-033 | MurmurHash3 32-bit finaliser (`fmix32`), Austin Appleby: `_fm` in `sim/world/planet.gd`, `SimRng` (`rng.gd`, `rng.js`), `research/planet-gen/lib/det.mjs` and copies in tools and toys | a few lines, written out in our own GDScript and JavaScript | Public domain (the file header places it there and disclaims copyright; the smhasher README says the same of all MurmurHash versions) | Nothing owed | Accepted | [MurmurHash3.cpp](https://github.com/aappleby/smhasher/blob/master/src/MurmurHash3.cpp), header read 2026-12-21 |
| LR-034 | mulberry32 random stream, Tommy Ettinger: `SimRng` (`sim/core/rng.gd`, `rng.js`) and copies in tools and tests | a few lines, written out in our own code | Public domain dedication (CC0 wording and link in the header) | Nothing owed | Accepted | [original gist](https://gist.github.com/tommyettinger/46a874533244883189143505d203312c), header read 2026-12-21 |
| LR-035 | FNV-1a hash (Fowler, Noll, Vo): seed and key mixing in `sim/core` | the algorithm and its two constants, written out in our own code | CC0-1.0 (the authors' page) | Nothing owed | Accepted | [FNV page](http://www.isthe.com/chongo/tech/comp/fnv/index.html), read 2026-12-21 |

### A2. Development tools that never ship

| ID | Component | Version | Licence | What we must do | Status | Source and checked on |
|---|---|---|---|---|---|---|
| LR-010 | Node.js | 24 (installed) | MIT. Bundled parts include V8 (BSD-3-Clause), OpenSSL (Apache-2.0), ICU (Unicode-3.0) and others. | Runs the headless sim and QA tools on dev machines. Nothing to do while we do not redistribute Node. If a CI image or installer bundles it, keep Node's LICENSE file with it. | Accepted, dev only | [Node.js LICENSE](https://raw.githubusercontent.com/nodejs/node/main/LICENSE); checked 2026-09-28 |
| LR-011 | npm | bundled with Node | Artistic-2.0 | Dev use only. Nothing to do. | Accepted, dev only | [npm registry](https://registry.npmjs.org/npm/latest); checked 2026-09-28 |
| LR-012 | @napi-rs/canvas (optional dependency in `prototype/package.json`) | `*` in package.json (unpinned). 1.0.9 was the latest on the npm registry on 2026-09-28. | MIT | Optional. Used only by `prototype/tools/headless.js` and `screenshot.js` to draw PNG snapshots. Not shipped. If we ever redistribute it, keep its MIT notice and the Skia notice (LR-013). Pin an exact version and commit a lockfile (Tools). | Accepted, dev only | [npm registry](https://registry.npmjs.org/@napi-rs%2fcanvas/latest); checked 2026-09-28 |
| LR-013 | Skia graphics library, built into the @napi-rs/canvas binaries | as bundled | BSD-3-Clause (Google) | Same as LR-012. No action while dev only. | Accepted, dev only | not fetched; BSD-3-Clause per Skia project, verify |
| LR-014 | @napi-rs/canvas platform binary packages (for example `@napi-rs/canvas-win32-x64-msvc`) | same as LR-012 | Expected to match the main package (MIT). Not checked package by package. | Same as LR-012. | Accepted, dev only | not checked |
| LR-015 | Python 3 | installed | PSF-2.0 | Runs `tools/gen_directors.py`, which uses only the standard library (`os`, `textwrap`). Dev use only. | Accepted, dev only | not fetched; verify |
| LR-016 | Git, GitHub CLI, Claude Code | installed | Git: GPL-2.0-only. GitHub CLI: MIT. Claude Code: Anthropic's own terms. | Development tools. Not shipped. For the terms on AI output see `licence-recommendation.md`, section 8. | Accepted, dev only | not fetched; verify |
| LR-031 | Blender (development tool for character models, if Orb approves the pipeline in docs/research/blender-claude-pipeline.md) | a pinned long-term-support release, not yet chosen | GPL-3.0-or-later for the binaries (blender.org: GPL 3 or later for any distribution of binaries; its own source is by default GPL-2.0-or-later); Cycles Apache-2.0; bundled libraries on their own licences | Development tool, never shipped, never redistributed by us, so no source offer or licence text is owed. Official installer or zip from blender.org's download page only, hash noted from that page, Orb's yes before the download, a pinned version. Our bpy scripts live in tools/blender/ under GPL-3.0-or-later with their own LICENSE file (RL-475); no add-on, extension or connector without its own row; no bundled Blender asset in any output. What we make with it is ours (FAQ: output is the user's) | Proposed, awaiting Orb's yes to the pipeline and the download | Read through a search summary of blender.org's licence page and FAQ (the site refuses automated fetches); checked 2026-12-21, to be read in a browser on download day |
| LR-032 | ACE-Step 1.5 (local music model: code, weights, language-model parts pretrained from Qwen3), proposed for Audio's music proof (docs/research/ai-music-tools.md) | a pinned commit and the vendor's own weights, not yet chosen | Code: MIT (LICENSE read 2026-12-21). Weights: MIT per the vendor's model card (no separate weights licence stated; per-file licences not read). Qwen3 bases: licence not read | Development tool that never ships; no code or weights in the repository or a package; the audio it makes does ship (origin record per take, RL-476). Before the download: Research confirms the vendor's own path from the project's README (it differs from the page read), Legal reads the files tab and the Qwen3 licence, Orb says yes (about 4.7 GB plus a Python setup, in its own empty folder outside the repository, a virtual environment, pinned versions, hashes noted). Training-data statement is the vendor's claim, never ours | Proposed, awaiting those reads and Orb's yes | GitHub LICENSE and README, and the Hugging Face model card, through a text fetch, 2026-12-21; the technical report and files tab not read |

### A3. Planned for P0, not chosen yet

Each needs a row before it is used.
- CI (Tools): GitHub Actions and every action it calls (checking out code, setting up Node, installing Godot). Each action, and any Godot CI image, is a third-party component.
- A data-schema validator (Tools), such as a JSON Schema library, when chosen.
- Anything else Tools or Simulation add.
- **Pending rows (facts needed from Tools):**

| ID | Component | Licence | Status |
|---|---|---|---|
| LR-020 | actions/checkout v7.0.1 @ 3d3c42e5aac5ba805825da76410c181273ba90b1 (CI only) | MIT | accepted, dev only. Licence read from the GitHub licence API 2026-09-29 (version and commit as reported by the EP) |
| LR-021 | actions/setup-node v7.0.0 @ 820762786026740c76f36085b0efc47a31fe5020 (CI only) | MIT | accepted, dev only. Same source and date |
| LR-022 | JSON Schema validator | unknown | pending: only if Tools uses one |
| LR-024 | Godot 4.7.2 export templates (Research), Godot 4.7.2 .NET editor and templates (scratch use), Godot 4.7.2 Linux zip in the CI parity job | MIT | accepted, dev and CI only; not in the repo. Licence per LR-001. Checksums as reported by Research |
| LR-025 | TypeScript 7.0.2 via npx (optional type-check) | Apache-2.0 | accepted, dev only. Registry read 2026-09-29 |
| LR-023 | @napi-rs/canvas 1.0.9 (pinned, commit 2faf2b1) | MIT (see LR-012) | accepted, dev only. Lockfile status still to confirm |

- Later, if Steam becomes a target: the Steamworks SDK and any wrapper for it. The SDK is not open source and has its own terms, so keep its files out of the public repo until Legal has read them.

## Part B: asset origins

The origin log for every shipped asset is now `asset-origins.md` (rules, template, status vocabulary). This part is only a pointer.

| Asset ID | Path | Type | Origin (human-made, AI-assisted, third-party, public domain) | Author or source | If AI: tool, model, date, prompt location | Licence (SPDX) | Legal review (date, RL id) | Notes |
|---|---|---|---|---|---|---|---|---|
| none yet | | | | | | | | |

## Part C: what Legal accepts

This assumes the code licence recommended in `licence-recommendation.md` (MIT). If Orb picks another licence, Legal updates this section.

**Accepted:** MIT, BSD-2-Clause, BSD-3-Clause, ISC, Apache-2.0, zlib, 0BSD, Unlicense and CC0 (code); CC BY 4.0 and CC0 (art, audio, data); SIL OFL 1.1 (fonts); public domain with proof.

**Accepted with a condition:**
- MPL-2.0: keep the files separate, and ask Legal first.
- LGPL: dynamic linking only, and ask Legal first.
- CC BY-SA 4.0 assets: only if Orb chooses share-alike for our own assets.
- Artistic-2.0, Unicode and similar: fine for tools, ask Legal for shipped code.

**Rejected:**
- GPL and AGPL code in the shipped game, until Orb decides on a copyleft licence and a Steam plan.
- CC BY-NC, CC BY-ND, "free for non-commercial use" and "personal use only" licences.
- Anything with no licence stated (that means all rights reserved).
- Ripped, fan-made or "found" content, and anything from Lemming Ball Z.
- AI output from a tool whose terms bar commercial use, or where the terms are unclear.

## Part D: open items

1. There is no LICENSE file in the repo. The EP placed MIT and CC BY 4.0 files and then removed them (commit 3166470, 2026-09-29) while Orb decides the licence, so the repo is all rights reserved by default. The drafts in `drafts/` are unchanged and still match pairing 1. If Orb picks another licence, Legal redrafts. The repo is public by Orb's ruling of 2026-09-29, so until Orb picks a licence it stays all rights reserved (the README says so); 'licence first' now applies only to outside contributions and to any 'open source' wording (audit AC-071, AC-074).
2. `@napi-rs/canvas` is now pinned to 1.0.9 (LR-023). Still to confirm: that a lockfile is committed, and whether a JSON Schema validator (LR-022) is used.
3. The prototype code and the docs were written with AI assistance. The provenance policy is in `licence-recommendation.md`, section 8.
4. Godot's licences screen has to be planned into the UI (P5).
5. Each row's Source column shows what was actually read. "Not fetched" means the licence is from general knowledge and must be verified before it is relied on.

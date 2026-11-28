# Suno music: ruling note for Orb

Owner: Legal and IP Compliance. 2026-10-04. Answers the questions in `docs/audio/suno-direction.md` section 9. A screen, not legal advice. Have counsel read it before the game is sold or any music file is published in the repo or on a page.

## What I verified, and what I could not

**Verified (2026-10-04, from Suno's terms page, effective 2026-09-03, read through page summaries):**
- On paid plans Suno "assigns" to the user its rights in outputs that Suno owns. On free plans, outputs are for personal, non-commercial use only.
- Commercial use is allowed only for outputs obtained through an approved **download**, within the plan's monthly allowance, and "solely to the extent" the terms of access and use are followed. Rights attach to the download, not to the generation.
- You may not remove, alter or hide any fingerprint, watermark or metadata. Light editing and format conversion are allowed. You may not claim an output is human-made, or use outputs to build a competing product.
- Suno keeps a broad, perpetual, sublicensable licence over outputs **and uploads**, including to improve its models, and it can show that a track was made with Suno. Outputs can also be given to other users: yours is not exclusive.
- I found **no clause limiting public distribution or open-licence sharing** of downloaded outputs.
- Download caps (from a trade report, not Suno's page): free 7 in total, Pro 20 a month, Premier 60 a month.

**Could not verify:** the exact wording of every clause (I read summaries, not the page itself), the separate "Conditions of Access and Use" document, the pricing page, and what Suno's current plan limits count as a download. Orb or Audio should read the terms themselves before generating a lot, because they changed on 2026-09-03.

## Verdict per question

| # | Question | Verdict |
|---|---|---|
| 1 | Public repo and a free open-source game | **Conditional** |
| 2 | What we can claim | **Clear** (modest claim) |
| 3 | Does Orb's direction help, and a human melody | **Clear**: helps, not required |
| 4 | Disclosure on Steam and itch.io | **Required** on Steam, advised on itch.io |
| 5 | Training-data risk | **Conditional** (live litigation) |
| 6 | Uploading our procedural reference clips | **Clear** |
| 7 | Origin record per file | **Clear**, with extra fields |

**1. Public repo and shipping.** Yes, on conditions: (a) generate and download on a **paid plan**, and download every take you keep; (b) keep each file **as downloaded, with its metadata untouched**. Store the original and make any normalised or converted copy from it; (c) stay inside the plan's download cap, which limits how many cues you can keep each month; (d) do not claim the music is human-made.
**Licence statement:** do **not** put `audio/music/` under the project's open licence (MIT or CC BY). We can only pass on what we hold, Suno's terms have conditions that flow down (the metadata rule, no competing training), and the project licence is still undecided. Use a short separate notice (draft below). A plain statement also stays true whichever licence Orb picks.

**2. What we can claim.** Honestly: "We hold the rights Suno assigns to us and a commercial-use licence under its terms." We cannot honestly claim that copyright exists in the audio (the US position is that AI-only output is not protected, and Suno gives no copyright warranty) or that it is exclusive. It matters little for a free game. It matters for two things: others may copy the tracks, and **do not register them in Content ID or a distributor as exclusive**, because the same or similar tracks can be given to other Suno users and a false claim can hit someone else.

**3. Direction, selection and editing.** ADR 0007 says no human author is required, so this is optional. It does help: your selection, arrangement and edits are human contributions, and a **melody Orb sings, hums or plays and uploads as the audio input** is a human-authored composition the track builds on. A hook written by an AI session does not add that. For the main theme, a human melody is the cheap way to get a protectable core.

**4. Disclosure.** Steam: music that ships is AI-made content that must be disclosed (the survey asks for the tool). itch.io: tick the generative-AI field and the Sound option when you list the game, and tag any separate soundtrack. Suno's terms do not require disclosure, but they forbid claiming it is human-made.

**5. Training data.** Suno settled with one major label in November 2025, but in September 2026 two other major labels sued again over its newest model, alleging it still rests on unlicensed songs. That is Suno's dispute, but it means the outputs come from a contested model, and a track could resemble an existing recording. Mitigations: keep the rule that prompts name no artist, band, song or lyric; do not use "in the style of"; **listen to each final** (two people if possible) and run it through a music-recognition app, and reject any that match a known song; keep the prompt with the file; and re-check the litigation before a store launch. Under a consumer plan the infringement risk sits with us, as with other AI tools (`licence-recommendation.md` section 8).

**6. Uploading our reference clips.** Fine, because they are procedural and ours, and you warrant you own what you upload. Two notes: upload only clips with no third-party sample in them, and remember Suno then holds a perpetual licence to them, including for model improvement. These are simple procedural sounds, so that is acceptable.

**7. Origin record.** Audio's sidecar `.txt` is right. Add: model version, plan tier and download date, the song link or ID, the prompt, the names of the uploaded reference clips, who chose the take and what was edited, a checksum of the original, "metadata kept: yes", and the result of the listen and recognition check. Legal adds one row per file or pack in `asset-origins.md`.

## What Orb must do
1. **Generate and download on the paid plan,** keep every original download untouched, and stay inside the monthly cap.
2. **Add the audio notice** (below) instead of putting the music under the project licence, and do not register the tracks in Content ID.
3. **Disclose** the music as AI-made on Steam and itch.io, and never call it human-made. Optionally, supply a human melody for the main theme.

## Draft audio notice (for `audio/music/NOTICE.txt`; replaced 2026-11-28, see "The folder's notice")
> The music in this folder was generated with Suno and is used under Suno's terms of service (paid plan, downloaded files). It is included to build and play this game. It is not licensed under this project's open licence. Do not remove the embedded metadata. If you want to reuse a track elsewhere, check Suno's current terms first. Copyright may not subsist in AI-generated audio.

## Follow-up: shipping a processed copy (2026-10-04)

**Question.** Audio keeps each original download untouched but ships a copy that is loudness-normalised (gain only), cut to a bar-aligned loop and encoded to OGG at about 128 kbps. Encoding and cutting drop the file's metadata and may weaken an inaudible watermark. Does the "do not remove, alter or hide" term allow that?

**Verdict: clear, on conditions.**

**What I verified** (second read of Suno's terms page, again through a page summary, 2026-10-04):
- The restriction is on removing, altering, obscuring or circumventing a fingerprint, watermark or metadata **"for the purpose of concealing or misrepresenting"** the output's origin, service tier or status. It is aimed at hiding where an output came from or which plan made it.
- The terms also say you may "edit, process, or convert the format of" an output you are otherwise allowed to use "to the extent such use is incidental".
- I found no requirement to credit Suno or to show a notice that the output is AI-made.

**Reading.** Normalising gain, cutting a loop and encoding to OGG for the web build is ordinary processing. Any loss of metadata or watermark strength is a side effect, not an effort to conceal origin. So it is allowed.

**Conditions:**
1. **No concealing purpose.** Do not use a watermark-removal or detection-evasion tool or setting, and do not strip tags with the aim of hiding that the music is AI-made or which plan made it.
2. **Keep the untouched original and the origin record** for every shipped file, as Audio's pipeline does.
3. **Say it openly.** The audio notice and the store disclosures say the music is AI-made with Suno. That is what makes the processed copy honest, even though Suno does not require the notice.
4. **Processing stays ordinary:** gain, cut, encode. Anything meant to disguise the audio (heavy re-synthesis, pitch tricks to defeat detection) is out.
5. Keep the original's metadata in the origin record (the sidecar), since the shipped copy may not carry it.

**What I could not verify:** the clause text itself (I read summaries, twice), how Suno reads "incidental", and whether Suno scans shipped games for its watermark. If this matters to the launch, a short question to Suno support or counsel would settle it. The risk I see is low, because the term targets concealment and the plan is open about the origin. Not legal advice.

## The folder's notice (RL-304; 2026-11-28)

For `audio/music/NOTICE.txt`, the whole file (Audio's):

> Music in this folder.
>
> placeholder/: this project's own placeholder music, generated by code written with AI (audio/tools/render_music_placeholders.gd) from the project's own tune, with synthesized instruments only. No person played or recorded it and nothing is sampled. It is not from Suno.
>
> tracks/ and incoming/: music Orb generated with Suno on a paid plan and downloaded, used under Suno's terms of service. Do not remove embedded metadata. Check Suno's current terms before reusing a track elsewhere. Copyright may not subsist in AI-generated audio.
>
> All of the game's sound effects and voices are also generated by code written with AI.
>
> Whatever rights the project has in these files are reserved. Nothing here is under an open license.

Added to `audio/music/tracks/README.txt`: "Only your own Suno downloads (paid plan) or your own recordings go here. Never other people's music."

## When Orb's tracks arrive (RL-306; 2026-11-28)

Terms: a search on 2026-11-28 found no change since the revision effective 3 September 2026 (the same one read above; read through reports, not the page itself). Orb re-reads them on the day.

1. Generated and downloaded on a **paid plan**, within the monthly cap. No free or trial take.
2. The original stays untouched in `incoming/`, with its record; an `asset-origins.md` row for each track before it ships.
3. Processing as in the follow-up above: gain, cut, encode.
4. Listen to each, and run it through a music-recognition app; reject a match, or a voice that sounds like a real singer. Prompts name no artist, band or song. **Any lyrics come to Legal first.**
5. Upload to Suno only audio that is ours.
6. Notices: the folder notice above; and in NOTICES.txt of any package holding a track: "Music: music in this game generated with Suno is used under Suno's terms of service. Please do not extract, reuse or share it. Copyright may not subsist in AI-generated audio."
7. "The music was generated with Suno." (`about_music`) goes on only when every track that plays is Suno's; with placeholders mixed in it reads "Some of the music was generated with Suno."
8. Stores: name Suno on Steam's AI survey; tick generative AI, with Sound, on itch.io. Never "human-made"; no Content ID or exclusive registration.
9. Where they go: `user://music/` on Orb's PC publishes nothing. Committing a track to the public repository publishes it, so that is **Orb's yes** (this page advised a lawyer's read first; with no budget, Orb accepts that knowingly or the track stays local).

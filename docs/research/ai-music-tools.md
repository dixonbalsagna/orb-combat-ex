# AI music tools for the adaptive score: a survey with the terms read

Research & Prototyping, 2026-12-21, for Audio's adaptive music plan (`docs/audio/adaptive-music-plan.md`, section 4, route 4). Paper only: no downloads, no accounts, **no listening tests**. The terms come from each vendor's own pages or the model's own licence file, read on 2026-12-21. Where a page failed or didn't say, the table says so. Not legal advice: Legal reads the terms before any use.

The grid we need: 160 BPM, 4/4, E minor, 8 or 16 bars, stems that layer (drums, bass, rhythm guitar, lead, motifs), riff-heavy tongue-in-cheek speed metal, shipped inside the game.

## In short

1. **No tool promises stems on an exact tempo-and-key grid, and none promises a seamless loop.** Audio's conform tool (route 1) is needed whatever the source.
2. **Best new candidate: ACE-Step 1.5.** It is open, MIT-licensed code and weights, and runs locally on the RTX 5070 Ti, at the 16 GB boundary.
   - Its tempo, key and time signature are real settings (`bpm`, `keyscale`, `timesignature`). Tempo is treated as an anchor, and the docs say it may land a few BPM off.
   - Its `lego` task **adds one named instrument to audio we give it**, for example bass onto our drums, or guitar onto our guide track. Its `extract` task pulls a named track out of a mix.
   - That is the closest thing to the "partial arrangements on our grid" that route 1 hopes to get from Suno.
   - Metal quality is unknown: the docs name no genre.
3. **Best hosted backup: Eleven Music.**
   - Its terms allow an **indie game** (under $500k lifetime revenue, and the developer under $1M a year from all games) on the self-serve plans; Starter is $6 a month.
   - Stems come from a separate endpoint that **splits a finished track**, so they are not separately generated.
   - Tempo and key are prompt text only.
   - One clause (no building a "music library" others can take) needs Legal's reading for stem files a player could extract.
4. **Ruled out, or nearly:**
   - **Udio:** downloads of audio and stems are switched off.
   - **Google's Lyria RealTime**, the one tool that followed a set tempo and key live: shut down on 15 December 2026.
   - **MusicGen and YuE2:** non-commercial weights.
   - **Stable Audio Open 1.0:** 47 seconds, trained mostly on sound effects.
5. **A catch in route 1's fallback.** Demucs, the separator Audio named, has MIT code, but its author says the **pretrained weights' licence is unclear and probably non-commercial**. Stems we ship can't rest on it until Legal says so.
6. **Recommendation:**
   - Keep Suno as route 1: Orb already pays for it.
   - With the EP's yes for the download, add **ACE-Step 1.5** to the proof as route 4. The test: one brief (8 bars, 160 BPM, E minor, a palm-muted riff over double-kick drums, instrumental) and five takes each from Suno and ACE-Step, plus an ACE-Step run that layers bass and guitar onto our own guide drums with `lego`.
   - Audio's conform tool scores tempo drift, key and the loop seam. **Orb judges blind.** "Quality for metal" can only be settled by ear, so this listening is the step that decides.

## The table

"Tempo and key" means how the tool is told them. "Loops" means whether the docs promise a seamless loop.

| Tool | Runs | Stems | Tempo and key | Loops | Metal (what is stated) | Commercial terms (read) | Cost |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Suno** v6.1 (route 1, for reference) | Hosted | Studio export (details in Audio's plan; the export article wasn't read here) | Prompt, plus our guide audio | Not stated | Orb's chosen sound | Legal's screen (`docs/legal/suno-music.md`, RL-474): paid plan, downloaded files only | Orb's plan |
| **ACE-Step 1.5** | **Local** (Windows launchers, portable package). The 16–20 GB tier offloads parts to the CPU with INT8; 16 GB is the boundary | **Yes, as tasks:** `lego` adds a named track (drums, bass, guitar, keyboard, synth, strings, brass and more) to given audio; `extract` isolates one; `complete` builds an accompaniment; repaint edits a time range | **Settings:** `bpm` 30–300, `keyscale` ("E minor"), `timesignature`. Tempo is an anchor, possibly a few BPM off | Not stated (repaint can rework a seam) | "1000+ instruments and styles"; no genre named. Trained on licensed, royalty-free or public-domain and synthetic MIDI-rendered data (the vendor's statement) | **MIT** code and weights; no non-commercial or attribution clause found | Free; a download of several GB (about 4.7 GB for the 2B model alone) plus a Python setup |
| **Eleven Music** (`music_v2_5`) | Hosted, API | Split from a finished track by a separate endpoint (a ZIP of stems; count and instruments not documented) | Prompt text; composition plans by section | Not stated | Not stated | Music terms (updated 2026-10-09): output is yours. Indie games allowed on self-serve plans; "studio games" (monetised and over the indie limits) need Enterprise. The Free plan has no downloads. Self-serve plans are labelled "individual use" (undefined; one person making their own game appears covered). **Section 4.2 bars compiling a "music library" others can use or download: Legal to read for extractable stem files** | Starter $6/month: 30 download minutes, 17 generation minutes; WAV from Pro |
| **Lyria 4** (Google, Gemini API) | Hosted API, paid tier only | One stem per call: isolate or remove a role (drums, bass, guitar, vocals); each call returns one stereo track | Prompt text ("results vary between calls") | Not stated | Not stated | Google claims no ownership of output. For professional or business use, not consumer use; services must not be directed at under-18s; EEA and UK users on paid tier only. SynthID watermark and C2PA marks | $0.10 a request (each edit or stem call billed) |
| **Lyria RealTime** | — | — | Had live BPM and key | — | — | **Shut down on 15 Dec 2026**, with no replacement | — |
| **Udio** | Hosted | **Downloads of audio and stems disabled** since the Universal deal (help centre, Feb 2026) | — | — | — | Terms page unreadable to our fetch | — |
| **Stable Audio 3** (Medium and Small open; Large API-only) | Local (gated weights, 2B parameters, memory not stated) or API | None | Prompt text ("124 BPM"); no key | Inpainting and continuation can rework a seam | No genre named. Trained on 0.8M licensed AudioSparx tracks and 0.47M Creative Commons Freesound clips | Stability Community Licence: free under $1M annual revenue; you own outputs. Also the Gemma terms for one built-in component | Free locally; API credits |
| **Stable Audio Open 1.0 / Small** | Local | None | Prompt text | No | The card says it is better at sound effects than music; no realistic vocals | Stability Community Licence | Free |
| **Magenta RealTime** (v1 to 3) | Local: offline on NVIDIA, live only on Apple silicon | v3 generates role parts (bass, drums) to accompany live input | No tempo or key setting; style by text, audio or MIDI | Streams continuously | Uses "heavy metal" as an example prompt, but genre coverage is "limited"; trained on stock instrumental music | Apache-2.0 code, **CC BY 4.0 weights** (credit needed) | Free |
| **DiffRhythm** | Local, 8 GB | None | None (style text and timed lyrics) | No | "Diverse genres" | Apache-2.0 code and weights | Free |
| **YuE2** | Local, Linux, 24 GB | Single mix | Via its own score | No | A metal demo (YuE v1) | **Weights CC BY-NC 4.0: non-commercial** | — |
| **MusicGen** (Meta) | Local | Single mix | Text only | No | "Not equal across genres" | **Weights CC BY-NC 4.0: non-commercial** | — |
| **AIVA** | Hosted | Not stated (MIDI and MP3 export) | Not stated | Not stated | 250 styles; no metal named | Pro (€33/month): you own the copyright; Standard is limited to video platforms; Free is non-commercial | €33/month |
| **SOUNDRAW** | Hosted | Stems from Artist Pro | Not stated on the pages read | Not stated | Not stated | Games allowed on all plans. The licence is tied to an active subscription for some content; whether it is perpetual is unclear | $35.99/month for stems |
| **Mureka** | Hosted | Stems on Pro | "Tempo and key control" (marketing page; no detail) | Not stated | Not stated | Commercial use claimed on paid plans; **terms not read** | $24/month for stems |
| **Beatoven** | Hosted | — | — | — | — | Pricing page failed (404); not assessed | — |
| **Demucs** (a separator, not a generator) | Local, about 3–7 GB GPU memory or the CPU | Drums, bass, vocals, other; a 6-stem model adds guitar and piano | — | — | — | MIT code. **Pretrained weights: licence "not clear" per the author, likely non-commercial** | Free |

## What this means for Audio's plan

- **Stems on our grid.** The cleanest stems are made one instrument at a time against a shared grid. ACE-Step's `lego` does exactly that locally, and Lyria 4's per-stem calls do it hosted. Splitting a finished mix (Eleven's endpoint, ACE-Step's `extract`, Demucs) leaves bleed, as Audio's plan already says.
- **Tempo and key.** Only ACE-Step takes them as settings, and even it may drift a few BPM. Everything else is prompt text. The conform tool's measure, cut and small-stretch step stays mandatory.
- **Loops.** Nobody promises a seamless loop. Two tools could try a seam repair that Audio's plan doesn't have yet: ACE-Step's repaint and Stable Audio 3's inpainting, regenerating the last beat into the first with both sides as context.
- **Running locally.** ACE-Step is the only serious candidate that runs on Orb's PC under a licence fit for a shipped game. It needs the GPU, so it is like any long run: below-normal priority, one at a time, never while Orb plays, through a wrapper Tools would write.
- **Disclosure.** Every one of these makes AI-generated music: Orb's upfront rule, an origin record per file as `suno-music.md` item 7 lays out, and the audio notice. ACE-Step's training-data claim is the vendor's own, and Legal should note it as such.

## Questions for Legal (through the EP)

1. **Eleven Music:**
   - Does shipping loops or stems inside the game's files count as a "music library" under section 4.2 (definition in 4.8(f)), when a player could extract them?
   - Does "individual use" cover Orb as a solo developer?
2. **Lyria 4:** does "professional or business use, not consumer use", together with "not directed at under-18s", allow music in a game anyone may download?
3. **ACE-Step 1.5:** confirm MIT for the weights as published. Is the vendor's training-data statement enough for us?
4. **Demucs weights:** with an unclear, probably non-commercial licence, may separated stems ship? If not, route 1's fallback becomes ACE-Step's `extract` or Eleven's endpoint, each under its own terms.
5. **Stable Audio 3:** the Community Licence plus the Gemma terms that come with it.

## Sources (read 2026-12-21)

- ACE-Step 1.5:
  - https://github.com/ace-step/ACE-Step-1.5 (docs/en/INFERENCE.md, GPU_COMPATIBILITY.md, Tutorial.md)
  - https://huggingface.co/ACE-Music/Ace-Step1.5
- Eleven Music:
  - terms: https://elevenlabs.io/eleven-music-model-specific-terms
  - docs: https://elevenlabs.io/docs/overview/capabilities/music
  - stem separation: https://elevenlabs.io/docs/api-reference/music/separate-stems
  - pricing: https://elevenlabs.io/pricing
- Lyria:
  - https://aistudio.google.com/docs/music-generation
  - prompt guide: https://aistudio.google.com/docs/lyria-prompt-guide
  - terms: https://aistudio.google.com/docs/terms
  - pricing: https://aistudio.google.com/docs/pricing
  - deprecations: https://aistudio.google.com/docs/deprecations
- Udio:
  - help centre: https://help.udio.com/en/articles/12683565-changes-associated-with-the-universal-music-group-umg-partnership
  - terms (unreadable): https://www.udio.com/terms-of-service
- Stability:
  - licence: https://stability.ai/license
  - Stable Audio: https://stability.ai/stable-audio
  - https://huggingface.co/stabilityai/stable-audio-3-medium
  - https://huggingface.co/stabilityai/stable-audio-open-1.0
  - https://huggingface.co/stabilityai/stable-audio-open-small
- Magenta RealTime:
  - https://github.com/magenta/magenta-realtime
  - https://huggingface.co/google/magenta-realtime-3
- DiffRhythm:
  - https://github.com/ASLP-lab/DiffRhythm
  - https://huggingface.co/ASLP-lab/DiffRhythm-full
- YuE: https://github.com/multimodal-art-projection/YuE
- MusicGen:
  - https://huggingface.co/facebook/musicgen-large
  - https://github.com/facebookresearch/audiocraft
- Demucs: https://github.com/adefossez/demucs
- AIVA: https://www.aiva.ai/pricing
- SOUNDRAW:
  - https://soundraw.io/pricing
  - https://soundraw.io/license
- Mureka: https://www.mureka.ai
- Suno models: https://help.suno.com/en/categories/2828161-music-models

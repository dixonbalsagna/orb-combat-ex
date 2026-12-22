# ADR 0017: a Voice Lines Director

Status: accepted (Orb, 2026-12-21).

## Context
Orb is thrilled with the code, design and playtests, but "the creative writing is where we're stumbling", and "people can sniff out 'ai-writing' wickedly fast". Orb wants team-written lines "just as good as" the Gemini lines Orb approved, without a large personal workload. Narrative and Fighter Identity carries lore, names, places, identity and campaign templates as well as lines.

## Decision
A new director, Voice Lines (charter docs/directors/voice-lines.md), runs on Opus at high effort and writes only the spoken lines fighters say in a fight. It owns the voice lab (docs/narrative/voice-lab/) and the line lint. Narrative keeps who each fighter is and briefs Voice Lines through the EP. Rounds go to Orb's Stand-in blind before Orb sees them; Orb only marks.

## Consequences
- Narrative's charter no longer writes in-fight barks; its other duties stand.
- Graduation is measured: three blind rounds in a row at parity with approved lines.
- If rounds still fail, the cause is the writing, not divided attention, and the EP says so plainly.

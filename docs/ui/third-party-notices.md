# Shader code by other people, on the licences screen (UI & UX, 2026-11-28)

Legal RL-289 and RL-295: where the game holds other people's code under a license, the in-game licences screen carries the notice, as NOTICES.txt does.

## Where the words come from

- **Source of truth: Tools' list, `tools/third-party.json`**, and the words of `tools/third-party.mjs` `noticeSection` (the same words NOTICES.txt carries).
- `tools/` is not packed into the game, so `node ui/tools/third_party_notices.mjs --write` writes the shipped copy, **`ui/notices/third_party.json`**. Nobody edits it by hand.
- `--check` fails when the copy is stale. `hud_check` also reads Tools' list and fails if a credited snippet that is still in the game is missing from the screen, or if the screen credits one that is gone.
- A row is shown while it has a license **and** a shipped file still holds its code. A row with no known terms has no notice to show (it is to be replaced).

## On the screen

How to play, "Third-party licenses": a section "Shader code by other people" right after Godot's own license: a lead line, each snippet's title, author and address with its copyright line, then the MIT License in full. Not translated (Legal's words), so the file is outside `ui/data` and the words tools do not pseudo-localize it.

## When the list changes

After a snippet is rewritten (Hoskins' hash, RL-289) or added: run `--write` and commit the file with the change.

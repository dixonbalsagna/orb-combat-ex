# ADR 0016: no browser version; the game ships as a desktop download

Status: accepted (Orb, 2026-12-21). Changes ADR 0001's platform list and its rendering note.

## Context

ADR 0001 chose Godot 4.7 with GDScript and the Compatibility renderer so that one render path would cover the browser and old laptops. Since then the game has grown: planets, cities, collapses, crowds, beams. Orb asked whether keeping it playable in a browser was holding back graphics and performance. It is:

- **Rendering.** The browser allows only the Compatibility renderer (WebGL2). The look is built for it: unshaded materials with one fake light, no real lights or shadows, no screen-space effects, no compute shaders.
- **Threads and memory.** A browser build is in effect single-threaded, and memory is capped at a few GB. Planet building cannot move to a background thread there.
- **Double work.** Page-load budgets, the web export and its parity checks, the browser-only online path (no LAN in a browser), and the public `/play/` page all exist only for the browser.

## Decision

1. **No browser version for players.** The game ships as a desktop download for Windows, Linux and macOS (Steam Deck through Linux). New browser-only work stops: the online-in-a-browser park, web page-load budgets and web cards.
2. **Rendering.** Compatibility stays as the low quality tier, so older machines and integrated graphics still run the game. Desktop may now add a Forward+ high tier as the look's main target, through the look gate (ADR 0010).
3. **The internal web build stays as a test tool only.** The capture, look-gate and flash-safety tooling take pictures from it in headless Chrome. It stays until those tools have a native path. Nothing there is for players.
4. **Threads.** Native-only threading, for example the planet build, is allowed. The sim stays deterministic: work on other threads may not change the hashed state's order or values.

## Consequences

- Showing the game to someone means sending a download, not a link.
- macOS (unsigned app) and NixOS (prebuilt binaries) need first-run steps in the friend notes, as now.
- The public `/play/` page: Orb's call whether it comes down now or stays until a download page exists.
- Tools, Rendering, Netcode, Performance, UI and Legal update their plans. Web checks that guard only player-facing browser behaviour can retire. The ones the capture tooling relies on stay until it moves.

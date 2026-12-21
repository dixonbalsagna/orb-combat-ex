// A DIAGNOSIS build's one edit (Tools, 2026-12-21): prints, from the host's step, what the match's clock is doing, so a recording that goes quiet can be told from a match that has ended or paused. It is for
// .github/workflows/friend-read-windows.yml with its `diag` input on, on the RUNNER'S OWN SCRATCH CHECKOUT only. The program it makes is NOT the one a friend gets (its pack hash differs), and a run with
// `diag` on is never a G21 reading: the workflow refuses `diag` with an expected pack hash, and its summary says so.
//   node tools/first-run/diag-clock.mjs <checkout>        adds the prints to <checkout>/render/core/sim_host.gd (once; refuses a second time)
// The prints are READ ONLY: every 60 ticks, the tick, the set-piece pause's ticks left, the intro's, the Pile-On run's wave and end state, and whether the match has ended; and each pause_start, pause_end,
// ko, match_end and clock_start event with its tick. They read the sim's state and write none of it.
import { readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

export const ANCHOR = '\tvar t1: int = Time.get_ticks_usec()\n';
export const MARK = 'DIAG (the reading\'s diagnosis build';
export const PRINTS = [
  `\t# ${MARK} only: Tools, docs/tools/friend-read-windows.md): read only, never in a package`,
  '\tvar _dgm: int = int(get_meta("dg_mv", 0)) + (1 if (inputs.size() > 0 and inputs[0] != null and (absf(inputs[0].mx) > 0.0 or absf(inputs[0].my) > 0.0)) else 0)',
  '\tvar _dga: int = int(get_meta("dg_at", 0)) + (1 if (inputs.size() > 0 and inputs[0] != null and (inputs[0].light or inputs[0].heavy or inputs[0].sig)) else 0)',
  '\tset_meta("dg_mv", _dgm)',
  '\tset_meta("dg_at", _dga)',
  '\tif S.tick % 60 == 0:',
  '\t\tvar _f0 = S.fighters[0]',
  '\t\tvar _f1 = S.fighters[1]',
  '\t\tprint("DIAG who p1 x=", int(_f0.x), " y=", int(_f0.y), " v=", int(_f0.vx), ",", int(_f0.vy), " state=", _f0.state, " hp=", int(_f0.hp), " | p2 x=", int(_f1.x), " y=", int(_f1.y), " state=", _f1.state, " hp=", int(_f1.hp), " | player one pressed in the last 60 ticks: move=", _dgm, " attack=", _dga, " | horde up=", ((S.horde.up) if S.hordeOn else -1), " sent=", ((S.horde.sent) if S.hordeOn else -1), " felled=", ((S.horde.felled) if S.hordeOn else -1), " rest=", ((S.horde.rest) if S.hordeOn else -1), " t=", ((S.horde.t) if S.hordeOn else -1))',
  '\t\tset_meta("dg_mv", 0)',
  '\t\tset_meta("dg_at", 0)',
  '\t\tprint("DIAG tick=", S.tick, " pause=", S.pause.left, " intro=", S.intro.left, " horde=", ((str(S.horde.wave) + "/over" + str(S.horde.over)) if S.hordeOn else "off"), " ended=", SimCore.ended(S))',
  '\tfor _de in S.out.fx:',
  '\t\tif str(_de.type) in ["pause_start", "pause_end", "ko", "match_end", "clock_start"]:',
  '\t\t\tprint("DIAG event ", _de.type, " tick=", _de.tick)',
  '',
].join('\n');

/** The host's source with the prints added after the step; throws when the anchor is not there exactly once or the prints are already in. Pure. */
export function addPrints(text) {
  if (text.includes(MARK)) throw new Error('the diagnosis prints are already in this checkout');
  if (text.split(ANCHOR).length !== 2) throw new Error('render/core/sim_host.gd does not hold the step\'s closing line exactly once, so the prints cannot be placed');
  return text.replace(ANCHOR, () => PRINTS + ANCHOR);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const root = process.argv[2];
  if (!root) { console.error('usage: node tools/first-run/diag-clock.mjs <checkout>'); process.exit(2); }
  if (process.env.GITHUB_ACTIONS !== 'true') { console.error('diag-clock: only on a CI runner\'s own checkout (it edits the sim host of the tree it is given)'); process.exit(2); }
  const f = join(resolve(root), 'render', 'core', 'sim_host.gd');
  try { writeFileSync(f, addPrints(readFileSync(f, 'utf8'))); console.log('diag-clock: the diagnosis prints are in render/core/sim_host.gd of this checkout (this build is NOT the one a friend gets)'); } catch (e) { console.error(`diag-clock: ${e.message}`); process.exit(1); }
}

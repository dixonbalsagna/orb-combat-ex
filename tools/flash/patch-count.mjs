// The patched count, Legal's "patch 5" (flash-reading-rulings.md section 2; RL-544, RL-546): the flash analyser with Tools' patches 1 to 5, kept as a frozen copy in patch5/ so the
// ordinary analyser and every gate stay as they are. It counts each alternation of each point, with no condition on which way the others went, and so reads moving scenery far higher than
// the ordinary analyser does. Its overs count for the pass line. struggle-read.mjs runs it on every reading; on pictures kept from elsewhere:
//
// node tools/flash/patch-count.mjs <folder of frame-*.png> [--places <flash_places.cjs>] [--json out.json]     exit 0 not over, 1 over, 2 no reading
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const LINE = 3;

/** One row in struggle-read's shape: the point count at the published area, at 15% less, on the two-second memory, and the red. Throws where there is no reading. */
export function patchCount(frames, { places = null, json = null } = {}) {
  const own = json ? null : mkdtempSync(join(tmpdir(), 'patch-count-'));
  const out = resolve(json ?? join(own, 'patch5.json'));
  try {
    rmSync(out, { force: true });
    const r = spawnSync(process.execPath, [join(here, 'patch5', 'analyse-frames.js'), resolve(frames), '--scale', '1', '--json', out],
      { encoding: 'utf8', maxBuffer: 1 << 28, env: { ...process.env, ...(places ? { ORB_FLASH_PLACES: resolve(places) } : {}) } });
    if (r.status !== 0 && r.status !== 1) throw new Error(`the patched count gave no reading (exit ${r.status}): ${(r.stderr || r.stdout || '').trim().slice(-600)}`);
    const m = JSON.parse(readFileSync(out, 'utf8'))[0].result, n = m.combined.new;
    return { name: 'patch 5', worst: n.primary, lower: n.lower, two: n.stricter ?? null, red: m.red.flashes };
  } finally {
    if (own) rmSync(own, { recursive: true, force: true });
  }
}

export const overLine = (row) => [row.worst, row.lower, row.two].some((v) => v != null && v > LINE) || row.red > 0;

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2), opt = (name) => { const i = a.indexOf(name); return i < 0 ? null : a.splice(i, 2)[1]; };
  const places = opt('--places'), json = opt('--json');
  try {
    if (a.length !== 1) throw new Error('usage: node tools/flash/patch-count.mjs <folder of frame-*.png> [--places <file>] [--json out.json]');
    const row = patchCount(a[0], { places, json });
    console.log(`patch 5: ${row.worst} at full area, ${row.lower} at 15% less, ${row.two ?? '-'} on the two-second memory, red ${row.red}`);
    console.log(`Orb's and Orb 2's copy (full area): ${overLine({ ...row, lower: null }) ? 'OVER 3' : 'passes'}`);
    console.log(`a friend's copy or anything public (2.5 at full area, 3 at 15% less; RL-318): ${overLine(row) || row.worst > 2.5 ? 'OVER' : 'passes'}`);
    process.exitCode = overLine(row) ? 1 : 0;
  } catch (e) {
    console.error(`NO READING: ${e.message}`);
    process.exitCode = 2;
  }
}

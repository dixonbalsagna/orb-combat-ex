#!/usr/bin/env node
// Is a held view held (flash_worst.gd --heldcam)? Plays one plain brawl headless, in which a send turns the planet after the
// hold, twice: as the tool is, where nine pieces of the planet must stay on their pixels to the end; and with
// --held-live-place, the tool as it was until 2026-12-26, where they must be seen to move (so the check can fail).
//   node tools/flash/held-check.mjs          exit 0 both as said, 1 not
import { spawnSync } from 'node:child_process';
import { join, dirname } from 'node:path';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';

const REPO = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const out = mkdtempSync(join(tmpdir(), 'held-check-'));
const args = ['--only=brawl', '--modes=reduced', '--planet=18', '--touch=3', '--sky=noon', '--heldcam=320', '--ticks=475', `--out=${out.replace(/\\/g, '/')}`];
const said = (extra) => {
  const r = spawnSync('bash', ['tools/godot-run.sh', '--headless', '--path', '.', '--script', 'res://tools/flash/flash_worst.gd', '--', ...args, ...extra], { cwd: REPO, encoding: 'utf8', timeout: 600000, env: { ...process.env, ORB_RUN_DATA: join(out, 'userdata') } });
  return `${r.stdout || ''}${r.stderr || ''}`.split(/\r?\n/).find((l) => l.startsWith('HELD ')) || `no HELD line (exit ${r.status})`;
};
let bad = 0;
for (const [name, extra, want] of [['as the tool is', [], 'HELD view kept'], ['with the live planet frame, as before', ['--held-live-place'], 'HELD view MOVED']]) {
  const line = said(extra), ok = line.startsWith(want);
  bad += ok ? 0 : 1;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}: ${line}`);
}
rmSync(out, { recursive: true, force: true });
console.log(bad ? `held-check: ${bad} of 2 FAILED` : 'held-check: 2 ok');
process.exit(bad ? 1 : 0);

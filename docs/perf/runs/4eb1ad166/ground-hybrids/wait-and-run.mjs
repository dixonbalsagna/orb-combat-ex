// (Performance, 2026-12-18) waits for 03:30 local, then for a quiet machine (load 45% or less, fewer than 4 Godot programs, no capture browsers), then runs research/ground-hybrids/bench.mjs on the card and then the integrated GPU, one at a time, retrying a void read
import { spawnSync } from 'node:child_process';
import { readFileSync, existsSync, appendFileSync } from 'node:fs';
const S = process.argv[2], REPO = process.argv[3];
const log = (m) => appendFileSync(`${S}/hyb/log.txt`, `${new Date().toString().slice(16, 24)} ${m}\n`);
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const state = () => { const r = spawnSync('powershell', ['-NoProfile', '-Command', "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; @(Get-Process | Where-Object { $_.ProcessName -like '*godot*' -or $_.ProcessName -like 'orb-combat-ex*' }).Count"], { encoding: 'utf8' }); const [load, procs] = r.stdout.trim().split(/\s+/).map(Number); return { load, procs }; };
const now = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes(); };
const noCaptures = () => /no capture browsers running/.test(spawnSync('node', ['tools/machine/captures.mjs'], { cwd: REPO, encoding: 'utf8' }).stdout || '');
const START = 3 * 60 + 30, END = 4 * 60 + 30;
log('waiting for 03:30');
while (now() < START || now() > 12 * 60) sleep(30000);
const quiet = () => { for (let i = 0; i < 3; i++) { const s = state(); if (!(s.load <= 45 && s.procs < 4 && noCaptures())) return false; sleep(5000); } return true; };
for (const igpu of [false, true]) {
  const out = `${S}/hyb/bench-${igpu ? 'igpu' : 'card'}.json`;
  for (let attempt = 1; attempt <= 3; attempt++) {
    while (!quiet()) { if (now() > END) { log('window over'); process.exit(0); } log(`not quiet: ${JSON.stringify(state())}`); sleep(20000); }
    log(`run ${igpu ? 'igpu' : 'card'} attempt ${attempt}`);
    const r = spawnSync('node', ['research/ground-hybrids/bench.mjs', ...(igpu ? ['--igpu'] : []), '--out', out], { cwd: REPO, encoding: 'utf8', timeout: 900000 });
    log(`exit ${r.status} ${(r.stderr || '').slice(-200).replace(/\s+/g, ' ')}`);
    if (r.status === 0 && existsSync(out)) { const j = JSON.parse(readFileSync(out, 'utf8')); log(`valid ${j.valid} loads ${j.loadBefore}/${j.loadAfter} renderer ${j.renderer}`); if (j.valid) break; }
  }
}
log('done');

#!/usr/bin/env node
// Packs the Steam Deck bench kit (Performance and Platform, A2) into orb-deck-bench.tar.gz, keeping the executable bit (Windows' own tar cannot), with Tools' writer (tools/lib/targz.mjs).
// It holds text files only: no game. Node built-ins only.
//   node docs/perf/deck/build-deck-bench.mjs --out <folder>
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { readTarGz, targz } from '../../../tools/lib/targz.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const argv = process.argv.slice(2);
const OUT = argv.includes('--out') ? argv[argv.indexOf('--out') + 1] : '';
if (!OUT) { console.error('usage: node docs/perf/deck/build-deck-bench.mjs --out <folder>'); process.exit(2); }
export const FILES = [['run-bench.sh', 0o755], ['orb-bench.desktop', 0o755], ['ocx_bench.gd', 0o644], ['README.txt', 0o644]];
const entries = [{ name: 'orb-deck-bench/', mode: 0o755, dir: true, data: Buffer.alloc(0) },
  ...FILES.map(([n, mode]) => ({ name: `orb-deck-bench/${n}`, mode, data: Buffer.from(readFileSync(join(here, 'kit', n), 'utf8').replace(/\r\n/g, '\n'), 'utf8') }))];
export { entries };
mkdirSync(resolve(OUT), { recursive: true });
const file = join(resolve(OUT), 'orb-deck-bench.tar.gz');
writeFileSync(file, targz(entries));
const back = readTarGz(readFileSync(file));
console.log(`${file}: ${back.length} entries, ${readFileSync(file).length} bytes`);
for (const e of back) console.log(`  ${(e.mode || 0).toString(8).padStart(3)} ${e.name}`);

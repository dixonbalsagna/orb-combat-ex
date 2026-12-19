// (Performance, 2026-12-18) usage: node variants.mjs <scratch with a built tree at sp2/> <repo>. Each variant: that tree with one or two Orb-state rows put back to the commit's own value, exported to its own folder; the data is restored after
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
const [S, repo] = process.argv.slice(2);
const tree = `${S}/sp2/tree`, rev = 'a6e1b168';
const table = JSON.parse(readFileSync(`${tree}/tools/trial-switches.json`, 'utf8')).rows;
const original = (file) => JSON.parse(spawnSync('git', ['-C', repo, 'show', `${rev}:${file}`], { encoding: 'utf8', maxBuffer: 1 << 26 }).stdout);
const get = (o, path) => path.reduce((a, k) => (a === undefined ? a : a[k]), o);
const VARIANTS = { noTips: ['pile_on_tips'], noLens: ['rest_lens'], noTipsNoLens: ['pile_on_tips', 'rest_lens'], noPlain: ['plain_fight'], noCalm: ['layout_calm_normal'] };
for (const [name, ids] of Object.entries(VARIANTS)) {
  const saved = {};
  for (const id of ids) {
    const row = table.find((r) => r.id === id);
    if (!row) throw new Error('no row ' + id);
    for (const k of [row, ...(row.more || [])]) {
      const file = k.file || row.file;
      saved[file] ??= readFileSync(`${tree}/${file}`, 'utf8');
      const cur = JSON.parse(readFileSync(`${tree}/${file}`, 'utf8'));
      const was = get(original(file), k.path);
      let o = cur;
      for (const p of k.path.slice(0, -1)) o = o[p];
      if (was === undefined) delete o[k.path[k.path.length - 1]]; else o[k.path[k.path.length - 1]] = was;
      writeFileSync(`${tree}/${file}`, JSON.stringify(cur, null, 2));
      console.log(`${name}: ${id} ${k.path.join('.')} ${JSON.stringify(k.to)} -> ${JSON.stringify(was)}`);
    }
  }
  const out = `${S}/${name}/tree/build/win`;
  mkdirSync(out, { recursive: true });
  const r = spawnSync('bash', [`${repo}/tools/godot-run.sh`, '--path', '.', '--export-release', 'Windows Desktop', `${out}/orb-combat-ex.exe`], { cwd: tree, env: { ...process.env, ORB_RUN_DATA: `${S}/sp2/data` }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 900000 });
  for (const [file, text] of Object.entries(saved)) writeFileSync(`${tree}/${file}`, text);
  const errs = ((r.stdout || '') + (r.stderr || '')).match(/Parse Error|SCRIPT ERROR/g) || [];
  if (!existsSync(`${out}/orb-combat-ex.exe`)) throw new Error(name + ': export failed');
  writeFileSync(`${out}/override.cfg`, `[autoload]\n\nOcxChase="*${tree}/chase_frame.gd"\n`);
  console.log(`${name}: exported, script errors ${errs.length}`);
}

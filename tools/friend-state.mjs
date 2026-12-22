// Puts a checkout in the friend's state, or reads it back out of a built program (Tools, 2026-12-20; docs/tools/friend-copy-plan.md). For the Mac check on a runner and for a scratch copy; never a working
// checkout (the same guard as desktop-package.mjs lock).
//   node tools/friend-state.mjs apply <tree>   Reduce flashing locked, the testers' menu, the switches of tools/friend-switches.json, the music excluded from the Mac and Windows presets, the texture setting
//                                             a universal export needs
//   node tools/friend-state.mjs read <pck>     from a built program's pack: the list's switches on and the other trial rows off, the safety switches, no music file. Exit 1 if one is wrong
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { LIST_FILE, excludeMusic, loadFriend, friendNetProblems } from './friend.mjs';
import { applyRows, loadList, readBack, LIST_FILE as TRIAL_FILE } from './trial-switches.mjs';
import { enableAstcImport, lockGuard, lockReduceFlashing, musicInPack, packPaths, setTestersPackage } from './desktop-package.mjs';
import { packedValue, switchReadback } from './desktop-local-build.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..');

function friendOf(tree) {
  const trial = loadList(readFileSync(join(tree, TRIAL_FILE), 'utf8'));
  if (trial.problems.length) throw new Error(trial.problems.join('; '));
  const f = loadFriend(readFileSync(join(tree, LIST_FILE), 'utf8'), trial.rows);
  if (f.problems.length) throw new Error(f.problems.join('; '));
  return f;
}

try {
  const [cmd, arg] = process.argv.slice(2);
  if (cmd === 'apply' && arg) {
    const tree = resolve(arg);
    const refused = lockGuard(tree);
    if (refused) throw new Error(refused);
    lockReduceFlashing(tree);
    setTestersPackage(tree);
    const f = friendOf(tree);
    for (const l of applyRows(tree, f.rows)) console.log(l);
    const presets = join(tree, 'export_presets.cfg');
    writeFileSync(presets, excludeMusic(readFileSync(presets, 'utf8'), ['Windows Desktop', 'macOS', 'Linux']));
    enableAstcImport(tree);
    console.log(`the friend's state: ${f.rows.length} switches, Reduce flashing locked, the testers' menu, no music in the export`);
  } else if (cmd === 'read' && arg) {
    const f = friendOf(REPO);
    const bytes = readFileSync(resolve(arg));
    const back = readBack(bytes, f.all, f.rows);
    const safety = switchReadback(bytes, { lock_reduce_flashing: true, capture_hook: false, testers_package: true, dev_keys: false });
    const music = musicInPack(packPaths(bytes));
    const lan = packedValue(bytes, 'lan_play');   // the friend's copy has no home-network mode (Legal RL-339, RL-455): absent or false is right, true is a fault
    const online = packedValue(bytes, 'online_play');   // Play online may be on only in a program that packs net/ (RL-508)
    for (const l of [...back.lines, ...safety.lines]) console.log(l);
    console.log(`music files in the pack: ${music.length}`);
    console.log(`lan_play: ${lan === null ? 'absent (off)' : lan}`);
    console.log(`online_play: ${online === null ? 'absent (off)' : online}`);
    const problems = [...back.problems, ...safety.problems, ...music.map((m) => `music in the pack: ${m}`), ...friendNetProblems(lan, online, bytes.includes('res://net/'))];
    for (const p of problems) console.error(`FAILED: ${p}`);
    console.log(problems.length || !back.ok ? 'the built program is NOT as the friend\'s state' : 'the built program is as the friend\'s state');
    process.exit(problems.length || !back.ok ? 1 : 0);
  } else { console.error('usage: node tools/friend-state.mjs apply <tree> | read <pck>'); process.exit(2); }
} catch (e) { console.error(`friend-state: ${e.message}`); process.exit(1); }

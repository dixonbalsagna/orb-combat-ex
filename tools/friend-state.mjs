// Puts a checkout in the friend's state, or reads it back out of a built program (Tools, 2026-12-20; docs/tools/friend-copy-plan.md). For the Mac check on a runner and for a scratch copy; never a working
// checkout (the same guard as desktop-package.mjs lock).
//   node tools/friend-state.mjs apply <tree>   Reduce flashing locked, the testers' menu, the switches of tools/friend-switches.json, the music excluded from the Mac, Windows and Linux presets, the texture setting
//                                             a universal export needs; then, when the list names it, the online step (below), after the routes check has passed on the tree without it
//   node tools/friend-state.mjs apply <tree> --no-online   the same, stopping before the online step: a caller that runs the routes check itself does that next, then:
//   node tools/friend-state.mjs online <tree>  the online step alone: the routes check, then Play online on and the three desktop presets packing net/ without net/tools/ (nothing when the list names none)
//   node tools/friend-state.mjs read <pck>     from a built program's pack: the list's switches on and the other trial rows off, the safety switches, no music file, Play online on with net/ packed (not
//                                             net/tools/) and the home network off. Exit 1 if one is wrong
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { LIST_FILE, excludeMusic, loadFriend, friendNetProblems, netPresets } from './friend.mjs';
import { applyRows, loadList, readBack, LIST_FILE as TRIAL_FILE } from './trial-switches.mjs';
import { enableAstcImport, lockGuard, lockReduceFlashing, musicInPack, netPackProblems, packPaths, routeProblems, setTestersPackage } from './desktop-package.mjs';
import { packedValue, switchReadback } from './desktop-local-build.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const DESKTOP = ['Windows Desktop', 'macOS', 'Linux'];

function friendOf(tree) {
  const trial = loadList(readFileSync(join(tree, TRIAL_FILE), 'utf8'));
  if (trial.problems.length) throw new Error(trial.problems.join('; '));
  const f = loadFriend(readFileSync(join(tree, LIST_FILE), 'utf8'), trial.rows);
  if (f.problems.length) throw new Error(f.problems.join('; '));
  return f;
}

/** The online step on a tree already in the friend's state. The routes check is of a build with no network, so it runs first and the network goes in after it, as the friend build does. */
function goOnline(tree, f) {
  if (!f.online) { console.log(`${LIST_FILE} names no online step: nothing to do`); return; }
  const problems = routeProblems(tree, { testers: true });
  if (problems.length) throw new Error(`the routes check failed on the tree before the online step (${problems.length}): ${problems[0]}`);
  for (const l of applyRows(tree, [f.online])) console.log(l);
  const presets = join(tree, 'export_presets.cfg');
  writeFileSync(presets, netPresets(readFileSync(presets, 'utf8'), DESKTOP));
  console.log('the desktop presets pack net/ and not net/tools/');
}

try {
  const [cmd, arg, ...rest] = process.argv.slice(2);
  if (rest.length && !(cmd === 'apply' && rest.join() === '--no-online')) { console.error(`friend-state: unknown argument ${rest.join(' ')}`); process.exit(2); }
  if (cmd === 'online' && arg) {
    const tree = resolve(arg);
    const refused = lockGuard(tree);
    if (refused) throw new Error(refused);
    goOnline(tree, friendOf(tree));
  } else if (cmd === 'apply' && arg) {
    const tree = resolve(arg);
    const refused = lockGuard(tree);
    if (refused) throw new Error(refused);
    lockReduceFlashing(tree);
    setTestersPackage(tree);
    const f = friendOf(tree);
    const before = f.rows.filter((r) => r !== f.online);
    for (const l of applyRows(tree, before)) console.log(l);
    const presets = join(tree, 'export_presets.cfg');
    writeFileSync(presets, excludeMusic(readFileSync(presets, 'utf8'), DESKTOP));
    enableAstcImport(tree);
    console.log(`the friend's state: ${before.length} switches, Reduce flashing locked, the testers' menu, no music in the export`);
    if (!rest.length) goOnline(tree, f);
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
    // a list that names the online step: the program must have it, on and whole (docs/tools/friend-online-step.md, change 5)
    if (f.online) {
      if (online !== true) problems.push(`online_play is ${online === null ? 'absent' : 'off'} in the built program: the friend's copy plays online`);
      problems.push(...netPackProblems(packPaths(bytes)));
    }
    for (const p of problems) console.error(`FAILED: ${p}`);
    console.log(problems.length || !back.ok ? 'the built program is NOT as the friend\'s state' : 'the built program is as the friend\'s state');
    process.exit(problems.length || !back.ok ? 1 : 0);
  } else { console.error('usage: node tools/friend-state.mjs apply <tree> [--no-online] | online <tree> | read <pck>'); process.exit(2); }
} catch (e) { console.error(`friend-state: ${e.message}`); process.exit(1); }

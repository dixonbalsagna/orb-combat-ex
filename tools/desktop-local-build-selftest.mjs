// Self-test of the pure parts of tools/desktop-local-build.mjs (Tools, 2026-11-14): the package names and the bench hash reading. The build itself needs Godot and a Windows PC and is checked by running it.
//   node tools/desktop-local-build-selftest.mjs
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { existsSync } from 'node:fs';
import { linkTemplates } from './lib/userdata.mjs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { names, hashLine, platformsOf, canPlay, testersRefusals, featureArgs, applyFeatures, packedHas, templatesNeeded, packedValue, switchReadback, folderListing, FIXED_FEATURES, trialArg, playEnv } from './desktop-local-build.mjs';
import { ARCHIVES } from './store/itch-push.mjs';
let bad = 0, n = 0;
const check = (name, ok, extra) => { n++; if (!ok) { bad++; console.log(`FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const x = names('148f4e16');
const lx = names('148f4e16', 'linux');
check('the file name says it is a private build for the two, and names the commit (Legal RL-262 section 1, point 4)', /ORB-PRIVATE/.test(x.zip) && x.zip.endsWith('-148f4e16.zip') && x.folder === 'orb-combat-ex-ORB-PRIVATE-windows-x86_64');
check('the default folder is under homework/ (git-ignored), named for the commit and ORB-PRIVATE', x.defaultOut.split(String.fromCharCode(92)).join('/').endsWith('/homework/Files/desktop/148f4e16-ORB-PRIVATE'));
check('the Linux package is a .tar.gz named for the platform, the commit and the private line; the Windows one stays a .zip', lx.archive === 'orb-combat-ex-ORB-PRIVATE-linux-x86_64-148f4e16.tar.gz' && lx.folder === 'orb-combat-ex-ORB-PRIVATE-linux-x86_64' && x.archive.endsWith('.zip') && x.zip === x.archive);
const tw = names('148f4e16', 'windows', 'testers'), tl = names('148f4e16', 'linux', 'testers');
check("the testers' files carry the names the upload check reads, no private word, and their own folder", tw.archive === 'orb-combat-ex-windows-x86_64.zip' && tl.archive === 'orb-combat-ex-linux-x86_64.tar.gz' && tw.folder === 'orb-combat-ex-windows-x86_64' && !/ORB-PRIVATE/.test(tw.archive + tl.archive + tw.defaultOut) && tw.defaultOut.split(String.fromCharCode(92)).join('/').endsWith('/148f4e16-testers') && Object.values(ARCHIVES).join() === [tw.archive, tl.archive].join());
const yes = ['date: 2026-12-08', 'scope: desktop test builds (Windows and Linux) for named outside testers', 'recorded-by: Executive Producer'].join(String.fromCharCode(10));
const T = (o) => testersRefusals({ onMain: true, approval: yes, typed: '2026-12-08', today: '2026-12-09', ...o });
check("a testers' package is refused off main, without Orb's committed yes, with another date and with an old yes; with all in order it is not", T({}).length === 0 && /not on main/.test(T({ onMain: false }).join()) && /no committed/.test(T({ approval: null }).join()) && /not the one typed/.test(T({ typed: '2026-12-07' }).join()) && /days old/.test(T({ today: '2027-02-01' }).join()), JSON.stringify(T({})));
check('--platform names windows, linux or both and nothing else', platformsOf('both').join() === 'windows,linux' && platformsOf('linux').join() === 'linux' && platformsOf('windows').join() === 'windows' && platformsOf('mac') === null && platformsOf('') === null);
check('a program is played only on its own kind of machine (a Linux ELF is not started on Windows)', canPlay('windows', 'win32') && canPlay('linux', 'linux') && !canPlay('linux', 'win32') && !canPlay('windows', 'linux') && !canPlay('windows', 'darwin'));
check('the bench hash line is read from the output, and a missing one is null', hashLine('boot\ngameplay hash at tick 2400: 7b8c8aff21d1a5cb\nbye') === 'gameplay hash at tick 2400: 7b8c8aff21d1a5cb' && hashLine('nothing') === null);
check('two different hashes are not equal lines', hashLine('gameplay hash at tick 2400: aa') !== hashLine('gameplay hash at tick 2400: bb'));
const src = readFileSync(join(dirname(fileURLToPath(import.meta.url)), 'desktop-local-build.mjs'), 'utf8');
check('the build reads the commit by git archive, never the working tree, and never runs write-build-info.mjs in the shared folder', /git', \['-C', REPO, 'archive'/.test(src) && /join\(tree, 'tools', 'write-build-info.mjs'\)/.test(src) && !/join\(REPO, 'tools', 'write-build-info/.test(src));
check('the owner notice and the private line are the only notice arguments an owner build takes, and no upload or publish is in it', /OWNER_NOTICE = 'site-interim-owner.json'/.test(src) && !/gh release|butler|upload-artifact|\bfetch\s*\(|node:https?|node:net/i.test(src));
check("the record is cleaned of this PC's folder paths as it is written, and the Linux archive is written by the tar writer (the mode of each file is named)", /cleanPaths\(rec\.join/.test(src) && /targz\(folderEntries\(pkg, n\.folder, \[program\]\), mtime\)/.test(src));
check("a testers' build asks for the yes before it copies the commit, checks words and channel before the import, and takes no owner notice", src.indexOf('testersRefusals({ onMain') < src.indexOf("mkdtempSync(join(tmpdir()") && src.indexOf("'preflight'") < src.indexOf("'--import'") && /const notice = testers \? \[\] :/.test(src));
const wf = readFileSync(join(dirname(fileURLToPath(import.meta.url)), 'desktop-local-build.mjs'), 'utf8');
check('the report channel line is only ever a file path here: it is not read into the record', !/readChannel|readFileSync\(channelFile/.test(wf));
// the feature switches (--feature name=on|off)
const FA = (...a) => featureArgs(a, 'owner');
check('--feature reads name=on and name=off, more than once', JSON.stringify(FA('--feature', 'split_line_choice=on', '--platform', 'windows', '--feature', 'swing=off').features) === JSON.stringify([{ name: 'split_line_choice', on: true }, { name: 'swing', on: false }]) && FA().features.length === 0 && FA().problems.length === 0);
check('a testers\' package takes no switch at all', /always exactly main/.test(featureArgs(['--feature', 'split_line_choice=on'], 'testers').problems.join()) && featureArgs(['--platform', 'both'], 'testers').problems.length === 0);
check('the developer keys are an owner\'s --feature, never a testers\' (Simulation\'s A-CODE-01 row; Accessibility C15, M3)', (() => { const o = FA('--feature', 'dev_keys=on'), t = featureArgs(['--feature', 'dev_keys=on'], 'testers'); return o.problems.length === 0 && o.features[0].name === 'dev_keys' && o.features[0].on === true && t.problems.some((p) => /refused for a testers/.test(p)) && !FIXED_FEATURES.includes('dev_keys'); })());
check('a bad value, no value, the = form, a name twice and the fixed switches are refused', [['--feature', 'swing=yes'], ['--feature'], ['--feature=swing=on'], ['--feature', 'swing=on', '--feature', 'swing=off'], ...FIXED_FEATURES.map((f) => ['--feature', f + '=off'])].every((a) => featureArgs(a, 'owner').problems.length === 1));
const featuresPath = join(dirname(fileURLToPath(import.meta.url)), '..', 'ui', 'data', 'features.json');
const real = readFileSync(featuresPath, 'utf8');
const done = applyFeatures(real, [{ name: 'dev_keys', on: true }]);   // a switch main keeps off (it never lands), so one line must change
const NL = String.fromCharCode(10);
const diff = done.text.split(NL).filter((l, i) => l !== real.split(NL)[i]);
check('one switch changes one line of the real features.json and nothing else (the note that names it is left alone)', diff.length === 1 && /"dev_keys": true/.test(diff[0]) && JSON.parse(done.text).features.dev_keys === true && done.changed[0].was === JSON.parse(real).features.dev_keys && JSON.parse(done.text).note === JSON.parse(real).note, diff.join('|').slice(0, 200));
let threw = 0; for (const f of [{ name: 'no_such_switch', on: true }, { name: 'note', on: true }]) { try { applyFeatures(real, [f]); } catch { threw++; } }
check('a name that is not a switch of this commit is refused', threw === 2);
check('the built program is read back: the switch as asked, and not also the other way', packedHas(Buffer.from('x {"split_line_choice": true} y'), { name: 'split_line_choice', on: true }) && !packedHas(Buffer.from('{"split_line_choice": false}'), { name: 'split_line_choice', on: true }) && !packedHas(Buffer.from('nothing'), { name: 'split_line_choice', on: true }));
const sw = names('148f4e16', 'windows', 'owner', true);
check('a switched build is filed apart, and the first run\'s search for the newest private zip does not take it', sw.archive.endsWith('-148f4e16-switches.zip') && sw.defaultOut.endsWith('148f4e16-ORB-PRIVATE-switches') && !/ORB-PRIVATE-windows-x86_64-[0-9a-f]+\.zip$/.test(sw.archive) && /ORB-PRIVATE-windows-x86_64-[0-9a-f]+\.zip$/.test(names('148f4e16').archive) && names('148f4e16', 'windows', 'testers', true).archive === 'orb-combat-ex-windows-x86_64.zip');
check('the switches go in after the lock and before the routes check, and the refusal comes before the commit is copied', src.indexOf("'lock', '--root'") < src.indexOf('applyFeatures(readFileSync(ff') && src.indexOf('applyFeatures(readFileSync(ff') < src.indexOf("'routes', '--root'") && src.indexOf('featureArgs(a, audience)') < src.indexOf('mkdtempSync(join(tmpdir()'));
check('the first run still looks for the plain private zip', readFileSync(join(dirname(fileURLToPath(import.meta.url)), 'first-run', 'first-run.mjs'), 'utf8').includes('ORB-PRIVATE-windows-x86_64-[0-9a-f]+'));
check('--trial: none, all, a list; testers refused; the = form and twice refused', trialArg([], 'owner').wanted === null && trialArg(['--trial'], 'owner').wanted === 'all' && trialArg(['--trial', '--platform', 'windows'], 'owner').wanted === 'all' && trialArg(['--trial', 'a,b'], 'owner').wanted === 'a,b' && /always exactly main/.test(trialArg(['--trial'], 'testers').problems.join()) && trialArg(['--trial=a'], 'owner').problems.length === 1 && trialArg(['--trial', '--trial'], 'owner').problems.length === 1);
check('the trial list is the commit\'s own, applied before the routes check and read back from the program after the export', /readList\(tree\)/.test(src) && src.indexOf('applyRows(tree, trialChosen)') < src.indexOf("'routes', '--root'") && src.indexOf('readBack(readFileSync(bin)') > src.indexOf("'--export-release'"));
check('both bench runs keep the game\'s data folders inside the scratch folder', (() => { const e = playEnv('S', { APPDATA: 'C:/real', PATH: 'p' }); return e.PATH === 'p' && ['APPDATA', 'LOCALAPPDATA', 'HOME', 'XDG_DATA_HOME'].every((k) => e[k].startsWith('S')); })() && src.split("'--bench'], {").length === 3 && (src.match(/'--bench'\], \{[^}]*env: playEnv\(scratch\)/g) || []).length === 2);
// the switches read back out of the built program's own data (A2 job 4), and the record's folder listing (RL-320 (1))
{
  const pck = (o) => Buffer.from(`res://ui/core/ui_data.gd {"lock_reduce_flashing": ${o.lock}, "capture_hook": ${o.hook}, "testers_package": ${o.testers}${o.keys === undefined ? '' : `, "dev_keys": ${o.keys}`}} GDPC`);
  const base = { lock: true, hook: false, testers: false };
  check('a switch is read from the program\'s bytes as true, as false, and as null when it is missing or held both ways', packedValue(pck(base), 'lock_reduce_flashing') === true && packedValue(pck(base), 'capture_hook') === false && packedValue(pck(base), 'dev_keys') === null && packedValue(Buffer.from('"x": true "x": false'), 'x') === null);
  const own = { lock_reduce_flashing: true, capture_hook: false, testers_package: false }, tw = { ...own, testers_package: true, dev_keys: false };
  const tree = { lock_reduce_flashing: true, capture_hook: false, testers_package: false, dev_keys: true };
  check("an owner's program with the lock on, the hook off and the testers' flag off reads back clean, and its developer keys are reported, not judged", (() => { const r = switchReadback(pck({ ...base, keys: true }), own, tree); return r.ok && r.lines.some((l) => /^dev_keys true \(reported only\)/.test(l)); })());
  check("a program with the lock off, the capture hook on, or the testers' flag wrong is refused, each switch by name", /lock_reduce_flashing reads false/.test(switchReadback(pck({ ...base, lock: false }), own, {}).problems.join()) && /capture_hook reads true/.test(switchReadback(pck({ ...base, hook: true }), own, {}).problems.join()) && /testers_package reads true.*asked false/.test(switchReadback(pck({ ...base, testers: true }), own, {}).problems.join()));
  check("a testers' program must hold the developer keys off in its own data: on, or absent, is refused", switchReadback(pck({ ...base, testers: true, keys: false }), tw, {}).ok && /dev_keys reads true/.test(switchReadback(pck({ ...base, testers: true, keys: true }), tw, {}).problems.join()) && /dev_keys reads nowhere/.test(switchReadback(pck({ ...base, testers: true }), tw, {}).problems.join()));
  check('a program that differs from the tree it was exported from is refused (a stale export)', /testers_package is false in the program but true in the tree/.test(switchReadback(pck(base), own, { ...tree, testers_package: true }).problems.join()));
  const dir = join(tmpdir(), `lb-list-${process.pid}`);
  mkdirSync(join(dir, 'b'), { recursive: true });
  writeFileSync(join(dir, 'z.txt'), 'abc'); writeFileSync(join(dir, 'b', 'a.txt'), 'hello');
  check('the folder listing is sorted, with forward slashes and sizes', folderListing(dir).join('|') === 'b/a.txt 5|z.txt 3', folderListing(dir).join('|'));
  rmSync(dir, { recursive: true, force: true });
}
check("the build runs the testers' preflight (words final, channel filled) before the import and the first export, and runs the import and the exports with their own data folders", src.indexOf("the testers\\' words are final and the report channel is filled") > 0 && src.indexOf("the testers\\' words are final and the report channel is filled") < src.indexOf("'--import'") && /'--import'\], \{ below: true, limitMs: 10 \* 60 \* 1000, env: playEnv\(scratch\) \}/.test(src) && /'--export-release', PRESETS\[platform\], bin\], \{ below: true, env: tempEnv\(playEnv\(scratch\), join\(scratch, 'tmp'\)\) \}/.test(src));
{
  const t = join(tmpdir(), `lb-tpl-${process.pid}`), src = join(t, 'src', '4.7.2.stable'), dst = join(t, 'dst');
  mkdirSync(src, { recursive: true });
  for (const f of ['version.txt', 'windows_debug_x86_64.exe', 'windows_release_x86_64.exe', 'macos.zip']) writeFileSync(join(src, f), f);
  const place = process.platform === 'win32' ? join(dst, 'appdata', 'Godot', 'export_templates', '4.7.2.stable') : join(dst, 'xdg', 'godot', 'export_templates', '4.7.2.stable');
  const placed = linkTemplates(dst, { ORB_TEMPLATES: join(t, 'src') }, { copy: true, only: templatesNeeded(['windows']) });
  check('an export gets only the templates it needs, copied where a link is not possible: version.txt and the Windows pair, not the Mac one', placed === 3 && existsSync(join(place, 'windows_release_x86_64.exe')) && existsSync(join(place, 'version.txt')) && !existsSync(join(place, 'macos.zip')) && templatesNeeded(['linux']).includes('linux_release.x86_64'), String(placed));
  rmSync(t, { recursive: true, force: true });
}
check('the build places the templates before the import, and the import and exports use the build\'s own data folders', src.indexOf('only: templatesNeeded(platforms)') > 0 && src.indexOf('only: templatesNeeded(platforms)') < src.indexOf("'--import'"));
check('the build refuses anything beside the package folder in the unpacked archive, before it checks the folder (RL-320)', src.indexOf('besideProblems(chk, n.folder)') > 0 && src.indexOf('besideProblems(chk, n.folder)') < src.indexOf("[pkgTool, 'verify'"));
check('the record lists the unpacked folder\'s files, and the switch rows come from the built program, not the tree (RL-320 (1); verify from packed data)', /the unpacked folder holds exactly/.test(src) && /switchReadback\(readFileSync\(bin\)/.test(src));
console.log(`desktop-local-build selftest: ${n} checks, ${bad} failed`);
process.exit(bad ? 1 : 0);

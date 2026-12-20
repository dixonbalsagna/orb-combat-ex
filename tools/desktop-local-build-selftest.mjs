// Self-test of the pure parts of tools/desktop-local-build.mjs (Tools, 2026-11-14): the package names and the bench hash reading. The build itself needs Godot and a Windows PC and is checked by running it.
//   node tools/desktop-local-build-selftest.mjs
import { LIST_FILE as FRIEND_LIST, excludeMusic, loadFriend } from './friend.mjs';
import { loadList } from './trial-switches.mjs';
import { musicInPack } from './desktop-package.mjs';
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { existsSync } from 'node:fs';
import { linkTemplates } from './lib/userdata.mjs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { names, hashLine, platformsOf, canPlay, testersRefusals, featureArgs, applyFeatures, packedHas, templatesNeeded, packedValue, switchReadback, folderListing, FIXED_FEATURES, trialArg, playEnv, lanArg, lanFeature, lanPreset, lanKit, lanPackProblems, lanVerifyProblems, LAN_KIT, LAN_KIT_DIR, LAN_ROWS, friendRefusals, MAC_EXECUTABLE, MAC_PACK } from './desktop-local-build.mjs';
import { spawnSync } from 'node:child_process';
import { presetsOf, extraFileProblems } from './desktop-package.mjs';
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
check("the record is cleaned of this PC's folder paths as it is written, and the Linux archive is written by the tar writer (the mode of each file is named)", /cleanPaths\(rec\.join/.test(src) && /targz\(folderEntries\(pkg, n\.folder, \[runs\]\), mtime\)/.test(src) && /const runs = mac \? MAC_EXECUTABLE : program;/.test(src));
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
check("the build runs the testers' preflight (words final, channel filled) before the import and the first export, and runs the import and the exports with their own data folders", src.indexOf("the testers\\' words are final and the report channel is filled") > 0 && src.indexOf("the testers\\' words are final and the report channel is filled") < src.indexOf("'--import'") && /'--import'\], \{ below: true, limitMs: 10 \* 60 \* 1000, env: playEnv\(scratch\) \}/.test(src) && /'--export-release', PRESETS\[platform\], target\], \{ below: true, env: tempEnv\(playEnv\(scratch\), join\(scratch, 'tmp'\)\) \}/.test(src));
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
// ---- the LAN build (--lan; Netcode's list in docs/net/lan-horde-build/README.md) ---------------------------------------------------------------------------------------------------------------------------
{
  const root = join(dirname(fileURLToPath(import.meta.url)), '..');
  const L = (args, audience = 'owner', platform = 'windows', env = {}) => lanArg(args, audience, platform, env);
  check('--lan: off when not given; on for an owner\'s Windows build, with --trial and --feature beside it', !L([]).lan && L([]).problems.length === 0 && L(['--lan', '--trial', '--feature', 'dev_keys=on']).lan && L(['--lan', '--trial', '--feature', 'dev_keys=on']).problems.length === 0);
  check('--lan is refused for a testers\' package, in a CI run, for Linux or both, with a value, and with lan_play named by --feature', /testers/.test(L(['--lan'], 'testers').problems.join()) && /CI run/.test(L(['--lan'], 'owner', 'windows', { CI: 'true' }).problems.join()) && /CI run/.test(L(['--lan'], 'owner', 'windows', { GITHUB_ACTIONS: 'true' }).problems.join()) && /Windows only/.test(L(['--lan'], 'owner', 'linux').problems.join()) && /Windows only/.test(L(['--lan'], 'owner', 'windows and linux').problems.join()) && /no value/.test(L(['--lan=yes']).problems.join()) && /sets lan_play itself/.test(L(['--lan', '--feature', 'lan_play=on']).problems.join()));
  const tool = join(root, 'tools', 'desktop-local-build.mjs');
  const cli = (args, extra = {}) => { const env = { ...process.env, ...extra }; for (const k of ['CI', 'GITHUB_ACTIONS']) if (!(k in extra)) delete env[k]; return spawnSync(process.execPath, [tool, ...args, '--commit', 'no-such-commit'], { encoding: 'utf8', env, timeout: 60000 }); };   // the made-up commit: if a refusal were ever lost, the command stops there and never builds
  const r1 = cli(['--lan', '--audience', 'testers', '--builds-yes', '2026-12-11']), r2 = cli(['--lan'], { CI: 'true' }), r3 = cli(['--lan', '--platform', 'both']);
  check('the command itself refuses (exit 2, before anything is copied or built): testers, a CI run, both platforms', [r1, r2, r3].every((r) => r.status === 2 && /REFUSED/.test(r.stderr) && !/ok  /.test(r.stdout)) && /testers/.test(r1.stderr) && /CI run/.test(r2.stderr) && /Windows only/.test(r3.stderr), [r1, r2, r3].map((r) => r.status + ' ' + String(r.stderr).slice(0, 80)).join(' | '));
  const ln = names('148f4e16', 'windows', 'owner', true, true);
  check('a LAN build is filed apart (<commit8>-ORB-PRIVATE-lan-horde, the zip ending -lan-horde), the folder inside keeps its name, the first run does not take it, and a testers\' name never carries it', ln.defaultOut.endsWith('148f4e16-ORB-PRIVATE-lan-horde') && ln.archive === 'orb-combat-ex-ORB-PRIVATE-windows-x86_64-148f4e16-lan-horde.zip' && ln.folder === names('148f4e16').folder && !/ORB-PRIVATE-windows-x86_64-[0-9a-f]+\.zip$/.test(ln.archive) && !/lan/.test(names('148f4e16', 'windows', 'testers', true, true).defaultOut + names('148f4e16', 'windows', 'testers', true, true).archive));
  const feats = readFileSync(join(root, 'ui', 'data', 'features.json'), 'utf8');
  const lf = lanFeature(feats), a0 = feats.split(NL), a1 = lf.text.split(NL);
  check('lan_play goes into the real features.json as one added line (or one flipped line), and nothing else changes', JSON.parse(lf.text).features.lan_play === true && a1.length - a0.length === (JSON.parse(feats).features.lan_play === undefined ? 1 : 0) && a1.filter((l) => !a0.includes(l)).length <= 1 && Object.entries(JSON.parse(feats).features).every(([k, v]) => k === 'lan_play' || JSON.stringify(JSON.parse(lf.text).features[k]) === JSON.stringify(v)), lf.did);
  const small = '{\n  "features": {\n    "lan_play": false,\n    "x": true\n  }\n}';
  check('lan_play false is flipped, true is left alone', lanFeature(small).did === 'false -> true' && JSON.parse(lanFeature(small).text).features.lan_play === true && lanFeature(lanFeature(small).text).did === 'was already true');
  const presets = readFileSync(join(root, 'export_presets.cfg'), 'utf8').replace(/\r\n/g, NL);
  const lp = lanPreset(presets), p0 = presets.split(NL), changedLines = lp.split(NL).filter((l, i) => l !== p0[i]);
  check('the real export_presets.cfg: one line changes (Windows Desktop packs net/ but not net/tools/); every other preset that excluded net/* still does', changedLines.length === 1 && changedLines[0].startsWith('exclude_filter="net/tools/*, ') && presetsOf(lp).find((p) => p.name === 'Windows Desktop').exclude.includes('net/tools/*') && !presetsOf(lp).find((p) => p.name === 'Windows Desktop').exclude.includes('net/*') && ['Linux', 'macOS'].every((n2) => presetsOf(lp).find((p) => p.name === n2).exclude.includes('net/*')));
  let twice = 0; try { lanPreset(lp); } catch { twice++; }
  check('a preset file that does not start the way it should is refused, not half edited', twice === 1);
  check('the two data switches are keys of this tree (a renamed key stops the build here, not on test day)', LAN_ROWS.filter((r) => r.id !== 'lan_play').every((r) => typeof r.path.reduce((o, k) => (o || {})[k], JSON.parse(readFileSync(join(root, r.file), 'utf8'))) === 'boolean'));
  const read = (name) => { try { return Buffer.from(readFileSync(join(root, LAN_KIT_DIR, name), 'utf8').replace(/\r\n/g, NL)); } catch { return null; } };   // LF, as git stores them (a checkout may write CRLF)
  const readme = String(read('README.md'));
  const kit = lanKit(readme, read);
  check('the note and the firewall remover match the sha1s in Netcode\'s README', kit.problems.length === 0 && kit.files.map((f) => f.name).join() === LAN_KIT.join(), kit.problems.join('; '));
  check('a changed or missing text is refused', /the README says/.test(lanKit(readme, (n2) => (n2 === LAN_KIT[0] ? Buffer.from('changed') : read(n2))).problems.join()) && /is not in/.test(lanKit(readme, (n2) => (n2 === LAN_KIT[1] ? null : read(n2))).problems.join()) && /gives no sha1/.test(lanKit('no table', read).problems.join()));
  check('the pack list: net/lan_link.gd in and nothing under net/tools/ passes; either wrong is refused', lanPackProblems(['res://net/lan_link.gd', 'res://ui/x.gd']).length === 0 && lanPackProblems(['net/lan_link.gdc']).length === 0 && /did not go in/.test(lanPackProblems(['res://ui/x.gd']).join()) && /net\/tools/.test(lanPackProblems(['res://net/lan_link.gd', 'res://net/tools/trial.gd']).join()));
  const F = (s) => 'desktop package FAILED (windows): ' + s;
  const extras = extraFileProblems('windows', ['README.txt', 'NOTICES.txt', 'build_info.json', 'orb-combat-ex.exe', ...LAN_KIT], { testers: false });
  const good = [...extras, 'the package carries scripts from res://net/ (online play): the privacy line says so'].map(F).join(NL);
  check('the folder verify of a LAN build passes on exactly the four LAN differences, in the packaging tool\'s own words', extras.length === 3 && lanVerifyProblems(good).length === 0, lanVerifyProblems(good).join(' | '));
  check('any other verify failure, an extra file, or a verify that did not see net/ stops the build', /unexpected/.test(lanVerifyProblems(good + NL + F('README.txt does not carry the ORB-PRIVATE line')).join()) && /unexpected/.test(lanVerifyProblems(good + NL + F('override.cfg is in the package folder but not in its manifest: x')).join()) && /net\/ packed/.test(lanVerifyProblems(extras.map(F).join(NL)).join()) && lanVerifyProblems('desktop package ok (windows)').length === 4);
  const at = (s) => src.indexOf(s);
  check('the LAN steps are in order: refused before the commit is copied, the texts checked before the import, the switches and the preset changed only after the routes check, read back after the export; the plain verify is unchanged', at('lanArg(a, audience') > 0 && at('lanArg(a, audience') < at('mkdtempSync(join(tmpdir()') && at('lanKit(String(blob') < at("'--import'") && at("'routes', '--root'") < at('for (const row of LAN_ROWS)') && at('for (const row of LAN_ROWS)') < at("'write-build-info.mjs'), '--commit'") && at('readBack(bytes, LAN_ROWS, LAN_ROWS)') > at("'--export-release'") && /if \(!lan\) step\(`\$\{platform\}: the folder verifies/.test(src) && /\.\.\.\(lan \? \['--net'\] : \[\]\)/.test(src));
}
// ---- the friend's copy and the Mac package ------------------------------------------------------------------------------------------------------------------------------------------------------------
{
  const NL = String.fromCharCode(10), back = String.fromCharCode(92);
  const root = join(dirname(fileURLToPath(import.meta.url)), '..');
  const fm = names('148f4e16', 'macos', 'friend'), fw = names('148f4e16', 'windows', 'friend');
  check("the friend's files are named apart from the testers' and Orb's: a Mac .tar.gz (universal), a Windows zip, under <commit>-friend", fm.archive === 'orb-combat-ex-friend-macos-universal.tar.gz' && fw.archive === 'orb-combat-ex-friend-windows-x86_64.zip' && fm.defaultOut.split(back).join('/').endsWith('/148f4e16-friend') && !/ORB-PRIVATE/.test(fm.archive + fw.archive));
  check("macos is a platform, its export needs the macos template, and the program and its data are inside the app", platformsOf('macos').join() === 'macos' && templatesNeeded(['macos']).includes('macos.zip') && MAC_EXECUTABLE.startsWith('Orb Combat EX.app/') && MAC_PACK.endsWith('.pck') && !canPlay('macos', 'win32') && !canPlay('macos', 'linux'));
  check("the friend's copy: both means a Windows zip and a Mac .tar.gz (never Linux), Windows is the default, every platform's words are read before anything is built, and the others' both is unchanged", platformsOf('both', 'friend').join() === 'windows,macos' && platformsOf('both', 'testers').join() === 'windows,linux' && platformsOf('both').join() === 'windows,linux' && /opt\('--audience'\) === 'friend' \? 'windows' : 'both'/.test(src) && /for \(const pf of friend \? platforms : platforms\.slice\(0, 1\)\)/.test(src));
  check("the friend's build record names the pack's file-list hash and content hash, the lines a reading on a runner is held to (RL-449 (5))", /pack file list hash \(\${ph\.count} files\): \${ph\.list}/.test(src) && /pack content hash: \${ph\.content}/.test(src) && /packListHash\(bytes\)/.test(src));
  check("the friend's copy takes no --trial and no --feature", /committed list/.test(trialArg(['--trial'], 'friend').problems.join()) && /committed list/.test(featureArgs(['--feature', 'dev_keys=on'], 'friend').problems.join()));
  const listText = readFileSync(join(root, FRIEND_LIST), 'utf8');
  const trial = loadList(readFileSync(join(root, 'tools', 'trial-switches.json'), 'utf8')).rows;
  const f = loadFriend(listText, trial);
  check("the committed list reads: every trial row but the music, plus Pile-On and the planet dials; the read-back table holds every trial row too", f.problems.length === 0 && f.rows.every((r) => r.id !== 'music') && f.rows.some((r) => r.id === 'friend_horde') && f.rows.some((r) => r.id === 'friend_dials') && f.all.length === trial.length + 2, f.problems.join('; '));
  check("every key of the list is in this tree, at its main value or already at the value wanted", f.rows.every((r) => [r, ...(r.more || [])].every((k) => { const v = k.path.reduce((o, p) => (o === undefined || o === null ? undefined : o[p]), JSON.parse(readFileSync(join(root, k.file || r.file), 'utf8'))); return v !== undefined && [JSON.stringify(k.from), JSON.stringify(k.to)].includes(JSON.stringify(v)); })));
  const bad = (rows, extra = []) => loadFriend(JSON.stringify({ rows, extra }), trial).problems.join('; ');
  const one = (path, file = 'ui/data/features.json') => [{ id: 'x', file, path, from: false, to: true }];
  check('a list naming the music, a row that is not there, a row twice, a fixed safety key, the music file or a row without what it needs is refused, and yields no row', /may not be in/.test(bad(['music'])) && /is not a row/.test(bad(['nope'])) && /twice/.test(bad(['well', 'well'])) && ['lock_reduce_flashing', 'reduce_flashing', 'dev_keys', 'capture_hook', 'testers_package', 'lan_play'].every((k) => /may not touch/.test(bad([], one(['features', k])))) && /sets the music/.test(bad([], one(['enabled'], 'audio/data/music.json'))) && /needs ballistic_shots/.test(bad(['flee_rules'])) && loadFriend(JSON.stringify({ rows: ['music'] }), trial).rows.length === 0);
  check("the friend's copy is refused while the online path is not named, when the commit holds no list, and for Linux", /online path/.test(friendRefusals(listText, ['macos'], 't').join()) === (JSON.parse(listText).online === null) && /has no/.test(friendRefusals(null, ['macos'], 't').join()) && /Mac or Windows/.test(friendRefusals('{"online": true}', ['linux'], 't').join()) && friendRefusals('{"online": true}', ['macos'], 't').length === 0 && /license texts in full/.test(friendRefusals('{"online": true}', ['macos'], null).join()) && /not JSON/.test(friendRefusals('{', ['macos'], 't').join()));
  const presets = readFileSync(join(root, 'export_presets.cfg'), 'utf8').replace(/\r\n/g, NL);
  const ex = excludeMusic(presets, ['macOS']), before = presets.split(NL), changed = ex.split(NL).filter((l, i) => l !== before[i]);
  check('the music folders go on the export exclude list of the preset asked for and no other; twice changes nothing', changed.length === 1 && presetsOf(ex).find((p) => p.name === 'macOS').exclude.includes('audio/music/placeholder/*') && presetsOf(ex).find((p) => p.name === 'macOS').exclude.includes('audio/music/tracks/*') && !presetsOf(ex).find((p) => p.name === 'Windows Desktop').exclude.includes('audio/music/tracks/*') && excludeMusic(ex, ['macOS']) === ex);
  check('a preset that is not there is an error, not a silent pass', (() => { try { excludeMusic(presets, ['Nintendo']); return false; } catch { return true; } })());
  check("the pack's file list: music under either folder or as an imported cue is named; other sounds are not", musicInPack(['res://audio/music/placeholder/end.wav.import', '.godot/imported/menu.wav-abc.sample', 'audio/sfx/blend.wav', '.godot/imported/blend.wav-abc.sample']).length === 2);
  const at = (s) => src.indexOf(s);
  check("the friend steps are in order: refused before the commit is copied, the list applied and the music excluded before the import, both read back from the built program after the export", at('friendRefusals(list.status') > 0 && at('friendRefusals(list.status') < at('mkdtempSync(join(tmpdir()') && at('applyRows(tree, friendList.rows)') < at("'--import'") && at('excludeMusic(readFileSync(presets') < at("'--import'") && at('readBack(bytes, friendList.all, friendList.rows)') > at("'--export-release'") && at('musicInPack(packPaths(bytes))') > at("'--export-release'"));
}

console.log(`desktop-local-build selftest: ${n} checks, ${bad} failed`);
process.exit(bad ? 1 : 0);

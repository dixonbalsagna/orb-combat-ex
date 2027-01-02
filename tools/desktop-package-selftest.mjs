// Self-test of tools/desktop-package.mjs: the README and NOTICES text, the Reduce flashing lock edit and its guard, and the package check, on small synthetic packages (a real Windows, Linux or macOS
// build is 80 to 170 MB; the check takes its size floor as an option here). No Godot, no network. CI runs it.
//   node tools/desktop-package-selftest.mjs
import { cacheTree } from './lib/treecache.mjs';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync, chmodSync, readdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { spawnSync } from 'node:child_process';
import { scanRoutes } from './site-routes.mjs';
import { wanted } from './webrtc.mjs';
import { loadSnippets, noticeProblems, noticeSection, MIT_TEXT } from './third-party.mjs';
import { NOTE_LINE, noteSource, noteText, ADDON_DLL, ADDON_DYLIB, ADDON_FRAMEWORK, ADDON_LIBS, ADDON_SO, netPackProblems, LICENCE_POINTER, WEBRTC_MARK, activeNotice, PRIVATE_LINE, readmeText, noticesText, SEIZURE_WARNING, lockReduceFlashing, setTestersPackage, testersMenu, setVersionFields, renderToolProblems, RENDER_TOOLS_KEPT, lockGuard, enableAstcImport, verifyDir, extraFileProblems, manifestOf, besideProblems, routeProblems, netClassNames, LAN_CONST, packPaths, presetsOf, NAMES, SIX_WORDS, PERMISSION_FILE, permissionText, TESTER_NOTICE, REPORT_SLOT, channelProblem, readChannel, testerShapeProblems, fillChannel, WINDOWS_WARN, XATTR_LEAD, PRIVACY, LOG_FILES, NETWORK, NO_ASSURANCE, friendNotice, FRIEND_LINUX_LINES, FRIEND_LINUX_STEAM_DECK, PW7L, FRIEND_PAIRS, FRIEND_WIN_LINES, FRIEND_MAC_STEP1, FRIEND_MAC_ASK, runLines, PW4, PW5, PW7, PW7M, PW8, PW9, WEBRTC_NOTICE } from './desktop-package.mjs';

let ran = 0, failed = 0;
const check = (name, ok, extra) => { ran++; if (!ok) { failed++; console.log(`  FAIL ${name}${extra ? ': ' + extra : ''}`); } };
const here = import.meta.dirname;
cacheTree(join(here, '..'));   // the real tree is read once; every mutation is laid over it (tools/lib/treecache.mjs)
const lic = JSON.parse(readFileSync(join(here, 'site-licences.json'), 'utf8'));
process.env.ORB_PACKAGE_NOTICE = 'site-interim-owner.json';   // the children below inherit it (see activeNotice)
const notice = activeNotice();   // the owner notice by name: the self-test must not depend on whether the site is offline right now
const info = { commit: 'abc1234', date: '2026-10-28' };
const tmp = mkdtempSync(join(tmpdir(), 'desktop-pkg-'));
const MIN = { minBytes: 64 };

try {
  // the words
  check('the active notice is usable (not a draft; flashing notice and AI line present)', !!notice.gate.ai && notice.gate.blocks.length > 0);
  for (const p of ['windows', 'linux', 'macos']) {
    const r = readmeText(p, notice, info);
    check(`${p}: README.txt carries the AI line, every flashing paragraph, the under line and the commit`, r.includes(notice.gate.ai) && notice.gate.blocks.every((b) => !b.p || r.includes(b.p)) && (!notice.gate.under || r.includes(notice.gate.under)) && r.includes('Commit abc1234, 2026-10-28'));
    check(`${p}: README.txt says how to run it and points to NOTICES.txt`, /HOW TO RUN/.test(r) && /NOTICES\.txt/.test(r));
  }
  for (const p of ['windows', 'linux', 'macos']) {
    const own = readmeText(p, notice, info, { private: true }), other = readmeText(p, notice, info);
    check(`${p}: Orb's own README carries the short seizure warning and none of the older flashing paragraphs; any other keeps its notice's words (Legal RL-552)`, own.includes(SEIZURE_WARNING) && !own.includes(notice.gate.heading.toUpperCase()) && notice.gate.blocks.every((b) => !b.p || !own.includes(b.p)) && (!notice.gate.under || !own.includes(notice.gate.under)) && !other.includes(SEIZURE_WARNING));
  }
  {
    const rulings = readFileSync(join(here, '..', 'docs', 'legal', 'flash-reading-rulings.md'), 'utf8');
    check(`the short seizure warning is Legal's, word for word${rulings.includes('RL-552') ? '' : ' (RL-552 is not on this branch yet: nothing to hold it against)'}`, !rulings.includes('RL-552') || rulings.includes(`> ${SEIZURE_WARNING}`));
  }
  check('private: an owner-private README carries the ORB-PRIVATE line under the commit, and an ordinary one does not (Legal RL-262)', (() => { const a = readmeText('windows', notice, info, { private: true }), b = readmeText('windows', notice, info); const L = a.split(String.fromCharCode(10)); return L[3] === PRIVATE_LINE && /ORB-PRIVATE/.test(a) && !/ORB-PRIVATE/.test(b) && L[2].startsWith('Commit '); })());
  check('windows: README.txt names the SmartScreen warning and how to get past it', /SmartScreen/.test(readmeText('windows', notice, info)) && /Run anyway/.test(readmeText('windows', notice, info)));
  check('macos: README.txt gives the unsigned-app steps (Open Anyway, the Control-click way, xattr) and says it is not notarized', (() => { const r = readmeText('macos', notice, info); return /Open Anyway/.test(r) && /Control-click/.test(r) && /xattr -dr com\.apple\.quarantine/.test(r) && /not notarized/.test(r) && /ad-hoc/.test(r); })());
  check('linux: README.txt gives the tar line and the chmod fallback', (() => { const r = readmeText('linux', notice, info); return /tar -xzf/.test(r) && /chmod \+x/.test(r); })());
  check('an unknown platform is refused', (() => { try { readmeText('beos', notice, info); return false; } catch { return true; } })());
  check('no README line promises a thing the build does not do (nothing about signing certificates costing money, no "coming soon")', ['windows', 'linux', 'macos'].every((p) => !/costs money|coming soon|will be fixed/i.test(readmeText(p, notice, info))));
  const n = noticesText(lic);
  check('NOTICES.txt carries the Godot licence and copyright, the Open Sans licence and the other components\' licence texts', /Juan Linietsky/.test(n) && /MIT License/.test(n) && /SIL Open Font License/.test(n) && n.includes(lic.licenses['BSD-3-clause'] || '') && n.length > 50000, `${n.length} bytes`);
  // Legal's RL-342: the log-files paragraph in every desktop README, the network paragraph only where the network is packed
  {
    const page = readFileSync(join(here, '..', 'docs', 'legal', 'page-fixed-lines.md'), 'utf8').split(String.fromCharCode(13)).join('');
    check("RL-342: both paragraphs are Legal's, word for word (docs/legal/page-fixed-lines.md)", page.includes(`  > ${LOG_FILES}\n`) && page.includes(`  > ${NETWORK}\n`));
    for (const p of ['windows', 'linux', 'macos']) {
      const plain = readmeText(p, notice, info), own = readmeText(p, notice, info, { private: true, net: true });
      check(`${p}: the log-files paragraph is the PRIVACY section's second, and a build with no network says nothing of one`, plain.includes(`PRIVACY\n${PRIVACY}\n${LOG_FILES}\n\n`) && !plain.includes(NETWORK));
      check(`${p}: an owner's build that packs the network carries the network paragraph as the third, never the two without it`, own.includes(`PRIVACY\n${PRIVACY}\n${LOG_FILES}\n${NETWORK}\n\n`));
    }
    check('the network paragraph is refused for a package that is not owner-private', (() => { try { readmeText('windows', notice, info, { net: true }); return false; } catch (e) { return /RL-339/.test(e.message); } })());
  }
  check('NOTICES.txt without licence data is refused', (() => { try { noticesText({}); return false; } catch { return true; } })());
  // a draft notice is refused
  {
    const t = join(tmp, 'tools'); mkdirSync(t, { recursive: true });
    writeFileSync(join(t, 'site.json'), JSON.stringify({ interim: { notice: 'n.json' } }));
    writeFileSync(join(t, 'n.json'), JSON.stringify({ draft: true, gate: { heading: 'h', blocks: [{ p: 'x' }], ai: 'a' } }));
    check('a draft notice is refused', (() => { try { activeNotice(t); return false; } catch (e) { return /draft/.test(e.message); } })());
    writeFileSync(join(t, 'n.json'), JSON.stringify({ draft: false, gate: { heading: 'h', blocks: [], ai: '' } }));
    check('a notice with no flashing paragraph or no AI line is refused', (() => { try { activeNotice(t); return false; } catch (e) { return /no flashing notice/.test(e.message); } })());
    writeFileSync(join(t, 'n.json'), JSON.stringify({ draft: false, gate: { heading: 'h', blocks: [{ p: 'x' }], ai: 'a' } }));
    check('the notice file named by tools/site.json is the one read', activeNotice(t).gate.ai === 'a');
  }

  // the version into the exports' own fields (A-TOOLS-07)
  {
    const root = join(tmp, 'vtree'); mkdirSync(root, { recursive: true });
    const cfg = join(root, 'export_presets.cfg');
    const base = ['[preset.1]', 'name="Windows Desktop"', 'application/file_version=""', 'application/product_version=""', '[preset.3]', 'name="macOS"', 'application/short_version="0.1"', 'application/version="0.1"', ''].join(String.fromCharCode(10));
    writeFileSync(cfg, base);
    const set = setVersionFields(root, { major: 0, minor: 1, build: 7 });
    const out = readFileSync(cfg, 'utf8');
    check('version: the Windows fields take the four-number form and the macOS version the three-number one, nothing else changes', set.length === 3 && out.includes('application/file_version="0.1.7.0"') && out.includes('application/product_version="0.1.7.0"') && out.includes('application/version="0.1.7"') && out.includes('application/short_version="0.1"') && out.includes('name="macOS"'), out);
    check('version: a second run changes nothing', setVersionFields(root, { major: 0, minor: 1, build: 7 }).length === 0);
    check('version: the next build changes all three', setVersionFields(root, { major: 0, minor: 1, build: 8 }).length === 3 && readFileSync(cfg, 'utf8').includes('0.1.8.0'));
    writeFileSync(cfg, base + 'application/version="x"' + String.fromCharCode(10));
    check('version: a key found twice is refused (the presets moved)', (() => { try { setVersionFields(root, { major: 0, minor: 1, build: 7 }); return false; } catch (e) { return /expected application\/version once, found it 2 times/.test(e.message); } })());
  }

  // the lock edit
  {
    const root = join(tmp, 'tree'); mkdirSync(join(root, 'ui', 'data'), { recursive: true });
    const f = join(root, 'ui', 'data', 'features.json');
    writeFileSync(f, '{\n  "lock_reduce_flashing": false,\n  "capture_hook": false\n}\n');
    check('lock: sets lock_reduce_flashing true and nothing else', lockReduceFlashing(root) === true && readFileSync(f, 'utf8') === '{\n  "lock_reduce_flashing": true,\n  "capture_hook": false\n}\n');
    check('lock: a second run changes nothing', lockReduceFlashing(root) === false);
    writeFileSync(f, '{ "capture_hook": false }');
    check('lock: a tree with no lock_reduce_flashing is refused', (() => { try { lockReduceFlashing(root); return false; } catch (e) { return /no lock_reduce_flashing/.test(e.message); } })());
    // the guard looks at the tree it is given: a .git means a working checkout; an export without .git is scratch, wherever this script is run from
    const NLg = String.fromCharCode(10);
    const mkTree = (withGit) => { const d = mkdtempSync(join(tmp, 'tree-')); mkdirSync(join(d, 'ui', 'data'), { recursive: true }); writeFileSync(join(d, 'ui', 'data', 'features.json'), '{"features": {"lock_reduce_flashing": false}}' + NLg); writeFileSync(join(d, 'project.godot'), '[rendering]' + NLg + 'renderer/x=1' + NLg); if (withGit) mkdirSync(join(d, '.git')); return d; };
    const gitTree = mkTree(true), plain = mkTree(false);
    check('guard: a tree with a .git is refused outside CI and allowed on a CI checkout; a tree without one is allowed anywhere', lockGuard(gitTree, {}) !== null && lockGuard(gitTree, { GITHUB_ACTIONS: 'true' }) === null && lockGuard(plain, {}) === null && lockGuard(plain, { GITHUB_ACTIONS: 'true' }) === null);
    check('guard: a linked worktree .git (a file, not a folder) counts as a checkout too', (() => { const d = mkTree(false); writeFileSync(join(d, '.git'), 'gitdir: /elsewhere'); return lockGuard(d, {}) !== null; })());
    const env = { ...process.env }; delete env.GITHUB_ACTIONS;
    const feat = (d) => readFileSync(join(d, 'ui', 'data', 'features.json'), 'utf8');
    const before = feat(gitTree);
    const r = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'lock', '--root', gitTree], { encoding: 'utf8', env });
    check('lock: the command refuses a checkout with a .git outside CI and leaves its features.json as it was', r.status === 1 && /refusing/.test(r.stderr) && feat(gitTree) === before, r.stderr);
    const ok = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'lock', '--root', plain], { encoding: 'utf8', env });
    check('lock: the command locks an export without .git', ok.status === 0 && /"lock_reduce_flashing": true/.test(feat(plain)), ok.stderr);
    // the EP's case: an export that runs its OWN copy of the script on itself (its tools folder is in it)
    const own = mkTree(false); mkdirSync(join(own, 'tools'), { recursive: true });
    for (const n of ['desktop-package.mjs', 'site-routes.mjs', 'site-name-scan.mjs', 'third-party.mjs', 'webrtc.mjs']) writeFileSync(join(own, 'tools', n), readFileSync(join(here, n)));
    const self = spawnSync(process.execPath, [join(own, 'tools', 'desktop-package.mjs'), 'lock', '--root', own], { encoding: 'utf8', env });
    check('lock: an export running its own copy of the script on itself is a scratch tree, not refused', self.status === 0 && /"lock_reduce_flashing": true/.test(feat(own)), self.stderr);
  }

  // the ETC2/ASTC import setting (a universal macOS export needs it; set on the CI checkout, never in the repository's project.godot)
  {
    const LF = String.fromCharCode(10), CR = String.fromCharCode(13), K = 'textures/vram_compression/import_etc2_astc';
    const lines = (...l) => l.join(LF) + LF;
    const root = join(tmp, 'proj'); mkdirSync(root, { recursive: true });
    const f = join(root, 'project.godot');
    writeFileSync(f, lines('[application]', '', 'config/name="X"', '', '[rendering]', '', 'renderer/rendering_method="gl_compatibility"'));
    check('astc: the key is added under [rendering] and nothing else changes', enableAstcImport(root) === true && readFileSync(f, 'utf8') === lines('[application]', '', 'config/name="X"', '', '[rendering]', `${K}=true`, '', 'renderer/rendering_method="gl_compatibility"'));
    check('astc: a second run changes nothing', enableAstcImport(root) === false);
    writeFileSync(f, lines('[rendering]', `${K}=false`, 'renderer/x=1'));
    check('astc: a key set to false is turned on, in place', enableAstcImport(root) === true && readFileSync(f, 'utf8') === lines('[rendering]', `${K}=true`, 'renderer/x=1'));
    const crlf = (...l) => l.join(CR + LF) + CR + LF;
    writeFileSync(f, crlf('[application]', '', 'config/name="X"'));
    check('astc: a file with no [rendering] section gets one, with the file\'s own line endings', enableAstcImport(root) === true && readFileSync(f, 'utf8') === crlf('[application]', '', 'config/name="X"', '', '[rendering]', '', `${K}=true`));
    // the repository's own project.godot, copied: exactly one line is added
    const real = readFileSync(join(here, '..', 'project.godot'), 'utf8');
    writeFileSync(f, real);
    enableAstcImport(root);
    const split = (s) => s.split(LF).map((l) => l.replace(CR, ''));
    const after = split(readFileSync(f, 'utf8')), before = split(real);
    const added = after.filter((l) => !before.includes(l));
    check('astc: on the repository\'s project.godot exactly one line is added, and it is that key', added.length === 1 && added[0] === `${K}=true` && after.length === before.length + 1, JSON.stringify(added));
    const env2 = { ...process.env }; delete env2.GITHUB_ACTIONS;
    const gitProj = mkdtempSync(join(tmp, 'proj-git-')); mkdirSync(join(gitProj, '.git')); writeFileSync(join(gitProj, 'project.godot'), real);
    const r = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'astc', '--root', gitProj], { encoding: 'utf8', env: env2 });
    check('astc: the command refuses a checkout with a .git outside CI and leaves project.godot as it was', r.status === 1 && /refusing/.test(r.stderr) && readFileSync(join(gitProj, 'project.godot'), 'utf8') === real, r.stderr);
    const plainProj = mkdtempSync(join(tmp, 'proj-plain-')); writeFileSync(join(plainProj, 'project.godot'), real);
    const r2 = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'astc', '--root', plainProj], { encoding: 'utf8', env: env2 });
    check('astc: the command sets the key in an export without .git', r2.status === 0 && readFileSync(join(plainProj, 'project.godot'), 'utf8').includes(K + '=true'), r2.stderr);
  }

  // the package check, on synthetic packages
  const pad = (n) => Buffer.alloc(n, 0x20);
  // what the check reads inside the executable or pck: the file list (res:// paths), features.json's lock and capture hook; `extra` is a path or text a mutation adds
  const lockText = (on, extra = '', paths = true) => Buffer.from(`${paths ? 'res://ui/core/ui_data.gd res://render/core/main.gd ' : ''}{"lock_reduce_flashing": ${on}, "capture_hook": false} ${extra}`);
  const writeCommon = (dir, platform, over = {}) => {
    mkdirSync(dir, { recursive: true });
    writeFileSync(join(dir, 'README.txt'), over.readme ?? readmeText(platform, notice, info));
    writeFileSync(join(dir, 'NOTICES.txt'), over.notices ?? noticesText(lic));
    if (over.info !== null) writeFileSync(join(dir, 'build_info.json'), JSON.stringify(over.info ?? info));
    for (const f of over.files ?? []) { mkdirSync(join(dir, f, '..'), { recursive: true }); writeFileSync(join(dir, f), 'x'); }   // files a mutation adds (the manifest rows)
  };
  // a real pack (format 4, as Godot 4.7 writes it): the header, the files' bytes, then the list of paths
  const makePck = (paths, data) => {
    const u32 = (v) => { const b = Buffer.alloc(4); b.writeUInt32LE(v); return b; };
    const header = Buffer.alloc(112);
    header.write('GDPC', 0, 'latin1'); header.writeUInt32LE(4, 4); header.writeUInt32LE(4, 8); header.writeUInt32LE(7, 12); header.writeUInt32LE(2, 16); header.writeUInt32LE(2, 20);
    header.writeBigUInt64LE(112n, 24); header.writeBigUInt64LE(BigInt(112 + data.length), 32);
    const entry = (p) => { const name = Buffer.alloc(Math.ceil((Buffer.byteLength(p) + 1) / 4) * 4); name.write(p); return Buffer.concat([u32(name.length), name, Buffer.alloc(36)]); };
    return Buffer.concat([header, data, u32(paths.length), ...paths.map(entry)]);
  };
  const sized = (pack) => { const b = Buffer.alloc(8); b.writeBigUInt64LE(BigInt(pack.length)); return b; };
  const winLike = (platform, over = {}) => {
    const dir = join(tmp, `pkg-${platform}-${Math.random().toString(36).slice(2)}`);
    writeCommon(dir, platform, over);
    const magic = platform === 'windows' ? Buffer.from('MZ') : Buffer.from([0x7f, 0x45, 0x4c, 0x46]);
    const pack = makePck(['ui/data/features.json', ...(over.packed ?? [])], Buffer.concat([lockText(over.lock ?? true, over.extra ?? "", over.noPaths !== true), pad(20)]));
    const body = Buffer.concat([over.magic ?? magic, pad(20), pack, sized(pack), Buffer.from(over.footer ?? 'GDPC')]);
    if (over.noGame !== true) writeFileSync(join(dir, NAMES[platform]), body);
    if (platform === 'linux') try { chmodSync(join(dir, NAMES.linux), 0o755); } catch { /* windows */ }
    return dir;
  };
  const mac = (over = {}) => {
    const dir = join(tmp, `pkg-mac-${Math.random().toString(36).slice(2)}`);
    writeCommon(dir, 'macos', over);
    const c = join(dir, 'Orb Combat EX.app', 'Contents');
    mkdirSync(join(c, 'MacOS'), { recursive: true }); mkdirSync(join(c, 'Resources'), { recursive: true }); mkdirSync(join(c, '_CodeSignature'), { recursive: true });
    writeFileSync(join(c, 'Info.plist'), over.plist ?? '<plist><dict><key>CFBundleIdentifier</key>\n<string>io.github.example.game</string><key>LSMinimumSystemVersionByArchitecture</key></dict></plist>');
    const fat = Buffer.alloc(8); fat.writeUInt32BE(0xcafebabe, 0); fat.writeUInt32BE(over.slices ?? 2, 4);
    if (over.noExe !== true) { writeFileSync(join(c, 'MacOS', 'Orb Combat EX'), Buffer.concat([over.fat ?? fat, pad(20)])); try { chmodSync(join(c, 'MacOS', 'Orb Combat EX'), 0o755); } catch { /* windows */ } }
    const macPack = makePck(['ui/data/features.json', ...(over.packed ?? [])], Buffer.concat([pad(20), lockText(over.lock ?? true, over.extra ?? "", over.noPaths !== true)]));
    macPack.write(over.pckMagic ?? 'GDPC', 0, 'latin1');
    if (over.noPck !== true) writeFileSync(join(c, 'Resources', 'Orb Combat EX.pck'), macPack);
    if (over.noSig !== true) writeFileSync(join(c, '_CodeSignature', 'CodeResources'), 'x');
    return dir;
  };
  const V = (platform, dir, o = {}) => verifyDir(platform, dir, { ...MIN, ...o });
  const has = (p, re) => p.some((m) => re.test(m));
  for (const p of ['windows', 'linux']) {
    check(`${p}: a whole package passes, locked`, V(p, winLike(p), { locked: true, commit: 'abc1234def' }).length === 0, JSON.stringify(V(p, winLike(p), { locked: true })));
    check(`${p}: a missing README.txt is found`, has(V(p, (() => { const d = winLike(p); rmSync(join(d, 'README.txt')); return d; })()), /README\.txt is missing/));
    check(`${p}: a missing game is found`, has(V(p, winLike(p, { noGame: true })), new RegExp(`${NAMES[p].replace('.', '\\.')} is missing`)));
    check(`${p}: wrong magic bytes are found`, has(V(p, winLike(p, { magic: Buffer.from('zz') })), /signature/));
    check(`${p}: an executable with no embedded pck footer is found`, has(V(p, winLike(p, { footer: 'XXXX' })), /GDPC footer/));
    check(`${p}: a size under the floor is found (the default floor is 40 MB)`, has(verifyDir(p, winLike(p), {}), /smaller than any template/));
    check(`${p}: build_info.json naming another commit than the build is found`, has(V(p, winLike(p), { commit: 'fffffff0' }), /names commit abc1234/));
    check(`${p}: a bad build_info.json commit is found`, has(V(p, winLike(p, { info: { commit: 'unknown', date: '2026-10-28' } })), /not a 7-digit commit/));
    check(`${p}: a README without the AI line is found`, has(V(p, winLike(p, { readme: 'Commit abc1234\nnothing else' })), /AI line/));
    check(`${p}: a README without the flashing notice is found`, has(V(p, winLike(p, { readme: `${notice.gate.ai}\nCommit abc1234` })), /flashing notice/));
    check(`${p}: NOTICES.txt without the engine licence is found`, has(V(p, winLike(p, { notices: 'nothing' })), /Godot Engine licence/));
    check(`${p}: a package built with Reduce flashing NOT locked fails the locked check (the README says it cannot be turned off)`, has(V(p, winLike(p, { lock: false }), { locked: true }), /NOT locked on/));
    check(`${p}: a locked package fails the unlocked check`, has(V(p, winLike(p, { lock: true }), { locked: false }), /locked in this package, expected unlocked/));
    check(`${p}: a package with no features.json text cannot be told locked or not, and says so`, has(V(p, (() => { const d = winLike(p); const f = join(d, NAMES[p]); writeFileSync(f, Buffer.concat([Buffer.from(p === 'windows' ? 'MZ' : [0x7f, 0x45, 0x4c, 0x46]), pad(30), Buffer.from('GDPC')])); return d; })(), { locked: true }), /cannot tell/));
    check(`${p}: with the lock state not asked for, it is not read`, V(p, winLike(p, { lock: false }), {}).length === 0);
  }
  check('macos: a whole app passes, locked', V('macos', mac(), { locked: true, commit: 'abc1234def' }).length === 0, JSON.stringify(V('macos', mac(), { locked: true })));
  // the manifest (Legal RL-320 (1), A2 job 4): a folder holds the program and the text files and nothing else; each kind of extra file has its own negative control
  {
    const W = (p, files, o = {}) => V(p, winLike(p, { files }), o);
    for (const p of ['windows', 'linux']) {
      check(`${p}: the manifest is the program and the three text files, and the permission page for the testers only`, manifestOf(p, false).join() === ['README.txt', 'NOTICES.txt', 'build_info.json', NAMES[p]].join() && manifestOf(p, true).includes(PERMISSION_FILE) && !manifestOf(p, false).includes(PERMISSION_FILE));
      check(`${p}: an override.cfg added beside the program is refused, and the refusal says why (RL-320)`, has(W(p, ['override.cfg']), /override\.cfg is in the package folder but not in its manifest: override\.cfg makes the program load any script/));
      check(`${p}: an override.cfg in any other case or folder is refused too`, has(W(p, ['Override.CFG']), /Override\.CFG is in the package folder/) && has(W(p, ['data/override.cfg']), /data\/override\.cfg is in the package folder/));
      check(`${p}: a pack added with the program's own name, and another pack, are refused`, has(W(p, [NAMES[p].replace(/\.[^.]+$/, '') + '.pck']), /\.pck is in the package folder but not in its manifest: a pack beside the program/) && has(W(p, ['extra.pck']), /extra\.pck is in the package folder/));
      check(`${p}: an added script, library, program or zip is refused`, ['mod.gd', 'mod.gdc', 'lib.dll', 'lib.so', 'run.bat', 'other.exe', 'patch.zip'].every((f) => has(W(p, [f]), new RegExp(`${f.split('.').join('\\.')} is in the package folder`))));
      check(`${p}: any other file is refused as not in the manifest`, has(W(p, ['notes.txt']), /notes\.txt is in the package folder but not in its manifest: it is not in the package's manifest/));
      check(`${p}: the permission page is refused in an owner's package and allowed in the testers'`, has(W(p, [PERMISSION_FILE], { testers: false }), /WHAT-YOU-MAY-DO\.txt is in the package folder/) && !has(W(p, [PERMISSION_FILE], { testers: true }), /manifest/));
      check(`${p}: the manifest check alone: no extra file, no refusal (the control for the rows above)`, extraFileProblems(p, ['README.txt', 'NOTICES.txt', 'build_info.json', NAMES[p]], { testers: false }).length === 0 && V(p, winLike(p, { files: [] }), { locked: true }).length === 0);
    }
    const inApp = (f) => `Orb Combat EX.app/Contents/${f}`;
    check('macos: an override.cfg, a second pack, a script or a library inside the app is refused', has(V('macos', mac({ files: [inApp('Resources/override.cfg')] })), /override\.cfg is in the app but not part of it/) && has(V('macos', mac({ files: [inApp('Resources/extra.pck')] })), /extra\.pck is in the app/) && has(V('macos', mac({ files: [inApp('Resources/mod.gd')] })), /mod\.gd is in the app/) && has(V('macos', mac({ files: [inApp('MacOS/helper.dylib')] })), /helper\.dylib is in the app/));
    check('macos: any file beside the app is refused, and the app\'s own parts (icons, signature, Info.plist, its pack) are not', has(V('macos', mac({ files: ['notes.txt'] })), /notes\.txt is in the package folder but not in its manifest/) && has(V('macos', mac({ files: ['override.cfg'] })), /override\.cfg is in the package folder/) && !has(V('macos', mac({ files: [inApp('Resources/icon.icns'), inApp('PkgInfo')] })), /manifest|not part of it/));
  }
  {
    // RL-342 against the package: a README without the log-files paragraph, a network paragraph with no network, and a packed network without it
    const NL = String.fromCharCode(10);
    const without = readmeText('windows', notice, info).replace(`${LOG_FILES}${NL}`, '');
    check('windows: a README without the log-files paragraph is refused (RL-342)', has(V('windows', winLike('windows', { readme: without })), /log-files paragraph/));
    check('windows: a README that speaks of a network the program does not hold is refused', has(V('windows', winLike('windows', { readme: readmeText('windows', notice, info, { private: true, net: true }) }), { private: true }), /holds no network/));
    check('windows: a packed network with no network paragraph is refused for that too', has(V('windows', winLike('windows', { extra: 'res://net/session.gd' })), /does not carry Legal's network paragraph/));
  }
  {
    // Orb's online build (Legal RL-509): the words, the license texts, the library beside the program; every other package as strict as before
    const texts = readFileSync(join(here, 'webrtc-licenses.txt'), 'utf8').split('\r').join('');
    const readme = readmeText('windows', notice, info, { private: true, net: true, online: true });
    const notices = noticesText(lic, null, [WEBRTC_NOTICE, `${WEBRTC_MARK}\n\n${texts}`].join('\n\n'));
    const packed = `res://net/lan_link.gd "lan_play": true ${LICENCE_POINTER}`;
    const built = (o = {}) => { const d = winLike('windows', { readme: o.readme ?? readme, notices: o.notices ?? notices, extra: o.extra ?? packed, packed: o.paths }); if (o.dll !== false) writeFileSync(join(d, ADDON_DLL), 'x'); return d; };
    const on = (o, as = {}) => V('windows', built(o), { private: true, online: true, ...as });
    const beyondLan = (list) => list.filter((m) => !m.startsWith('the package carries scripts from res://net/'));
    check('online: a whole online build differs from a public one only by net/, the difference a LAN build is allowed', beyondLan(on()).length === 0 && on().length === 1, JSON.stringify(on()));
    check('online: the README is PW-7 then the log files and the network paragraph, with private networks only and how to remove it', readme.includes(`PRIVACY\n${PW7}\n${LOG_FILES}\n${NETWORK}\n\n`) && !readme.includes(PRIVACY) && readme.includes(FRIEND_WIN_LINES[3]) && readme.includes(FRIEND_WIN_LINES[5]));
    check('online: a README that keeps PW-1 is refused', has(on({ readme: readmeText('windows', notice, info, { private: true, net: true }) }), /PW-1, which is untrue/));
    check('online: a README without the way to remove the firewall permission is refused', has(on({ readme: readme.replace(FRIEND_WIN_LINES[5], '') }), /firewall lines/));
    check('online: NOTICES.txt without the add-on\'s block, or without its license texts word for word, is refused', has(on({ notices: noticesText(lic) }), /add-on's block/) && has(on({ notices: notices.replaceAll('Sergey Podobry', 'Sergey P') }), /full license texts/) && has(on({ notices: noticesText(lic, null, WEBRTC_NOTICE) }), /full license texts/));
    check('online: a licenses page that does not point to NOTICES.txt is refused', has(on({ extra: 'res://net/lan_link.gd' }), /licenses page does not point/));
    check('online: the build without the add-on\'s library beside the program is refused', has(on({ dll: false }), /is not beside the program/));
    check('online: only Orb\'s own Windows package may be checked so: not testers\', not a friend\'s, not one without the ORB-PRIVATE check', ['testers', 'friend'].every((k) => has(on({}, { [k]: true }), /only Orb's own Windows package/)) && has(on({}, { private: false }), /only Orb's own Windows package/));
    check('online: any other package holding the library is refused, and any pack holding the add-on\'s folder', has(V('windows', built({ readme: readmeText('windows', notice, info, { private: true, net: true }), notices: noticesText(lic) }), { private: true }), new RegExp(`${ADDON_DLL.split('.')[0]}.*not in its manifest`)) && has(V('windows', winLike('windows', { packed: ['addons/webrtc_native/webrtc_native.gdextension'] })), /online add-on goes only into/) && !has(on({ paths: ['addons/webrtc_native/webrtc_native.gdextension'] }), /online add-on goes only into/));
    check('online: online_play on where no add-on is packed is refused', has(on({ dll: false, extra: `${packed} "online_play": true` }), /online_play true and no online add-on/) && !has(on({ extra: `${packed} "online_play": true` }), /online_play/));
    check('online: the words are refused without the network, without owner-private, and off Windows', [['windows', { private: true, online: true }], ['windows', { net: true, online: true }], ['linux', { private: true, net: true, online: true }]].every(([p, o]) => { try { readmeText(p, notice, info, o); return false; } catch { return true; } }));
    {
      const d = mkdtempSync(join(tmpdir(), 'orb-online-'));
      try {
        writeFileSync(join(d, 'build_info.json'), JSON.stringify(info));
        const run = (extra) => spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'text', '--platform', 'windows', '--out', join(d, 'out'), '--build-info', join(d, 'build_info.json'), ...extra], { encoding: 'utf8' });
        const good = run(['--private', '--net', '--online']), n = good.status === 0 ? readFileSync(join(d, 'out', 'NOTICES.txt'), 'utf8') : '', r = good.status === 0 ? readFileSync(join(d, 'out', 'README.txt'), 'utf8') : '';
        check('online: the text command writes PW-7, the block and the license texts, and refuses --online without --private and --net', good.status === 0 && r.includes(PW7) && n.includes(`${WEBRTC_MARK}\n\n${texts}`) && run(['--net', '--online']).status !== 0 && run(['--private', '--online']).status !== 0, good.stderr);
      } finally { rmSync(d, { recursive: true, force: true }); }
    }
  }
  {
    // nothing beside the folder in an archive (RL-320 (1))
    const root = join(tmp, 'unpacked'), folder = 'orb-combat-ex-windows-x86_64';
    mkdirSync(join(root, folder), { recursive: true });
    check('an unpacked archive with only the package folder passes', besideProblems(root, folder).length === 0);
    writeFileSync(join(root, 'override.cfg'), 'x'); writeFileSync(join(root, 'extra.pck'), 'x'); mkdirSync(join(root, 'mods'));
    const b = besideProblems(root, folder);
    check('an override.cfg, a pack or a folder beside the package folder is refused, one plain line naming each', b.length === 3 && b.every((l) => !l.includes(String.fromCharCode(10)) && /beside the package folder/.test(l)) && b.some((l) => l.startsWith('override.cfg ')) && b.some((l) => l.startsWith('extra.pck ')) && b.some((l) => l.startsWith('mods ')), b.join(' | '));
  }
  check('macos: a missing executable is found', has(V('macos', mac({ noExe: true })), /MacOS\/Orb Combat EX is missing/));
  check('macos: a missing pck is found', has(V('macos', mac({ noPck: true })), /\.pck is missing/));
  check('macos: no code signature is found (Apple silicon will not run an unsigned binary)', has(V('macos', mac({ noSig: true })), /_CodeSignature/));
  check('macos: a thin (single-slice) executable is found', has(V('macos', mac({ slices: 1 })), /universal/));
  check('macos: a non-Mach-O executable is found', has(V('macos', mac({ fat: Buffer.from('MZ......') })), /universal/));
  check('macos: a pck that does not start with GDPC is found', has(V('macos', mac({ pckMagic: 'XXXX' })), /GDPC/));
  check('macos: an Info.plist with no bundle identifier is found', has(V('macos', mac({ plist: '<plist/>' })), /bundle identifier/));
  check('macos: a package with Reduce flashing not locked fails the locked check', has(V('macos', mac({ lock: false }), { locked: true }), /NOT locked on/));
  // the project's records never ship (audit/ was found inside builds): the pack's own list is read
  for (const p of ['windows', 'linux', 'macos']) {
    const mk = (over) => (p === 'macos' ? mac(over) : winLike(p, over));
    check(`${p}: a package whose pack holds a file under audit/ is refused, in either spelling of the path`, has(V(p, mk({ packed: ['audit/2026-11-07/evidence/claims-inventory.json'] })), /holds 1 file under audit\//) && has(V(p, mk({ packed: ['res://audit/report.md', 'res://Audit/x.txt'] })), /holds 2 files under audit\//));
    check(`${p}: a pack with no such file is not refused for it, a folder only named like it too`, !has(V(p, mk({ packed: ['ui/audit/a.json', 'auditor/b.json', 'data/audit.json'] })), /under audit\//));
  }
  check('a program whose pack list cannot be read is refused, not read as clean', has(V('windows', (() => { const d = winLike('windows'); writeFileSync(join(d, NAMES.windows), Buffer.concat([Buffer.from('MZ'), pad(200), Buffer.from('GDPC')])); return d; })()), /pack list could not be read/) && (() => { try { packPaths(Buffer.alloc(200)); return false; } catch { return true; } })());
  check('a platform that does not exist, and a folder that does not exist, are errors', has(verifyDir('beos', tmp), /not one of/) && has(verifyDir('windows', join(tmp, 'nope')), /does not exist/));
  // Legal's RL-204 words and checks
  {
    const norm = (s) => s.split(/\s+/).join(' ');
    const addendum = norm(readFileSync(join(here, '..', 'docs', 'legal', 'page-fixed-lines.md'), 'utf8'));
    check('the three exact public strings are the words in Legal\'s addendum (docs/legal/page-fixed-lines.md, RL-204)', [WINDOWS_WARN, XATTR_LEAD, PRIVACY].every((s) => addendum.includes(norm(s))));
    check('the no-assurance list is the five words of the addendum', NO_ASSURANCE.join(',') === 'safe,tested,verified,virus-free,compliant' && ['safe', 'tested', 'verified', 'virus-free', 'compliant'].every((w) => addendum.includes(`"${w}"`)));
    for (const p of ['windows', 'linux', 'macos']) {
      const r = readmeText(p, notice, info);
      const NL = String.fromCharCode(10);
      check(`${p}: README.txt has Legal's PRIVACY section after HOW THIS GAME WAS MADE, the heading LICENSES, and none of the British spellings`, r.includes(`PRIVACY${NL}${PRIVACY}${NL}`) && r.indexOf('PRIVACY') > r.indexOf('HOW THIS GAME WAS MADE') && r.includes(`${NL}LICENSES${NL}`) && !/licen[c]e/i.test(r));
      check(`${p}: README.txt has none of the five assurance words`, NO_ASSURANCE.every((w) => !new RegExp(`(^|[^A-Za-z-])${w}($|[^A-Za-z-])`, 'i').test(r)));
      check(`${p}: README.txt no longer says "exactly what the project built"`, !/exactly what the project built/i.test(r));
    }
    check('windows: README.txt carries Legal\'s replacement sentences word for word', readmeText('windows', notice, info).includes(WINDOWS_WARN));
    check('macos: the xattr step opens with Legal\'s lead-in', readmeText('macos', notice, info).includes(`4. ${XATTR_LEAD}  xattr -dr`));
    check('the licence-text bodies may say "compliant" (the MPL does); the words we wrote around them may not', /compliant/i.test(noticesText(lic)) && !verifyDir('linux', winLike('linux'), MIN).some((m) => /NOTICES.txt uses/.test(m)));
    // other people's code the program holds (RL-289, RL-292): the notice must be in NOTICES.txt, and code with no known terms keeps a testers' package back
    {
      // the real list may hold no credited code at all (it holds none once every copy is replaced): the rules are still proven, on a fixture row
      const real = loadSnippets(), snippets = real.some((r) => r.license) ? real : [...real, { id: 'fixture-snippet', title: 'A fixture shader snippet', author: 'A. Fixture', source: 'https://example.invalid/', license: 'MIT', copyright: 'Copyright (c) A. Fixture.', marker: 'a fixture line of code', files: [] }];
      const mit = snippets.filter((r) => r.license), none = snippets.filter((r) => !r.license);
      const VS = (p, d, o = {}) => V(p, d, { snippets, ...o });
      const holding = (r) => ` ${r.map((x) => x.marker).join(' ')} `;
      const withNotice = noticesText(lic, null, noticeSection(mit));
      check('NOTICES.txt carries each credit, its copyright line and the MIT words', mit.length >= 1 && mit.every((r) => withNotice.includes(r.author) && withNotice.includes(r.copyright)) && withNotice.includes(MIT_TEXT) && !noticesText(lic).includes(mit[0].author));
      for (const p of ['windows', 'linux', 'macos']) {
        const mk = (over) => (p === 'macos' ? mac(over) : winLike(p, over));
        check(`${p}: a program holding the code, with its notice, passes`, !has(VS(p, mk({ extra: holding(mit), notices: withNotice })), /RL-289/));
        check(`${p}: a program holding the code without its notice is refused, each snippet by name`, mit.every((r) => has(VS(p, mk({ extra: holding([r]) })), new RegExp(`does not carry the notice for the .* by ${r.author}`))));
        check(`${p}: a program holding none of it needs no notice`, !has(VS(p, mk({})), /RL-289/));
        if (none.length) check(`${p}: code with no known terms keeps a testers' package back, and not an owner's`, has(VS(p, mk({ extra: holding(none), notices: withNotice }), { testers: true }), /no known terms/) && !has(VS(p, mk({ extra: holding(none), notices: withNotice }), { testers: false }), /no known terms/));
      }
      check('a notice that names the code without the licence words is not enough', noticeProblems(mit, mit.map((r) => `${r.title} ${r.author} ${r.copyright}`).join('\n')).length === mit.length);
    }
    // the package check refuses a README or NOTICES that breaks them
    for (const p of ['windows', 'linux', 'macos']) {
      const mk = (readme) => (p === 'macos' ? mac({ readme }) : winLike(p, { readme }));
      const good = readmeText(p, notice, info);
      check(`${p}: a README without the PRIVACY section is found`, has(V(p, mk(good.replace(PRIVACY, 'x'))), /PRIVACY section/));
      check(`${p}: a README with "exactly what the project built" is found`, has(V(p, mk(good + 'the files are exactly what the project built')), /exactly what the project built/));
      check(`${p}: a README that says "verified" or "safe" is found`, has(V(p, mk(good + ' Verified.')), /"verified"/) && has(V(p, mk(good + ' It is safe.')), /"safe"/));
      check(`${p}: a README with the British heading is found`, has(V(p, mk(good.replace('LICENSES', 'LICENCES'))), /British way/));
    }
    check('windows: a README without Legal\'s Windows sentences is found', has(V('windows', winLike('windows', { readme: readmeText('windows', notice, info).replace(WINDOWS_WARN, 'x') })), /Windows warning sentences/));
    check('macos: a README without Legal\'s xattr lead-in is found', has(V('macos', mac({ readme: readmeText('macos', notice, info).replace(XATTR_LEAD, 'x') })), /lead-in to the xattr step/));
    check('NOTICES.txt that says "tested" in our own words is found', has(V('linux', winLike('linux', { notices: noticesText(lic) + ' It has been tested.' })), /NOTICES.txt uses "tested"/));
    // online play and the capture hook, read out of the packed executable or pck
    for (const [p, build] of [['windows', (x) => winLike('windows', x)], ['linux', (x) => winLike('linux', x)], ['macos', (x) => mac(x)]]) {
      check(`${p}: a package carrying a script from res://net/ is found (the privacy line depends on no online play)`, has(V(p, build({ extra: 'res://net/session.gd' })), /res:\/\/net\//));
      check(`${p}: a package whose features.json has the capture hook on is found (RL-196)`, has(V(p, build({ extra: '"capture_hook": true' })), /capture_hook true/));
      check(`${p}: a package with lan_play on and no network code is found (RL-374)`, has(V(p, build({ extra: '"lan_play": true' })), /lan_play true/) && !has(V(p, build({ extra: '"lan_play": false' })), /lan_play/));
      check(`${p}: a package with online_play on and no network code is found (RL-508)`, has(V(p, build({ extra: '"online_play": true' })), /online_play true/) && !has(V(p, build({ extra: '"online_play": false' })), /online_play/));
      check(`${p}: a package whose file list cannot be read says so instead of passing`, has(V(p, build({ noPaths: true })), /file list could not be read/));
    }
  }
  // the routes check (RL-203 condition 3, RL-204 condition 1): on the real tree with the lock set and the presets as they will be once the macOS patch lands, then one mutation at a time
  {
    const repo = resolve(here, '..');
    const realPresets = readFileSync(join(repo, 'export_presets.cfg'), 'utf8');
    const features = readFileSync(join(repo, 'ui', 'data', 'features.json'), 'utf8');
    const NL = String.fromCharCode(10);
    const withNet = realPresets.split(NL).map((l) => (l.startsWith('exclude_filter="') && !l.includes('net/*') ? l.replace('exclude_filter="', 'exclude_filter="net/*, ') : l)).join(NL);
    const presetsOk = presetsOf(withNet).some((x) => x.name === 'macOS') ? withNet : `${withNet}${NL}[preset.9]${NL}${NL}name="macOS"${NL}platform="macOS"${NL}exclude_filter="net/*, prototype/*"${NL}`;
    const lockedFeatures = features.replace(/"lock_reduce_flashing"\s*:\s*false/, '"lock_reduce_flashing": true');
    const R = (o = {}) => routeProblems(repo, { presets: presetsOk, ...o, files: { 'ui/data/features.json': lockedFeatures, ...(o.files || {}) } });
    {   // the held copy: what one caller does to what it was given does not reach the next
      const dir = join(repo, 'ui', 'data'), file = join(dir, 'features.json'), before = readdirSync(dir).join(), first = readFileSync(file);
      const mine = readdirSync(dir); mine.push('left-by-a-mutation'); mine.shift(); first.fill(0);
      check('tree cache: a listing or a file changed by one mutation is unchanged for the next', readdirSync(dir).join() === before && readFileSync(file)[0] !== 0 && readFileSync(file).length === first.length);
    }
    const base = R();
    check('routes: the real tree, locked, with net/ excluded and a macOS preset, has no problem', base.length === 0, JSON.stringify(base));
    {   // Legal RL-469 (b): the flashing notice is skipped by the capture path only (tools/, never packed); every packed write of notice_auto asks bypass_allowed()
      const NLn = String.fromCharCode(10), TAB = String.fromCharCode(9);
      const mainGd = readFileSync(join(repo, 'render', 'core', 'main.gd'), 'utf8').split(String.fromCharCode(13)).join('');
      const noticeProblem = (m) => /notice_auto/.test(m) && /RL-469/.test(m);
      const ungated = mainGd.replace(' and UiHud.bypass_allowed():', ':');
      check('notice skip: the real tree\'s one packed write is inside a bypass_allowed() branch (no problem)', ungated !== mainGd && !R().some(noticeProblem));
      check('notice skip: the same write without the bypass_allowed() branch is named (a flashcap word would skip the notice in a locked build)', R({ files: { 'render/core/main.gd': ungated } }).some(noticeProblem));
      check('notice skip: a new packed write of notice_auto, in a branch that does not ask, is named', R({ files: { 'render/core/main.gd': mainGd + NLn + 'func _skip_notice():' + NLn + TAB + 'if args.has("x"):' + NLn + TAB + TAB + 'UiHud.notice_auto = false' + NLn } }).some(noticeProblem));
      check('notice skip: a comment or a comparison is not a write', !R({ files: { 'render/core/main.gd': mainGd + NLn + '# UiHud.notice_auto = false' + NLn + 'func _p():' + NLn + TAB + 'return UiHud.notice_auto == false' + NLn } }).some(noticeProblem));
      const noTools = presetsOk.split(NLn).map((l) => l.replace('tools/*, ', '')).join(NLn);
      const noDemo = presetsOk.split(NLn).map((l) => l.replace(', ui/demo/*', '')).join(NLn);
      check('notice skip: a preset that packs tools/ (the capture path) is named, and so is one that packs ui/demo/ (a demo that writes notice_auto from an argument)', R({ presets: noTools }).some((m) => /exclude tools\/\*/.test(m)) && R({ presets: noDemo }).some((m) => /exclude ui\/demo\/\*/.test(m)));
    }
    // the testers' package (path to Alpha 1 job 14): the flag on and the menu hiding the rows testers cannot use; off in Orb's own build
    const testersOn = features.replace(/"testers_package"\s*:\s*false/, '"testers_package": true');
    check('testers: the testers\' package with the flag on has no problem; the flag off in it is named', R({ testers: true, files: { 'ui/data/features.json': lockedFeatures.replace(/"testers_package"\s*:\s*false/, '"testers_package": true') } }).length === 0 && R({ testers: true }).some((p) => /testers_package is not true/.test(p)));
    check('testers: Orb\'s own build (no testers flag) with the flag on is named, with it off has no problem', R({ testers: false, files: { 'ui/data/features.json': lockedFeatures.replace(/"testers_package"\s*:\s*false/, '"testers_package": true') } }).some((p) => /not the testers' package/.test(p)) && R({ testers: false }).length === 0);
    void testersOn;
    const menu = testersMenu({ modes: [{ id: 'solo', testers: true }, { id: 'lan', testers: false }, { id: 'campaign', testers: false }] }, true);
    check('testers: the menu hides the rows whose testers flag is false and keeps the rest; with the flag off it hides none', menu.shown.join() === 'solo' && menu.hidden.join() === 'lan,campaign' && !menu.problems.length && testersMenu({ modes: [{ id: 'solo', testers: true }, { id: 'lan', testers: false }] }, false).shown.length === 2);
    check('testers: a row with no testers flag is named, and so are no rows', testersMenu({ modes: [{ id: 'x' }] }, true).problems.length === 1 && testersMenu({}, true).problems.length === 1);
    {
      const d = mkdtempSync(join(tmpdir(), 'testers-'));
      try {
        mkdirSync(join(d, 'ui', 'data'), { recursive: true });
        const ff = join(d, 'ui', 'data', 'features.json');
        writeFileSync(ff, '{\n  "testers_package": false,\n  "other": false\n}\n');
        check('testers: the setter sets testers_package true and nothing else, and a second run changes nothing', setTestersPackage(d) === true && readFileSync(ff, 'utf8') === '{\n  "testers_package": true,\n  "other": false\n}\n' && setTestersPackage(d) === false);
        writeFileSync(ff, '{ "x": 1 }');
        let threw = false; try { setTestersPackage(d); } catch { threw = true; }
        check('testers: a tree with no testers_package flag is refused, not guessed at', threw);
      } finally { rmSync(d, { recursive: true, force: true }); }
    }
    {
      // the sound proof's argument (--audio-proof): the real entry passes; moved, not returning, read elsewhere, or a proof that loads the picture, is found
      const entry = readFileSync(join(repo, 'render', 'core', 'boot_entry.gd'), 'utf8').split(String.fromCharCode(13)).join('');
      const proof = readFileSync(join(repo, 'audio', 'audio_proof.gd'), 'utf8');
      const NL = String.fromCharCode(10), T = String.fromCharCode(9);
      const withEntry = (text, more = {}) => R({ files: { 'render/core/boot_entry.gd': text, ...more } }).filter((m) => /audio-proof|audio_proof/.test(m));
      const branch = entry.slice(entry.indexOf(T + 'if OS.get_cmdline_user_args().has(' + String.fromCharCode(34) + '--audio-proof'), entry.indexOf(T + 'if _direct():'));
      check('audio proof: the entry in the tree has the branch, and it passes', branch.includes('return') && withEntry(entry).length === 0, JSON.stringify(withEntry(entry)));
      const moved = entry.replace(branch, '').replace(T + 'add_child(RenderBoot.line', branch + T + 'add_child(RenderBoot.line');
      check('audio proof: the branch moved after the scene load is found', moved !== entry && withEntry(moved).some((m) => /not the first thing/.test(m)));
      check('audio proof: a branch that does not return, and a second read of the argument, are found', withEntry(entry.replace(T + T + 'return' + NL, '')).length === 1 && withEntry(entry + NL + 'var again: bool = OS.get_cmdline_user_args().has(' + String.fromCharCode(34) + '--audio-proof' + String.fromCharCode(34) + ')' + NL).length === 1);
      check('audio proof: another script reading it, and a proof that loads the picture, are found', R({ files: { 'ui/hud/ui_hud.gd': readFileSync(join(repo, 'ui', 'hud', 'ui_hud.gd'), 'utf8') + NL + 'var p := ' + String.fromCharCode(34) + '--audio-proof' + String.fromCharCode(34) + NL } }).some((m) => /read outside the game's entry/.test(m)) && withEntry(entry, { 'audio/audio_proof.gd': proof + NL + 'var m := load(' + String.fromCharCode(34) + 'res://render/main.tscn' + String.fromCharCode(34) + ')' + NL }).some((m) => /must reach no match/.test(m)));
      check('audio proof: a tree that reads the argument nowhere has nothing to hold', withEntry(entry.replace(branch, '')).length === 0);
    }
    check('routes: the six words are the reviewed ones', SIX_WORDS.join(',') === 'bench,frames,shot,nonotice,flashcap,study');
    const hud = readFileSync(join(repo, 'ui', 'hud', 'ui_hud.gd'), 'utf8'), main = readFileSync(join(repo, 'render', 'core', 'main.gd'), 'utf8');
    const sendReal = readFileSync(join(repo, 'ui', 'data', 'send.json'), 'utf8');
    check('routes: a feedback target of github (a public issue) is refused (RL-262)', R({ files: { 'ui/data/send.json': sendReal.replace(/"_target":\s*"[a-z]*"/, '"_target": "github"') } }).some((m) => /_target is "github"/.test(m)));
    check('routes: a feedback target of mailto or form is allowed', ['mailto', 'form'].every((t) => !R({ files: { 'ui/data/send.json': sendReal.replace(/"_target":\s*"[a-z]*"/, `"_target": "${t}"`) } }).some((m) => /_target/.test(m))));
    check('routes: a missing send.json is found', R({ files: { 'ui/data/send.json': null } }).some((m) => /send.json is missing/.test(m)));
    check('routes: the lock not set in features.json is found', R({ files: { 'ui/data/features.json': features } }).some((m) => /lock_reduce_flashing is not true/.test(m)));
    check('routes: the capture hook on in features.json is found', R({ files: { 'ui/data/features.json': lockedFeatures.replace('"capture_hook": false', '"capture_hook": true') } }).some((m) => /capture_hook is not false/.test(m)));
    check('routes: a seventh bypass word is found', R({ files: { 'ui/hud/ui_hud.gd': hud.replace('"flashcap", "study"]', '"flashcap", "study", "nolock"]') } }).some((m) => /BYPASS_WORDS is \[.*nolock/.test(m)));
    check('routes: a bypass word removed is found', R({ files: { 'ui/hud/ui_hud.gd': hud.replace('"nonotice", ', '') } }).some((m) => /BYPASS_WORDS is/.test(m)));
    const GUARD2 = /(static func bypass_allowed\(\) -> bool:\r?\n)[ \t]*if UiData\.rf_locked\(\) and not UiData\.feature\("capture_hook"\):\r?\n[ \t]*return false\r?\n/;
    check('routes: the live ui_hud.gd opens bypass_allowed() with the RL-206 lock test (the control below is meaningful)', GUARD2.test(hud));
    const noGuard = hud.replace(GUARD2, '$1');
    check('routes: bypass_allowed() without the two RL-206 lines is found', noGuard !== hud && R({ files: { 'ui/hud/ui_hud.gd': noGuard } }).some((m) => /bypass_allowed\(\) does not begin/.test(m)));
    check('routes: bypass_allowed() with the test but no `return false` is found', R({ files: { 'ui/hud/ui_hud.gd': hud.replace(GUARD2, '$1\tif UiData.rf_locked() and not UiData.feature("capture_hook"):\n\t\tpass\n') } }).some((m) => /bypass_allowed\(\) does not begin/.test(m)));
    check('routes: the guard moved below the web test (not first) is found', R({ files: { 'ui/hud/ui_hud.gd': hud.replace(GUARD2, '$1\tif not OS.has_feature("web"):\n\t\treturn true\n\tif UiData.rf_locked() and not UiData.feature("capture_hook"):\n\t\treturn false\n') } }).some((m) => /bypass_allowed\(\) does not begin/.test(m)));
    const lift = `${NL}func _evil() -> void:${NL}\tif args.has("normal"):${NL}\t\tUiData.set_feature("lock_reduce_flashing", false)${NL}`;
    const lifted = R({ files: { 'render/core/main.gd': main + lift } });
    check('routes: a flag that switches the lock off is found by the argument check (the route scan reads the disk, not this override; it has its own tests)', lifted.some((m) => /a flag could reach normal mode/.test(m)) && lifted.some((m) => /switches the lock off/.test(m)), JSON.stringify(lifted));
    check('routes: a flag that writes the register is found', R({ files: { 'render/core/main.gd': main + `${NL}func _e2() -> void:${NL}\tif args.has("calm"):${NL}\t\tPaneWorld.flash_calm = false${NL}` } }).some((m) => /a flag could reach normal mode/.test(m)));
    check('routes: a flag that writes the Reduce flashing option is found', R({ files: { 'render/core/main.gd': main + `${NL}func _e3() -> void:${NL}\tif OS.get_cmdline_user_args().has("--rf0"):${NL}\t\tui_hud.settings_set("reduce_flashing", false)${NL}` } }).some((m) => /a flag could reach normal mode/.test(m)));
    check('routes: a packed script that switches the lock off is found', R({ files: { 'ui/core/ui_modes.gd': readFileSync(join(repo, 'ui', 'core', 'ui_modes.gd'), 'utf8') + `${NL}func _e4() -> void:${NL}\tUiData.set_feature("lock_reduce_flashing", false)${NL}` } }).some((m) => /switches the lock off/.test(m)));
    check('routes: a network class in a packed script is found', R({ files: { 'render/core/main.gd': main + `${NL}var _h = HTTPRequest.new()${NL}` } }).some((m) => /network class/.test(m)));
    check('routes: a reference to res://net in a packed script is found', R({ files: { 'render/core/main.gd': main + `${NL}var _s = preload("res://net/session.gd")${NL}` } }).some((m) => /network class or res:\/\/net/.test(m)));
    // network play's lock (RL-362): "rf_net_lock or" in front of the build's flag passes; anything that drops the flag or takes it back does not
    const uiData = readFileSync(join(repo, 'ui', 'core', 'ui_data.gd'), 'utf8');
    const RF = /(static func rf_locked\(\) -> bool:\r?\n)\treturn [^\r\n]*/;
    const rfTree = (line) => {
      const d = mkdtempSync(join(tmpdir(), 'rf-'));
      try {
        mkdirSync(join(d, 'ui', 'core'), { recursive: true });
        writeFileSync(join(d, 'ui', 'core', 'ui_data.gd'), uiData.replace(RF, (_, head) => `${head}\t${line}`));
        return scanRoutes(d).filter((m) => /rf_locked\(\) is not/.test(m));
      } finally { rmSync(d, { recursive: true, force: true }); }
    };
    check('routes: rf_locked() returning the flag passes, with and without network play\'s lock in front (RL-362)', RF.test(uiData) && rfTree('return feature("lock_reduce_flashing")').length === 0 && rfTree('return rf_net_lock or feature("lock_reduce_flashing")').length === 0);
    check('routes: rf_locked() that drops the build\'s flag, or can take it back, is found', ['return rf_net_lock', 'return rf_net_lock and feature("lock_reduce_flashing")', 'return feature("lock_reduce_flashing") and rf_net_lock', 'return not rf_net_lock or feature("lock_reduce_flashing")', 'return rf_net_lock or feature("lock_reduce_flashing") and false', 'return rf_net_lock or feature("other")'].every((l) => rfTree(l).length === 1));
    // every class_name under net/ is refused in a packed script (RL-374 (4)), the names read from the folder
    const classes = netClassNames(repo);
    check('routes: the class names under net/ are read from the folder, its tools included', ['NetLan', 'NetDiscovery', 'NetDiscoveryUdp', 'NetOffer', 'NetWorld', 'NetStraight', 'NetTrial', 'NetSession'].every((c) => classes.includes(c)), JSON.stringify(classes));
    const missed = classes.filter((c) => !R({ files: { 'render/core/main.gd': `${main}${NL}var _n = ${c}.new()${NL}` } }).some((m) => /network class/.test(m) && m.includes(`(var _n = ${c}.new())`)));
    check('routes: each of them in a packed script is found', classes.length > 0 && missed.length === 0, JSON.stringify(missed));
    const withLine = (line) => R({ files: { 'render/core/main.gd': `${main}${NL}${line}${NL}` } }).some((m) => /network class/.test(m) && m.includes(`(${line.slice(0, 60)})`));
    check('routes: a class named only in a trailing comment is not code, and one after a "#" inside a string is', !withLine('var _n = 1   # NetLan holds it') && withLine('var _s = "#" + str(NetLan)') && withLine("var _t = 'a\\'#' + str(NetOffer)"));
    {
      const d = mkdtempSync(join(tmpdir(), 'netnames-'));
      try {
        mkdirSync(join(d, 'net', 'deeper'), { recursive: true });
        writeFileSync(join(d, 'net', 'a.gd'), 'class_name BrandNew extends Node\n# class_name NotThis\n');
        writeFileSync(join(d, 'net', 'deeper', 'b.gd'), '@tool\n@icon("x.svg") class_name Deeper\n');
        check('routes: a class added under net/ is picked up with no list to edit; a comment is not', netClassNames(d).join() === 'BrandNew,Deeper' && netClassNames(join(d, 'none')).length === 0, JSON.stringify(netClassNames(d)));
      } finally { rmSync(d, { recursive: true, force: true }); }
    }
    // Legal's RL-374: the one guarded path to the link, and each condition with a case that fails
    {
      const T = String.fromCharCode(9);
      const bare = main.split(NL).filter((l) => !l.includes('LAN_LINK')).join(NL);
      const GUARD = 'if not manual and UiData.feature("lan_play") and not OS.has_feature("web") and ResourceLoader.exists(LAN_LINK):';
      const block = ({ decl = LAN_CONST, guard = GUARD, body = ['lan_link = load(LAN_LINK).new(self)'], after = [] } = {}) => [decl, 'func _lan() -> void:', T + guard, ...body.map((b) => T + T + b), ...after.map((a) => T + a)].join(NL);
      const withMain = (o, more = {}) => R({ files: { 'render/core/main.gd': bare + NL + block(o) + NL, ...more } });
      const good = withMain();
      check('lan: the one constant in main.gd, loaded behind lan_play, not web and the exists test, passes (a trailing comment on it too)', good.length === 0 && withMain({ decl: LAN_CONST + '   # the link' }).length === 0, JSON.stringify(good));
      const found = (list, re) => list.some((m) => re.test(m));
      check('lan: another path into net/, a second copy of the path, and the constant under another name are found', found(withMain({ decl: 'const LAN_LINK := "res://net/session.gd"' }), /names a network class or res:\/\/net/) && found(withMain({ after: ['var again = load("res://net/lan_link.gd")'] }), /res:\/\/net/) && found(withMain({ decl: 'const OTHER := "res://net/lan_link.gd"' }), /res:\/\/net/));
      const hudSrc = readFileSync(join(repo, 'ui', 'hud', 'ui_hud.gd'), 'utf8');
      check('lan: the same constant in another script, and another script using LAN_LINK, are found', found(withMain({}, { 'ui/hud/ui_hud.gd': hudSrc + NL + LAN_CONST + NL }), /only render\/core\/main\.gd may name/) && found(withMain({}, { 'ui/hud/ui_hud.gd': hudSrc + NL + 'var x = load(Main.LAN_LINK)' + NL }), /only render\/core\/main\.gd may name/));
      check('lan: res://net in a packed data or scene file is found', found(withMain({}, { 'ui/data/extra.json': '{ "p": "res://net/lan_link.gd" }' }), /ui\/data\/extra\.json:1 names res:\/\/net/) && found(withMain({}, { 'render/extra.tscn': 'path="res://net/lan.gd"' }), /extra\.tscn:1 names res:\/\/net/));
      const bad = [
        ['without lan_play', GUARD.replace('UiData.feature("lan_play") and ', '')], ['without the web test', GUARD.replace('not OS.has_feature("web") and ', '')],
        ['without the exists test', GUARD.replace(' and ResourceLoader.exists(LAN_LINK)', '')], ['with an "or"', GUARD.replace('if not manual and ', 'if args.has("lan") or ')],
        ['negated as a group', GUARD.replace('if not manual and ', 'if not (manual and ').replace(/:$/, ' and true):')], ['with web allowed', GUARD.replace('not OS.has_feature("web")', 'OS.has_feature("web")')],
      ];
      const passed = bad.filter(([, g]) => !found(withMain({ guard: g }), /outside its guarded load/)).map(([n]) => n);
      check('lan: a load behind a guard that is missing a term or can be got round is found', passed.length === 0, JSON.stringify(passed));
      // RL-508: online_play, the second switch to the same link
      const EITHER = '(UiData.feature("lan_play") or UiData.feature("online_play"))';
      const either = GUARD.replace('UiData.feature("lan_play")', EITHER);
      const two = withMain({ guard: either, body: ['lan_link = load(LAN_LINK).new(self)', 'lan_link.lanOn = UiData.feature("lan_play")'] });
      check('online: the load behind (lan_play or online_play), not web and the exists test passes', two.length === 0, JSON.stringify(two));
      const badTwo = [
        ['online_play alone', GUARD.replace('lan_play', 'online_play')], ['the two the other way round', either.replace(EITHER, '(UiData.feature("online_play") or UiData.feature("lan_play"))')],
        ['a third way in', either.replace(EITHER, '(UiData.feature("lan_play") or UiData.feature("online_play") or args.has("net"))')], ['another name in the bracket', either.replace('feature("online_play")', 'feature("net_play")')],
        ['no brackets', either.replace(EITHER, EITHER.slice(1, -1))], ['the bracket negated', either.replace(EITHER, 'not ' + EITHER)], ['a second "or" beside it', either.replace('not manual', '(not manual or args.has("net"))')],
        ['the bracket without the web test', either.replace('not OS.has_feature("web") and ', '')], ['the bracket without the exists test', either.replace(' and ResourceLoader.exists(LAN_LINK)', '')],
      ];
      const passedTwo = badTwo.filter(([, g]) => !found(withMain({ guard: g }), /outside its guarded load/)).map(([n]) => n);
      check('online: any other "or", online_play alone, and the bracket without the web or the exists test are found', passedTwo.length === 0, JSON.stringify(passedTwo));
      // the home network's switch: the link's lanOn starts true
      const LOAD = 'lan_link = load(LAN_LINK).new(self)', SET = 'lan_link.lanOn = UiData.feature("lan_play")';
      const noHome = /offer the home network|names lanOn|sets a member of the link/;
      const home = [
        ['the line left out', { body: [LOAD] }], ['set true', { body: [LOAD, 'lan_link.lanOn = true'] }], ['set from online_play', { body: [LOAD, SET.replace('lan_play', 'online_play')] }],
        ['set on another thing', { body: [LOAD, SET.replace('lan_link', 'other')] }], ['a line between', { body: [LOAD, 'ui_hud.lan_link = lan_link', SET] }], ['set only after the block', { body: [LOAD], after: [SET] }],
        ['set true later on', { body: [LOAD, SET, 'lan_link.lanOn = true'] }], ['set by name', { body: [LOAD, SET, 'lan_link.set("lan" + "On", true)'] }], ['the load handed straight on', { body: ['ui_hud.take(load(LAN_LINK))', SET] }],
      ];
      const slipped = home.filter(([, o]) => !found(withMain({ guard: either, ...o }), noHome)).map(([n]) => n);
      check('online: behind the bracket the link\'s lanOn comes from lan_play on the next line, and no other write of it passes', slipped.length === 0, JSON.stringify(slipped));
      const otherScript = (line) => withMain({ guard: either, body: [LOAD, SET] }, { 'ui/core/ui_modes.gd': readFileSync(join(repo, 'ui', 'core', 'ui_modes.gd'), 'utf8') + NL + 'func _e9(o) -> void:' + NL + T + line + NL });
      check('online: another script writing lanOn is found; a name that only holds those letters is not', found(otherScript('o.lan_link.lanOn = true'), /names lanOn/) && found(otherScript('o.set("lanOn", true)'), /names lanOn/) && found(otherScript('o.lan_link.set_deferred("x", true)'), /sets a member of the link/) && !found(otherScript('o._planOn(1)'), noHome));
      const featsOnline = (v) => { const o = JSON.parse(lockedFeatures); o.features.online_play = v; return withMain({}, { 'ui/data/features.json': JSON.stringify(o, null, 1) }); };
      check('online: online_play off passes, on (or anything that is not false) is found', featsOnline(false).length === 0 && found(featsOnline(true), /online_play is on/) && found(featsOnline('false'), /online_play is on/), JSON.stringify([featsOnline(false), featsOnline(true)]));
      const demoTwo = (line) => withMain({}, { 'ui/core/ui_modes.gd': readFileSync(join(repo, 'ui', 'core', 'ui_modes.gd'), 'utf8') + NL + 'func _e9(args, key) -> void:' + NL + T + line + NL });
      check('online: a packed script turning online_play on, by name, by an argument\'s name or through the store, is found', ['UiData.set_feature("online_play", true)', 'if args.has("online_play"): pass', 'UiData._features["online_play"] = true'].every((l) => found(demoTwo(l), /names online_play/)) && !found(demoTwo('var on := UiData.feature("online_play")'), /names online_play/));
      check('lan: a load after the block, in its else, by preload, and the path handed elsewhere are found', [{ after: ['var l = load(LAN_LINK)'] }, { after: ['else:', T + 'var l = load(LAN_LINK)'] }, { body: ['var l = preload(LAN_LINK)'] }, { body: ['var p := LAN_LINK'] }, { body: ['var l = ResourceLoader.load(LAN_LINK)'] }].every((c) => found(withMain(c), /outside its guarded load/)));
      const feats = (v) => withMain({}, { 'ui/data/features.json': lockedFeatures.replace(/("features"\s*:\s*\{)/, `$1 "lan_play": ${v},`) });
      check('lan: lan_play off or absent passes, on (or anything that is not false) is found', good.length === 0 && feats('false').length === 0 && found(feats('true'), /lan_play is on/) && found(feats('"false"'), /lan_play is on/));
      const demo = readFileSync(join(repo, 'ui', 'core', 'ui_modes.gd'), 'utf8');
      const inDemo = (line) => withMain({}, { 'ui/core/ui_modes.gd': demo + NL + 'func _e9(args, key) -> void:' + NL + T + line + NL });
      check('lan: a packed script turning lan_play on, by name, by an argument\'s name, by a joined name or through the store, is found', found(inDemo('UiData.set_feature("lan_play", true)'), /names lan_play/) && found(inDemo('UiData.set_feature(key, true)'), /not written out/) && found(inDemo('UiData.set_feature("lan_" + "play", true)'), /not written out/) && found(inDemo('var f = UiData.set_feature'), /not written out/) && found(inDemo('UiData._feature_override[key] = true'), /feature flags' store/) && found(inDemo('UiData._features[key] = true'), /feature flags' store/));
      const ud = readFileSync(join(repo, 'ui', 'core', 'ui_data.gd'), 'utf8').split(String.fromCharCode(13)).join('');
      const inData = (text) => withMain({}, { 'ui/core/ui_data.gd': text });
      check('lan: flags filled from a saved file, or overridden outside set_feature(), are found', found(inData(ud + NL + 'static func _load_user() -> void:' + NL + T + '_features.merge(_read("user://features.json"), true)' + NL), /somewhere else/) && found(inData(ud + NL + 'static func _on(k: String) -> void:' + NL + T + '_feature_override[k] = true' + NL), /outside set_feature/) && found(inData(ud.replace('res://ui/data/features.json', 'user://features.json')), /another file/));
      const lanOn = { 'ui/data/features.json': lockedFeatures.replace(/("features"\s*:\s*\{)/, '$1 "lan_play": true,') };
      const netRule = (m) => /lan_play|res:\/\/net/.test(m);
      check('lan: the one-mode flash record (flashOnly) asks none of the network rules', routeProblems(repo, { presets: presetsOk, files: lanOn }).some(netRule) && !routeProblems(repo, { flashOnly: true, presets: presetsOk, files: lanOn }).some(netRule));
      check('lan: with the constant in, a preset that packs net/ is still found', withMain({}, {}).length === 0 && found(R({ files: { 'render/core/main.gd': bare + NL + block() + NL }, presets: presetsOk.split('net/*, ').join('') }), /does not exclude net/));
    }
    check('routes: a preset that does not exclude net/* is found, each of the three', ['Windows Desktop', 'Linux', 'macOS'].every((name) => {
      const lines = presetsOk.split(NL); let inPreset = false;
      const mutated = lines.map((l) => { if (/^name="/.test(l)) inPreset = l === `name="${name}"`; return inPreset && l.startsWith('exclude_filter="') ? l.replace('net/*, ', '').replace('net/*', '') : l; }).join(NL);
      return R({ presets: mutated }).some((m) => m.includes(`"${name}" preset does not exclude net/*`));
    }));
    check('routes: the four presets in the tree exclude audit/*, and each one that does not is found', ['Web', 'Windows Desktop', 'Linux', 'macOS'].every((name) => {
      if (!presetsOf(realPresets).find((x) => x.name === name)?.exclude.includes('audit/*')) return false;
      let inPreset = false;
      const mutated = presetsOk.split(NL).map((l) => { if (/^name="/.test(l)) inPreset = l.trim() === `name="${name}"`; return inPreset && l.startsWith('exclude_filter="') ? l.replace(', audit/*', '') : l; }).join(NL);
      return R({ presets: mutated }).some((m) => m.includes(`"${name}" preset does not exclude audit/*`));
    }));
    check('routes: the three desktop presets in the tree pack of the render checks and tools only what the game loads', (() => { const all = presetsOf(realPresets); return ['Windows Desktop', 'Linux', 'macOS'].every((n) => renderToolProblems(repo, n, all.find((x) => x.name === n).exclude).length === 0) && !R({}).some((m) => /render\/(tools|camera\/tests)\//.test(m) && /packs|leaves out/.test(m)); })());
    check('routes: a desktop preset that stops excluding the render checks, or the camera tests, is found, each of the three', ['Windows Desktop', 'Linux', 'macOS'].every((name) => ['render/tools/*_check.gd, ', 'render/camera/tests/*, '].every((pat) => {
      let inPreset = false;
      const mutated = presetsOk.split(NL).map((l) => { if (/^name="/.test(l)) inPreset = l.trim() === `name="${name}"`; return inPreset && l.startsWith('exclude_filter="') ? l.replace(pat, '') : l; }).join(NL);
      return mutated !== presetsOk && R({ presets: mutated }).some((m) => m.includes(`"${name}" preset packs render/`));
    })));
    check('routes: leaving out the whole folder is found for each file the game loads, and a new script in either folder is found until it is excluded', (() => {
      const whole = renderToolProblems(repo, 'x', ['render/tools/*', 'render/camera/tests/*']);
      const d = mkdtempSync(join(tmp, 'rt-'));
      for (const f of [...RENDER_TOOLS_KEPT, 'render/tools/new_reader.gd', 'render/tools/new_probe.gd', 'render/camera/tests/new_read.gd']) { mkdirSync(join(d, ...f.split('/').slice(0, -1)), { recursive: true }); writeFileSync(join(d, ...f.split('/')), 'extends Node'); }
      const fresh = renderToolProblems(d, 'x', presetsOf(realPresets).find((x) => x.name === 'Windows Desktop').exclude);
      return whole.length === RENDER_TOOLS_KEPT.length && whole.every((m) => /which the game loads/.test(m)) && fresh.length === 1 && /packs render\/tools\/new_reader\.gd/.test(fresh[0]);
    })());
    check('routes: no macOS preset is found', R({ presets: realPresets.split('[preset.2]')[0] }).some((m) => /no "macOS" preset/.test(m)));
    check('routes: the command exits 1 on the repository as it stands (features.json is unlocked in the repository; the workflow locks its own checkout) and says why', (() => { const r = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'routes', '--root', repo], { encoding: 'utf8' }); return r.status === 1 && /lock_reduce_flashing is not true/.test(r.stderr); })());
  }

  // the testers' words and the report channel (A2, Legal RL-264)
  {
    const t = JSON.parse(readFileSync(join(here, TESTER_NOTICE), 'utf8'));
    const everyString = [t.gate.heading, ...t.gate.blocks.map((b) => b.p), t.gate.under, t.gate.ai, ...t.tester.flatMap((x) => [x.h, x.p]), t.credits, t.notices_header];
    check("testers' words: git holds the placeholder, once, in the third section, and no other square brackets anywhere (a real channel never goes in git)", testerShapeProblems(t).length === 0 && t.tester[2].p.split(REPORT_SLOT).length === 2 && everyString.join(' ').split('[').length === 2 && typeof t.draft === 'boolean', JSON.stringify(testerShapeProblems(t)));
    const norm = (x) => x.toLowerCase().split(/\s+/).join(' ');
    const page = norm(readFileSync(join(here, '..', 'docs', 'legal', 'tester-folder-notices.md'), 'utf8'));
    const missing = everyString.filter((x) => !page.includes(norm(x)));
    check("testers' words: every string is on Legal's page word for word (docs/legal/tester-folder-notices.md)", missing.length === 0, missing.join(' | '));
    // RL-376 (A-LEGAL-12): the one set of privacy words (docs/legal/privacy-words.md). The README's constants are its first three blocks; the testers' sections and the tester note carry the rest, word for word.
    {
      const nl = String.fromCharCode(10), cr = String.fromCharCode(13);
      const canon = readFileSync(join(here, '..', 'docs', 'legal', 'privacy-words.md'), 'utf8').split(cr).join('');
      const blockOf = (id) => { const m = new RegExp('\\*\\*' + id + '\\.[^' + nl + ']*' + nl + nl + '> ([^' + nl + ']+)' + nl).exec(canon); return m ? m[1] : null; };
      const pw = Object.fromEntries([1, 2, 3, 4, 5, 6].map((n) => [n, blockOf('PW-' + n)]));
      check("privacy words: PRIVACY, LOG_FILES and NETWORK are blocks PW-1, PW-2 and PW-3 of Legal's one set, word for word (docs/legal/privacy-words.md)", pw[1] === PRIVACY && pw[2] === LOG_FILES && pw[3] === NETWORK, JSON.stringify(Object.values(pw).map((x) => x && x.slice(0, 20))));
      check("privacy words: the testers' README sections carry PW-5 (who build, at its end) and PW-4 then PW-6 (what leaves, at its start and end), word for word", Boolean(pw[4] && pw[5] && pw[6]) && t.tester[0].p.endsWith(pw[5]) && t.tester[2].p.startsWith(pw[4]) && t.tester[2].p.endsWith(pw[6]));
      const note = readFileSync(join(here, '..', 'docs', 'legal', 'alpha-tester-note.md'), 'utf8').split(cr).join('');
      check('privacy words: the tester note carries PW-1, PW-2, PW-4, PW-5 and PW-6 word for word', [1, 2, 4, 5, 6].every((n) => pw[n] && note.includes(pw[n])));
    }
    const GOOD = 'the private test channel you were invited to with your key';
    check('report channel: a plain description passes', channelProblem(GOOD) === null);
    const NL = String.fromCharCode(10);
    const bad = [[null, /no report-channel line/], ['   ', /no report-channel line/], [REPORT_SLOT, /placeholder/], ['[the channel, later]', /placeholder/], ['the channel at https://example.org/x', /link/], ['our server discord.gg/abcdef', /link/], ['write to someone@example.invalid', /link|handle/], ['the channel of tester#1234', /handle/], ['two lines' + NL + 'of words here', /more than one line/], ['chat', /8 to 160/]];
    const wrong = bad.filter(([line, re]) => !re.test(channelProblem(line) || '')).map(([line]) => String(line));
    check('report channel: a missing line, a placeholder, a link, an invite, an address, a handle, two lines and a word too short are each refused and said why', wrong.length === 0, wrong.join(' | '));
    const cf = join(tmp, 'report-channel.txt');
    writeFileSync(cf, String.fromCharCode(0xfeff) + GOOD + String.fromCharCode(13, 10));
    check("report channel: the file's line is read (a byte order mark and a Windows line ending dropped); no file reads as none", readChannel(cf) === GOOD && readChannel(join(tmp, 'nope.txt')) === null);
    const filled = fillChannel({ ...t, draft: false }, GOOD);
    check('report channel: filled in once; the committed words are not changed by it', filled.tester[2].p.includes(': ' + GOOD + '.') && !filled.tester[2].p.includes(REPORT_SLOT) && t.tester[2].p.includes(REPORT_SLOT));
    const throwsWith = (fn, re) => { try { fn(); return false; } catch (e) { return re.test(e.message); } };
    check('report channel: the package words are refused with no line, with the placeholder, and when the file in git already holds a real channel', throwsWith(() => fillChannel(t, null), /refused: there is no report-channel line/) && throwsWith(() => fillChannel(t, REPORT_SLOT), /refused: .*placeholder/) && throwsWith(() => fillChannel(filled, GOOD), /git never holds a real channel/));
    const readme = readmeText('windows', filled, info);
    const at = ['BEFORE YOU PLAY: FLASHING EFFECTS', 'HOW THIS GAME WAS MADE', 'WHO THIS BUILD IS FOR', 'WHAT YOU MAY DO', 'PRIVACY', 'WHAT LEAVES YOUR COMPUTER', 'HOW TO RUN', 'CREDITS AND LICENSES'].map((h) => readme.indexOf(NL + h));
    check("testers' README: Legal's sections in Legal's order, with no placeholder left", at.every((v, i) => v > 0 && (i === 0 || v > at[i - 1])) && !readme.includes('[REPORT CHANNEL'), at.join());
    const T = (over = {}) => {
      const d = winLike('windows', { readme, notices: noticesText(lic, t.notices_header), extra: '"testers_package": true "testers": false "dev_keys": false', ...over });
      if (over.permission !== null) writeFileSync(join(d, PERMISSION_FILE), over.permission ?? permissionText(t));
      return V('windows', d, { testers: true, locked: true, noticeObject: { ...t, draft: false } });
    };
    check("testers' package: a whole one passes the check", T().length === 0, JSON.stringify(T()));
    check("testers' package: an added override.cfg or pack is refused too, with the whole package otherwise right (RL-320 (1))", has(T({ files: ['override.cfg'] }), /override\.cfg is in the package folder but not in its manifest/) && has(T({ files: ['orb-combat-ex.pck'] }), /orb-combat-ex\.pck is in the package folder/) && has(T({ files: ['mods/extra.pck'] }), /mods\/extra\.pck is in the package folder/));
    check("testers' words: a draft is refused by name before anything is built, and a final file is read (the refusal the builder makes before its slow steps)", (() => { try { activeNotice(here, TESTER_NOTICE); return t.draft === false; } catch (e) { return t.draft !== false && /still a draft/.test(e.message); } })());
    check("testers' package: developer keys on in the packed data are refused (RL-308)", has(T({ extra: '"testers_package": true "testers": false "dev_keys": true' }), /dev_keys true: the developer keys would be live/));
    check("testers' package: packed data with no dev_keys row at all is refused, not assumed off", has(T({ extra: '"testers_package": true "testers": false' }), /no ui\/data\/features\.json dev_keys/));
    {
      const own = winLike('windows', { extra: '"testers_package": false "testers": false "dev_keys": true' });
      check("Orb's own build may have the developer keys on: the check says nothing about them", !V('windows', own, { testers: false }).some((p) => /dev_keys/.test(p)), JSON.stringify(V('windows', own, { testers: false })));
    }
    check("testers' package: the placeholder left in README.txt is refused", has(T({ readme: readme.replace(GOOD, REPORT_SLOT) }), /still holds the report-channel placeholder/));
    check("testers' package: a link in the channel line is refused", has(T({ readme: readme.replace(GOOD, 'https://example.org/invite') }), /holds a link/));
    check("testers' package: a missing section, a changed section and a missing channel paragraph are found", has(T({ readme: readme.replace('WHAT YOU MAY DO', 'WHAT YOU CAN DO') }), /What you may do/) && has(T({ readme: readme.replace('named adult friend', 'friend') }), /Who this build is for/) && has(T({ readme: readme.replace('WHAT LEAVES YOUR COMPUTER', 'SENDING') }), /What leaves your computer/));
    check("testers' package: NOTICES.txt without the header paragraph is found", has(T({ notices: noticesText(lic) }), /header paragraph/));
    check("testers' package: the permission page missing or changed is found", has(T({ permission: null }), /WHAT-YOU-MAY-DO\.txt is missing/) && has(T({ permission: permissionText(t).replace('without asking Orb first', 'freely') }), /not Legal's permission page/));
    {
      const md = readFileSync(join(here, '..', 'docs', 'legal', 'permission-page.md'), 'utf8').split(String.fromCharCode(13)).join('');
      const from = md.indexOf('**What you may do with Orb Combat EX during the Alpha**'), to = md.indexOf(NL + '---', from);
      const page = md.slice(from, to).split('**').join('').split(NL).map((l) => l.trimEnd());
      while (page.length && !page[page.length - 1]) page.pop();
      check("the permission file is Legal's page, line for line, both ways (docs/legal/permission-page.md)", from >= 0 && to > from && JSON.stringify(t.permission) === JSON.stringify(page) && !t.permission.join(' ').includes('['), `${t.permission.length} lines against ${page.length}`);
      check("the permission file is titled as the game's line points to it, with no assurance word", t.permission[0].startsWith('What you may do with Orb Combat EX') && PERMISSION_FILE === 'WHAT-YOU-MAY-DO.txt' && NO_ASSURANCE.every((w) => !new RegExp(`(^|[^A-Za-z-])${w}($|[^A-Za-z-])`, 'i').test(permissionText(t))));
    }
    check("testers' package: a README with the owner's words instead is found", has(T({ readme: readmeText('windows', notice, info) }), /Who this build is for/));
    const out = join(tmp, 'text-testers');
    const bi = join(tmp, 'bi.json');
    writeFileSync(bi, JSON.stringify(info));
    const C = (...more) => spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'text', '--platform', 'windows', '--out', out, '--build-info', bi, '--testers', ...more], { encoding: 'utf8' });
    const r = C('--channel-file', join(tmp, 'no-channel.txt'));
    check('the command: text --testers is refused (a draft until Orb has seen the words; after that, no channel line) and writes nothing', r.status === 1 && (t.draft ? /still a draft/ : /no report-channel line/).test(r.stderr) && !existsSync(out), r.stderr);
    check('the command: text --testers takes neither --private nor --notice', C('--private').status === 1 && C('--notice', 'site-interim-owner.json').status === 1 && !existsSync(out));
  }

  // the friend's online copy (Legal RL-425, RL-426): the testers' words with the online blocks, and no music in the pack
  {
    const t = JSON.parse(readFileSync(join(here, TESTER_NOTICE), 'utf8'));
    const nl = String.fromCharCode(10), cr = String.fromCharCode(13);
    const canon = readFileSync(join(here, '..', 'docs', 'legal', 'privacy-words.md'), 'utf8').split(cr).join('');
    const blockOf = (id) => { const m = new RegExp('\\*\\*' + id + '\\.[^' + nl + ']*' + nl + nl + '> ([^' + nl + ']+)' + nl).exec(canon); return m ? m[1] : null; };
    check("friend: the blocks the code holds are Legal's, word for word (PW-4, 5, 7, 7M, 7L, 8, 9; docs/legal/privacy-words.md)", [['PW-4', PW4], ['PW-5', PW5], ['PW-7', PW7], ['PW-7M', PW7M], ['PW-7L', PW7L], ['PW-8', PW8], ['PW-9', PW9]].every(([id, s]) => blockOf(id) === s));
    const filled = fillChannel({ ...t, draft: false }, 'the private test channel you were invited to');
    const macWords = friendNotice(filled, 'macos'), winWords = friendNotice(filled, 'windows');
    const mr = readmeText('macos', macWords, info), wr = readmeText('windows', winWords, info);
    check('friend: a Mac README carries PW-7M then the log files as PRIVACY, PW-8 and PW-9, the Mac report key and the Open Anyway steps, and no line that is untrue online', mr.includes(['PRIVACY', PW7M, LOG_FILES].join(nl)) && mr.includes(PW8) && mr.includes(PW9) && mr.includes('(fn + F9 on a Mac keyboard)') && /Open Anyway/.test(mr) && ![PRIVACY, PW4, PW5].some((s) => mr.includes(s)));
    check("friend: a Windows README carries PW-7 and keeps the report key; the testers' own words are not changed", wr.includes(['PRIVACY', PW7, LOG_FILES].join(nl)) && wr.includes('(F9 on a keyboard)') && !wr.includes(PW7M) && t.tester[0].p.endsWith(PW5) && t.tester[2].p.startsWith(PW4));
    check('friend: words whose block has moved or changed are refused, not half swapped', (() => { try { friendNotice({ ...filled, tester: [{ ...filled.tester[0], p: 'other words' }, filled.tester[1], filled.tester[2]] }, 'macos'); return false; } catch (e) { return /PW-5/.test(e.message); } })());
    // Legal's page (docs/legal/friend-readme-words.md, RL-430 and RL-443): the code's pairs and lines are the page's, word for word
    {
      const page = readFileSync(join(here, '..', 'docs', 'legal', 'friend-readme-words.md'), 'utf8').split(cr).join('');
      const a = page.indexOf('## A. A Windows copy'), b = page.indexOf('## B. A Mac copy');
      const rows = (txt) => txt.split(nl).filter((l) => /^\| `/.test(l)).map((l) => { const m = /^\| `(.*)` \| `(.*)` \|$/.exec(l); return m ? [m[1], m[2]] : null; });
      const partA = page.slice(a, b), partB = page.slice(b);
      const codeBlocks = (txt) => [...txt.matchAll(new RegExp('```' + nl + '([^`]*)```', 'g'))].map((m) => m[1].split(nl).filter((l) => l !== ''));
      const want = (mac) => FRIEND_PAIRS.map((x) => [x.find, typeof x.to === 'function' ? x.to(mac) : x.to]);
      const same = (x, y) => JSON.stringify(x) === JSON.stringify(y);
      const pageA = rows(partA), pageB = rows(partB);
      check("friend: the Windows pairs are Legal's page word for word (RL-443 part A: seven in the README and permission page, in order)", pageA.every((r) => r) && same(pageA, want(false)), JSON.stringify(pageA.length));
      check("friend: the Mac pairs are Legal's page word for word (RL-430, part B), with step 1 of the Mac run steps", pageB.every((r) => r) && same(pageB.slice(0, FRIEND_PAIRS.length), want(true)) && same(pageB[FRIEND_PAIRS.length], FRIEND_MAC_STEP1) && pageB.length === FRIEND_PAIRS.length + 1, JSON.stringify(pageB.length));
      check("friend: the Windows run-step lines and the Mac's one line are Legal's page word for word", same(codeBlocks(partA)[0], FRIEND_WIN_LINES) && same(codeBlocks(partB)[0], [FRIEND_MAC_ASK]), JSON.stringify(codeBlocks(partA)[0]?.length));
    }
    check("friend: a Windows README keeps the SmartScreen steps and the six friend-only lines straight after the warning, and says nothing of a key or a Steam Deck", (() => { const l = wr.split(nl), i = l.findIndex((x) => x.includes(WINDOWS_WARN)); return FRIEND_WIN_LINES.every((x, k) => l[i + 1 + k] === x) && /More info/.test(wr) && /Run anyway/.test(wr) && !/Steam Deck|your key|came with your key/.test(wr) && /your own computer, not one from work or school/.test(wr) && /A portfolio or a talk counts as public/.test(wr); })());
    check("friend: a Mac README says Mac, takes step 1 and the Ask Orb line, and none of the Windows lines", (() => { const l = mr.split(nl), i = l.findIndex((x) => x.includes(XATTR_LEAD)); return l[i + 1] === FRIEND_MAC_ASK && mr.includes(FRIEND_MAC_STEP1[1]) && !mr.includes(FRIEND_MAC_STEP1[0]) && /your own Mac, not one from work or school/.test(mr) && !FRIEND_WIN_LINES.some((x) => mr.includes(x)) && !/Steam Deck|your key/.test(mr); })());
    check("friend: the permission page is the friend's: the computer or the Mac, a link not a key, and the testers' own page is not changed", (() => { const w = permissionText(winWords), m = permissionText(macWords); return w.includes('- play the build on your own computer;') && m.includes('- play the build on your own Mac;') && [w, m].every((p) => p.includes('your download link') && p.includes('Tell Orb through your private report channel.') && !/Steam Deck|key/.test(p)) && permissionText(t).includes('Steam Deck'); })());
    check("friend: the same words in a testers' package are the testers' own (runLines without a friend is the plain steps)", runLines('windows', null).length + FRIEND_WIN_LINES.length === runLines('windows', {}).length && runLines('macos', null).length + 1 === runLines('macos', {}).length);
    check('friend: a Mac run step that has moved is refused, not half changed', (() => { try { friendNotice({ ...filled, tester: [filled.tester[0], { ...filled.tester[1], p: 'other words' }, filled.tester[2]] }, 'windows'); return false; } catch (e) { return /exactly once/.test(e.message); } })());
    for (const [p, w] of [['windows', winWords], ['macos', macWords], ['linux', friendNotice(filled, 'linux')]]) {
      const d = mkdtempSync(join(tmpdir(), 'note-'));
      const says = () => verifyDir(p, d, { notice: w, friend: true }).filter((x) => x.includes('NOTE.txt'));
      check(`${p}: a friend package without the note is found`, says().some((x) => x.includes('missing')), '');
      const src = readFileSync(new URL(`../${noteSource(p)}`, import.meta.url), 'utf8');
      writeFileSync(join(d, 'NOTE.txt'), noteText(src));
      check(`${p}: the note as packed passes, with the part for Orb left out`, says().length === 0 && !noteText(src).includes('For Orb'), JSON.stringify(says()));
      writeFileSync(join(d, 'README.txt'), 'no pointer');
      check(`${p}: a friend README that does not point to the note is found`, says().some((x) => x.includes('does not point')), '');
      check(`${p}: the friend README as written points to the note`, readmeText(p, w, info).includes(NOTE_LINE), '');
      rmSync(join(d, 'README.txt'));
      writeFileSync(join(d, 'NOTE.txt'), src);
      check(`${p}: the whole note file, Orb's questions included, is refused`, says().some((x) => x.includes('word for word')), '');
      rmSync(d, { recursive: true, force: true });
    }
    // the Linux copy's words (Legal RL-453, RL-457; docs/legal/friend-readme-words-linux.md and PW-7L in docs/legal/privacy-words.md): the code holds Legal's, word for word
    {
      const lx = friendNotice(filled, 'linux'), lr = readmeText('linux', lx, info), lp = permissionText(lx);
      const legal = readFileSync(join(here, '..', 'docs', 'legal', 'friend-readme-words-linux.md'), 'utf8').split(cr).join('');
      const code = legal.slice(legal.indexOf('### README, "HOW TO RUN (Linux')), blk = new RegExp('```' + nl + '([^`]*)```').exec(code), pageLines = blk ? blk[1].split(nl).filter((l) => l !== '') : [];
      const steam = /^\| `(  On a Steam Deck[^`]*)` \|/m.exec(code);
      check("friend: PW-7L is Legal's word for word (docs/legal/privacy-words.md), is PW-7 with its last sentence replaced, and names no Windows or firewall prompt", blockOf('PW-7L') === PW7L && PW7L.startsWith(PW7.slice(0, PW7.indexOf(' If Windows asks'))) && !/Windows|Mac/.test(PW7L) && /Linux does not ask about the firewall/.test(PW7L));
      check("friend: the Linux run steps are Legal's page word for word: the Steam Deck line they replace, and the lines that take its place", !!steam && steam[1] === FRIEND_LINUX_STEAM_DECK && pageLines.length === FRIEND_LINUX_LINES.length && pageLines.every((l, i) => l === FRIEND_LINUX_LINES[i]), String(pageLines.length));
      check("friend: a Linux README says computer (no Steam Deck, no key, no Windows or Mac line), carries PW-7L then the log files, and the steam-run-free line with no ask-Orb step and no file shipped", lr.includes(['PRIVACY', PW7L, LOG_FILES].join(nl)) && FRIEND_LINUX_LINES.every((l) => lr.includes(l)) && !lr.includes(FRIEND_LINUX_STEAM_DECK) && !/Steam Deck|your key|came with your key/.test(lr) && /your own computer, not one from work or school/.test(lr) && lr.indexOf('nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64') > 0 && lr.indexOf('nix run nixpkgs#steam-run-free -- ./orb-combat-ex.x86_64') < lr.indexOf('nix-shell -p steam-run-free --run "steam-run ./orb-combat-ex.x86_64"') && lr.includes('Or, without flakes, run:') && /from your own flake registry/.test(lr) && /MESA-LOADER or libGL error/.test(lr) && !/Ask Orb before you use/.test(lr) && !lr.includes(PW7) && !lr.includes(PW7M) && !FRIEND_WIN_LINES.some((x) => lr.includes(x)) && !lr.includes(FRIEND_MAC_ASK) && !/shell\.nix/.test(lr));
      check("friend: the Linux README says there is no home-network mode, and does not tell the friend to open a port or change a firewall (RL-455)", lr.includes('This copy has no home-network (LAN) mode: use Play online.') && !/(allow|open)[^.]*UDP|47100|47101|allowedUDPPorts|firewall-cmd/.test(lr) && /Do not open ports or change your firewall or router/.test(lr));
      check("friend: the Linux permission page is the friend's (computer, a link not a key), the report key stays F9, a testers' Linux README keeps its Steam Deck line, and the testers' words are not changed", lp.includes('- play the build on your own computer;') && !/Steam Deck|key/.test(lp) && lr.includes('(F9 on a keyboard)') && readmeText('linux', filled, info).includes(FRIEND_LINUX_STEAM_DECK) && runLines('linux', null).includes(FRIEND_LINUX_STEAM_DECK));
      const d = winLike('linux', { readme: lr, notices: noticesText(lic, t.notices_header, WEBRTC_NOTICE), extra: '"testers_package": true "testers": false "dev_keys": false' });
      writeFileSync(join(d, PERMISSION_FILE), lp);
      const vl = V('linux', d, { testers: true, friend: true, locked: true, noticeObject: { ...t, draft: false } });
      check("friend: a whole Linux friend's package passes the check, and its README without one of Legal's run lines is refused", vl.length === 0 && has((() => { const d2 = winLike('linux', { readme: lr.replace(FRIEND_LINUX_LINES[2] + nl, ''), notices: noticesText(lic, t.notices_header, WEBRTC_NOTICE), extra: '"testers_package": true "testers": false "dev_keys": false' }); writeFileSync(join(d2, PERMISSION_FILE), lp); return V('linux', d2, { testers: true, friend: true, locked: true, noticeObject: { ...t, draft: false } }); })(), /friend's run steps/), JSON.stringify(vl).slice(0, 300));
    }
    const T = (over = {}, o = {}) => {
      const d = winLike('windows', { readme: wr, notices: noticesText(lic, t.notices_header, WEBRTC_NOTICE), extra: '"testers_package": true "testers": false "dev_keys": false', ...over });
      writeFileSync(join(d, PERMISSION_FILE), permissionText(over.permission || winWords));
      return V('windows', d, { testers: true, friend: true, locked: true, noticeObject: { ...t, draft: false }, ...o });
    };
    check("friend: a whole friend's package passes the check", T().length === 0, JSON.stringify(T()));
    check("friend: a package whose permission page is the testers' own, or whose README lacks one friend line, is refused", (() => { const p = T({ permission: t }), l = T({ readme: wr.replace(FRIEND_WIN_LINES[2] + nl, '') }); return has(p, /permission page word for word/) && has(l, /friend's run steps/); })());
    check("friend: the testers' README in the friend's package is found, and the friend's README in a testers' package", has(T({ readme: readmeText('windows', filled, info) }), /online copy's PRIVACY section/) && has(T({}, { friend: false }), /PRIVACY section word for word/));
    check('friend: a music file in the pack is refused, under either folder or as the imported copy of a cue', ['audio/music/placeholder/fight.wav', 'audio/music/tracks/menu.ogg', '.godot/imported/fight_intense.wav-0123456789abcdef.sample'].every((f) => has(T({ packed: [f] }), /ships no music/)) && !has(T({ packed: ['audio/sfx/hit.wav', '.godot/imported/hit_end.wav-0123.sample'] }), /music/));
    check("friend: the add-on's block is Legal's page word for word, and a NOTICES.txt without it is refused", (() => { const p = readFileSync(join(here, '..', 'docs', 'legal', 'webrtc-notices.md'), 'utf8').split(cr).join(''); const a = p.indexOf('## The block for NOTICES.txt'); const want = p.slice(a, p.indexOf(nl + '## ', a + 5)).split(nl).filter((l) => l.startsWith('>')).map((l) => l.replace(/^> ?/, '').split('**').join('')).join(nl).trim(); return want === WEBRTC_NOTICE && has(T({ notices: noticesText(lic, t.notices_header) }), /add-on's block/); })());
    check("friend: the command takes --friend only with --testers", spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'text', '--platform', 'macos', '--out', join(tmp, 'friend-text'), '--build-info', join(tmp, 'bi.json'), '--friend'], { encoding: 'utf8' }).status === 1 && !existsSync(join(tmp, 'friend-text')));
  }

  // the friend's online copy with net/ and the add-on in it (docs/tools/friend-online-step.md, changes 3, 4 and 6)
  {
    const t = JSON.parse(readFileSync(join(here, TESTER_NOTICE), 'utf8'));
    const filled = fillChannel({ ...t, draft: false }, 'the private test channel you were invited to');
    const texts = readFileSync(join(here, 'webrtc-licenses.txt'), 'utf8').split('\r').join('');
    const full = [WEBRTC_NOTICE, `${WEBRTC_MARK}\n\n${texts}`].join('\n\n');
    const data = `res://net/lan_link.gd "testers_package": true "testers": false "dev_keys": false "online_play": true "lan_play": false ${LICENCE_POINTER}`;
    const paths = ['net/lan_link.gd.remap', 'net/lan_link.gdc', 'addons/webrtc_native/webrtc_native.gdextension'];
    const words = Object.fromEntries(['windows', 'linux', 'macos'].map((p) => [p, friendNotice(filled, p)]));
    const build = (p, o = {}) => {
      const over = { readme: o.readme ?? readmeText(p, words[p], info), notices: o.notices ?? noticesText(lic, t.notices_header, full), extra: o.extra ?? data, packed: o.paths ?? paths };
      const d = p === 'macos' ? mac(over) : winLike(p, over);
      writeFileSync(join(d, PERMISSION_FILE), permissionText(words[p]));
      if (o.lib !== false) { mkdirSync(join(d, ADDON_LIBS[p], '..'), { recursive: true }); writeFileSync(join(d, ADDON_LIBS[p]), 'x'); }
      return d;
    };
    const F = (p, o = {}, as = {}) => V(p, build(p, o), { testers: true, friend: true, online: true, locked: true, noticeObject: { ...t, draft: false }, ...as });
    check('friend online: the libraries are the ones tools/webrtc.mjs unpacks as each platform\'s release library', wanted(['windows'], 'win32').includes(`lib/${ADDON_DLL}`) && wanted(['linux'], 'linux').includes(`lib/${ADDON_SO}`) && wanted(['macos'], 'darwin').includes(`lib/${ADDON_FRAMEWORK}/${ADDON_DYLIB}`));
    for (const p of ['windows', 'linux', 'macos']) {
      check(`friend online ${p}: a whole package with net/ and the add-on passes`, F(p).length === 0, JSON.stringify(F(p)));
      check(`friend online ${p}: the library left out is refused`, has(F(p, { lib: false }), /the online add-on did not go in/) && has(F(p, { lib: false }), /online_play true and no online add-on/));
      check(`friend online ${p}: a pack without net/lan_link.gd, or with anything under net/tools/, is refused`, has(F(p, { paths: ['addons/webrtc_native/webrtc_native.gdextension'] }), /net\/lan_link\.gd is not in the pack/) && has(F(p, { paths: [...paths, 'net/tools/trial.gdc'] }), /under net\/tools\/ are in the pack/));
      check(`friend online ${p}: lan_play on, or the home-network paragraph in the README, is refused`, has(F(p, { extra: data.replace('"lan_play": false', '"lan_play": true') }), /no home-network mode/) && has(F(p, { readme: readmeText(p, words[p], info).replace(LOG_FILES, `${LOG_FILES}\n${NETWORK}`) }), /home-network paragraph/));
      check(`friend online ${p}: without the add-on's license texts in full, or without the licenses page's line, is refused`, has(F(p, { notices: noticesText(lic, t.notices_header, WEBRTC_NOTICE) }), /full license texts/) && has(F(p, { extra: data.replace(LICENCE_POINTER, '') }), /licenses page does not point/));
      check(`friend online ${p}: the same folder checked as a friend's copy that is not online is still refused, for net/ and for the add-on`, has(F(p, {}, { online: false }), /scripts from res:\/\/net\//) && has(F(p, {}, { online: false }), /online add-on goes only into/) && has(F(p, {}, { online: false }), /not in its manifest|not part of it/));
      check(`friend online ${p}: it is the testers' words and never ORB-PRIVATE, or it is refused`, [{ testers: false }, { testers: undefined }, { private: true }, { friend: false }].every((as) => has(F(p, {}, as), /may be checked as an online build/)));
    }
    check('friend online: the net/ rule by itself', netPackProblems(['res://net/lan_link.gdc']).length === 0 && netPackProblems(['res://net/lan_link.gd']).length === 0 && netPackProblems(['res://ui/menu.gd']).length === 1 && netPackProblems([]).length === 1 && netPackProblems(['net/lan_link.gd', 'net/tools/x.gd']).length === 1);
  }

  // the command, end to end on a synthetic package
  {
    const d = winLike('windows');
    const ok = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'verify', '--platform', 'windows', '--dir', d, '--locked'], { encoding: 'utf8' });
    check('the command: a synthetic package below the real size floor exits 1 and says why (the floor is the real one)', ok.status === 1 && /smaller than any template/.test(ok.stderr), ok.stderr);
    const out = join(tmp, 'text-out');
    const w = spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'text', '--platform', 'macos', '--out', out, '--build-info', join(d, 'build_info.json')], { encoding: 'utf8' });
    check('the command: text writes README.txt, NOTICES.txt and build_info.json', w.status === 0 && /Open Anyway/.test(readFileSync(join(out, 'README.txt'), 'utf8')) && readFileSync(join(out, 'NOTICES.txt'), 'utf8').length > 50000 && JSON.parse(readFileSync(join(out, 'build_info.json'), 'utf8')).commit === 'abc1234', w.stderr);
    check('the command: text without a platform is a usage error (exit 2)', spawnSync(process.execPath, [join(here, 'desktop-package.mjs'), 'text', '--out', out], { encoding: 'utf8' }).status === 2);
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
console.log(failed ? `desktop package self-test FAILED: ${failed} of ${ran}` : `desktop package self-test ok: ${ran} checks`);
process.exit(failed ? 1 : 0);

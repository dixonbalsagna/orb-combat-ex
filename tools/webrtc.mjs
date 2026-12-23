#!/usr/bin/env node
// The online add-on (webrtc-native), fetched at build time and never committed (Tools, 2026-12-20; the EP's brief; Legal RL-428 and RL-436, docs/legal/webrtc-notices.md; Netcode's plan,
// docs/net/plans/online-webrtc.md). The one zip Orb approved: its address, size and sha256 are pinned here and checked BEFORE anything is read out of it; a mismatch stops the build.
//   node tools/webrtc.mjs unpack <tree> --targets windows,macos,linux [--zip <file>]   fetch (or read <file>, checked the same way) and unpack into <tree>/addons/webrtc_native/
//   node tools/webrtc.mjs --self-test                                                  no network and no real zip
// What is unpacked, and nothing else: each target's RELEASE library (what ships), this machine's DEBUG library (the editor that imports and exports loads it; it never ships), the .gdextension, the
// seven licence files, and godot-cpp's licence from tools/webrtc-licenses.txt (the zip has none). So any copy of that folder holds every licence with the libraries.
// It refuses to unpack into this repository on a PC (CI's own checkout is allowed): the libraries are never committed, and no export of the repository may pick them up.
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, isAbsolute, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { deflateRawSync, inflateRawSync } from 'node:zlib';

export const ZIP = {
  url: 'https://github.com/godotengine/webrtc-native/releases/download/1.2.2-stable/godot-extension-webrtc_native.zip',
  size: 37011928,
  sha256: '98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5',
};
export const ADDON_DIR = 'addons/webrtc_native';
export const TEXTS_FILE = 'tools/webrtc-licenses.txt';
// The licence texts, by their section in TEXTS_FILE: the sha256 of each (line ends as LF, no blank lines at the end). Seven are the zip's own LICENSE.<id>; godot-cpp's is its LICENSE.md at
// commit 507ed9d840c01a3c5b2a39af8bb4000bfac30bf5 (RL-436).
export const LICENCES = {
  'webrtc-native': 'ffeb2f40338a17ee2bcaccd4f7740359603f655c49b8464c06ab96fbfc88c855',
  'godot-cpp': '0f89ada13becc52c1d4c6caebb1b98e8f4081ebccb5db3bfedc8780fd20e840c',
  libdatachannel: 'c76f740d1521b9bed9ca7a04ad526c310493c62621b1341d623b431736533b30',
  libjuice: 'c76f740d1521b9bed9ca7a04ad526c310493c62621b1341d623b431736533b30',
  mbedtls: '8ee62f86a8219b7e1ba2f17f114742966b14040c36f6f9e4af33b6d80d51a01f',
  libsrtp: '6924cc5d3b8a07ae4940bd670393c31466756981593162ec01788ca594df5759',
  usrsctp: '580d3669d4c593f3e62c77c8772a6f6ad55ee12d66c89555bbeb47b349c6d7fd',
  plog: 'edea94f1db7f0e712e4e12e2985334ade37d27ca13e34225898244055b152d29',
};
const NOT_IN_ZIP = ['godot-cpp'];
const lib = (os, kind) => {
  if (os === 'macos') {
    const f = `lib/libwebrtc_native.macos.template_${kind}.universal.framework`;
    return [`${f}/libwebrtc_native.macos.template_${kind}.universal.dylib`, `${f}/Resources/Info.plist`];
  }
  return [`lib/libwebrtc_native.${os}.template_${kind}.x86_64.${os === 'windows' ? 'dll' : 'so'}`];
};
const HOSTS = { win32: 'windows', darwin: 'macos', linux: 'linux' };

/** The files of the zip a build needs, relative to ADDON_DIR. Pure; throws on a target or a host it does not know. */
export function wanted(targets, host) {
  const bad = targets.filter((t) => !Object.values(HOSTS).includes(t));
  if (!targets.length || bad.length) throw new Error(`targets are windows, macos and linux${bad.length ? ` (not ${bad.join(', ')})` : ''}`);
  if (!HOSTS[host]) throw new Error(`no debug library of the add-on for this machine (${host})`);
  const zipLicences = Object.keys(LICENCES).filter((id) => !NOT_IN_ZIP.includes(id)).map((id) => `LICENSE.${id}`);
  return [...new Set(['webrtc_native.gdextension', ...zipLicences, ...targets.flatMap((t) => lib(t, 'release')), ...lib(HOSTS[host], 'debug')])];
}

const sha256 = (b) => createHash('sha256').update(b).digest('hex');
/** A licence text as it is compared and written: LF line ends, no blank lines at the end. */
export const plain = (b) => String(b).split('\r').join('').replace(/\n+$/, '');

/** Why these bytes are not the pinned zip ([] when they are). Pure. */
export function zipProblems(buf, pin = ZIP) {
  if (buf.length !== pin.size) return [`the add-on's zip is ${buf.length} bytes, not the pinned ${pin.size}`];
  const got = sha256(buf);
  return got === pin.sha256 ? [] : [`the add-on's zip has sha256 ${got}, not the pinned ${pin.sha256}`];
}

/** The licence sections of TEXTS_FILE's text: { id: body }. Pure. */
export function sections(text) {
  const out = {};
  let id = null, body = [];
  const close = () => { if (id) out[id] = plain(body.join('\n').replace(/^\n+/, '')); };
  for (const line of String(text).split('\r').join('').split('\n')) {
    const m = /^==== ([a-z0-9-]+): .* ====$/.exec(line);
    if (m) { close(); id = m[1]; body = []; } else body.push(line);
  }
  close();
  return out;
}

/** What is wrong with TEXTS_FILE's text: a component with no section or a changed one, or a section for nothing. [] when it is right. Pure. */
export function textsProblems(text, pins = LICENCES) {
  const got = sections(text);
  const out = [];
  for (const [id, want] of Object.entries(pins)) {
    if (!(id in got)) out.push(`${TEXTS_FILE} has no section for ${id}`);
    else if (sha256(got[id]) !== want) out.push(`${TEXTS_FILE}: the text for ${id} is not the pinned one, word for word`);
  }
  for (const id of Object.keys(got)) if (!(id in pins)) out.push(`${TEXTS_FILE} has a section for ${id}, which is not a component of the add-on`);
  return out;
}

/** The entries of a zip, from its central directory: Map name → { method, csize, size, at }. Throws on a file that is not a plain zip. Pure. */
export function readZip(buf) {
  let end = -1;
  for (let i = buf.length - 22; i >= Math.max(0, buf.length - 22 - 65535); i--) if (buf.readUInt32LE(i) === 0x06054b50) { end = i; break; }
  if (end < 0) throw new Error('not a zip: no end record');
  const count = buf.readUInt16LE(end + 10);
  let p = buf.readUInt32LE(end + 16);
  const out = new Map();
  for (let n = 0; n < count; n++) {
    if (buf.readUInt32LE(p) !== 0x02014b50) throw new Error('not a zip: a broken central directory');
    const method = buf.readUInt16LE(p + 10), csize = buf.readUInt32LE(p + 20), size = buf.readUInt32LE(p + 24), nameLen = buf.readUInt16LE(p + 28);
    out.set(buf.toString('utf8', p + 46, p + 46 + nameLen), { method, csize, size, at: buf.readUInt32LE(p + 42) });
    p += 46 + nameLen + buf.readUInt16LE(p + 30) + buf.readUInt16LE(p + 32);
  }
  return out;
}

function entryBytes(buf, entry, name) {
  if (buf.readUInt32LE(entry.at) !== 0x04034b50) throw new Error(`not a zip: ${name} has no local header`);
  const start = entry.at + 30 + buf.readUInt16LE(entry.at + 26) + buf.readUInt16LE(entry.at + 28);
  const raw = buf.subarray(start, start + entry.csize);
  if (entry.method !== 0 && entry.method !== 8) throw new Error(`${name}: an unknown compression`);
  const out = entry.method === 8 ? inflateRawSync(raw, { maxOutputLength: Math.max(entry.size, 1) }) : raw;
  if (out.length !== entry.size) throw new Error(`${name}: ${out.length} bytes, the zip says ${entry.size}`);
  return out;
}

/** The named files (below ADDON_DIR) out of the zip's bytes, all read and checked before any is written. `texts` is TEXTS_FILE's text. Returns { name: Buffer }. Pure. */
export function extract(buf, names, texts, pins = LICENCES) {
  const bad = textsProblems(texts, pins);
  if (bad.length) throw new Error(bad.join('; '));
  const entries = readZip(buf), have = sections(texts), out = {};
  for (const name of names) {
    const entry = entries.get(`${ADDON_DIR}/${name}`);
    if (!entry) throw new Error(`the zip holds no ${ADDON_DIR}/${name}`);
    out[name] = entryBytes(buf, entry, name);
    const id = name.startsWith('LICENSE.') ? name.slice('LICENSE.'.length) : null;
    if (id && plain(out[name]) !== have[id]) throw new Error(`${name} in the zip is not the text ${TEXTS_FILE} holds for ${id}`);
  }
  for (const id of NOT_IN_ZIP) if (id in pins) out[`LICENSE.${id}`] = Buffer.from(`${have[id]}\n`);
  return out;
}

/** Why <tree> may not be unpacked into, or null. Pure. */
export function treeRefusal(tree, repo, env) {
  const rel = relative(resolve(repo), resolve(tree));
  const inside = rel === '' || (!rel.startsWith('..') && !isAbsolute(rel));
  return inside && env.GITHUB_ACTIONS !== 'true' ? 'refusing to put the add-on into this repository on a PC; point it at a scratch copy' : null;
}

/** The bytes at the pin's URL, at most the pinned length. */
async function download(pin, fetchImpl) {
  const res = await fetchImpl(pin.url, { redirect: 'follow', signal: AbortSignal.timeout(300000) });
  if (!res.ok) throw new Error(`the add-on's download failed: HTTP ${res.status}`);
  const parts = [];
  let n = 0;
  for await (const chunk of res.body) {
    n += chunk.length;
    if (n > pin.size) throw new Error(`the add-on's download is longer than the pinned ${pin.size} bytes: stopped`);
    parts.push(chunk);
  }
  return Buffer.concat(parts);
}

/** The pinned zip's bytes: from `file` when given, else downloaded; checked either way. Throws, keeping nothing, on any mismatch. A download that fails or comes short is tried `tries` times in all
 *  (2026-12-22: one 502 from GitHub lost a whole run); what arrives is checked against the pin as before. */
export async function zipBytes({ file = null, pin = ZIP, fetchImpl = fetch, tries = 5, waitMs = fetchImpl === fetch ? 5000 : 0 } = {}) {
  let buf;
  if (file) {
    if (statSync(file).size !== pin.size) throw new Error(`${file} is not the pinned size (${pin.size} bytes)`);
    buf = readFileSync(file);
  } else {
    for (let i = 1; ; i++) {
      try {
        buf = await download(pin, fetchImpl);
        if (buf.length >= pin.size || i >= tries) break;
      } catch (e) {
        if (i >= tries) throw e;
      }
      await new Promise((done) => setTimeout(done, waitMs));
    }
  }
  const bad = zipProblems(buf, pin);
  if (bad.length) throw new Error(bad.join('; '));
  return buf;
}

/** Fetch, check and unpack into <tree>. The licence texts are the TREE's own (the commit being built). Returns the names written. */
export async function addonInto(tree, { targets, host = process.platform, zip = null, repo, env = process.env, fetchImpl = fetch, pin = ZIP, pins = LICENCES } = {}) {
  const refused = treeRefusal(tree, repo ?? resolve(dirname(fileURLToPath(import.meta.url)), '..'), env);
  if (refused) throw new Error(refused);
  const names = wanted(targets, host);
  const textsFile = join(tree, TEXTS_FILE);
  if (!existsSync(textsFile)) throw new Error(`the tree has no ${TEXTS_FILE}: the libraries do not travel without their licences`);
  const files = extract(await zipBytes({ file: zip, pin, fetchImpl }), names, readFileSync(textsFile, 'utf8'), pins);
  for (const [name, bytes] of Object.entries(files)) {
    const to = join(tree, ADDON_DIR, name);
    mkdirSync(dirname(to), { recursive: true });
    writeFileSync(to, bytes);
  }
  return Object.keys(files).sort();
}

// -- the self-test: a small zip made here, no network --
function makeZip(files) {
  const locals = [], central = [];
  let at = 0;
  for (const [name, text, method] of files) {
    const data = Buffer.from(text), n = Buffer.from(name), packed = method === 8 ? deflateRawSync(data) : data;
    const local = Buffer.alloc(30), entry = Buffer.alloc(46);
    local.writeUInt32LE(0x04034b50, 0); local.writeUInt16LE(method, 8); local.writeUInt32LE(packed.length, 18); local.writeUInt32LE(data.length, 22); local.writeUInt16LE(n.length, 26);
    entry.writeUInt32LE(0x02014b50, 0); entry.writeUInt16LE(method, 10); entry.writeUInt32LE(packed.length, 20); entry.writeUInt32LE(data.length, 24); entry.writeUInt16LE(n.length, 28); entry.writeUInt32LE(at, 42);
    locals.push(local, n, packed); central.push(entry, n);
    at += 30 + n.length + packed.length;
  }
  const dir = Buffer.concat(central), end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(files.length, 10); end.writeUInt32LE(dir.length, 12); end.writeUInt32LE(at, 16);
  return Buffer.concat([...locals, dir, end]);
}

async function selfTest() {
  const { mkdtempSync, readdirSync, rmSync } = await import('node:fs');
  const { tmpdir } = await import('node:os');
  let n = 0, fails = 0;
  const ok = (c, what) => { n++; if (!c) { fails++; console.log(`FAIL  ${what}`); } };
  const throws = async (fn, re, what) => { try { await fn(); ok(false, what); } catch (e) { ok(re.test(e.message), `${what} (${e.message})`); } };
  const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');

  const real = readFileSync(join(repo, TEXTS_FILE), 'utf8');
  ok(textsProblems(real).length === 0, `the committed ${TEXTS_FILE} holds all eight licences word for word`);
  ok(sections(real)['godot-cpp'].includes('Copyright (c) 2017-present Godot Engine contributors'), 'godot-cpp\'s copyright line is Legal\'s');
  ok(textsProblems(real.split('\n').join('\r\n')).length === 0, 'a checkout with CRLF line ends is the same text');
  ok(textsProblems(real.replace('Sergey Podobry', 'Sergey P')).some((p) => p.includes('plog')), 'a changed word is found');
  ok(textsProblems(real.split('==== plog')[0]).some((p) => p.includes('no section for plog')), 'a missing section is found');
  ok(textsProblems(`${real}\n==== other: x ====\n\ny\n`).some((p) => p.includes('other')), 'a section for nothing is found');

  ok(wanted(['windows'], 'win32').filter((f) => f.startsWith('lib/')).join() === 'lib/libwebrtc_native.windows.template_release.x86_64.dll,lib/libwebrtc_native.windows.template_debug.x86_64.dll', 'a Windows build takes the release and this PC\'s debug library');
  ok(wanted(['macos'], 'win32').filter((f) => f.startsWith('lib/')).length === 3, 'a Mac build made on Windows takes the Mac framework and the Windows debug library');
  ok(wanted(['linux'], 'linux').filter((f) => f.startsWith('lib/')).length === 2, 'CI takes the two Linux libraries');
  ok(wanted(['linux'], 'linux').filter((f) => f.startsWith('LICENSE.')).length === 7, 'the zip\'s seven licence files are always taken');
  ok(!wanted(['windows', 'macos', 'linux'], 'win32').some((f) => /android|ios|arm32|x86_32/.test(f)), 'nothing for a platform we do not build');
  await throws(async () => wanted(['web'], 'linux'), /targets are/, 'an unknown target is refused');
  await throws(async () => wanted([], 'linux'), /targets are/, 'no target is refused');

  // a small zip with the same names: its own pins
  const names = wanted(['linux'], 'linux');
  const body = (name) => (name.startsWith('LICENSE.') ? `text of ${name}\nsecond line\n` : `bytes of ${name}`.repeat(20));
  const zip = makeZip([...names.map((f, i) => [`${ADDON_DIR}/${f}`, body(f), i % 2 ? 8 : 0]), [`${ADDON_DIR}/lib/not-wanted.so`, 'x', 0], ['../outside.txt', 'x', 0]]);
  const pin = { url: 'test:zip', size: zip.length, sha256: sha256(zip) };
  const ids = [...Object.keys(LICENCES)];
  const textOf = (id) => (id === 'godot-cpp' ? 'cpp licence' : plain(body(`LICENSE.${id}`)));
  const texts = ids.map((id) => `==== ${id}: t ====\n\n${textOf(id)}\n`).join('\n');
  const pins = Object.fromEntries(ids.map((id) => [id, sha256(textOf(id))]));

  ok(zipProblems(zip, pin).length === 0, 'the right bytes pass');
  ok(/bytes, not the pinned/.test(zipProblems(zip, { ...pin, size: pin.size + 1 })[0]), 'a wrong size is refused');
  ok(/sha256/.test(zipProblems(zip, { ...pin, sha256: ZIP.sha256 })[0]), 'a wrong checksum is refused');
  const got = extract(zip, names, texts, pins);
  ok(Object.keys(got).length === names.length + 1 && 'LICENSE.godot-cpp' in got, 'the wanted files and godot-cpp\'s licence, nothing else');
  ok(got['webrtc_native.gdextension'].toString() === body('webrtc_native.gdextension') && got[names[1]].toString() === body(names[1]), 'stored and deflated entries read back');
  await throws(async () => extract(zip, [...names, 'lib/gone.so'], texts, pins), /holds no/, 'a file the zip lacks stops it');
  const other = 'text of the zip, not of the file';
  await throws(async () => extract(zip, names, texts.replace(textOf('plog'), other), { ...pins, plog: sha256(other) }), /LICENSE\.plog in the zip is not the text/, 'a licence in the zip that differs from ours stops it');

  const tmp = mkdtempSync(join(tmpdir(), 'orb-webrtc-selftest-'));
  try {
    const tree = join(tmp, 'tree');
    mkdirSync(join(tree, 'tools'), { recursive: true });
    const res = (buf, ok2 = true) => async () => ({ ok: ok2, status: ok2 ? 200 : 404, body: [buf] });
    const at = (extra = {}) => addonInto(tree, { targets: ['linux'], host: 'linux', repo, env: {}, pin, pins, fetchImpl: res(zip), ...extra });
    await throws(() => at(), /do not travel without their licences/, 'a tree with no licence file gets no library');
    writeFileSync(join(tree, TEXTS_FILE), texts);
    const wrong = Buffer.from(zip); wrong[40] ^= 1;
    await throws(() => at({ fetchImpl: res(wrong) }), /sha256/, 'a changed download is refused');
    await throws(() => at({ fetchImpl: res(Buffer.concat([zip, zip])) }), /longer than the pinned/, 'a longer download is stopped');
    await throws(() => at({ fetchImpl: res(zip.subarray(0, 100)) }), /bytes, not the pinned/, 'a cut download is refused');
    await throws(() => at({ fetchImpl: res(zip, false) }), /HTTP 404/, 'a failed download is said');
    ok(!existsSync(join(tree, ADDON_DIR)), 'and after all those nothing was written');
    {
      let n = 0;
      const flaky = (bad) => async () => { n++; if (n < 3) { if (bad === 'throws') throw new Error('socket hang up'); return bad === 'short' ? { ok: true, status: 200, body: [zip.subarray(0, 50)] } : { ok: false, status: 502, body: [] }; } return { ok: true, status: 200, body: [zip] }; };
      let good = true;
      for (const bad of ['502', 'throws', 'short']) { n = 0; good = (await zipBytes({ pin, fetchImpl: flaky(bad) })).equals(zip) && n === 3 && good; }
      ok(good, 'a 502, a broken connection and a short download are tried again');
      n = 0;
      await throws(() => zipBytes({ pin, fetchImpl: async () => { n++; return { ok: false, status: 502, body: [] }; } }), /HTTP 502/, 'and one that never answers is said');
      ok(n === 5, 'after five tries');
      n = 0;
      await throws(() => zipBytes({ pin, fetchImpl: async () => { n++; return { ok: true, status: 200, body: [wrong] }; } }), /sha256/, 'a whole download that is not the pinned one is refused');
      ok(n === 1, 'at once, and not fetched again');
    }
    const written = await at();
    ok(written.length === names.length + 1 && existsSync(join(tree, ADDON_DIR, 'LICENSE.godot-cpp')) && !existsSync(join(tree, ADDON_DIR, 'lib', 'not-wanted.so')) && !existsSync(join(tmp, 'outside.txt')), 'the good zip is unpacked, only the wanted files');
    ok(readdirSync(join(tree, ADDON_DIR)).filter((f) => f.startsWith('LICENSE.')).length === 8, 'eight licence files beside the libraries');
    writeFileSync(join(tmp, 'z.zip'), zip);
    ok((await at({ zip: join(tmp, 'z.zip'), fetchImpl: async () => { throw new Error('no network'); } })).length === written.length, 'a local copy is used, with no download');
    ok(treeRefusal(repo, repo, {}) !== null && treeRefusal(join(repo, 'build', 'x'), repo, {}) !== null, 'this repository is refused on a PC');
    ok(treeRefusal(repo, repo, { GITHUB_ACTIONS: 'true' }) === null && treeRefusal(tree, repo, {}) === null, 'a CI checkout and a scratch copy are not');
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
  console.log(`webrtc self-test: ${n} checks, ${fails} failed`);
  process.exit(fails ? 1 : 0);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (name) => { const i = a.indexOf(name); return i >= 0 ? a[i + 1] : null; };
  if (a[0] === '--self-test') await selfTest();
  else if (a[0] === 'unpack' && a[1] && opt('--targets')) {
    try {
      const written = await addonInto(a[1], { targets: opt('--targets').split(','), zip: opt('--zip') });
      console.log(`the online add-on: ${written.length} files in ${ADDON_DIR}/ (${ZIP.size} bytes, sha256 checked)\n  ${written.join('\n  ')}`);
    } catch (e) {
      console.error(`webrtc: ${e.message}`);
      process.exit(1);
    }
  } else {
    console.error('usage: node tools/webrtc.mjs unpack <tree> --targets windows,macos,linux [--zip <file>] | --self-test');
    process.exit(2);
  }
}

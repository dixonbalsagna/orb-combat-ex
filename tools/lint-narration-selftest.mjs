// Self-test of tools/lint-narration.mjs (Tools, 2026-12-18): the tripwire finds tts_speak and each accessibility_* call or property in ui/, render/ and audio/ (GDScript, scene and resource files, a call made
// through a string), ignores a comment, a file outside the three folders and a file type it does not read, and an allow entry with a reason lets its file through while one with no reason fails. Then it runs on the
// real tree and expects it clean. Node only.
import { findHits, inScope, judge, readAllow, stripComments } from './lint-narration.mjs';
import { spawnSync } from 'node:child_process';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

let fails = 0;
let n = 0;
const ok = (c, what) => { n++; if (!c) { fails++; console.log('FAIL  ' + what); } };
const words = (files) => findHits(files).map((h) => `${h.path}:${h.line}:${h.word}`);

ok(JSON.stringify(words({ 'ui/a.gd': 'func f():\n\tDisplayServer.tts_speak("hello", voice)\n' })) === '["ui/a.gd:2:tts_speak"]', 'tts_speak is found, with its line');
for (const w of ['accessibility_name', 'accessibility_description', 'accessibility_live', 'accessibility_role', 'accessibility_update_if_active']) {
  ok(words({ 'ui/a.gd': `func f():\n\tbtn.${w} = "x"\n` }).length === 1, `${w} is found`);
}
ok(words({ 'render/a.gd': 'btn.set_accessibility_name("Start")' }).length === 1, 'a setter named set_accessibility_name is found');
ok(words({ 'audio/a.gd': 'btn.set("accessibility_name", "Start")' }).length === 1, 'a call made through a string is found');
ok(words({ 'ui/a.tscn': '[node name="B" type="Button"]\naccessibility_name = "Start"\n' }).join() === 'ui/a.tscn:2:accessibility_name', 'a scene property is found');
ok(words({ 'ui/a.tres': 'accessibility_live = 1\n' }).length === 1, 'a resource property is found');
ok(words({ 'ui/a.gd': 'x = 1  # tts_speak is not used here\n# accessibility_name later\n## accessibility_live docs\n' }).length === 0, 'a comment names nothing');
ok(words({ 'ui/a.gd': 'var s = "a#b"; btn.accessibility_name = s\n' }).length === 1, 'a # inside a string does not cut the line');
ok(words({ 'ui/a.tscn': '; accessibility_name = "x"\n' }).length === 0, 'a ; comment in a scene names nothing');
ok(words({ 'ui/a.gd': 'tts_speak accessibility_name\n' }).length === 2, 'two hits on one line are both found');
ok(words({ 'sim/a.gd': 'tts_speak()', 'tools/a.mjs': 'tts_speak', 'docs/a.md': 'accessibility_name', 'ui/README.md': 'accessibility_name', 'ui/a.wav': 'tts_speak', 'ui/a.gd.uid': 'tts_speak' }).length === 0, 'files outside ui/, render/, audio/ and types it does not read are not read');
ok(inScope('ui/menus/x.gd') && inScope('render/core/x.gdshader') && inScope('audio/x.json') && !inScope('user/x.gd') && !inScope('ui/x.md'), 'scope: the three folders, the text types');
ok(words({ 'ui/a.gd': 'var accessible = 1\nvar tts = true\nvar speak = false\nvar a11y_name = "x"\n' }).length === 0, 'near words (accessible, tts, speak, a11y) are not hits');

const hit = findHits({ 'ui/a.gd': 'tts_speak("x")' });
let j = judge(hit, { allow: [] });
ok(j.fresh.length === 1, 'a hit with an empty allow list fails');
j = judge(hit, { allow: [{ path: 'ui/a.gd', reason: 'the notice is spoken first and Start waits for it' }] });
ok(j.fresh.length === 0 && j.problems.length === 0, 'an allow entry with a reason lets its file through');
j = judge(hit, { allow: [{ path: 'ui/a.gd', reason: '' }] });
ok(j.fresh.length === 1 && j.problems.length === 1, 'an allow entry with no reason does not, and is reported');
j = judge(hit, { allow: [{ path: 'ui/b.gd', reason: 'another file entirely' }] });
ok(j.fresh.length === 1 && j.unused.join() === 'ui/b.gd', 'an allow entry for another file does not cover this one, and is reported unused');
ok(readAllow({ allow: [{ reason: 'no path at all' }] }).problems.length === 1 && readAllow({}).ok.size === 0 && readAllow(null).problems.length === 0, 'a malformed or missing allow list is read without a crash');
ok(stripComments('a = 1 # c\n', 'x.gd') === 'a = 1 \n', 'stripComments cuts a GDScript comment');

const here = dirname(fileURLToPath(import.meta.url));
const r = spawnSync(process.execPath, [join(resolve(here), 'lint-narration.mjs')], { encoding: 'utf8' });
ok(r.status === 0 && /narration tripwire ok/.test(r.stdout), 'the real tree is clean (exit ' + r.status + ')');
const tripped = spawnSync(process.execPath, ['-e', `
  import('${'file:///' + resolve(here).replace(/\\/g, '/')}/lint-narration.mjs').then((m) => { const h = m.findHits({ 'ui/x.gd': 'tts_speak(1)' }); console.log(m.RULE); process.exit(h.length === 1 ? 0 : 1); });`], { encoding: 'utf8' });
ok(tripped.status === 0 && /flashing notice in full first/.test(tripped.stdout) && /I understand, start/.test(tripped.stdout), 'the rule text names the flashing notice and the start button');

console.log(fails ? `narration tripwire self-test FAILED: ${fails} of ${n}` : `narration tripwire self-test ok: ${n} checks`);
process.exit(fails ? 1 : 0);

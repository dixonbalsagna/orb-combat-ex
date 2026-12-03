// The pure parts of tools/restart/restart-program-check.mjs: what a phase's output says, the probe, the autoload line, and that the check it copies is there and is a Node. No Godot.
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { CORE_AS, CORE_FROM, PROBE, readPhase, userFolderName, withProbe } from './restart-program-check.mjs';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
let failed = 0, total = 0;
const ok = (cond, what) => { total++; if (!cond) { failed++; console.log(`FAIL ${what}`); } };

const good = 'Godot Engine v4\nrestart_check (save): data folder C:/x/app_userdata/Orb Combat EX\nok    settings: 19 of 19\nrestart_check (save): 4 checks, 0 failed; closing\nRESTART SAVE: 0 failed\n';
let r = readPhase('save', good);
ok(r.verdict === 0 && r.checks === 4 && r.failLines.length === 0 && userFolderName(r.dataFolder) === 'Orb Combat EX', 'a passing phase is read');
r = readPhase('check', 'FAIL  remap: Light is not on the rebound key\nrestart_check (check): 7 checks, 1 failed\nRESTART CHECK: 1 failed\n');
ok(r.verdict === 1 && r.checks === 7 && r.failLines.length === 1, 'a failing phase is read, with its line');
r = readPhase('check', good);
ok(r.verdict === null && r.checks === null && r.dataFolder === null, 'another phase\'s lines are not taken for this one');
ok(readPhase('save', '').verdict === null, 'no output is no verdict, never a pass');
ok(userFolderName('C:\\a\\b\\Orb Combat EX\\') === 'Orb Combat EX' && userFolderName(null) === null, 'the user folder\'s name, either slash');
ok(withProbe('[application]\nx=1\n').includes('[autoload]') && withProbe('[autoload]\n\nA="*res://a.gd"\n').match(/\[autoload\]/g).length === 1, 'the autoload line is added once');
ok(PROBE.includes(`res://${CORE_AS}`) && PROBE.includes('use_current_scene') && PROBE.includes('--phase='), 'the probe adds the check only when a phase is asked for');
const core = readFileSync(join(REPO, ...CORE_FROM.split('/')), 'utf8');
ok(/^extends Node$/m.test(core) && core.includes('var use_current_scene') && core.includes('RESTART %s: %d failed'), 'the check it copies is a Node with the switch and the verdict line');
const presets = readFileSync(join(REPO, 'export_presets.cfg'), 'utf8');
ok(presets.includes('ui/tools/*') && presets.includes('name="Windows Desktop"') && presets.includes('name="Linux"'), 'the presets it exports leave ui/tools out (so the copy is needed) and are named as it names them');

console.log(`restart-program-check-selftest: ${total - failed} of ${total} checks passed`);
process.exit(failed ? 1 : 0);

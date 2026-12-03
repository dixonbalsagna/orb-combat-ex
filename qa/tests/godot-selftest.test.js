// The Godot QA tooling's own self-test (qa/godot/selftest.js, no Godot needed), run with the rest so a broken band file or collector table is seen
// locally (2026-12-03: a bands.js that did not parse passed qa/run-all.js, which did not look at it). CI also runs it as a step of its own.
const path = require('path');
const { spawnSync } = require('child_process');

const r = spawnSync(process.execPath, [path.join(__dirname, '..', 'godot', 'selftest.js')], { stdio: 'inherit', env: process.env });
process.exit(r.status === 0 ? 0 : 1);

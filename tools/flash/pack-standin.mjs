// A stand-in Godot pack (format 4) holding the files given, for the self-tests of the Pile-On rule (release-pass-selftest.mjs, run-pixels-selftest.mjs): `files` is { 'data/a.json': value or text }.
export function packStandin(files) {
  const head = Buffer.alloc(112);
  head.write('GDPC', 0, 'latin1');
  [4, 4, 7, 2, 2].forEach((v, i) => head.writeUInt32LE(v, 4 + i * 4));
  const bodies = Object.entries(files).map(([path, v]) => ({ path, body: Buffer.from(typeof v === 'string' ? v : JSON.stringify(v)) }));
  let offset = 0;
  const rows = bodies.map(({ path, body }) => {
    const len = Math.ceil((path.length + 1) / 4) * 4;
    const b = Buffer.alloc(4 + len + 8 + 8 + 16 + 4);
    b.writeUInt32LE(len, 0); b.write(path, 4);
    b.writeBigUInt64LE(BigInt(offset), 4 + len); b.writeBigUInt64LE(BigInt(body.length), 4 + len + 8);
    offset += body.length;
    return b;
  });
  const count = Buffer.alloc(4); count.writeUInt32LE(bodies.length, 0);
  head.writeBigUInt64LE(112n, 24);
  head.writeBigUInt64LE(BigInt(112 + offset), 32);
  return Buffer.concat([head, ...bodies.map((x) => x.body), count, ...rows]);
}

/** The data a Pile-On rule reads: `carries` the mode reachable or not, `off` one needed file left off. */
export const pileOnData = (carries = true, off = null) => Object.fromEntries(Object.entries({
  'data/fight/horde.json': { enabled: carries, flight: { enabled: true } }, 'data/camera/swing.json': { pieces: { pileOnCalm: true } }, 'data/director/interrupts.json': { target: { enabled: true } },
  'data/biomes/roof.json': { enabled: true }, 'data/biomes/packland.json': { enabled: true },
}).map(([file, v]) => [file, file === off ? { enabled: false } : v]));

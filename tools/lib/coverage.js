'use strict';
// A schema needs at least three invalid cases in tools/fixtures/cases.json: a validator that was never seen to refuse anything proves nothing. One count, used by the plain run (so a new schema without its
// cases shows when it lands, not first in CI) and by the self-test. A case with "expect": null is a "must be accepted" case and does not count.
const MIN_INVALID = 3;

/** The mapped schemas with fewer than MIN_INVALID invalid cases: [{ name, has }], by name. Pure. */
function thinSchemas(mapped, cases) {
  const per = new Map();
  for (const c of cases) if (c.expect !== null) per.set(c.schema, (per.get(c.schema) || 0) + 1);
  return [...new Set(mapped)].sort().filter((name) => (per.get(name) || 0) < MIN_INVALID).map((name) => ({ name, has: per.get(name) || 0 }));
}

module.exports = { MIN_INVALID, thinSchemas };

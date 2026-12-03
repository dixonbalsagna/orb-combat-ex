// apply_six.mjs <root>: QA's six trial rows on (the five and beam_segments: Game Design section 7 item 5) in a SCRATCH tree, by Tools' own applyRows.
import { readList, choose, applyRows } from 'file:///C:/Users/<user>/Documents/Claude%20Proj/Breakers-Like/tools/trial-switches.mjs';
const root = process.argv[2];
if (!root || !/scratchpad/.test(root)) { console.error('refusing: a scratch tree only'); process.exit(2); }
const { rows } = readList();
for (const line of applyRows(root, choose(rows, 'beam_trial,grab_charge,ballistic_shots,flee_rules,landmark_swing,beam_segments'))) console.log(line);

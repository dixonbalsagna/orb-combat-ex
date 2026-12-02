// apply_five.mjs <root>: QA's five trial rows on (beam_trial, grab_charge, ballistic_shots, flee_rules, landmark_swing) in a SCRATCH tree, by Tools' own applyRows.
import { readList, choose, applyRows } from 'file:///C:/Users/<user>/Documents/Claude%20Proj/Breakers-Like/tools/trial-switches.mjs';
const root = process.argv[2];
if (!root || !/scratchpad/.test(root)) { console.error('refusing: a scratch tree only'); process.exit(2); }
const { rows } = readList();
for (const line of applyRows(root, choose(rows, 'beam_trial,grab_charge,ballistic_shots,flee_rules,landmark_swing'))) console.log(line);

// The snap on the gravity well (docs/animation/snap-poses.md; Encounter's cues): the DART (the snap's flight), the three MISSES (cue snap_miss: commit = slipped, drift = stopped short, escape = he got away) and the CHARGE HELD IN
// PLACE (cue charge_in_place: a held-away taunt held into its charge). Prefix sn; _p the Protagonist, _r the Anti-hero. Hands: the Protagonist's open (flat blades), the Anti-hero's fists (RL-218 (2)). Rulebook rows: no hand in
// the hip zone on a held pose (h01), no arms wide and no beckon (h02, h07), no limb above 80 and no hand at a hip while loaded (h05, h06), no head-first dive. Originality: every pose has an _orig line; no franchise pose.
const OPEN = { hands: { r: 'open', l: 'open' } };
const FIST = { hands: { r: 'fist', l: 'fist' } };

export const sequences = {
  // ---- the dart: a short push off, then the body goes behind its lead forearm
  dart_p: { dur: 20, phases: [
    { id: 'push', ticks: 6, sketch: { family: 'upright_lunge', lean: 30, hips: [8, -10, 0], spine: { lean: 12, twist: 6 }, head: { pitch: -8 }, hand_r: [4, 56, 16], hand_l: [24, 52, -4], foot_r: [-22, 4, 10], foot_l: [10, 2.5, -7], ...OPEN },
      orig: 'the push off the back foot: the weight thrown over the lead knee, the near hand drawn back for balance, the far blade rising before the chest' },
    { id: 'hold', sketch: { family: 'airborne_extended', lean: 56, spine: { lean: -4, twist: 16 }, head: { pitch: -24, yaw: -4 }, hand_r: [-14, 52, 15], hand_l: [28, 56, 2], pole_hand_l: [4, -10, -8], foot_r: [-31, 22, 9], foot_l: [-6, 18, -7], ...OPEN },
      orig: 'darting behind the lead blade: the far forearm laid across ahead of the face like a prow, the near arm trailing back at the ribs, one knee tucked under and the other leg streaming' },
  ] },
  dart_r: { dur: 20, phases: [
    { id: 'push', ticks: 6, sketch: { family: 'upright_lunge', lean: 34, hips: [8, -11, 0], spine: { lean: 14, twist: 10 }, head: { pitch: -6 }, hand_r: [4, 56, 16], hand_l: [22, 54, -2], foot_r: [-23, 4, 10], foot_l: [10, 2.5, -7], ...FIST },
      orig: 'the push off the back foot: dropped low over the lead knee, the near fist drawn back, the far forearm coming across' },
    { id: 'hold', sketch: { family: 'airborne_extended', lean: 62, spine: { lean: 0, twist: 22 }, head: { pitch: -28, yaw: -6 }, hand_r: [-18, 46, 15], hand_l: [24, 54, 6], pole_hand_l: [8, -6, -12], foot_r: [-33, 28, 9], foot_l: [-2, 15, -7], ...FIST },
      orig: 'a ram on the wing: the far forearm plate squared across ahead of the chin, the near fist low behind, the chest rolled over it, the lead knee drawn up and the other leg flung back' },
  ] },

  // ---- he slipped it (commit): over-reached past the spot, stumbles round to look for him, comes back to guard
  commit_p: { dur: 28, phases: [
    { id: 'over', ticks: 7, sketch: { family: 'upright_lunge', lean: 30, hips: [12, -8, 0], spine: { lean: 14, twist: -30 }, head: { pitch: 14 }, hand_r: [40, 46, -2], hand_l: [12, 57, -14], foot_r: [-18, 5, 9], foot_l: [21, 2.5, -7], ...OPEN },
      orig: 'closing on nothing: the blade carried through where he was, the shoulder following it round, the weight a step past the front foot' },
    { id: 'look', ticks: 11, sketch: { family: 'upright_lunge', lean: 22, hips: [8, -9, 0], spine: { lean: 8, twist: -46 }, head: { pitch: 4, yaw: -38 }, hand_r: [22, 42, 8], hand_l: [10, 56, -20], foot_r: [4, 9, 10], foot_l: [18, 2.5, -7], ...OPEN },
      orig: 'carried on round: the back foot stepping through to catch him, the head turned back over the shoulder to find where the other went' },
    { id: 'back', sketch: { family: 'upright', lean: 8, hips: [2, -6, 0], spine: { lean: 4, twist: 8 }, head: { pitch: 2, yaw: 18 }, hand_r: [14, 55, 14], hand_l: [22, 56, -6], foot_r: [-10, 2.5, 9], foot_l: [12, 2.5, -7], ...OPEN },
      orig: 'turning back in: the weight home over both feet, the blades up again' },
  ] },
  commit_r: { dur: 28, phases: [
    { id: 'over', ticks: 7, sketch: { family: 'upright_lunge', lean: 34, hips: [13, -10, 0], spine: { lean: 18, twist: -34 }, head: { pitch: 18 }, hand_r: [38, 38, 0], hand_l: [12, 58, -15], foot_r: [-19, 5, 10], foot_l: [22, 2.5, -7], ...FIST },
      orig: 'the fist driven into the space he left, dragging the body down after it' },
    { id: 'look', ticks: 11, sketch: { family: 'crouched', lean: 20, hips: [6, -14, 0], spine: { lean: 12, twist: -44 }, head: { pitch: 8, yaw: -42 }, hand_r: [20, 30, 12], hand_l: [10, 58, -19], foot_r: [2, 8, 11], foot_l: [18, 2.5, -8], ...FIST },
      orig: 'caught low and twisted: a snarl of a look back over the far shoulder, the near knuckles close to the floor' },
    { id: 'back', sketch: { family: 'upright', lean: 6, hips: [2, -5, 0], spine: { lean: 2, twist: 10 }, head: { pitch: 6, yaw: 20 }, hand_r: [14, 56, 14], hand_l: [22, 55, -6], foot_r: [-10, 2.5, 9], foot_l: [12, 2.5, -7], ...FIST },
      orig: 'drawing up stiffly, fists back in front' },
  ] },

  // ---- he moved off and it stopped short (drift): a hard stop on the lead foot, a rock forward, settle
  drift_p: { dur: 24, phases: [
    { id: 'skid', ticks: 8, sketch: { family: 'slide_brake', lean: -18, hips: [-4, -13, 0], spine: { lean: -6, twist: 6 }, head: { pitch: 8 }, hand_r: [-14, 50, 20], hand_l: [24, 46, -16], foot_r: [-8, 2.5, 10], foot_l: [24, 2.5, -7], ...OPEN },
      orig: 'stopped short: the lead heel thrown out ahead as a brake, the body laid back from it, the blades out fore and aft for balance' },
    { id: 'rock', ticks: 8, sketch: { family: 'upright', lean: 16, hips: [4, -9, 0], spine: { lean: 8, twist: -6 }, head: { pitch: -6 }, hand_r: [6, 50, 16], hand_l: [26, 50, -10], foot_r: [-12, 2.5, 9], foot_l: [16, 2.5, -7], ...OPEN },
      orig: 'the stop rocking him forward over the front knee, the eyes still on the gap' },
    { id: 'set', sketch: { family: 'upright', lean: 8, hips: [2, -5, 0], spine: { lean: 5, twist: -10 }, head: { pitch: 2, yaw: 8 }, hand_r: [14, 56, 13], hand_l: [23, 55, -5], foot_r: [-9, 2.5, 8], foot_l: [11, 2.5, -7], ...OPEN },
      orig: 'settling into guard' },
  ] },
  drift_r: { dur: 24, phases: [
    { id: 'skid', ticks: 8, sketch: { family: 'slide_brake', lean: -14, hips: [-2, -16, 0], spine: { lean: -2, twist: 10 }, head: { pitch: 14 }, hand_r: [-12, 40, 18], hand_l: [22, 52, -14], foot_r: [-10, 2.5, 11], foot_l: [23, 2.5, -8], ...FIST },
      orig: 'stamped to a stop: sunk deep behind the lead heel, chin down, one fist out ahead and one low behind' },
    { id: 'rock', ticks: 8, sketch: { family: 'upright', lean: 14, hips: [4, -9, 0], spine: { lean: 8, twist: -4 }, head: { pitch: 2 }, hand_r: [8, 48, 16], hand_l: [24, 52, -8], foot_r: [-12, 2.5, 9], foot_l: [16, 2.5, -7], ...FIST },
      orig: 'rocking up out of the stop, shoulders forward' },
    { id: 'set', sketch: { family: 'upright', lean: 8, hips: [2, -4, 0], spine: { lean: 5, twist: -12 }, head: { pitch: 6, yaw: 8 }, hand_r: [14, 57, 13], hand_l: [24, 55, -5], foot_r: [-9, 2.5, 8], foot_l: [11, 2.5, -7], ...FIST },
      orig: 'settling into guard' },
  ] },

  // ---- he got away (escape): the lead arm stretched after him, then watching him go, then letting it drop
  escape_p: { dur: 30, phases: [
    { id: 'reach', ticks: 9, sketch: { family: 'upright_lunge', lean: 22, hips: [10, -6, 0], spine: { lean: 6, twist: 22 }, head: { pitch: -10 }, hand_r: [6, 54, 16], hand_l: [44, 58, -4], foot_r: [-26, 8, 9], foot_l: [16, 2.5, -7], ...OPEN },
      orig: 'a stretch after him: the far arm at full length with the blade edge up the line he left by, the trailing leg still behind' },
    { id: 'watch', ticks: 10, sketch: { family: 'upright', lean: 4, hips: [2, -4, 0], spine: { lean: -2, twist: 10 }, head: { pitch: -14, yaw: 4, roll: 6 }, hand_r: [6, 46, 15], hand_l: [28, 55, -6], foot_r: [-10, 2.5, 9], foot_l: [11, 2.5, -7], ...OPEN },
      orig: 'standing up to watch him go, the head tipped, the lead hand half lowered' },
    { id: 'drop', sketch: { family: 'upright', lean: 6, hips: [1, -5, 0], spine: { lean: 4, twist: -8 }, head: { pitch: 6, yaw: 10 }, hand_r: [10, 50, 14], hand_l: [20, 50, -8], foot_r: [-9, 2.5, 8], foot_l: [11, 2.5, -7], ...OPEN },
      orig: 'the arm let fall and the shoulders loosened: another go' },
  ] },
  escape_r: { dur: 30, phases: [
    { id: 'reach', ticks: 9, sketch: { family: 'upright_lunge', lean: 26, hips: [11, -8, 0], spine: { lean: 10, twist: 26 }, head: { pitch: -6 }, hand_r: [6, 56, 16], hand_l: [42, 52, -4], foot_r: [-27, 8, 10], foot_l: [17, 2.5, -7], ...FIST },
      orig: 'the far fist flung up the line he fled by, knuckles first, as if it could still catch him' },
    { id: 'watch', ticks: 10, sketch: { family: 'upright', lean: -2, hips: [0, -3, 0], spine: { lean: -4, twist: 12 }, head: { pitch: -8, yaw: 6 }, hand_r: [14, 54, 18], hand_l: [26, 52, -8], foot_r: [-11, 2.5, 10], foot_l: [11, 2.5, -8], ...FIST },
      orig: 'drawn up tall, glaring after him' },
    { id: 'drop', sketch: { family: 'upright', lean: 6, hips: [1, -5, 0], spine: { lean: 6, twist: -10 }, head: { pitch: 14, yaw: 6 }, hand_r: [12, 48, 16], hand_l: [20, 48, -8], foot_r: [-10, 2.5, 9], foot_l: [11, 2.5, -7], ...FIST },
      orig: 'the chin dropped and the fists brought back, sour about it' },
  ] },

  // ---- the Protagonist's toward-stick charge planted in place (2026-12-02): the palm drawn back at the lower ribs, sinking a little as it loads. The planted charge's own: the brawl keeps strike.drive_palm's chamber (a
  // drawn-back palm released into a hit that lands one tick later showed no strike). The trunk is 8 forward beneath the hand so it reads drawn back with the wrist still ahead (h04, h05: never at the hip).
  charge_drive_p: { dur: 40, phases: [
    { id: 'set', ticks: 14, sketch: { family: 'crouched', lean: 4, hip_twist: 14, hips: [8, -9, 0], spine: { lean: 6, twist: -36 }, head: { pitch: 2, yaw: 18 }, hand_r: [10, 46, 14], pole_hand_r: [-18, 2, 2], hand_l: [30, 56, -6], foot_r: [-12, 2.5, 11], foot_l: [24, 2.5, -8], ...OPEN },
      orig: 'sunk and wound over the rear leg with the striking palm drawn back low at the ribs, the other hand up in guard' },
    { id: 'deep', sketch: { family: 'crouched', lean: 7, hip_twist: 14, hips: [8, -12, 0], spine: { lean: 6, twist: -40 }, head: { pitch: 3, yaw: 20 }, hand_r: [10, 45, 14], pole_hand_r: [-18, 2, 2], hand_l: [30, 54, -6], foot_r: [-13, 2.5, 11], foot_l: [25, 2.5, -8], ...OPEN },
      orig: 'the same, sunk further and wound tighter as the charge fills' },
  ] },

  // ---- the launcher that ends a brawl (docs/animation/brawl-charged-release.md): an arm blow's hit is drawn as one rising strike from the ground, whatever arm piece was thrown. `hit` is the frame the blow
  // lands and the freeze holds: sunk low, the hand coming up into his middle, where the spark is. `up` is the follow-through: the legs drive and the arm carries on up and through. One arm up and the other
  // low in guard, both feet down (no leap), the hand not above 80
  ender_p: { dur: 24, phases: [
    { id: 'hit', ticks: 6, sketch: { family: 'upright_lunge', lean: 12, hip_twist: 10, hips: [14, -15, 0], spine: { lean: 4, twist: 18 }, head: { pitch: -16 }, hand_r: [37, 43, 8], pole_hand_r: [-2, -16, 6], hand_l: [22, 46, -10], foot_r: [-13, 2.5, 10], foot_l: [25, 2.5, -8], ...OPEN },
      orig: 'sunk over both feet with the open palm coming up from under into the other middle, the elbow low, the eyes already going up' },
    { id: 'up', sketch: { family: 'upright_lunge', lean: -4, hip_twist: 10, hips: [12, -5, 0], spine: { lean: -6, twist: 20 }, head: { pitch: -12 }, hand_r: [35, 76, 8], pole_hand_r: [2, -14, 6], hand_l: [20, 50, -10], foot_r: [-10, 5, 10], foot_l: [24, 2.5, -8], ...OPEN },
      orig: 'driving up off both feet: the open palm gone up and through on a straight rising line, the other hand low in guard, the rear heel off the ground' },
  ] },
  ender_r: { dur: 24, phases: [
    { id: 'hit', ticks: 6, sketch: { family: 'upright_lunge', lean: 18, hip_twist: 14, hips: [14, -17, 0], spine: { lean: 6, twist: 30 }, head: { pitch: -12 }, hand_r: [37, 42, 9], pole_hand_r: [0, -18, 6], hand_l: [18, 48, -10], foot_r: [-18, 2.5, 11], foot_l: [25, 2.5, -8], ...FIST },
      orig: 'dropped low and tight with the fist coming up from under into the other middle, the elbow below it, the other fist close' },
    { id: 'up', sketch: { family: 'upright_lunge', lean: 4, hip_twist: 16, hips: [12, -6, 0], spine: { lean: -4, twist: 40 }, head: { pitch: -16 }, hand_r: [39, 80, 9], pole_hand_r: [4, -18, 6], hand_l: [13, 48, -11], foot_r: [-14, 4, 11], foot_l: [24, 2.5, -8], ...FIST },
      orig: 'the fist carried on up and through, the legs straightening under it, the other fist low and back' },
  ] },

  // ---- the charge held where he stands: the taunting set, deepening into the coil
  charge_p: { dur: 40, phases: [
    { id: 'set', ticks: 14, sketch: { family: 'upright', lean: -6, hips: [-3, -6, 0], spine: { lean: -4, twist: 18 }, head: { pitch: -8, yaw: -6, roll: 12 }, hand_r: [-4, 57, 17], pole_hand_r: [-8, -6, 12], hand_l: [15, 59, -5], foot_r: [-15, 2.5, 11], foot_l: [13, 2.5, -8], ...OPEN },
      orig: 'come and get it: sat back on the rear heel, chin up and head to one side, the loaded hand open by the shoulder and the lead blade easy in front' },
    { id: 'deep', sketch: { family: 'crouched', lean: 14, hips: [-5, -16, 0], spine: { lean: 8, twist: 30 }, head: { pitch: 2, yaw: -16, roll: 4 }, hand_r: [-12, 58, 19], pole_hand_r: [-8, -6, 12], hand_l: [17, 51, -5], foot_r: [-18, 2.5, 12], foot_l: [17, 2.5, -9], ...OPEN },
      orig: 'sunk into the coil: hips dropped back over the rear leg, the shoulders wound, the rear blade drawn back level with them, the eyes on the other over the lead hand' },
  ] },
  charge_r: { dur: 40, phases: [
    { id: 'set', ticks: 14, sketch: { family: 'upright', lean: -8, hips: [-2, -4, 0], spine: { lean: -6, twist: 14 }, head: { pitch: -14, yaw: -4 }, hand_r: [0, 66, 13], hand_l: [15, 49, -8], foot_r: [-12, 2.5, 11], foot_l: [10, 2.5, -8], ...FIST },
      orig: 'looking down the nose at him: stood tall and leaned away, the rear fist cocked beside the ear, the lead fist hung forward knuckles to him' },
    { id: 'deep', sketch: { family: 'crouched', lean: 20, hips: [-4, -18, 0], spine: { lean: 12, twist: 34 }, head: { pitch: 8, yaw: -18 }, hand_r: [-10, 64, 17], hand_l: [16, 54, 2], pole_hand_l: [4, -8, -12], foot_r: [-19, 2.5, 13], foot_l: [16, 2.5, -9], ...FIST },
      orig: 'gone low under a raised rear fist: the lead forearm barred across in guard, the whole trunk wound back over the rear knee' },
  ] },
};

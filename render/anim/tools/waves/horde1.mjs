// The horde's pack, the three wind-up tells and their swings (docs/animation/horde-poses.md; Art's concepts art/concepts/horde/; the sim's phases in sim/director/horde.gd). Prefix hz.
// fodder: both fists lifted overhead for a slow overhead smash. bruiser: one arm cocked far back for a haymaker. speedster: a deep crouch, then a long lunge.
// The training fighter stands in for the pack's body, so the sketches are generic (no per-fighter retarget). Hands are fists. The wind-ups are fitted to the ticks the sim gives
// (14, 18 and 12 at their shortest, longer from behind); the last phase of each is the loaded pose and holds the last 6 ticks.
// Rulebook rows: h05 (a medium or heavy wind-up of 12 ticks or more: the loaded limb at shoulder height or lower and no limb above 80 until the last 6 ticks; never both hands together,
// both-hand blows keep hands at least shoulder width apart), h06 (a deep sink: the striking limb loaded, the other hand up in guard, never both fists at the sides), h01 and h02.
// Originality: every phase has an orig line; no franchise pose.
const FIST = { hands: { r: 'fist', l: 'fist' } };

export const sequences = {
  // ---- fodder: slow, readable from the front; the fists rise together and the weight goes back
  wind_fodder: { dur: 14, phases: [
    { id: 'shoulder', w: 1, sketch: { family: 'upright', lean: 6, hips: [-1, -4, 0], spine: { lean: 2, twist: -8 }, head: { pitch: 2 }, hand_r: [12, 62, 13], hand_l: [14, 60, -13], foot_r: [-9, 2.5, 8], foot_l: [11, 2.5, -7], ...FIST },
      orig: 'a field hand squaring up: both fists brought to head height, wide apart, the knees soft' },
    { id: 'lift', w: 1, sketch: { family: 'upright', lean: -4, hips: [-3, -3, 0], spine: { lean: -4 }, head: { pitch: -6 }, hand_r: [6, 76, 13], hand_l: [6, 76, -13], foot_r: [-10, 2.5, 8], foot_l: [10, 2.5, -7], ...FIST },
      orig: 'the fists hauled up past the face, the chin lifting after them, the weight sliding onto the back heel' },
    { id: 'top', ticks: 6, sketch: { family: 'upright', lean: -12, hips: [-5, -2, 0], spine: { lean: -8 }, head: { pitch: -12 }, hand_r: [0, 88, 11], hand_l: [0, 88, -11], foot_r: [-12, 2.5, 8], foot_l: [10, 2.5, -7], ...FIST },
      orig: 'both fists high over the head, the back arched, up on the toes: a long slow tell of an overhead smash' },
  ] },
  swing_fodder: { dur: 24, phases: [
    { id: 'top', ticks: 1, sketch: { family: 'upright', lean: -12, hips: [-5, -2, 0], spine: { lean: -8 }, head: { pitch: -12 }, hand_r: [0, 88, 11], hand_l: [0, 88, -11], foot_r: [-12, 2.5, 8], foot_l: [10, 2.5, -7], ...FIST },
      orig: 'the top of the tell, held for one tick' },
    { id: 'slam', ticks: 3, sketch: { family: 'upright_lunge', lean: 30, hips: [10, -8, 0], spine: { lean: 10, twist: 4 }, head: { pitch: 12 }, hand_r: [30, 40, 11], hand_l: [30, 40, -11], foot_r: [-10, 2.5, 9], foot_l: [16, 2.5, -7], ...FIST },
      orig: 'both fists dropped together in front of the knees, the whole body thrown down after them' },
    { id: 'hang', w: 1, sketch: { family: 'upright_lunge', lean: 26, hips: [8, -8, 0], spine: { lean: 14 }, head: { pitch: 18 }, hand_r: [26, 26, 10], hand_l: [26, 26, -10], foot_r: [-9, 2.5, 9], foot_l: [14, 2.5, -7], ...FIST },
      orig: 'left bent over the swing, arms hanging low and wide, open to a counter' },
  ] },

  // ---- bruiser: the broadest, a haymaker: one arm swept back and up, the shoulders turned away
  wind_bruiser: { dur: 18, phases: [
    { id: 'plant', w: 1, sketch: { family: 'upright', lean: 4, hips: [-3, -8, 0], spine: { lean: 4, twist: 30 }, head: { pitch: 2, yaw: -10 }, hand_r: [-24, 56, 20], hand_l: [22, 58, -10], foot_r: [-14, 2.5, 10], foot_l: [10, 2.5, -8], ...FIST },
      orig: 'planting wide and low, the near fist dragged back past the hip line at the shoulder, the far fist kept up in front' },
    { id: 'cock', w: 1, sketch: { family: 'upright', lean: -4, hips: [-6, -10, 0], spine: { lean: 0, twist: 48 }, head: { pitch: 4, yaw: -22 }, hand_r: [-40, 66, 24], hand_l: [22, 60, -8], foot_r: [-16, 2.5, 11], foot_l: [12, 2.5, -8], ...FIST },
      orig: 'the shoulders wound away from the target, the near arm cocked far behind, the chin tucked over the far shoulder' },
    { id: 'top', ticks: 6, sketch: { family: 'upright', lean: -10, hips: [-8, -12, 0], spine: { lean: -4, twist: 56 }, head: { pitch: 4, yaw: -28 }, hand_r: [-48, 84, 22], hand_l: [24, 60, -8], foot_r: [-18, 2.5, 11], foot_l: [12, 2.5, -8] , ...FIST },
      orig: 'the arm at the very top of its arc behind the head, the back bowed, the far hand a guard: a haymaker about to fall' },
  ] },
  swing_bruiser: { dur: 24, phases: [
    { id: 'top', ticks: 1, sketch: { family: 'upright', lean: -10, hips: [-8, -12, 0], spine: { lean: -4, twist: 56 }, head: { pitch: 4, yaw: -28 }, hand_r: [-48, 84, 22], hand_l: [24, 60, -8], foot_r: [-18, 2.5, 11], foot_l: [12, 2.5, -8], ...FIST },
      orig: 'the top of the tell, held for one tick' },
    { id: 'swing', ticks: 4, sketch: { family: 'upright_lunge', lean: 34, hips: [14, -12, 0], spine: { lean: 14, twist: -34 }, head: { pitch: 10, yaw: 12 }, hand_r: [38, 40, 8], hand_l: [10, 50, -14], foot_r: [-16, 2.5, 10], foot_l: [22, 2.5, -8], ...FIST },
      orig: 'the arm swung down and across, the shoulders thrown round after it, the front foot stamping' },
    { id: 'hang', w: 1, sketch: { family: 'upright_lunge', lean: 32, hips: [10, -12, 0], spine: { lean: 18, twist: -20 }, head: { pitch: 20 }, hand_r: [28, 22, 8], hand_l: [8, 40, -12], foot_r: [-14, 2.5, 10], foot_l: [18, 2.5, -8], ...FIST },
      orig: 'dragged forward by the swing, the arm hanging low, the weight over the front foot: slow to come back' },
  ] },

  // ---- speedster: the tallest and thinnest, a deep crouch to coil and then a long lunge
  wind_speed: { dur: 12, phases: [
    { id: 'crouch', w: 1, sketch: { family: 'crouched', lean: 30, hips: [4, -20, 0], spine: { lean: 14, twist: 10 }, head: { pitch: -8 }, hand_r: [-14, 38, 14], hand_l: [22, 54, -10], foot_r: [-20, 2.5, 10], foot_l: [10, 2.5, -8], ...FIST },
      orig: 'sunk deep over the front knee, the far fist up in guard and the near one drawn back low, the eyes on the target' },
    { id: 'coil', ticks: 4, sketch: { family: 'crouched', lean: 40, hips: [8, -26, 0], spine: { lean: 16, twist: 16 }, head: { pitch: -14 }, hand_r: [-24, 38, 14], hand_l: [20, 52, -10], foot_r: [-28, 2.5, 10], foot_l: [12, 2.5, -8], ...FIST },
      orig: 'the last sink: down onto the back leg like a spring, the near fist as far back as it goes' },
  ] },
  swing_speed: { dur: 24, phases: [
    { id: 'coil', ticks: 1, sketch: { family: 'crouched', lean: 40, hips: [8, -26, 0], spine: { lean: 16, twist: 16 }, head: { pitch: -14 }, hand_r: [-24, 38, 14], hand_l: [20, 52, -10], foot_r: [-28, 2.5, 10], foot_l: [12, 2.5, -8], ...FIST },
      orig: 'the bottom of the coil, held for one tick' },
    { id: 'lunge', ticks: 3, sketch: { family: 'upright_lunge', lean: 62, hips: [26, -14, 0], spine: { lean: -6, twist: -8 }, head: { pitch: -14 }, hand_r: [64, 50, 8], hand_l: [26, 54, -12], foot_r: [-34, 8, 10], foot_l: [42, 2.5, -8], ...FIST },
      orig: 'a long low lunge: the front foot thrown far ahead, the back leg trailing level, the near fist out at the end of a straight line' },
    { id: 'hang', w: 1, sketch: { family: 'upright_lunge', lean: 48, hips: [18, -14, 0], spine: { lean: 6 }, head: { pitch: -6 }, hand_r: [48, 40, 8], hand_l: [22, 46, -12], foot_r: [-26, 4, 10], foot_l: [30, 2.5, -8], ...FIST },
      orig: 'overshot and stretched out, the arm still reaching, the back foot dragging in: open for a moment' },
  ] },

  // ---- the knock-out of a pack body (data/anim/horde.json fallen): keys, each at its phase's start; the rest pose (down.ko) follows at fallen.in_ticks. Quick, no hang: about a third of a second in all
  fell: { dur: 15, phases: [
    { id: 'whip', ticks: 4, sketch: { family: 'upright', lean: -44, hips: [-8, -1, 0], spine: { lean: -18 }, head: { pitch: -26 }, hand_r: [-24, 66, 24], hand_l: [-16, 74, -22], foot_r: [2, 10, 8], foot_l: [24, 24, -7], hands: { l: 'open', r: 'open' } },
      orig: 'knocked off its feet: the chin snapped up, the back arched, both arms flung out behind, the front leg kicked up' },
    { id: 'over', ticks: 6, sketch: { family: 'prone', lean: -74, hips: [-12, -16, 0], spine: { lean: -8 }, head: { pitch: -6 }, hand_r: [-34, 34, 22], hand_l: [-32, 40, -22], foot_r: [24, 30, 7], foot_l: [32, 38, -6], hands: { l: 'open', r: 'open' } },
      orig: 'going over backwards, nearly level, both legs up above the hips and the arms trailing' },
    { id: 'hit', ticks: 5, sketch: { family: 'prone', lean: -88, hips: [-6, -30, 0], spine: { lean: -2 }, head: { pitch: 22 }, hand_r: [-24, 8, 20], hand_l: [-22, 10, -20], foot_r: [30, 18, 8], foot_l: [33, 24, -6], hands: { l: 'open', r: 'open' } },
      orig: 'the back strikes the ground first, the legs still up from the fall' },
  ] },
};

// The kept target's body cue (docs/animation/target-body.md; AnimFighter._target_layer). Two holds, mixed over the base by weight: the ready stance (a seat with nobody targeted: weight on both feet, both fists up and loose,
// the head level) and the square-up (a pack body that a seat has just taken for its target: shoulders turned to face the seat, the lead fist up, the chin down). Rulebook rows h06 (a guard is not both fists at the sides) and h01.
export const holds = {
  ready: { sketch: { family: 'upright', lean: 2, hips: [0, -5, 0], spine: { lean: 2 }, head: { pitch: 0 }, hand_r: [13, 56, 13], hand_l: [15, 54, -12], foot_r: [-9, 2.5, 8], foot_l: [10, 2.5, -7], ...FIST },
    orig: 'a boxer-less ready stance: the knees soft, both fists up and loose in front of the chest, the head level and the eyes forward' },
  square: { sketch: { family: 'upright', lean: 8, hips: [3, -7, 0], spine: { lean: 5, twist: -14 }, head: { pitch: 6, yaw: 6 }, hand_r: [17, 61, 13], hand_l: [20, 55, -12], foot_r: [-11, 2.5, 9], foot_l: [13, 2.5, -7], ...FIST },
    orig: 'squaring up to a challenger: the shoulders brought round to face them, the lead fist lifted, the chin down and the weight settling onto the front foot' },
  // the two reels of a pack body struck and still up (data/anim/horde.json reel): as far apart in outline as one body can be, so each blow shows at game size
  reel_back: { sketch: { family: 'upright', lean: -24, hips: [-12, -4, 0], spine: { lean: -16, twist: 18 }, head: { pitch: -26, yaw: 10 }, hand_r: [-14, 70, 20], hand_l: [2, 78, -18], foot_r: [-20, 2.5, 9], foot_l: [14, 14, -7], hands: { l: 'open', r: 'open' } },
    orig: 'struck high: the head thrown back, the chest arched, both open hands flung up and wide, the front foot off the ground' },
  reel_fold: { sketch: { family: 'upright', lean: 34, hips: [-14, -10, 0], spine: { lean: 18, twist: -12 }, head: { pitch: 26, yaw: -8 }, hand_r: [8, 30, 12], hand_l: [6, 34, -11], foot_r: [-22, 2.5, 9], foot_l: [4, 2.5, -8], hands: { l: 'open', r: 'open' } },
    orig: 'struck low: doubled over with the hips driven back, the head down and both hands to the middle' },
};

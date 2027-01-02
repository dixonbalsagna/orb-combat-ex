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

  // ---- the swarm's wind-ups (docs/animation/pile-on-posts.md): 24 ticks, a bruiser's 32; the shape is there from the first tick and whole by the sixth
  post_wind_fodder: { dur: 24, phases: [
    { id: 'go', ticks: 6, sketch: { family: 'upright', lean: 0, hips: [-2, -6, 0], spine: { lean: -2 }, head: { pitch: -6 }, hand_r: [12, 90, 12], hand_l: [12, 90, -12], foot_r: [-20, 2.5, 8], foot_l: [18, 2.5, -7], ...FIST },
      orig: 'both fists snatched up past the face' },
    { id: 'top', w: 1, sketch: { family: 'upright', lean: -6, hips: [-3, -5, 0], spine: { lean: -4 }, head: { pitch: -10 }, hand_r: [6, 96, 11], hand_l: [6, 96, -11], foot_r: [-26, 2.5, 9], foot_l: [24, 2.5, -8], ...FIST },
      orig: 'both fists as high as they reach, the feet very wide: as tall and as broad as it gets' },
  ] },
  post_wind_bruiser: { dur: 32, phases: [
    { id: 'go', ticks: 6, sketch: { family: 'upright', lean: -8, hips: [-7, -12, 0], spine: { lean: -2, twist: 44 }, head: { pitch: 4, yaw: -20 }, hand_r: [-46, 72, 22], hand_l: [30, 58, -8], foot_r: [-22, 2.5, 11], foot_l: [16, 2.5, -8], ...FIST },
      orig: 'the near arm flung back behind him, the far one thrust out to aim' },
    { id: 'top', w: 1, sketch: { family: 'upright', lean: -14, hips: [-10, -14, 0], spine: { lean: -8, twist: 56 }, head: { pitch: 4, yaw: -28 }, hand_r: [-58, 88, 20], hand_l: [42, 60, -6], foot_r: [-28, 2.5, 11], foot_l: [20, 2.5, -8], ...FIST },
      orig: 'the widest shape there is: one fist far back and high, the other arm straight out, the feet far apart' },
  ] },
  post_wind_speed: { dur: 24, phases: [
    { id: 'go', ticks: 6, sketch: { family: 'crouched', lean: 30, hips: [2, -22, 0], spine: { lean: 12, twist: 20 }, head: { pitch: -10 }, hand_r: [-42, 54, 16], hand_l: [40, 38, -8], foot_r: [-34, 2.5, 10], foot_l: [22, 2.5, -8], ...FIST },
      orig: 'dropped low like a drawn bow: one fist back, one arm out' },
    { id: 'top', w: 1, sketch: { family: 'crouched', lean: 30, hips: [4, -22, 0], spine: { lean: 14, twist: 26 }, head: { pitch: -16 }, hand_r: [-56, 66, 16], hand_l: [54, 26, -6], foot_r: [-48, 2.5, 10], foot_l: [34, 2.5, -8], ...FIST },
      orig: 'the bow at full draw: one steep line from the fist high behind to the hand low in front, the legs split as far as they go' },
  ] },
  post_wind_above: { dur: 24, phases: [
    { id: 'go', ticks: 6, sketch: { family: 'upright_lunge', lean: 74, hips: [-4, 2, 0], spine: { lean: 8, twist: 18 }, head: { pitch: -48 }, hand_r: [10, 70, 16], hand_l: [50, 30, -9], foot_r: [-38, 40, 9], foot_l: [6, 18, -8], ...FIST },
      orig: 'thrown flat over the player, one fist hauled up over the back, one hand reaching down at him, a leg stretched out behind' },
    { id: 'top', w: 1, sketch: { family: 'upright_lunge', lean: 82, hips: [-6, 4, 0], spine: { lean: 8, twist: 26 }, head: { pitch: -56 }, hand_r: [8, 74, 16], hand_l: [54, 30, -9], foot_r: [-42, 42, 9], foot_l: [4, 20, -8], ...FIST },
      orig: 'the whole body one long line from the heel to the reaching hand, the fist standing high over it' },
  ] },
};

// The kept target's body cue (docs/animation/target-body.md; AnimFighter._target_layer). Two holds, mixed over the base by weight: the ready stance (a seat with nobody targeted: weight on both feet, both fists up and loose,
// the head level) and the square-up (a pack body that a seat has just taken for its target: shoulders turned to face the seat, the lead fist up, the chin down). Rulebook rows h06 (a guard is not both fists at the sides) and h01.
export const holds = {
  // ---- the swarm's waiting posts: compact, so that a wind-up is the only thing that sticks out
  post_close: { sketch: { family: 'upright', lean: 12, hips: [2, -8, 0], spine: { lean: 8 }, head: { pitch: 6 }, hand_r: [13, 58, 10], hand_l: [15, 55, -10], foot_r: [-7, 10, 8], foot_l: [10, 12, -7], ...FIST },
    orig: 'close ahead: gathered, both fists tight at the chest, the knees soft and a little lifted, leaning on the player' },
  post_guard: { sketch: { family: 'upright', lean: -4, hips: [-2, -7, 0], spine: { lean: 4 }, head: { pitch: 14 }, hand_r: [11, 65, 8], hand_l: [13, 62, -8], foot_r: [-4, 16, 8], foot_l: [12, 20, -8], ...FIST },
    orig: 'off ahead and over the shoulder: both forearms up before the face, the chin down, the knees drawn up' },
  post_hang: { sketch: { family: 'crouched', lean: 20, hips: [0, -10, 0], spine: { lean: 16 }, head: { pitch: 24 }, hand_r: [12, 52, 11], hand_l: [15, 54, -11], foot_r: [-2, 24, 8], foot_l: [12, 30, -8], ...FIST },
    orig: 'above and below: curled into a ball, the knees up under the chest, the head bent over to watch' },
  post_far: { sketch: { family: 'upright', lean: -2, hips: [-1, -2, 0], spine: { lean: -2 }, head: { pitch: -6 }, hand_r: [9, 68, 9], hand_l: [8, 44, -12], foot_r: [-6, 8, 8], foot_l: [6, 6, -7], ...FIST },
    orig: 'far off: loose and upright, one hand by the mouth calling, the other held low in front' },
  post_lean: { sketch: { family: 'upright_lunge', lean: 34, hips: [8, -8, 0], spine: { lean: 10 }, head: { pitch: -12 }, hand_r: [17, 52, 10], hand_l: [19, 49, -10], foot_r: [-18, 18, 8], foot_l: [-8, 22, -7], ...FIST },
    orig: 'the fast one, waiting: tipped forward over the player like a sprinter, fists tucked under the chin, the feet trailing close' },
  post_square: { sketch: { family: 'upright', lean: 2, hips: [0, -11, 0], spine: { lean: 2, twist: -6 }, head: { pitch: 10 }, hand_r: [14, 60, 13], hand_l: [15, 59, -13], foot_r: [-13, 6, 11], foot_l: [13, 6, -10], ...FIST },
    orig: 'the bruiser, waiting: squared to the player, sunk and wide in the knees, both fists up at the chin' },
  // ---- the aimed finisher's follow-through (docs/animation/finish-hold.md): the striker, held after the last blow, one shape per way the body is sent. No hand ends over 80 (no victory pose), the hands stay apart
  fin_up: { sketch: { family: 'upright', lean: -12, hips: [3, 4, 0], spine: { lean: -10 }, head: { pitch: -30 }, hand_r: [30, 81, 10], hand_l: [-26, 36, -14], foot_r: [-12, 2.5, 8], foot_l: [7, 5, -7], hands: { r: 'fist', l: 'open' } },
    orig: 'the blow followed straight up: up on the toes, the back arched, one arm finishing over the eyes and the other swept down behind, the face turned up after the body' },
  fin_up_away: { sketch: { family: 'upright_lunge', lean: 12, hips: [12, 0, 0], spine: { lean: 4 }, head: { pitch: -16 }, hand_r: [60, 82, 9], hand_l: [58, 87, -10], foot_r: [-24, 6, 8], foot_l: [18, 2.5, -7], hands: { r: 'fist', l: 'open' } },
    orig: 'the blow followed up and out: both arms thrown high ahead, apart, the whole body one slope from the trailing foot to the hands' },
  fin_across: { sketch: { family: 'upright_lunge', lean: 30, hips: [18, -12, 0], spine: { lean: 8, twist: -18 }, head: { pitch: -6 }, hand_r: [80, 43, 8], hand_l: [-30, 46, -14], foot_r: [-32, 5, 10], foot_l: [30, 2.5, -8], hands: { r: 'fist', l: 'open' } },
    orig: 'the blow followed level: a long low lunge, one arm straight out after the body and the other flung straight back' },
  fin_down_away: { sketch: { family: 'upright_lunge', lean: 42, hips: [14, -13, 0], spine: { lean: 16, twist: -14 }, head: { pitch: 8 }, hand_r: [58, 8, 8], hand_l: [-18, 68, -12], foot_r: [-28, 6, 9], foot_l: [26, 2.5, -8], hands: { r: 'fist', l: 'open' } },
    orig: 'the blow followed down and out: the striking arm swept past the front knee toward the ground ahead, the free arm trailing high behind' },
  fin_spike: { sketch: { family: 'upright_lunge', lean: 48, hips: [6, -16, 0], spine: { lean: 22 }, head: { pitch: 20 }, hand_r: [58, 8, 14], hand_l: [30, 0, -14], foot_r: [-22, 2.5, 11], foot_l: [16, 2.5, -9], hands: { r: 'fist', l: 'fist' } },
    orig: 'the blow followed straight down: folded over it in a deep crouch, both hands driven at the ground, well apart' },
  ready: { sketch: { family: 'upright', lean: 2, hips: [0, -5, 0], spine: { lean: 2 }, head: { pitch: 0 }, hand_r: [13, 56, 13], hand_l: [15, 54, -12], foot_r: [-9, 2.5, 8], foot_l: [10, 2.5, -7], ...FIST },
    orig: 'a boxer-less ready stance: the knees soft, both fists up and loose in front of the chest, the head level and the eyes forward' },
  square: { sketch: { family: 'upright', lean: 8, hips: [3, -7, 0], spine: { lean: 5, twist: -14 }, head: { pitch: 6, yaw: 6 }, hand_r: [17, 61, 13], hand_l: [20, 55, -12], foot_r: [-11, 2.5, 9], foot_l: [13, 2.5, -7], ...FIST },
    orig: 'squaring up to a challenger: the shoulders brought round to face them, the lead fist lifted, the chin down and the weight settling onto the front foot' },
  // the two reels of a pack body struck and still up (data/anim/horde.json reel): as far apart in outline as one body can be, so each blow shows at game size
  reel_back: { sketch: { family: 'upright', lean: -24, hips: [-12, -4, 0], spine: { lean: -16, twist: 18 }, head: { pitch: -26, yaw: 10 }, hand_r: [-14, 70, 20], hand_l: [2, 78, -18], foot_r: [-20, 2.5, 9], foot_l: [14, 14, -7], hands: { l: 'open', r: 'open' } },
    orig: 'struck high: the head thrown back, the chest arched, both open hands flung up and wide, the front foot off the ground' },
  reel_fold: { sketch: { family: 'upright', lean: 34, hips: [-14, -10, 0], spine: { lean: 18, twist: -12 }, head: { pitch: 26, yaw: -8 }, hand_r: [8, 30, 12], hand_l: [6, 34, -11], foot_r: [-22, 2.5, 9], foot_l: [4, 2.5, -8], hands: { l: 'open', r: 'open' } },
    orig: 'struck low: doubled over with the hips driven back, the head down and both hands to the middle' },
  // ---- the juggle (docs/animation/juggle-plan.md; Game Design's rulings-2026-12-20 sections 2 and 3): a broken pack body in the air reacts to every blow. Nothing here has its feet planted; the outlines are kept far apart so each blow reads at game size
  jg_break_up: { sketch: { family: 'airborne_neutral', lean: -34, hips: [-4, 2, 0], spine: { lean: -18 }, head: { pitch: -30 }, hand_r: [-20, 72, 20], hand_l: [-12, 78, -18], foot_r: [20, 14, 8], foot_l: [5, 3.5, -7], hands: { l: 'open', r: 'open' } },
    orig: 'popped up and back by a light blow: the chest snapped open, the chin up, both arms flung behind, the legs left trailing below' },
  jg_break_drive: { sketch: { family: 'airborne_neutral', lean: 36, hips: [-10, 4, 0], spine: { lean: 22 }, head: { pitch: 24 }, hand_r: [32, 48, 14], hand_l: [28, 56, -12], foot_r: [19, 23, 8], foot_l: [14, 15.5, -7], hands: { l: 'open', r: 'open' } },
    orig: 'folded round a heavy blow and carried off along it: the hips leading, the head, arms and legs all dragging behind' },
  jg_hit_fold: { sketch: { family: 'airborne_neutral', lean: 46, hips: [-6, 6, 0], spine: { lean: 28 }, head: { pitch: 30 }, hand_r: [20, 36, 12], hand_l: [16, 42, -12], foot_r: [20, 36, 8], foot_l: [12, 28, -7], hands: { l: 'open', r: 'open' } },
    orig: 'struck in the middle in the air: balled up round the blow, the knees driven up to the chest' },
  jg_hit_arch: { sketch: { family: 'airborne_neutral', lean: -38, hips: [8, 4, 0], spine: { lean: -26 }, head: { pitch: -34 }, hand_r: [-34, 46, 22], hand_l: [-30, 58, -22], foot_r: [5, 5, 8], foot_l: [4.5, 5, -7.5], hands: { l: 'open', r: 'open' } },
    orig: 'struck from behind or below: bowed like a drawn bow, the hips thrown forward, the hands and feet left behind' },
  jg_hit_turn: { sketch: { family: 'airborne_neutral', lean: -10, hips: [0, 4, 0], spine: { lean: -6, twist: 46 }, head: { pitch: -8, yaw: -34 }, hand_r: [-28, 56.5, 12], hand_l: [20, 60.5, -6], foot_r: [26, 16, 8], foot_l: [-20, 11, -8], hands: { l: 'open', r: 'open' } },
    orig: 'spun by a glancing blow: the shoulders wrenched round, one arm across and one flung back, the legs scissored' },
  jg_hang: { sketch: { family: 'airborne_neutral', lean: -12, hips: [0, 2, 0], spine: { lean: -4 }, head: { pitch: -26, yaw: 14 }, hand_r: [-9, 32, 15], hand_l: [3, 33, -14], foot_r: [5, 2.5, 7], foot_l: [-10, 4, -7], hands: { l: 'open', r: 'open' } },
    orig: 'held up by the last blow and limp: the head lolled back, both arms and both legs hanging straight down' },
  jg_fall: { sketch: { family: 'tumble', lean: -72, hips: [-6, -4, 0], spine: { lean: -12 }, head: { pitch: 16 }, hand_r: [-7, 54.5, 16], hand_l: [-5, 50, -15], foot_r: [27, 44.5, 8], foot_l: [30, 35, -7], hands: { l: 'open', r: 'open' } },
    orig: 'left alone and dropping back first: the arms and legs trailing up above the body' },
  jg_bounce_rise: { sketch: { family: 'prone', lean: -62, hips: [-4, -16, 0], spine: { lean: 6 }, head: { pitch: 24 }, hand_r: [-20, 30, 22], hand_l: [-14, 38, -22], foot_r: [28, 20, 8], foot_l: [30, 8.5, -6], hands: { l: 'open', r: 'open' } },
    orig: 'off the ground again after the first landing: limp, the head hanging forward, the heels dragging' },
  jg_open: { sketch: { family: 'prone', lean: -58, hips: [-4, -27, 0], spine: { lean: 22 }, head: { pitch: 26, yaw: 8 }, hand_r: [-20, 5, 15], hand_l: [-2, 22, -8], foot_r: [16, 3, 9], foot_l: [24, 3, -9], hands: { l: 'open', r: 'open' } },
    orig: 'down but not out, open for a few more: propped on one elbow with the knees up and the head raised, so it never reads as the flat knock-out' },
  jg_slam_drive: { sketch: { family: 'tumble', lean: -54, hips: [-2, -10, 0], spine: { lean: 14 }, head: { pitch: 26 }, hand_r: [1, 68.5, 16], hand_l: [-5, 72.5, -17], foot_r: [29, 41.5, 8], foot_l: [23, 49, -7], hands: { l: 'open', r: 'open' } },
    orig: 'driven down from above: the middle goes first and everything else streams up behind it in a deep V' },
  jg_slam_hit: { sketch: { family: 'prone', lean: -90, hips: [-4, -31, 0], spine: { lean: 0 }, head: { pitch: 10 }, hand_r: [-20, 22, 30], hand_l: [-14, 24.5, -26.5], foot_r: [28, 18, 14], foot_l: [30, 9, -14], hands: { l: 'open', r: 'open' } },
    orig: 'the impact: flat on the back with every limb flung wide' },
  jg_air_reel_a: { sketch: { family: 'airborne_neutral', lean: -26, hips: [-6, 0, 0], spine: { lean: -16, twist: 18 }, head: { pitch: -26, yaw: 10 }, hand_r: [-14, 70, 20], hand_l: [1, 77, -18], foot_r: [6, 2, 8], foot_l: [-12, 8, -7], hands: { l: 'open', r: 'open' } },
    orig: 'struck high while off the ground and not yet broken: the head and arms thrown back, the legs dangling' },
  jg_air_reel_b: { sketch: { family: 'airborne_neutral', lean: 34, hips: [-10, 2, 0], spine: { lean: 18, twist: -12 }, head: { pitch: 26, yaw: -8 }, hand_r: [8, 30, 12], hand_l: [6, 34, -11], foot_r: [3, 5.5, 8], foot_l: [-10, 2, -8], hands: { l: 'open', r: 'open' } },
    orig: 'struck low while off the ground: doubled over, hands to the middle, the legs dangling' },
  jg_guard: { sketch: { family: 'upright', lean: 16, hips: [-1, -10, 0], spine: { lean: 8 }, head: { pitch: 10 }, hand_r: [24, 68, 9], hand_l: [26, 63, -9], foot_r: [-18, 2.5, 12], foot_l: [16, 2.5, -10], ...FIST },
    orig: 'a broad body shut behind both forearms, held upright side by side in front of the chin, the feet wide' },
  jg_guard_jolt: { sketch: { family: 'upright', lean: -2, hips: [-9, -9, 0], spine: { lean: 2 }, head: { pitch: 16 }, hand_r: [14, 66, 9], hand_l: [17, 61, -9], foot_r: [-18, 2.5, 11], foot_l: [9, 2.5, -9], ...FIST },
    orig: 'the blow taken on the forearms: pushed back over the rear foot, the arms still up' },
};

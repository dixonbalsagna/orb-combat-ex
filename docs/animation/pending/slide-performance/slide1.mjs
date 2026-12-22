// The proud slide (Animation, 2026-12-22, docs/animation/slide-performance.md): its seven beats and the short slide's one shape. Played by AnimFighter._slide_layer (OFF: --slide-proud).
// The body's own frame, x the way he faces. He is thrown backwards, so he travels toward -x with his boots toward the foe (+x).
const OPEN = { hands: { r: 'open', l: 'open' } };
const one = (family, sketch, orig) => ({ dur: 1, phases: [{ id: 'k', sketch: { family, ...sketch, ...OPEN }, orig }] });

export const sequences = {
  flat: one('airborne_extended', { lean: -86, hips: [0, -29, 0], spine: { lean: -4, twist: 8 }, head: { pitch: -6, roll: 8 },
    hand_r: [-25, 19, 21], hand_l: [-24, 8, -22], foot_r: [31, 14, 10], foot_l: [28, 4, -10] },
    'flat on the back, one long low bar from boots to flung hands: the one ugly moment'),
  turn: one('airborne_neutral', { lean: 10, hips: [0, -4, 0], spine: { lean: 6, twist: -34 }, head: { pitch: 4, yaw: 24 },
    hand_r: [30, 52, 14], hand_l: [-19, 51, -11], foot_r: [16, 22, 10], foot_l: [-24, 5, -9] },
    'righting himself off the bounce: upright in the air, arms flung wide fore and aft, one knee up'),
  stand: one('slide_brake', { lean: -12, hips: [-2, -7, 0], spine: { lean: -4, twist: 12 }, head: { pitch: -4 },
    hand_r: [25, 65.5, 12], hand_l: [-22, 48.5, -21], foot_r: [21, 2.5, 10], foot_l: [-13, 2.5, -9] },
    'up into the slide: reared back on two stiff legs, one palm thrust out ahead as if to stop by will'),
  pitch: one('airborne_extended', { lean: -56, hips: [-2, -16, 0], spine: { lean: -14, twist: -14 }, head: { pitch: 18 },
    hand_r: [-7, 54, 15], hand_l: [-53, 38.5, -16], foot_r: [18, 46, 9], foot_l: [28, 2.5, -9] },
    'a heel caught: tipping over backwards, arms flung wide, one leg kicked high, the other heel still on the ground'),
  sprawl: one('airborne_extended', { lean: -50, hips: [0, -29, 0], spine: { lean: -6, twist: 14 }, head: { pitch: 26 },
    hand_r: [-31, 9, 18], hand_l: [-33, 6, -15], foot_r: [18, 35, 10], foot_l: [30, 23, -9] },
    'down on hip and elbow, the legs thrown past: one clean vee, the chest up one side and both legs straight up the other, propped behind'),
  claw: one('slide_brake', { lean: 56, hips: [-10, -24, 0], spine: { lean: 14, twist: 18 }, head: { pitch: -38, yaw: 8 },
    hand_r: [24, 6, 12], hand_l: [-11, 40, -19], foot_r: [4, 1, 10], foot_l: [-38, 3, -9] },
    'braced low: one long diagonal from the leg propped straight out behind to the near hand down on the ground in front, the face up'),
  ride: one('slide_brake', { lean: -4, hips: [-2, -3, 0], spine: { lean: -6, twist: 14 }, head: { pitch: -10 },
    hand_r: [12, 34, 18], hand_l: [-12, 34, -20], foot_r: [17, 2.5, 10], foot_l: [-21, 2.5, -9] },
    'up again: tall, legs wide and straight, chest out, chin up, not looking down'),
  short: one('slide_brake', { lean: 8, hips: [-5, -19, 0], spine: { lean: 0, twist: 16 }, head: { pitch: -14 },
    hand_r: [18, 30, 20], hand_l: [-11, 31, -20], foot_r: [16, 2.5, 10], foot_l: [-20, 3, -9] },
    'the short slide: down on one knee, chin up, hands low and open; he gives the ground a knee and nothing else'),
};

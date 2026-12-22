// The proud slide (Animation, 2026-12-22, docs/animation/slide-performance.md): its six beats and the short slide's one shape. Played by AnimFighter._slide_layer (OFF: --slide-proud).
// The body's own frame, x the way he faces. He is thrown backwards, so he travels toward -x with his boots toward the foe (+x).
const OPEN = { hands: { r: 'open', l: 'open' } };
const one = (family, sketch, orig) => ({ dur: 1, phases: [{ id: 'k', sketch: { family, ...sketch, ...OPEN }, orig }] });

export const sequences = {
  flat: one('airborne_extended', { lean: -78, hips: [0, -26, 0], spine: { lean: -8, twist: 10 }, head: { pitch: -10, roll: 12 },
    hand_r: [-25, 19, 21], hand_l: [-24, 8, -22], foot_r: [30, 18, 10], foot_l: [26, 6, -10] },
    'flat on the upper back, arms flung past the head, boots up: the one ugly moment'),
  turn: one('airborne_neutral', { lean: 12, hips: [0, 6, 0], spine: { lean: 14, twist: -30 }, head: { pitch: 4, yaw: 24 },
    hand_r: [22, 58, 18], hand_l: [-12, 49, -19], foot_r: [6, 18, 9], foot_l: [-10, 28, -9] },
    'turning in the air off the bounce: legs snapped under, one arm thrown across to drag the body round'),
  stand: one('slide_brake', { lean: 20, hips: [-4, -8, 0], spine: { lean: 6, twist: 8 }, head: { pitch: -2 },
    hand_r: [27, 54, 14], hand_l: [4, 36, -18], foot_r: [17, 2.5, 10], foot_l: [-15, 2.5, -9] },
    'standing up into the slide, one hand held out as if to stop by will'),
  pitch: one('airborne_extended', { lean: -44, hips: [-2, -16, 0], spine: { lean: -12, twist: -14 }, head: { pitch: 16 },
    hand_r: [0, 57, 18], hand_l: [-20, 44, -22], foot_r: [24, 24, 10], foot_l: [-10, 3, -9] },
    'a heel caught: tipping over backwards, the free leg kicked up, both arms thrown'),
  claw: one('slide_brake', { lean: 30, hips: [-6, -18, 0], spine: { lean: 14, twist: -22 }, head: { pitch: -16, yaw: 8 },
    hand_r: [-13, 42, 23], hand_l: [22, 7, -10], foot_r: [9, 2.5, 10], foot_l: [-31, 3, -9] },
    'one long low diagonal: one leg propped straight out behind, the fingers clawing a line in front, the other knee up, the face level'),
  ride: one('slide_brake', { lean: 6, hips: [-2, -8, 0], spine: { lean: 0, twist: 14 }, head: { pitch: 2 },
    hand_r: [12, 34, 18], hand_l: [-8, 34, -18], foot_r: [15, 2.5, 10], foot_l: [-16, 2.5, -9] },
    'riding out the last of it on both boots, upright, not looking down'),
  short: one('slide_brake', { lean: 8, hips: [-5, -19, 0], spine: { lean: 0, twist: 16 }, head: { pitch: -14 },
    hand_r: [18, 30, 20], hand_l: [-11, 31, -20], foot_r: [16, 2.5, 10], foot_l: [-20, 3, -9] },
    'the short slide: down on one knee, chin up, hands low and open; he gives the ground a knee and nothing else'),
};

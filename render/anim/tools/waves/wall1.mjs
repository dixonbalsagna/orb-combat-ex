// A sent body meets a building (Game Design, docs/design/rulings-2026-12-19.md section 2; Orb: "fighters treated as ballistic projectiles when hit hard enough"): the body's side of it, played by
// AnimFighter._wall_layer from the sim's building_hit event (docs/animation/wall-body.md). One set on the one skeleton. Every sketch is in the body's own frame, x the way he faces.
//   back.*  the wall is behind him (he is thrown back into it, the usual case: a launched body faces whoever hit him)
//   face.*  the wall is ahead of him
// hit: the moment of contact. stuck: held in the wall. pry: working loose. peel: coming off it. burst: going through. off: coming back off a bounce. brace: the last ticks before a face.
// Prefix wh. Legal: no arms crossed, no hand drawn to a hip. Originality: no franchise pose; every pose has an _orig line.
const OPEN = { hands: { r: 'open', l: 'open' } };
const one = (family, sketch, orig) => ({ dur: 1, phases: [{ id: 'k', sketch: { family, ...sketch, ...OPEN }, orig }] });

export const sequences = {
  back_hit: one('airborne_extended', { lean: -14, hips: [-9, 2, 0], spine: { lean: -8, twist: 16 }, head: { pitch: -18, yaw: 12 },
    hand_r: [13, 76, 20], pole_hand_r: [2, 68, 34], hand_l: [10.1, 48.8, -17], foot_r: [18, 22, 10], foot_l: [8, 8, -9] },
    'thrown back into the wall: the back stopped dead, one arm flung up and one out low, the legs still going, the head snapped back to the brick'),
  back_stuck: one('airborne_extended', { lean: -10, hips: [-11, 0, 0], spine: { lean: -6, twist: 14, bend: 7 }, head: { pitch: 12, roll: 20 },
    hand_r: [-14, 74, 24], pole_hand_r: [2, 66, 36], hand_l: [-14, 36, -26], foot_r: [12.5, 9.6, 9.5], foot_l: [-8, 14, -9] },
    'held in the hole he made: flat on his back against it, one arm flung up where it struck and one out low, the head fallen to one side, one knee bent and a leg hanging'),
  back_pry: one('airborne_neutral', { lean: 10, hips: [-9, 0, 0], spine: { lean: 16, twist: -14 }, head: { pitch: -2, yaw: 10 },
    hand_r: [26, 62, 17], hand_l: [-8, 46, -20], foot_r: [6, 6, 9], foot_l: [-15, 20, -8], pole_foot_l: [10, 2, -2] },
    'working loose: a sole and a palm planted on the wall behind him, the shoulders dragged forward out of it, the head coming up, one arm reaching'),
  back_peel: one('airborne_extended', { lean: 28, hips: [1, -2, 0], spine: { lean: 12, twist: -8 }, head: { pitch: 8 },
    hand_r: [24, 34, 18], hand_l: [21, 48, -18], foot_r: [-12, 16, 9], foot_l: [-3, 6, -8] },
    'coming off the wall: tipping out and forward, the hips leaving last, the legs trailing where the foot pushed from'),
  back_burst: one('airborne_extended', { lean: 26, hips: [-12, 4, 0], spine: { lean: 28, twist: 12 }, head: { pitch: 26, yaw: 14 },
    hand_r: [26, 62, 18], hand_l: [23, 38, -18], foot_r: [17.9, 24.3, 8.4], foot_l: [13, 32, -9] },
    'going through it back first: folded at the middle round the broken edge, the chin tucked, arms and legs left behind him'),
  back_off: one('airborne_extended', { lean: 18, hips: [2, 0, 0], spine: { lean: -8, twist: 10 }, head: { pitch: -18 },
    hand_r: [12, 78, 22], pole_hand_r: [2, 66, 34], hand_l: [12, 54, -22], foot_r: [-10, 12, 9], foot_l: [-3, 27, -9] },
    'coming back off the wall: the chest thrown out, the head and the limbs a beat behind, still where the wall was'),
  face_hit: one('airborne_extended', { lean: 8, hips: [8, 2, 0], spine: { lean: -8, twist: -16 }, head: { pitch: -12, yaw: 36 },
    hand_r: [19, 82, 18], hand_l: [20, 52, -18], foot_r: [15, 22, 9], pole_foot_r: [10, 0, 3], foot_l: [-4, 6, -9] },
    'into the wall chest first: flat against it, the cheek turned, one hand high and one at the shoulder, a knee driven into the brick'),
  face_stuck: one('airborne_neutral', { lean: 12, hips: [9, -4, 0], spine: { lean: 4, twist: -10, bend: 5 }, head: { pitch: 18, yaw: 42, roll: -8 },
    hand_r: [20, 62, 16], hand_l: [20, 38, -14], foot_r: [11, 9, 9], foot_l: [-5, 3, -8] },
    'held face to the wall: leaning on it from the cheek down, the hands dragging where they struck, the legs loose under him'),
  face_pry: one('airborne_neutral', { lean: -6, hips: [3, -2, 0], spine: { lean: -12, twist: 8 }, head: { pitch: -4, yaw: 12 },
    hand_r: [20, 62, 15], hand_l: [20, 55, -15], foot_r: [16, 24, 8], pole_foot_r: [10, 0, 3], foot_l: [-7, 6, -8] },
    'pushing himself off it: both palms and a sole flat on the wall, the elbows opening, the chest and head peeling away'),
  face_peel: one('airborne_extended', { lean: -22, hips: [-5, 0, 0], spine: { lean: -6, twist: 10 }, head: { pitch: 14 },
    hand_r: [16.3, 58.6, 19.8], hand_l: [11.9, 70.8, -18.7], foot_r: [13, 14, 9], foot_l: [4, 6, -8] },
    'falling back off the wall: the shoulders going first, the hands letting go of it last'),
  face_burst: one('airborne_extended', { lean: -4, hips: [10, 4, 0], spine: { lean: -20, twist: -10 }, head: { pitch: -6, yaw: 20 },
    hand_r: [10, 74, 28], hand_l: [8, 46, -28], foot_r: [-17, 24, 9], foot_l: [-9.1, 10.3, -8.8] },
    'going through it chest first: bowed backward, the hips leading, arms thrown wide and legs dragging'),
  face_off: one('airborne_extended', { lean: -22, hips: [-2, 0, 0], spine: { lean: -10, twist: -12 }, head: { pitch: -24, yaw: 8 },
    hand_r: [15.4, 50.7, 18.7], hand_l: [18.4, 65.7, -18.8], foot_r: [19, 18, 9], foot_l: [10, 8, -8] },
    'bounced off face first: the head snapped back, the arms and legs left out in front toward the wall'),
  brace: one('airborne_neutral', { lean: 16, hips: [0, 5, 0], spine: { lean: 24, twist: 12 }, head: { pitch: 28, yaw: 16 },
    hand_r: [21, 68, 13], hand_l: [23, 56, -13], foot_r: [13, 23, 9], foot_l: [0, 17, -8] },
    'the last moment before the wall: curled tight, the forearms up beside the head, the knees drawn in, the shoulder turned to take it'),
  roof_off: one('airborne_extended', { lean: -30, hips: [0, -4, 0], spine: { lean: 8, twist: 14 }, head: { pitch: 22 },
    hand_r: [19.4, 70, 18.1], hand_l: [17.3, 61.5, -18.9], foot_r: [25, 28, 10], foot_l: [17, 8, -9] },
    'going off the edge of a roof: the hips dropping past it, the hands coming up to catch at nothing, the legs kicking over'),
};

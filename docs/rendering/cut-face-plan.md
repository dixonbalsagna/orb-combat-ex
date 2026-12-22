# The cut face: three answers before it is drawn

Rendering, 2026-12-22, for the EP. The picture to build to is Art's `art/concepts/broken-ground/throw-folded-range.png` (notes: "For Rendering" in `docs/art/rock-kinds.md`; the rule: `docs/art/broken-ground.md`, "From the fight's own camera"). **From reading the code and doing sums. Nothing here has been drawn or run.**

## The answers

**1. Can it be a picture change only? Yes.** Every pixel below the fighters' line already belongs to the near ground. For each one the shader can work out where the eye's ray crosses the fighters' own plane, and at what height. If the ground on the line there has been dug, and the crossing is under the line by no more than 0.75 of how deep it is dug, the pixel shows the rock at that height instead of the pressed-down near ground. No new shapes, no sim, no record. It needs one more row in the texture that already carries the line's heights: the ground as it was before the digging. The bent beds themselves need World's bones; until then the face shows today's crater bands, level by height.

**2. How does it start and stop without popping?**

| Where it could pop | Why it doesn't |
| :--- | :--- |
| At a hole's edge | Its height is a share of the depth at that spot, so it is nothing at the lip and grows from there. It starts at 8 units deep, where the bands do, measured from 8 |
| When a hole opens | **One thing to build.** The drawn bowl opens over 0.25 s; the line's heights take the full depth at once. The face must use the opening depth, or it is full height a quarter of a second early |
| When the view swings round the planet | The line crosses the hole somewhere else each frame, and the depth there changes smoothly. The swing's own first and last frames already ease over 10 frames |
| When the camera zooms | The line's points sit on the planet, and a change of their spacing already eases the same way |

**3. What does it do to the dark band? It covers it, except close to the lips.** The band is the near half of the hole and its near lip, pressed flat under the sight line into a strip about 0.03 of its depth tall. For a skid 8 body heights wide that strip is about 11 units on the line; the face over a trench 1.6 deep is 90. For a crater 9.5 in radius and 3.9 deep, about 43 against 219. Below the face, the eye sees the unbroken ground beyond the near lip, as in Art's picture. In the last stretch before each lip the face is shorter than the strip, so a sliver of band stays there. A crater that lies wholly in front of the line isn't touched.

## A heap on the line

The near ground is already laid out from the old level: the line's heights leave out anything heaped up. What's missing is the heap's front. It must be solid from its top down to the old level, so the same ray test runs upward: between the old level and the heap's top, show loose earth.

## How it would be built

1. The line's texture gains the old ground and the opened share of each hole. Behind a switch, off.
2. The test and the bands in the tile ground's fragment, only for pixels in front of the line. A lit edge 2 to 3 pixels wide along the line, darker going down in three hard steps, never under Art's darkest tone.
3. The heap's front.
4. World's bent beds in place of the level bands, when the bones can be read.

**Checks before it is called done:** a row that fails without it (a dug line: the pixel under it is rock; a line not dug: nothing changes, byte for byte), a hole opening frame by frame, a swing across a hole, both flash modes, and the side-by-side against main and against Art's picture.

**Cost, a guess:** two or three texture reads for a pixel in front of the line, inside the 0.2 ms Performance allows for the layers in crater walls. To be measured in a quiet window.

## Risks

- **A wide face is a new large area that can flash.** A hole opening under the fighters puts a pale band across the foot of the picture. The 0.25 s opening and dull beds are what keep it down, and it has to be read.
- **At the usual size a full rock crater is wider than the picture,** so neither taper shows and the face is a plain band along the bottom. That is a matter of size, not of paint (Art says the same).
- The eye reads the face as a wall right at the fighters' feet. Their shadow and dust fall on the ground behind the line, so nothing may be drawn on the face as though it were floor.

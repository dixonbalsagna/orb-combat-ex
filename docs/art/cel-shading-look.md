# Cel shading: how the 3D fighters should look (the look half)

Owner: Art Director. 2026-12-21. For Orb. Research writes the technique half. It builds on `style-guide.md` §1 and §5 (masks there are parked). **A brief to test on a real model, not yet proven in the engine.**

**The aim:** a 3D fighter that reads as a drawing, at every angle it turns to.

- **Tones.** Three flat ones per colour: shade, base, and a thin light edge. Hard borders, no gradients. The shade is darker and leans blue-violet; the light leans warm.
- **Where shadow falls.** One light, from the front and above, that stays put on screen. Shadow goes under the brow and chin, under overhangs, and over the whole of a far arm or leg. It never draws stripes across a chest or face. Where the true shape gives a messy shadow, we paint the shape we want.
- **Lines.** A thick dark line round the outside; a line about half as thick inside, only where one part crosses another or the material changes. None along the edge of a shadow. Near-black with a tint, never pure black. Far off, inside lines go first.
- **Faces.** Lit more simply than bodies: one shadow shape at most. Eyes and teeth are never shaded. Expressions are drawn, not sculpted.
- **Painted or lit.** Painted on: eyes, mouths, seams, rivets, scratches, cloth folds. Lit live: the shade split, the light edge, and whatever a transformation or aura changes.
- **The world behind.** Quieter than the fighters: thinner lines or none, less contrast, softer colour, haze with distance. Nothing in it uses a fighter's brightest colour. Fighters are the hardest-edged things on screen.

**The test:** a still of the model beside its drawing, at fight size and far off. If it looks like a toy or a smooth game render, it fails.

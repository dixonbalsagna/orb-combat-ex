# Campaign toy: the band map and the flat map (Art, 2026-12-13)

Brief: the EP's. Orb picked the globe, so these two views are judged as fallbacks: for small windows, and for anyone who can't follow a turning globe. Read from the drawing code (`mapA`, `mapC`, `band`, `epCard`, `flatDots`) and the two stills I took on 10 December. **Nothing was run tonight** (Orb is testing on this PC), so this is a read of code, and the sketches (`art/concepts/campaign/maps-sketch.svg`, built by `maps-sketch.mjs`) are layout boxes I have not seen rendered. No fighters; nothing for a public page.

## Band map (A)

**Reads.** The ring unrolled side-on is how the game itself is seen. Heights say hills and peaks, the city and town marks stand on it, "You" and player two sit on their own lane, and the next fights drop from labels onto the ground.

**Doesn't.** 164 separate bars with gaps read as a bar chart, not a landscape. There is no sky, so it looks like a different product from the cards. The five role boxes repeat the cards' five dots in another style, and the episode cards Orb asked for are not on this view at all. The inset globe, 92 pixels across, is too small to help.

**Smallest change to join the family** (sketch 1):
1. Draw each run of one colour as one filled shape with no gaps.
2. Put the cards' three flat sky bands behind the land, at the lit fight's time of day.
3. Replace the five role boxes with a row of the episode cards (the tight size already in `epCard`). Same information, same style, and Orb's cards are on every view.

## Flat map (C)

**Reads.** Already the closest to the globe: the cards are across the top, and the numbered pins, dot land, marks and legend are the globe's.

**Doesn't.** The cards are tall and carry two text lines and a chip each, so the map is squeezed to 250 pixels tall. It draws only about 62 degrees north to 62 south, so places and routes near the poles vanish without a word. A route that crosses the edge of the map simply stops. Dots are all one size, so it reads as a flat sticker (fine for a fallback).

**Smallest change** (sketch 2):
1. Use the globe's compact card (picture, title, dots); keep the chip and the two lines on the lit card only. The map gains about 100 pixels.
2. Where a line leaves one edge, put a small `›` there and `‹` where it comes back ("the map wraps", as the band says).
3. For a place or route beyond the drawn latitudes, a small triangle on the top or bottom edge with its name.

## Which fallback for what

- **Can't follow a turning globe:** offer the **flat map**. It holds everything at once and never moves. Turning "Reduce motion" on stops the globe easing, but does not show the far side; the flat map does.
- **Small windows:** neither view is enough on its own, because the toy shrinks the whole 1280 x 720 screen. At 800 x 600 (scale 0.625) the 14-pixel text becomes about 9 pixels. **A rule for below scale 0.75** (sketch 3): one large lit card, the other episodes as single lines, a simple band strip with only "You" and the next fight, type at least 14 pixels after scaling, no place names on the map. This is layout work, not new art.

## For the stand-in, in order

1. Cards on the band view, in place of the role boxes. 2. One-shape land runs and sky bands on the band. 3. Flat map: shorter cards, wrap arrows, edge pins. 4. The under-0.75 rule. Each keeps the globe's card, marks and colours, so there is one family.

# Our flash analyser against the published standards

Research & Prototyping, 2026-12-01, for the EP and Legal. An independent read of `tools/flash/` (`wcag.js`, as described in `docs/tools/flash-check.md`) against WCAG 2.2, ITU-R BT.1702-3, Ofcom's guidance, the Harding analyser and ISO 9241-391. Paper only: no game run and no capture. The one test here feeds made-up frames to our analyser. **This is evidence for Legal, not a ruling. Safety is Legal's call.**

**The short answer.**
- **Our analyser matches WCAG's numbers** (the 10% change, the darker state under 0.80, three a second, 25% of a 341 x 256 window, and the red test).
- **It is stricter than any of the standards in one way they don't ask for:** it judges each pixel on its own, so a camera moving smoothly over a still, high-contrast grid reads as many flashes.
- **The broadcast standard treats that as a pattern, and exempts it when it moves smoothly in one direction.**
- **The same analyser is blind to the separate pattern hazard** that the standard does restrict: patterns that are still and large, or that shake back and forth.
- So the 18 Reduce-mode fails, nearly all camera motion over grids, may mostly be the analyser counting motion as flashing. A second analyser on a few of those clips would settle that.

**How far to trust this.** I read the WCAG 2.2 text and the full ITU-R BT.1702-3 PDF. I could not read Ofcom's guidance (its server refused automated reads), ISO 9241-391 (sold, not free) or the Harding analyser's method (not published), so those rows rely on summaries and on what the ITU text says about them. The synthetic test is one made-up facade at one size, not the game.

## 1. What each reference counts

| | What a flash is | The area that counts | The rate | Patterns |
| :--- | :--- | :--- | :--- | :--- |
| **WCAG 2.2, SC 2.3.1** (Legal's condition) | "A pair of opposing changes in relative luminance of 10% or more", the darker state below 0.80. A transition is from a peak to the next valley in a plot of luminance against time | Flashes "occurring concurrently" over at most 0.006 sr, **25% of any 10-degree field**. Estimated as a 341 x 256 rectangle at 1024 x 768 (87,296 px), about 1/9 of that screen | No more than 3 a second | **None.** One exception: a fine, balanced pattern (white noise, a checkerboard with squares under 0.1 degree) doesn't break the thresholds. Motion, scrolling and panning aren't mentioned |
| **WCAG 2.3.2** (AAA) | No flashes over 3 a second at any size | | | |
| **ITU-R BT.1702-3** (2023, the broadcast standard) | A pair of opposing changes of **20 cd/m2 or more** with the darker image below 160 cd/m2, assuming peak white is 200 cd/m2. That's the same 10% and 0.80. Red: "a transition to or from a saturated red" | **The combined area of concurrent flashes over 25% of the displayed screen area**: the whole screen, about 9 times WCAG's window | More than 3 a second (six changes) fails. Flashes whose leading edges are 334 ms or more apart are acceptable at 60 Hz, "irrespective of their brightness or screen area". Isolated single, double or triple flashes are fine. Over five seconds of flashing "might constitute a risk" even within the limits. Fast cuts count only "if they result in areas of the screen that flash" | **Guideline 2, a separate hazard:** light and dark stripes of any orientation, including rows of repeated elements. Those that change direction, oscillate, flash or reverse contrast are "more likely to be harmful than if they are stationary". **The informative attachment "used by some administrations":** more than five light-dark pairs, at flash contrast, harmful if **still and over 40% of the screen**, or **changing direction, oscillating, flashing or reversing and over 25%.** "If the patterns obviously flow smoothly across, into, or out of the screen in one direction they are exempt from restriction" |
| **Ofcom** (UK broadcasting) | The ITU text is the international form of Ofcom's guidance. I couldn't read Ofcom's own document. A search excerpt of its legacy note has the same "more than five light-dark pairs" and polka-dot wording | As ITU, by the excerpt | As ITU | As ITU's attachment, by the excerpt; the exemption wording wasn't in it |
| **ISO 9241-391:2016** | Not read: it's sold. Its scope is flashing **and regular patterns** in any displayed image, and WCAG 2.2 cites it for its red-flash definition | | | Covered, details unread |
| **Harding analyser** (commercial) and **PEAT** (free for web content, on a licensed engine) | Harding implements Ofcom's guidelines. It logs luminance flashes, red flashes and **spatial patterns** as separate tests. Its method isn't published | | | A separate test |
| **IRIS** (Electronic Arts, open source, BSD-3) | Its README lists luminance flashes, red saturation flashes and "spatial patterns (with clear contrast and regularity)". It doesn't name which guidelines | Not checked | Over 3 a second fails | A separate test |

## 2. Ours against them

| Our rule | Standards | Verdict |
| :--- | :--- | :--- |
| A change of 0.10 relative luminance, the darker below 0.80 | WCAG exactly. ITU's 20 cd/m2 below 160, with peak white at 200, is the same | **Matches.** Ours reads stored sRGB values, not a measured screen (our doc says so) |
| More than 3 a second fails. Our gate is 2.5, plus two sensitivity readings that must stay at or under 3 | Both standards: more than 3 fails | **The limit matches. The gate is stricter by design** (Legal RL-119, RL-318). In the 30 November baseline, 5 of the 18 fails are at exactly 3, which is within both standards and over our gate |
| 25% of a 341 x 256 window anywhere | WCAG exactly. ITU: 25% of the whole screen | **Matches WCAG,** which is about 9 times stricter than broadcast on area. WCAG's window assumes desk distance |
| **Each pixel judged alone.** A change is a pixel moving 0.10 above its lowest or below its highest of the last second. Pixels turning the same way on consecutive frames are added together into one area | Both standards speak of **areas** of the picture flashing: "areas of the screen that flash", "the darker and the brighter images". Neither defines a flash pixel by pixel, and neither mentions motion. The ITU's measurement is a spot photometer on the screen, or the video level | **Stricter in a way they don't ask for.** When a camera moves over a still grid, every pixel an edge passes over brightens and darkens, though no area of the picture gets brighter or darker. Our analyser adds those pixels up across frames into one area, which isn't what "concurrently" describes. See the test below |
| The two-second memory reading | Our doc says the broadcast method follows a luminance transition "from one direction reversal to the next with no time limit" | **I didn't find that in BT.1702-3's text.** It defines a flash as a pair of opposing changes and nothing more about timing, beyond the 334 ms rule. The reading is still a reasonable sensitivity check, but the doc's reason for it should be sourced or dropped |
| Red: R/(R+G+B) at 0.8 or more, and a u'v' difference over 0.2 | WCAG 2.2's newer working definition exactly. ITU says red needs "more explicit definitions" | **Matches WCAG** |
| No pattern test | ITU Guideline 2 and its attachment; Harding, ISO and IRIS all test patterns | **A gap.** Our own doc lists it ("no pattern analysis") |
| Nothing about long sequences | ITU: over five seconds may be a risk even within the limits | **A gap,** small for a game where flashing comes and goes |

## 3. The test: a smooth pan over a still grid

`research/flash-standards/synth-pan.js` sends made-up frames through our analyser (`tools/flash/wcag.js` `analyse`, default settings). The scene is a facade of dark windows (relative luminance 0.03) on a pale wall (0.45), cells 24 x 20 px with windows 12 x 10, at 512 x 384. The analyser scales its window to that size, so pixel speeds double at 1024 wide. Each run is 240 frames at 60 a second.

| Frames | Primary | Area 15% lower | 2 s memory |
| :--- | ---: | ---: | ---: |
| The facade, still | 0 | 0 | 0 |
| Panning smoothly, 2 px a frame at 1024 wide | 0 | 0 | 0 |
| **Panning smoothly, 8 px a frame at 1024 wide (480 px a second)** | **10** | **10** | **10** |
| Panning smoothly, 16 px a frame at 1024 wide | 0.5 | 0.5 | 0.5 |
| The same 8 px pan at low contrast (0.30 to 0.45) | 10 | 10 | 10 |
| Fine stripes (8 px), panning 4 px a frame at 1024 wide | 30 | 30 | 30 |
| **Control:** the still facade, the whole frame flashing at 4 Hz | **4** | 4 | 4 |
| **Control:** a plain field panning | 0 | 0 | 0 |

**What it shows.**
- **A smooth, one-direction pan over a still grid fails our analyser by a wide margin.** In the 8 px pan, the average brightness of each window-sized area moves by 0.005, against the 0.10 a flash needs. The control flash moves it by 0.23 and reads correctly as 4.
- **The count depends on how the speed lines up with the grid's spacing** (0, then 10, then 0.5 as the speed rises), not on anything about risk. That would explain why camera caps and shake limits "changed nothing": a slower or capped camera can land on a worse speed as easily as a better one.
- **Lowering the contrast to a step of 0.15 didn't help,** because each pixel still crosses the 0.10 line.

**Its limits:** one made-up pattern, one size, no motion blur, no game. It shows what the counting rule does with motion, not what any of our clips contain.

## 4. Moving patterns, and how a game should treat them

**The standards are clear on the shape of the risk, even where the numbers are only "used by some administrations":**
- **Still, large patterns are a hazard of their own:** over five light-dark pairs at flash contrast, covering over 40% of the screen.
- **Patterns that oscillate, change direction, flash or reverse contrast are worse:** the limit drops to 25% of the screen. In a 1977 study of people with television epilepsy, 22 were sensitive to vibrated patterns and 11 to static ones.
- **Patterns that flow smoothly in one direction, across, into or out of the screen, are exempt.**

**What that means for our camera, by my reading. Legal rules on it:**
- **Smooth follows, pans and zooms over window rows and building edges:** a pattern flowing in one direction. Exempt in the broadcast attachment, not a flash in either standard's wording, but counted as flashes by our analyser.
- **Camera shake, back-and-forth framing and quick reversals over a grid:** an oscillating pattern. A real hazard if the grid covers over 25% of the screen at flash contrast. Our analyser happens to fail these too, for the wrong reason, and wouldn't catch a slow sway.
- **Splits, panes and cut-ins opening or closing, and blasts:** areas of the picture really changing, so flashes in both standards. Our analyser is right to count them.
- **A large still grid** (a city filling the screen in a still moment): a pattern hazard over 40% of the screen. Our analyser can't see it at all.

## 5. Recommended next step

1. **Read three or four failing clips with a second analyser before any more game work aimed at the count.** I'd pick clips coded M only (rushcity, ai-104, ai-PROTAGONIST-100, ai-7) and one control that passes. **IRIS** is open source and free, and tests flashes and patterns separately. **PEAT** is free for web content only, so its licence for a game needs checking. **Harding** costs money, which is Orb's decision. If the second analyser passes clips that ours fails, the 18 fails mostly measure our counting rule. Tools would run it.
2. **Ask Legal to rule on how G4 counts motion over a still pattern.** One reading consistent with the texts:
   - a flash means an *area* whose average brightness rises and falls by the 0.10 line, tested within WCAG's window;
   - moving patterns go to a pattern test per ITU's attachment (five pairs, 25% oscillating, 40% still, smooth one-direction flow exempt).

   That would loosen the count only for motion the standards exempt, and add the pattern test we lack today. **That's Legal's call, and the analyser change would be Tools'.**
3. **Two game-side changes that help under any reading:**
   - **Camera:** no shake or back-and-forth over large grids. Camera's reduced-no-shake park is already this.
   - **Art:** lower the contrast of repeating window rows at a distance, since the pattern rule uses the flash contrast.
4. **Tidy the analyser's own doc:** source the "broadcast method" sentence behind the two-second reading, or drop it.

## Sources

- [W3C, Understanding WCAG 2.2 SC 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html) and [the WCAG 2.2 Recommendation's glossary](https://www.w3.org/TR/WCAG22/#dfn-general-flash-and-red-flash-thresholds).
- [ITU-R BT.1702-3 (11/2023), PDF](https://www.itu.int/dms_pubrec/itu-r/rec/bt/R-REC-BT.1702-3-202311-I!!PDF-E.pdf): Guideline 1, Guideline 2, Attachment 1 to Annex 1 and Annexes 2 and 3, read in full.
- [Ofcom's legacy guidance note on flashing images and regular patterns](https://www.ofcom.org.uk/__data/assets/pdf_file/0021/16248/gn_flash.pdf): not read (refused); search excerpt only.
- [ISO 9241-391:2016](https://www.iso.org/standard/56350.html): the summary page only.
- [Harding test, Wikipedia](https://en.wikipedia.org/wiki/Harding_Test) and [hardingfpa.com](https://hardingfpa.com/); [PEAT at the Trace Center](https://trace.umd.edu/?p=719).
- [electronicarts/IRIS on GitHub](https://github.com/electronicarts/IRIS).
- [Stefánsson, Darby, Wilkins, Binnie and others, "Television epilepsy and pattern sensitivity", BMJ 1977](https://pmc.ncbi.nlm.nih.gov/articles/PMC1630982): abstract only.

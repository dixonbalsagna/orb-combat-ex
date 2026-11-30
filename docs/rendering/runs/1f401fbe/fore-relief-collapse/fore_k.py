# SCRATCH (Rendering, 2026-11-30): fore-relief and collapse-reduced, a trial switch (scratch trees only). The near ground in front of the fighter
# plane is mixed toward the biome's shade tone by FORE_TONE_K (0.55) over FORE_TONE_RAMP of depth; collapse's new pair is its lit faces (Y 0.165)
# giving way to the road (0.061) as the camera moves, 0.104 against the 0.1 line. ?foretonek=K sets that share for the run. Run from a tree's root.
import sys

def rd(p):
    s = open(p, encoding='utf-8', newline='').read()
    return s, ('\r\n' if '\r\n' in s else '\n')

def rep(s, old, new, p, nl):
    old = old.replace('\n', nl); new = new.replace('\n', nl)
    if s.count(old) != 1:
        sys.exit('anchor %d times in %s: %r' % (s.count(old), p, old[:80]))
    return s.replace(old, new)

p = 'render/core/tile_ground.gd'
s, nl = rd(p)
s = rep(s, "static var fore_relief: bool = RenderLook.FORE_RELIEF",
        "static var fore_tone_k: float = RenderLook.FORE_TONE_K   # SCRATCH: ?foretonek=K, the trial\nstatic var fore_relief: bool = RenderLook.FORE_RELIEF", p, nl)
s = rep(s, '\tmat.set_shader_parameter("fore_tone_k", RenderLook.FORE_TONE_K)\n', '\tmat.set_shader_parameter("fore_tone_k", fore_tone_k)\n', p, nl)
open(p, 'w', encoding='utf-8', newline='').write(s)

p = 'render/core/main.gd'
s, nl = rd(p)
s = rep(s, '\tRenderTileGround.fore_relief = RenderLook.FORE_RELIEF and not args.has("noforerelief")',
        '\tRenderTileGround.fore_tone_k = float(args["foretonek"]) if args.has("foretonek") else RenderLook.FORE_TONE_K   # SCRATCH: the trial\n'
        '\tRenderTileGround.fore_relief = RenderLook.FORE_RELIEF and not args.has("noforerelief")', p, nl)
s = rep(s, 'const URL_ARGS: Array = ["planet"', 'const URL_ARGS: Array = ["foretonek", "planet"', p, nl)
open(p, 'w', encoding='utf-8', newline='').write(s)
print('fore tone trial switch')

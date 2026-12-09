# The contrast knobs A, B and C (docs/rendering/contrast-plan.md), each its own switch, all off: edits to a scratch tree (Rendering, 2026-12-09)
import io, os, sys
T = sys.argv[1]
def rd(p): return io.open(os.path.join(T, p), encoding='utf-8', newline='').read()
def wr(p, s): io.open(os.path.join(T, p), 'w', encoding='utf-8', newline='').write(s)
def sub(s, old, new):
    assert s.count(old) == 1, (old[:80], s.count(old)); return s.replace(old, new)

# look.gd: the knobs, beside the other calm constants
p = "render/core/look.gd"; s = rd(p)
s = sub(s, "const CHAR_CALM: float = 0.35\n", "const CHAR_CALM: float = 0.35\n"
"## The contrast knobs (G4; docs/rendering/contrast-plan.md, 2026-12-09): under Reduce flashing only, so each is a change to the default look, and\n"
"## each is off until Orb has seen it. The analyser counts a pixel whose relative luminance moves 0.10 or more within a second; a camera\n"
"## chasing at 1 to 5 widths a second crosses any ground feature within that, so only a step's size in luminance matters, not its edge.\n"
"## Each knob caps a step at its value in relative luminance after the world's light, around the biome's own tone, hue kept (not one\n"
"## reference for every biome: that made the calm-ground trial muddy). On (true) here, or by its page word on a local build.\n"
"## A, CALM_STEP: the ground's lit and shade facets, its rock, strata and depth steps, within half of it either side of the biome's own mid tone\n"
"## (the ground's, or the rock's where the slope makes rock). A step already under it is untouched, so at dusk and at night little changes.\n"
"const CALM_STEP_ON: bool = false\n"
"const CALM_STEP: float = 0.08\n"
"## B, CALM_SNOW: the snow on the peaks at most this over the lit rock beside it, and a white accent on the cover (spruce snow, snow patches)\n"
"## at most this over the cover's lit vegetation; its hue kept.\n"
"const CALM_SNOW_ON: bool = false\n"
"const CALM_SNOW: float = 0.08\n"
"## C, CALM_CRATER: a crater's inside, walls, floor and the rubble on its rim within half of it either side of the ground's mid tone, and no lit lip.\n"
"const CALM_CRATER_ON: bool = false\n"
"const CALM_CRATER: float = 0.08\n")
wr(p, s)

# main.gd: the page words (local builds only)
p = "render/core/main.gd"; s = rd(p)
s = sub(s, "\tPlanetView.fill_on = RenderLook.WATER_FILL_ON and not args.has(\"nofill\")",
"\tPlanetView.calm_step_on = RenderLook.CALM_STEP_ON or args.has(\"calmstep\")   # the contrast knobs under Reduce flashing (off; G4, 2026-12-09): A, the ground's steps\n"
"\tPlanetView.calm_snow_on = RenderLook.CALM_SNOW_ON or args.has(\"calmsnow\")   # ... B, the snow\n"
"\tPlanetView.calm_crater_on = RenderLook.CALM_CRATER_ON or args.has(\"calmcrater\")   # ... C, the craters\n"
"\tPlanetView.fill_on = RenderLook.WATER_FILL_ON and not args.has(\"nofill\")")
s = sub(s, "const LOCAL_ONLY_ARGS: Array = [\"planet\", ", "const LOCAL_ONLY_ARGS: Array = [\"calmstep\", \"calmsnow\", \"calmcrater\", \"planet\", ")
s = sub(s, "const URL_ARGS: Array = [\"planet\", ", "const URL_ARGS: Array = [\"calmstep\", \"calmsnow\", \"calmcrater\", \"planet\", ")
wr(p, s)

# planet_view.gd: the switches, and the uniforms set with the calm (and again on a new material)
p = "render/core/planet_view.gd"; s = rd(p)
s = sub(s, "static var fill_on: bool = RenderLook.WATER_FILL_ON   # the water window; main's --nofill turns it off\n",
"static var fill_on: bool = RenderLook.WATER_FILL_ON   # the water window; main's --nofill turns it off\n"
"static var calm_step_on: bool = RenderLook.CALM_STEP_ON   # the contrast knobs under Reduce flashing (RenderLook.CALM_*; main's calmstep, calmsnow, calmcrater)\n"
"static var calm_snow_on: bool = RenderLook.CALM_SNOW_ON\n"
"static var calm_crater_on: bool = RenderLook.CALM_CRATER_ON\n")
s = sub(s, "\t_wf_sent = -1   # a new material takes the live fills\n",
"\t_wf_sent = -1   # a new material takes the live fills\n"
"\t_calm_knobs()   # a new material takes the contrast knobs as the calm stands\n")
s = sub(s, "\t_terrain_mat.set_shader_parameter(\"calm_ease\", 1.0 if on else 0.0)   # a new crater's colours spread in (RenderLook.CRATER_CALM_S)\n",
"\t_terrain_mat.set_shader_parameter(\"calm_ease\", 1.0 if on else 0.0)   # a new crater's colours spread in (RenderLook.CRATER_CALM_S)\n"
"\t_calm_knobs()\n")
s = sub(s, "\n\n## The depth of this pane's focus plane (Camera's dolly; 0: the fighter plane): the rows' haze is measured from it.\n",
"\n\n## The contrast knobs (RenderLook.CALM_*), under the calm only: each 0 (off) or its cap. The tile ground copies the ground's.\n"
"func _calm_knobs() -> void:\n"
"\tif _terrain_mat == null:\n"
"\t\treturn\n"
"\t_terrain_mat.set_shader_parameter(\"calm_step\", RenderLook.CALM_STEP if _calm and calm_step_on else 0.0)\n"
"\t_terrain_mat.set_shader_parameter(\"calm_snow\", RenderLook.CALM_SNOW if _calm and calm_snow_on else 0.0)\n"
"\t_terrain_mat.set_shader_parameter(\"calm_crater\", RenderLook.CALM_CRATER if _calm and calm_crater_on else 0.0)\n"
"\tif _cover_mat != null:\n"
"\t\t_cover_mat.set_shader_parameter(\"calm_snow\", RenderLook.CALM_SNOW if _calm and calm_snow_on else 0.0)\n"
"\n\n## The depth of this pane's focus plane (Camera's dolly; 0: the fighter plane): the rows' haze is measured from it.\n")
wr(p, s)

# terrain.gdshaderinc: the knobs
p = "render/shaders/terrain.gdshaderinc"; s = rd(p)
s = sub(s, "uniform vec3 tone_k = vec3(1.06, 1.0, 0.86);\n",
"uniform vec3 tone_k = vec3(1.06, 1.0, 0.86);\n"
"// The contrast knobs (RenderLook.CALM_*; docs/rendering/contrast-plan.md), set under Reduce flashing only (planet_view.gd _calm_knobs): each 0 (off)\n"
"// or its cap in relative luminance after the world's light. A: the ground's steps around its biome's own mid tone; B: the snow over the lit rock;\n"
"// C: a crater's colours around the ground's mid tone, and no lit lip.\n"
"uniform float calm_step = 0.0;\n"
"uniform float calm_snow = 0.0;\n"
"uniform float calm_crater = 0.0;\n")
s = sub(s, "void fragment() {\n",
"// A colour's relative luminance held within half_step of a reference's, its hue kept (the contrast knobs).\n"
"vec3 calm_hold(vec3 calm_c, vec3 calm_ref, float calm_half) {\n"
"\tvec3 calm_w = vec3(0.2126, 0.7152, 0.0722);\n"
"\tfloat calm_y = dot(calm_c, calm_w);\n"
"\tfloat calm_t = clamp(calm_y, dot(calm_ref, calm_w) - calm_half, dot(calm_ref, calm_w) + calm_half);\n"
"\treturn calm_y > 0.0001 ? calm_c * (calm_t / calm_y) : calm_c + vec3(calm_t);\n"
"}\n\n"
"void fragment() {\n")
s = sub(s, "\tc *= mix(depth_step.x, depth_step.y, floor(clamp(v_back, 0.0, 0.999) * 3.0) * 0.5);   // the band's value by depth, in three hard steps\n",
"\tc *= mix(depth_step.x, depth_step.y, floor(clamp(v_back, 0.0, 0.999) * 3.0) * 0.5);   // the band's value by depth, in three hard steps\n"
"\t// The contrast knobs' measure: the world's light on luminance (a cap after it, as a cap before it), and the biome's own mid tone here.\n"
"\tfloat calm_l = max(dot(wl_mul, vec3(0.2126, 0.7152, 0.0722)), 0.05);\n"
"\tvec3 calm_mid = mix(mix(biome_tone(v_ba, 1), biome_tone(v_bb, 1), zf), mix(biome_tone(v_ba, 4), biome_tone(v_bb, 4), zf), rs);\n"
"\tif (calm_step > 0.0) {\n"
"\t\tc = calm_hold(c, calm_mid, 0.5 * calm_step / calm_l);   // A: the facets, the rock, its strata and the depth steps within the cap of the mid tone\n"
"\t}\n")
s = sub(s, "\t\t\t} else if (cd < crater_rings.x + dent_min && cl > 0.0) {\n",
"\t\t\t} else if (cd < crater_rings.x + dent_min && cl > 0.0 && calm_crater <= 0.0) {   // (C: no lit lip)\n")
s = sub(s, "\t\tc = v_new > 0.0 ? mix(earth, c, v_new) : earth;\n",
"\t\tif (calm_crater > 0.0) {\n"
"\t\t\tearth = calm_hold(earth, calm_mid, 0.5 * calm_crater / calm_l);   // C: the inside, walls and floor within the cap of the ground's mid tone\n"
"\t\t}\n"
"\t\tc = v_new > 0.0 ? mix(earth, c, v_new) : earth;\n")
s = sub(s, "\t\tc = mix(c, ejecta.rgb * tk, (v_dent > 2.5 * dent_min ? 0.5 : 0.25) * (1.0 - v_new));   // rubble on the rim, in two hard steps\n",
"\t\tc = mix(c, ejecta.rgb * tk, (v_dent > 2.5 * dent_min ? 0.5 : 0.25) * (1.0 - v_new));   // rubble on the rim, in two hard steps\n"
"\t\tif (calm_crater > 0.0) {\n"
"\t\t\tc = calm_hold(c, calm_mid, 0.5 * calm_crater / calm_l);   // C: the rubble too\n"
"\t\t}\n")
s = sub(s, "\t\tc = snow.rgb * tk;   // snow on the peaks: a hard edge\n",
"\t\tc = snow.rgb * tk;   // snow on the peaks: a hard edge\n"
"\t\tif (calm_snow > 0.0) {\n"
"\t\t\t// B: at most calm_snow over the lit rock beside it, after the world's light; its hue kept\n"
"\t\t\tvec3 calm_rl = mix(biome_tone(v_ba, 3), biome_tone(v_bb, 3), zf) * tone_k.x;\n"
"\t\t\tfloat calm_sl = dot(c, vec3(0.2126, 0.7152, 0.0722));\n"
"\t\t\tfloat calm_top = dot(calm_rl, vec3(0.2126, 0.7152, 0.0722)) + calm_snow / calm_l;\n"
"\t\t\tc = calm_sl > calm_top ? c * (calm_top / calm_sl) : c;\n"
"\t\t}\n")
wr(p, s)

# cover.gdshaderinc: B on the cover's white accent
p = "render/shaders/cover.gdshaderinc"; s = rd(p)
s = sub(s, "uniform float prop_sink = 0.0;", "uniform float calm_snow = 0.0;   // B of the contrast knobs (RenderLook.CALM_SNOW, under Reduce flashing only): a white accent at most this over the lit vegetation\nuniform float prop_sink = 0.0;")
s = sub(s, "\tv_col = tone >= 0.0 ? mix(c, tone_light.rgb, tone) : mix(c, tone_dark.rgb, -tone);\n",
"\tv_col = tone >= 0.0 ? mix(c, tone_light.rgb, tone) : mix(c, tone_dark.rgb, -tone);\n"
"\tif (calm_snow > 0.0 && slot == 10 && COLOR.b <= 0.5) {\n"
"\t\t// B: the accent when it's white (spruce snow, snow patches, not a flower or the lava's glow), at most calm_snow over the lit vegetation\n"
"\t\t// after the world's light; its hue kept.\n"
"\t\tfloat calm_mx = max(v_col.r, max(v_col.g, v_col.b));\n"
"\t\tif (calm_mx > 0.0 && (calm_mx - min(v_col.r, min(v_col.g, v_col.b))) / calm_mx < 0.25) {\n"
"\t\t\tvec3 calm_lw = vec3(0.2126, 0.7152, 0.0722);\n"
"\t\t\tfloat calm_top = dot(texelFetch(biome_pal, ivec2(b, cover_row), 0).rgb, calm_lw) + calm_snow / max(dot(wl_mul, calm_lw), 0.05);\n"
"\t\t\tfloat calm_y = dot(v_col, calm_lw);\n"
"\t\t\tv_col = calm_y > calm_top ? v_col * (calm_top / calm_y) : v_col;\n"
"\t\t}\n"
"\t}\n")
wr(p, s)
print("knobs written")

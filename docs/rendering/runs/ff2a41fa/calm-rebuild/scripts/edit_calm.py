# calm-rebuild (Rendering, 2026-12-09): a ground material made again mid-session takes the calm uniforms as the calm stands.
# Step "row": flash_reg_check's new row 6c only. Step "fix": planet_view.gd's set_calm and _make_materials through one _calm_ground.
import io, os, sys
T, step = sys.argv[1], sys.argv[2]
def rd(p): return io.open(os.path.join(T, p), encoding='utf-8', newline='').read()
def wr(p, s): io.open(os.path.join(T, p), 'w', encoding='utf-8', newline='').write(s)
def sub(s, old, new):
    assert s.count(old) == 1, (old[:80], s.count(old)); return s.replace(old, new)

if step == "row":
    p = "render/tools/flash_reg_check.gd"; s = rd(p)
    s = sub(s, "\t# 6b. A flash's size off the plane: only in a match with depth on.\n",
"\t# 6c. A ground material made again mid-session (a new arena length: the pane's build makes its materials again) while Reduce\n"
"\t# flashing is on takes the calm at once. set_calm sets the calm only when it changes, so a new material kept the shader's defaults\n"
"\t# (glow and char at full strength, a new crater's colours at once) until the option was next turned (calm-rebuild, 2026-12-09).\n"
"\tmain.ui_hud.set_option(\"reduce_flashing\", true)\n"
"\tfor k in range(3):\n"
"\t\tmain.frame(1.0 / 60.0)\n"
"\tvar pv6: PlanetView = main.pane.planet\n"
"\tvar tm_old: ShaderMaterial = pv6._terrain_mat\n"
"\tpv6._built_nc = -1   # as a new arena length: the next build makes the ground's materials again\n"
"\tmain.start_match(4, {\"p1\": true, \"p2\": true}, {\"intro\": \"skip\"})\n"
"\tfor k in range(3):\n"
"\t\tmain.frame(1.0 / 60.0)\n"
"\tvar tm_new: ShaderMaterial = main.pane.planet._terrain_mat\n"
"\tvar re_on: Array = [tm_new.get_shader_parameter(\"heat_gain\"), tm_new.get_shader_parameter(\"char_gain\"), tm_new.get_shader_parameter(\"calm_ease\")] if tm_new != null else []\n"
"\t_expect(main.pane.planet == pv6 and tm_new != null and tm_new != tm_old and re_on == [RenderLook.HEAT_CALM, RenderLook.CHAR_CALM, 1.0], \"a ground material made again while Reduce flashing is on is calm at once (glow, char, crater ease: %s), not the shader's defaults until the option next changes\" % str(re_on))\n"
"\tmain.ui_hud.set_option(\"reduce_flashing\", false)\n"
"\tfor k in range(3):\n"
"\t\tmain.frame(1.0 / 60.0)\n"
"\t_expect(tm_new.get_shader_parameter(\"heat_gain\") == 1.0 and tm_new.get_shader_parameter(\"char_gain\") == 1.0 and tm_new.get_shader_parameter(\"calm_ease\") == 0.0, \"... and at full strength again with it off\")\n"
"\t# 6b. A flash's size off the plane: only in a match with depth on.\n")
    wr(p, s)

if step == "fix":
    p = "render/core/planet_view.gd"; s = rd(p)
    s = sub(s, "\t_terrain_mat.set_shader_parameter(\"heat_gain\", RenderLook.HEAT_CALM if on else 1.0)\n"
"\t_terrain_mat.set_shader_parameter(\"char_gain\", RenderLook.CHAR_CALM if on else 1.0)\n"
"\t_terrain_mat.set_shader_parameter(\"calm_ease\", 1.0 if on else 0.0)   # a new crater's colours spread in (RenderLook.CRATER_CALM_S)\n"
"\t_calm_knobs()\n",
"\t_calm_ground()\n")
    s = sub(s, "\t_calm_knobs()   # a new material takes the contrast knobs as the calm stands\n",
"\t_calm_ground()   # a new material takes the calm as it stands (set_calm sets it only when it changes)\n")
    s = sub(s, "## The contrast knobs (RenderLook.CALM_*), under the calm only: each 0 (off) or its cap. The tile ground copies the ground's.\n"
"func _calm_knobs() -> void:\n"
"\tif _terrain_mat == null:\n"
"\t\treturn\n",
"## The ground's calm uniforms as the calm stands (set_calm, and a material made again mid-session, which would otherwise keep the\n"
"## shader's defaults until the calm next changes): a groove's glow and char, a new crater's colours spreading in, and the contrast\n"
"## knobs (RenderLook.CALM_*, each 0 (off) or its cap). The tile ground copies the ground's.\n"
"func _calm_ground() -> void:\n"
"\tif _terrain_mat == null:\n"
"\t\treturn\n"
"\t_terrain_mat.set_shader_parameter(\"heat_gain\", RenderLook.HEAT_CALM if _calm else 1.0)\n"
"\t_terrain_mat.set_shader_parameter(\"char_gain\", RenderLook.CHAR_CALM if _calm else 1.0)\n"
"\t_terrain_mat.set_shader_parameter(\"calm_ease\", 1.0 if _calm else 0.0)   # a new crater's colours spread in (RenderLook.CRATER_CALM_S)\n")
    wr(p, s)
print(step, "written")

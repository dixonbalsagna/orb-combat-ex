class_name DrawnPlace
## Where a body is DRAWN on the screen (Rendering, 2026-12-13). Not SplitFrame.screen_pos: that is the camera's sum, for a flat world, and the tile ground stands on a round one. The shaders (bend.gdshaderinc
## globe_place, ortho.gdshaderinc) put a body at height h on its own ray from the planet's middle, so it is drawn (1 + h / R) times as far across from the middle of the view as the flat sum says, and a little
## lower. At 30 body heights up that is 9%, at 130 it is 40%: enough to be off the screen while the camera counts him in (docs/rendering/runs/26180fe2f/calm-panes). Every reading of what the player sees
## uses this; the camera's sum beside it shows how far the camera is out. It copies the shader's text and calls nothing of the camera's, so a fault in either shows (drawn_place_check.gd).
## Headless tools only: no frame of the game calls it.


## The screen point `up` units above the feet of a body at (x, y, z), as pane i draws it. (The lift that keeps a body's feet on the drawn ground is left out: a few units, up and down, within 150 units of the ground.)
static func at(fr: SplitFrame, i: int, x: float, y: float, z: float = 0.0, up: float = 0.0) -> Vector2:
	var r: float = SimConst.W / TAU                       # RenderTileField's R; RenderTileGround.share is 1 in play
	var a: float = SimWrap.sdx(fr.cam_x[i], x) / r
	var b: float = z / r
	var h: float = r + y
	# the pivot goes round the planet; the body keeps its shape above it
	return _lens(fr, i, Vector3(h * cos(b) * sin(a), h * cos(b) * cos(a) - r + up, h * sin(b)))


## CameraRig's lens (frame()): `dist` from the focus plane's point at the picture's middle, tipped down by the pitch.
static func _lens(fr: SplitFrame, i: int, w: Vector3) -> Vector2:
	var t: float = tan(deg_to_rad(RenderLook.FOV_DEG) * 0.5)
	var zoom: float = fr.cam_z[i]
	var d: float = fr.vh / (2.0 * zoom * t)
	var p: float = deg_to_rad(fr.pitch_of(i))
	var v := Vector3(w.x, w.y - (fr.cam_y[i] + 0.2 * fr.vh / zoom + d * sin(p)), w.z - (d * cos(p) + fr.focus_z[i]))
	var depth: float = maxf(-v.y * sin(p) - v.z * cos(p), 1.0)
	var f: float = fr.vh * 0.5 / t
	return Vector2(fr.vw * 0.5 + v.x * f / depth, fr.vh * 0.5 - (v.y * cos(p) - v.z * sin(p)) * f / depth)


## Whether that point is in a picture the player sees: on the screen, and on pane i's side of the dividing line.
static func shown(fr: SplitFrame, i: int, q: Vector2) -> bool:
	return fr.shows(i) and q.x >= 0.0 and q.x <= fr.vw and q.y >= 0.0 and q.y <= fr.vh and (not fr.shows(1 - i) or (fr.weight1(q) >= 0.5) == (i == 1))

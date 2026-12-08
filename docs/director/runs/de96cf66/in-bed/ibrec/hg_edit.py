"""hg_edit.py <tree> [fix|row|all]: a director line that moves a body sideways never leaves him inside the ground.
fix: DirGrapple._apart (a clinch's parting) moves each body through _slide: on the ground at the new place if it is higher, and under the
floor of a lake or the sea held at his height but never inside the bed; DirWater.held takes the new place (x) so the brawl's four moving
lines keep him out of the bed too. row: floorlift_check's 'in the bed' rows, a clinch's parting and a step in, each away from or toward a
rival along a bed that rises the whole way, under the floor. Found in the mood window's read (floorlift fight row, seed 6, tick 2913: the
parting left him 12.0 inside the bed and the core popped him out the next tick, read as a lift of 7.61)."""
import sys, os
T = sys.argv[1]
WHAT = sys.argv[2] if len(sys.argv) > 2 else "all"


def edit(rel, pairs):
    p = os.path.join(T, rel)
    s = open(p, encoding="utf-8").read()
    for a, b in pairs:
        assert s.count(a) == 1, "%s: %d x %r" % (rel, s.count(a), a[:80])
        s = s.replace(a, b)
    open(p, "w", encoding="utf-8", newline="\n").write(s)


if WHAT in ("fix", "all"):
    edit("sim/director/water.gd", [
        ("## The height a director line may set f at this tick: y; but with f still below his floor, no higher than he is. The core has already brought him up by the floor's whole rate this tick (Game Design rulings 2026-10-30 row 9; the\n"
         "## director runs after the fighters), so a step or a placement adds no more to it. With the floor off, y.\n"
         "static func held(S: SimState, f, y: float, z: float = 0.0) -> float:\n"
         "\tif not WorldFill.floorOn() or f.y >= WorldWater.floorAt(S, f.x, z):\n"
         "\t\treturn y\n"
         "\treturn minf(y, f.y)\n",
         "## The height a director line may set f at this tick: y; but with f still below his floor, no higher than he is. The core has already brought him up by the floor's whole rate this tick (Game Design rulings 2026-10-30 row 9; the\n"
         "## director runs after the fighters), so a step or a placement adds no more to it. Never under the ground where the line puts him (x; NAN:\n"
         "## where he stands): a step along a rising bed walks him up it, as his own step does (the mood window's read, 2026-12-06: a clinch's\n"
         "## parting left him 12.0 inside the bed and the core popped him out the next tick). With the floor off, y.\n"
         "static func held(S: SimState, f, y: float, z: float = 0.0, x: float = NAN) -> float:\n"
         "\tif not WorldFill.floorOn() or f.y >= WorldWater.floorAt(S, f.x, z):\n"
         "\t\treturn y\n"
         "\treturn maxf(minf(y, f.y), WorldTerrain.groundY(S, f.x if is_nan(x) else x, z))\n"),
    ])
    edit("sim/director/brawl.gd", [
        ("\t\t\tny = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), f.y + uy * step * k), _gz())\n",
         "\t\t\tny = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), f.y + uy * step * k), _gz(), nx)\n"),
        ("\t\t\tny = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), o.y + (ny - o.y) / d1 * lim), _gz())\n",
         "\t\t\tny = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), o.y + (ny - o.y) / d1 * lim), _gz(), nx)\n"),
        ("\t\tny = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), f.y + gy / gl * step), _gz())\n",
         "\t\tny = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), f.y + gy / gl * step), _gz(), nx)\n"),
        ("\tvar ny: float = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), f.y + uy / ul * step), _gz())\n",
         "\tvar ny: float = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, nx, _gz()), f.y + uy / ul * step), _gz(), nx)\n"),
    ])
    edit("sim/director/grapple.gd", [
        ("\t_apart(lead, back, float(c.clinch.partBh))\n", "\t_apart(S, lead, back, float(c.clinch.partBh))\n"),
        ("\t_apart(f, o, float(c.clinch.pushBh))\n", "\t_apart(S, f, o, float(c.clinch.pushBh))\n"),
        ("\t_apart(f, o, bh)\n", "\t_apart(S, f, o, bh)\n"),
        ("## The two are set bh body heights past striking distance along the line, each moving half.\n"
         "static func _apart(f, o, bh: float) -> void:\n"
         "\tvar d: float = SimWrap.sdx(f.x, o.x)\n"
         "\tvar side: float = 1.0 if d >= 0.0 else -1.0\n"
         "\tvar more: float = maxf(0.0, float(DirData.contact().offset) + bh * DirInterrupt.BH - absf(d)) * 0.5\n"
         "\tf.x = SimWrap.wrap(f.x - side * more)\n"
         "\to.x = SimWrap.wrap(o.x + side * more)\n",
         "## The two are set bh body heights past striking distance along the line, each moving half.\n"
         "static func _apart(S: SimState, f, o, bh: float) -> void:\n"
         "\tvar d: float = SimWrap.sdx(f.x, o.x)\n"
         "\tvar side: float = 1.0 if d >= 0.0 else -1.0\n"
         "\tvar more: float = maxf(0.0, float(DirData.contact().offset) + bh * DirInterrupt.BH - absf(d)) * 0.5\n"
         "\t_slide(S, f, SimWrap.wrap(f.x - side * more))\n"
         "\t_slide(S, o, SimWrap.wrap(o.x + side * more))\n"
         "\n\n"
         "## A grapple's sideways move to x: onto the ground there if it is higher (his own step would walk him up it), and under the floor of a\n"
         "## lake or the sea held at his height but never inside the bed (DirWater.held). The mood window's read, 2026-12-06: a clinch's parting\n"
         "## left him 12.0 inside the bed and the core popped him out the next tick.\n"
         "static func _slide(S: SimState, f, x: float) -> void:\n"
         "\tvar z: float = DirBrawl._gz()\n"
         "\tf.y = DirWater.held(S, f, maxf(SimFighter.floorFor(S, f, x, z), f.y), z, x)\n"
         "\tf.x = x\n"),
    ])

if WHAT in ("row", "all"):
    edit("sim/director/tools/floorlift_check.gd", [
        ("## AI matches with both bodies put back on the bed every REPOSE ticks.\n",
         "## In the bed: a director line that moves a body under his floor along a rising bed leaves him on it, never inside it. The mood\n"
         "## window's read, 2026-12-06: the fight row's seed 6 had a clinch's parting (DirGrapple._apart) leave him 12.0 inside the bed at tick\n"
         "## 2913, and the core popped him out the next tick, read as a lift of 7.61. kind 0: the parting (DirGrapple._part), away from the\n"
         "## rival up the bed; kind 1: a step in (DirBrawl._stepIn), toward him up the bed. [found, moved, inside].\n"
         "func _inBed(kind: int) -> Array:\n"
         "\tvar S: SimState = _match()\n"
         "\t_floor(true, 10)\n"
         "\tvar x0: float = _column(S, 64.1)\n"
         "\tvar at: float = NAN\n"
         "\tvar up: float = 0.0\n"
         "\tfor k in range(0, 601):\n"
         "\t\tvar x: float = SimWrap.wrap(x0 + float((k + 1) / 2) * 4.0 * (1.0 if k % 2 == 0 else -1.0))\n"
         "\t\tif WorldWater.floorAt(S, x) < WorldTerrain.groundY(S, x) + 20.0:\n"
         "\t\t\tcontinue\n"
         "\t\tfor u in [1.0, -1.0]:\n"
         "\t\t\tvar rising: bool = true\n"
         "\t\t\tfor j in range(1, 31):\n"
         "\t\t\t\tvar xa: float = SimWrap.wrap(x + u * float(j - 1) * 4.0)\n"
         "\t\t\t\tvar xb: float = SimWrap.wrap(x + u * float(j) * 4.0)\n"
         "\t\t\t\tif WorldTerrain.groundY(S, xb) <= WorldTerrain.groundY(S, xa) or WorldWater.floorAt(S, xb) < WorldTerrain.groundY(S, xb) + 20.0:\n"
         "\t\t\t\t\trising = false\n"
         "\t\t\t\t\tbreak\n"
         "\t\t\tif rising:\n"
         "\t\t\t\tat = x\n"
         "\t\t\t\tup = u\n"
         "\t\t\t\tbreak\n"
         "\t\tif not is_nan(at):\n"
         "\t\t\tbreak\n"
         "\tif is_nan(at):\n"
         "\t\t_floor(false)\n"
         "\t\tSimCore.dispose(S)\n"
         "\t\treturn [false, 0.0, 0.0]\n"
         "\tvar A = S.fighters[0]\n"
         "\tvar D = S.fighters[1]\n"
         "\tfor f in S.fighters:\n"
         "\t\tf.ai = null\n"
         "\t\tf.rush = null\n"
         "\t\tf.vx = 0.0\n"
         "\t\tf.vy = 0.0\n"
         "\t\tf.z = 0.0\n"
         "\t\tf.zT = 0.0\n"
         "\t\tf.stunTicks = 0\n"
         "\tA.x = at\n"
         "\tA.y = WorldTerrain.groundY(S, A.x)   # on the bed, under his floor\n"
         "\tD.x = SimWrap.wrap(at + (-up if kind == 0 else up) * (40.0 if kind == 0 else 110.0))   # the parting moves A away from D, up the bed; the step in, toward him\n"
         "\tD.y = WorldTerrain.groundY(S, D.x)\n"
         "\tvar ex = DirExchange.newEx(A, D, \"probe\")\n"
         "\tS.dirS.ex = ex\n"
         "\tA.state = \"locked\"\n"
         "\tD.state = \"locked\"\n"
         "\tvar xA: float = A.x\n"
         "\tif kind == 0:\n"
         "\t\tDirGrapple._part(S, ex, A, D, \"probe\", 1.0)\n"
         "\telse:\n"
         "\t\tDirBrawl._stepIn(S, ex, A, D, 2)\n"
         "\tvar inside: float = WorldTerrain.groundY(S, A.x, A.z) - A.y\n"
         "\tvar moved: float = absf(SimWrap.sdx(xA, A.x))\n"
         "\t_floor(false)\n"
         "\tSimCore.dispose(S)\n"
         "\treturn [true, moved, inside]\n"
         "\n\n"
         "## AI matches with both bodies put back on the bed every REPOSE ticks.\n"),
        ("\tok(_pickRing(), \"a ring with every band of depth: planet %d, touch %d\" % [planet, touch])\n",
         "\tok(_pickRing(), \"a ring with every band of depth: planet %d, touch %d\" % [planet, touch])\n"
         "\tfor kind in [0, 1]:\n"
         "\t\tvar ib: Array = _inBed(kind)\n"
         "\t\tok(bool(ib[0]) and float(ib[1]) > 0.0 and float(ib[2]) <= 1.0e-6, \"in the bed: %s along a rising bed under his floor moved him %.2f and leaves him %.3f inside the bed (0 or less)%s\" % [\"a clinch's parting\" if kind == 0 else \"a step in\", float(ib[1]), float(ib[2]), \"\" if bool(ib[0]) else \" (no rising bed found)\"])\n"),
    ])
print("hg_edit ok (%s)" % WHAT)

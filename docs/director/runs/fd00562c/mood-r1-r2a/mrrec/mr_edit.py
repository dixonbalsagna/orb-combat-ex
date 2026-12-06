"""mr_edit.py <tree> [code|schema|all]: the mood window's R1 and R2a (Game Design, rulings-2026-12-05.md; docs/director/mood-rewire-plan.md).
R1: the computer's chain-window press reads its held state x the band (ai.json chains). R2a: the chain blitz in Tense and Frenzied, on one
keyed draw per exchange, with the blitz cue. schema: Tools' grant (director-ai.schema.json, the chains property)."""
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


NOTE = ("The mood window, R1 and R2a (Game Design, rulings-2026-12-05.md; Encounter's docs/director/mood-rewire-plan.md; balance-targets.md "
        "section 12; Combat's styles.json chains, read here as the ruling set them). R1: the computer's press in a chain window "
        "(DirExchange.openWindow, DirAI.chainP) has the chance byStance[its held state][the band: Calm, Tense, Frenzied] + perLinkAbove1 x "
        "(combo - 1), kept between floor and cap; a base of 0 (ESCAPE) never chains. It replaces the prototype's 0.62 - 0.14 x combo, which "
        "enabled false keeps. Players are untouched. R2a (DirAI.chainBlitz): in Tense and Frenzied a chain is a blitz when one keyed draw for "
        "the exchange (chain.blitz) is under chance[band] + perActAbove1 x (act - 1), at most cap; the computer then presses at each window's "
        "start, whatever its draw, until the chain has minLinks links, and the first window sends the blitz cue. The draw is the exchange's, "
        "so a blitz holds for its chain while the band and act hold.")

if WHAT in ("code", "all"):
    edit("data/director/ai.json", [
        ('  "_far": "The far band and the free approach',
         '  "chains": {"enabled": true, "byStance": {"AGGRESSIVE": [0.5, 0.6, 0.75], "DEFENSIVE": [0.2, 0.3, 0.4], "EVASIVE": [0.25, 0.35, 0.45], '
         '"ESCAPE": [0.0, 0.0, 0.0]}, "perLinkAbove1": -0.14, "floor": 0.05, "cap": 0.6, "blitz": {"chance": [0.0, 0.25, 0.5], '
         '"perActAbove1": 0.05, "cap": 0.6, "minLinks": 3}},\n'
         '  "_chains": "' + NOTE + '",\n'
         '  "_far": "The far band and the free approach'),
    ])
    edit("sim/director/exchange.gd", [
        ("\tSimFx.windowOpen(S, ex.A, \"chain\", 0.6, int(ex.combo))\n"
         "\tif ex.A.ai != null and S.rng.next() < SimMathx.jclamp(0.62 - 0.14 * ex.combo, 0.05, 0.6):\n"
         "\t\tvar pa: Dictionary = {\"who\": \"A\", \"queue\": ex.A.act.v2}\n"
         "\t\tvar late: float = S.rng.range_(0.12, 0.35)\n"
         "\t\tschedule(ex, ex.t if DirBlur.aiPress(S, ex, pa) else ex.t + late, \"press\", pa)   # in a blur string its press is on the beat at its level's rate\n",
         "\tSimFx.windowOpen(S, ex.A, \"chain\", 0.6, int(ex.combo))\n"
         "\tif ex.A.ai != null:\n"
         "\t\t# The computer's press (the mood window: R1, its held state x the band, DirAI.chainP; R2a, the blitz, DirAI.chainBlitz). Its draws\n"
         "\t\t# are the ones it always made, in the same order; the blitz's is keyed.\n"
         "\t\tvar blitz: bool = DirAI.chainBlitz(S, ex)\n"
         "\t\tif blitz and ex.combo == 1.0:\n"
         "\t\t\tSimFx.cue(S, ex.A, \"blitz\", \"\", \"\")   # the blitz starts: its cue, once (VFX's lines, through the look gate)\n"
         "\t\tif S.rng.next() < DirAI.chainP(S, ex) or blitz:\n"
         "\t\t\tvar pa: Dictionary = {\"who\": \"A\", \"queue\": ex.A.act.v2}\n"
         "\t\t\tvar late: float = S.rng.range_(0.12, 0.35)\n"
         "\t\t\tvar onBeat: bool = DirBlur.aiPress(S, ex, pa)   # in a blur string its press is on the beat at its level's rate\n"
         "\t\t\tschedule(ex, ex.t if (onBeat or blitz) else ex.t + late, \"press\", pa)   # a blitz presses at the window's start\n"),
    ])
    p = os.path.join(T, "sim/director/ai.gd")
    s = open(p, encoding="utf-8").read().rstrip("\n")
    s += ("\n\n\n"
          "# ---------------------------------------------------------------- the mood window: chains and the blitz (ai.json chains)\n\n"
          "## R1: the computer's chance to press in a chain window: byStance[its held state][the band] + perLinkAbove1 x (combo - 1), kept\n"
          "## between floor and cap; a base of 0 (ESCAPE) never chains. With chains off, the prototype's rule. Pure.\n"
          "static func chainP(S: SimState, ex) -> float:\n"
          "\tvar c: Dictionary = skill().get(\"chains\", {})\n"
          "\tif not bool(c.get(\"enabled\", false)):\n"
          "\t\treturn SimMathx.jclamp(0.62 - 0.14 * ex.combo, 0.05, 0.6)\n"
          "\tvar row: Array = c.byStance[DirExchange.STN[clampi(int(ex.A.stance), 0, 3)]]\n"
          "\tvar base: float = float(row[clampi(int(S.mood.band), 0, 2)])\n"
          "\tif base <= 0.0:\n"
          "\t\treturn 0.0\n"
          "\treturn SimMathx.jclamp(base + float(c.perLinkAbove1) * (ex.combo - 1.0), float(c.floor), float(c.cap))\n"
          "\n\n"
          "## R2a: true while the chain is a blitz: in Tense or Frenzied, before it has blitz.minLinks links, when the exchange's keyed draw\n"
          "## (chain.blitz) is under chance[band] + perActAbove1 x (act - 1), at most cap. One draw an exchange, so it holds for the chain while\n"
          "## the band and act hold. Pure.\n"
          "static func chainBlitz(S: SimState, ex) -> bool:\n"
          "\tvar c: Dictionary = skill().get(\"chains\", {})\n"
          "\tif not bool(c.get(\"enabled\", false)) or not c.has(\"blitz\"):\n"
          "\t\treturn false\n"
          "\tvar b: Dictionary = c.blitz\n"
          "\tvar band: int = clampi(int(S.mood.band), 0, 2)\n"
          "\tif band <= 0 or ex.combo >= 1.0 + float(b.minLinks):\n"
          "\t\treturn false\n"
          "\tvar ch: float = minf(float(b.cap), float(b.chance[band]) + float(b.perActAbove1) * float(maxi(0, SimMood.act(S) - 1)))\n"
          "\treturn SimRng.keyed(int(S.game.seed), \"chain.blitz\", ex.n) < ch\n")
    open(p, "w", encoding="utf-8", newline="\n").write(s)

if WHAT in ("schema", "all"):
    edit("tools/schemas/director-ai.schema.json", [
        ('    "beamLook": {\n      "type": "object",\n      "required": [',
         '    "chains": {\n'
         '      "type": "object",\n'
         '      "description": "The mood window (Game Design, rulings-2026-12-05.md): R1, the computer\'s chain-window press by its held state and the band; R2a, the chain blitz in Tense and Frenzied (DirAI.chainP, chainBlitz).",\n'
         '      "required": ["enabled", "byStance", "perLinkAbove1", "floor", "cap"],\n'
         '      "properties": {\n'
         '        "enabled": {"type": "boolean"},\n'
         '        "byStance": {\n'
         '          "type": "object",\n'
         '          "required": ["AGGRESSIVE", "DEFENSIVE", "EVASIVE", "ESCAPE"],\n'
         '          "additionalProperties": {"type": "array", "minItems": 3, "maxItems": 3, "items": {"type": "number", "minimum": 0, "maximum": 1}}\n'
         '        },\n'
         '        "perLinkAbove1": {"type": "number"},\n'
         '        "floor": {"type": "number", "minimum": 0, "maximum": 1},\n'
         '        "cap": {"type": "number", "minimum": 0, "maximum": 1},\n'
         '        "blitz": {\n'
         '          "type": "object",\n'
         '          "required": ["chance", "perActAbove1", "cap", "minLinks"],\n'
         '          "properties": {\n'
         '            "chance": {"type": "array", "minItems": 3, "maxItems": 3, "items": {"type": "number", "minimum": 0, "maximum": 1}},\n'
         '            "perActAbove1": {"type": "number", "minimum": 0},\n'
         '            "cap": {"type": "number", "minimum": 0, "maximum": 1},\n'
         '            "minLinks": {"type": "integer", "minimum": 1}\n'
         '          },\n'
         '          "additionalProperties": false\n'
         '        }\n'
         '      },\n'
         '      "patternProperties": {"^_": true},\n'
         '      "additionalProperties": false\n'
         '    },\n'
         '    "beamLook": {\n      "type": "object",\n      "required": ['),
    ])
print("mr_edit ok (%s)" % WHAT)

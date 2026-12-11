#!/usr/bin/env python3
"""Reference implementation of the place-name system (docs/narrative/place-names.md; data/narrative/place_names.json).

Usage: python docs/narrative/place_names.py                 the five planets in docs/world/campaign-map-data/, written to
                                                            docs/narrative/place-name-samples.md, then the checks
       python docs/narrative/place_names.py --check         the checks only (writes nothing)
       python docs/narrative/place_names.py FILE.json ...   names for those planet summaries, to stdout
       python docs/narrative/place_names.py --table         every name the lists can make, for Legal (pending/place_names_table2.json)

A name is a function of (planet seed, size, the place's kind and key, the data file). Integers only (FNV-1a 32), so a
GDScript port gives the same bytes. Standard library only. Exit code 1 if a check fails.
"""
import glob, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
D = json.load(open(os.path.join(ROOT, "data", "narrative", "place_names.json"), encoding="utf-8"))
MAPS = os.path.join(ROOT, "docs", "world", "campaign-map-data")
BLOCK = set(D["blocklist"])
CANON = {n.lower() for n in D["canon_names"]}


def fnv1a32(text):
    h = 0x811C9DC5
    for b in text.encode("utf-8"):
        h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
    return h


def close(a, b):
    """True when two names are within one letter of each other (changed, added or missing)."""
    if abs(len(a) - len(b)) > 1:
        return False
    if len(a) == len(b):
        return sum(x != y for x, y in zip(a, b)) <= 1
    s, l = sorted((a, b), key=len)
    return any(l[:i] + l[i + 1:] == s for i in range(len(l)))


def reason(stem, suffix, used):
    """Why a name is refused, or "" if it is fine."""
    w = stem + suffix
    if len(w) > D["max_letters"]:
        return "too long"
    if stem[-1] == suffix[0]:
        return "doubled letter at the join"
    if suffix == "by" and stem[-1] in "yb":
        return "-by after y or b"
    if stem == suffix or stem in suffix or suffix in stem:
        return "the same word twice"
    if any(w.endswith(e) for e in D["banned_endings"]):
        return "banned ending"
    if w in BLOCK or w in CANON:
        return "blocked"
    if any(s in w for s in D["unsafe_substrings"]):
        return "unsafe substring"
    if stem in D["reserved_words"] or w in D["reserved_words"]:
        return "reserved word"
    if any(close(w, u) for u in used):
        return "too close to a name on this planet"
    return ""


class Planet:
    def __init__(self, summary):
        self.s = summary
        p = summary["planet"]
        self.seed, self.size = p["seed"], p["size"]
        flavours = sorted(k for k in D["flavours"] if not k.startswith("_"))
        self.flavour = flavours[fnv1a32(f"pn2:{self.seed}:{self.size}:flavour") % len(flavours)]
        self.used, self.stems, self.suffixes, self.fallbacks, self.canon_stems = set(), {}, {}, 0, set()

    def keep(self, name):
        self.used.add(name.lower())
        return name

    def keep_canon(self, name):
        """A canon name stands: nothing may sit next to it, and its stem is spent on this planet."""
        for w in (w for b in D["banks"].values() for w in b):
            if name.lower().startswith(w):
                self.stems[w] = D["stem_max_uses"]
                self.canon_stems.add(w)
        for w in (w for k, b in D["flavours"].items() if not k.startswith("_") for w in b):
            if name.lower().startswith(w):
                self.stems[w] = D["stem_max_uses"]
                self.canon_stems.add(w)
        return self.keep(name)

    def make(self, kind, key, bank, suffix_class, flavoured=False):
        sufs = D["suffixes"][suffix_class]
        counts = self.suffixes.setdefault(suffix_class, {})
        every = [w for b in D["banks"].values() for w in b]
        for salt in range(D["tries"] * 2):
            h = fnv1a32(D["key"].format(seed=self.seed, size=self.size, kind=kind, key=key, salt=salt))
            pool = bank
            if flavoured and (h >> 8) & 1:
                pool = D["flavours"][self.flavour]
            if salt >= D["tries"]:
                pool = every            # the ground's bank is used up: any stem
            stem = pool[h % len(pool)]
            limit = 1 if salt < D["unused_stem_tries"] else D["stem_max_uses"]
            if self.stems.get(stem, 0) >= limit:
                continue
            # the least used suffix, scanning from the hash's start, so endings stay varied; step on past refused joins
            start = (h >> 16) % len(sufs)
            order = sorted(range(len(sufs)), key=lambda i: (counts.get(sufs[i], 0), (i - start) % len(sufs)))
            for i in order[:3]:
                if not reason(stem, sufs[i], self.used):
                    if salt >= D["tries"]:
                        self.fallbacks += 1
                    self.stems[stem] = self.stems.get(stem, 0) + 1
                    counts[sufs[i]] = counts.get(sufs[i], 0) + 1
                    return self.keep((stem + sufs[i]).capitalize())
        raise SystemExit(f"no name left for {kind} {key} on planet {self.seed}")

    def names(self):
        s, out = self.s, {"region": [], "range": [], "city": [], "town": [], "peak": []}
        bank = lambda ground: D["banks"][D["ground_bank"][ground]]
        for part in (s["regions"], s["mountainRanges"], s["places"]):
            for x in part:
                if x.get("name"):
                    self.keep_canon(x["name"])
        for r in s["regions"]:
            g = r["ground"]
            n = r.get("name") or self.make("region", g, D["region_stems"] + bank(g), "region_" + g)
            out["region"].append((g, n))
        for i, r in enumerate(s["mountainRanges"]):
            n = r.get("name") or self.make("range", i, bank("mountains"), "range")
            out["range"].append((i, n))
        for kind in ("city", "town"):
            for x in sorted((x for x in s["places"] if x["kind"] == kind), key=lambda x: x["id"]):
                n = x.get("name") or self.make(kind, x["id"], bank(x["ground"]), kind, flavoured=kind == "city")
                out[kind].append((x["id"], x["ground"], n))
        for i, _ in enumerate(s["peaks"][:D["peaks_named"]]):
            out["peak"].append((i, self.make("peak", i, bank("mountains"), "peak")))
        return out


def load(path):
    return json.load(open(path, encoding="utf-8"))


def flat(out):
    return [t[-1] for part in out.values() for t in part]


def check():
    fails = 0
    def ok(cond, what):
        nonlocal fails
        if not cond:
            fails += 1
            print("FAIL", what)
    allowed_canon = CANON
    banks = [(k, v) for k, v in D["banks"].items()] + [(k, v) for k, v in D["flavours"].items() if not k.startswith("_")]
    ok(all(w == w.lower() and w.isalpha() for _, v in banks for w in v), "every stem is one lower-case word")
    ok(all(len(set(v)) == len(v) for _, v in banks), "no stem twice in one bank")
    ok(not any(w in D["reserved_words"] for _, v in banks for w in v), "no stem is a fighter's or a home's name")
    files = sorted(glob.glob(os.path.join(MAPS, "planet-*.json")))
    ok(len(files) >= 5, "five planet summaries to check against")
    for path in files:
        a, b = Planet(load(path)), Planet(load(path))
        x, y = a.names(), b.names()
        names = flat(x)
        tag = os.path.basename(path)
        ok(x == y, f"{tag}: two runs give the same names")
        ok(len({n.lower() for n in names}) == len(names), f"{tag}: every name is different")
        ok(all(len(n) <= D["max_letters"] for n in names), f"{tag}: at most {D['max_letters']} letters")
        new = [n for n in names if n.lower() not in allowed_canon]
        ok(not any(n.lower().endswith(e) for n in new for e in D["banned_endings"]), f"{tag}: no banned ending")
        ok(not any(n.lower() in BLOCK for n in names), f"{tag}: nothing from the blocklist")
        ok(max(a.stems.values()) <= D["stem_max_uses"], f"{tag}: no stem more than twice")
        twice = sum(1 for w, v in a.stems.items() if v > 1 and w not in a.canon_stems)
        print(f"{tag}: {len(names)} names, flavour {a.flavour}, stems used twice {twice}, outside the ground's bank {a.fallbacks}")
    print("PLACE NAMES:", "PASS" if not fails else f"FAIL ({fails})")
    return 1 if fails else 0


def table():
    """Every name the lists can make, for Legal's one screen: each stem with each suffix its class allows."""
    banks, sufs = D["banks"], D["suffixes"]
    trades = [w for k, v in D["flavours"].items() if not k.startswith("_") for w in v]
    every = [w for v in banks.values() for w in v]
    regions = {g: D["region_stems"] + banks[D["ground_bank"][g]] for g in ("ocean", "plains", "forest", "desert")}
    out = {"city": (every + trades, sufs["city"]), "town": (every, sufs["town"]),
           "range": (banks["high"], sufs["range"]), "peak": (banks["high"], sufs["peak"])}
    for g, stems in regions.items():
        out["region_" + g] = (stems, sufs["region_" + g])
    return {k: sorted({(a + b).capitalize() for a in st for b in sf if not reason(a, b, ())}) for k, (st, sf) in out.items()}


def write_samples():
    lines = ["# Place names: the five sample planets", "",
             "Generated by `python docs/narrative/place_names.py` from `data/narrative/place_names.json` and World's summaries in `docs/world/campaign-map-data/`. **Do not edit by hand.** The rules are in `place-names.md`. Legal has cleared the words and struck 17 names (RL-386); the whole table is still checked against real towns before any public use. Planet 7's nine canon names are in bold; it also keeps its planet name, Everhold, for private builds only.", ""]
    for path in sorted(glob.glob(os.path.join(MAPS, "planet-*.json")), key=lambda p: int(os.path.basename(p).split("-")[1])):
        s = load(path)
        pl = Planet(s)
        out = pl.names()
        mark = lambda n: f"**{n}**" if n.lower() in CANON else n
        lines += [f"## Planet {pl.seed} ({pl.size}; city flavour: {pl.flavour})", "",
                  "- **Regions:** " + ", ".join(f"{mark(n)} ({g})" for g, n in out["region"]),
                  "- **Mountain ranges** (largest first): " + ", ".join(mark(n) for _, n in out["range"]),
                  "- **Peaks** (tallest first): " + ", ".join(mark(n) for _, n in out["peak"]),
                  f"- **Cities** ({len(out['city'])}): " + ", ".join(mark(n) for *_, n in out["city"]),
                  f"- **Towns** ({len(out['town'])}): " + ", ".join(mark(n) for *_, n in out["town"]), ""]
    open(os.path.join(HERE, "place-name-samples.md"), "w", encoding="utf-8", newline="\n").write("\n".join(lines))


if __name__ == "__main__":
    args = sys.argv[1:]
    if args == ["--table"]:
        t = table()
        json.dump(t, open(os.path.join(HERE, "pending", "place_names_table2.json"), "w", encoding="utf-8", newline="\n"), indent=0)
        print({k: len(v) for k, v in t.items()}, "total", len({n for v in t.values() for n in v}))
        sys.exit(0)
    if args and args[0] != "--check":
        for path in args:
            for kind, part in Planet(load(path)).names().items():
                print(kind + ": " + ", ".join(t[-1] for t in part))
        sys.exit(0)
    if not args:
        write_samples()
    sys.exit(check())

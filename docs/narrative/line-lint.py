#!/usr/bin/env python3
"""Lint forward-facing lines against Orb's rules (docs/narrative/line-lint.json).

Usage: python docs/narrative/line-lint.py FILE.md [FILE.md ...]
       python docs/narrative/line-lint.py --live data/narrative/live_barks.json   (lines carry a source; Orb's own words are exempt from R1 and R8, EP 2026-10-28)
       python docs/narrative/line-lint.py --names docs/narrative/pending/place_names_table.json
Legal c10 (2026-10-16): the block tier always fails (whole-word); the review tier prints CHECK for a human.

A line is any markdown line of the form  > "the line"  (the homework format).
A speaker block starts at a "## " heading. Standard library only.
Exit code 1 if any line fails a hard rule.

Hard rules: R1 length (up to 15 words, 2026-10-30; up to 25 for a taunt, an intro or a last stand, EP 2026-12-21), R3 banned words, a word said three times,
            R8 the ellipsis rate (more than one line in ten per fighter in a batch, or two in one line),
            R10 (--live only) a rotation keyword (ribs, shoulder, rhythm, calories) said by one fighter in two neighbouring beats.
Tells (Orb, 2026-12-21; line-lint.json tells_machine): CHECK lines for an em dash, a past-tense report, "Not X. Y.", a one-word button, a
            thought setup, an intensifier, an abstract noun, a system word, a stock idiom, two thoughts in one line, a filler opener and more;
            per speaker block also an even length, filler openers, Rival shouts, the Empress's laugh share and palette tics. Markdown batches
            print them always; a --live data file prints them only with --tells (the approved master carries many). Never a hard fail.
Reported for a human to check (not failing): every ellipsis (is it hesitation, regret or
            performative exhaustion?), R2 no contraction, R6 not said to the opponent (Orb's 1v1 aim rule),
            R1 long: over ten words in a line said while blows are landing (R1_long; taunts, last stands and the like are exempt;
            --live prints one total, not a line each, while the old lines wait to be replaced),
            R1 short: under four words (R1_short; a fail until EP 2026-12-21), a line each and a total,
            R1 telegram: a sentence with a word missing, however long or short the line is (R1_telegram).
--live: an Orb-approved line may be waived by id for the exact rule it breaks (line-lint.json orb_approved_waivers).
"""
import json, math, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
LINT = json.load(open(os.path.join(HERE, "line-lint.json"), encoding="utf-8"))
BANNED = LINT["banned_words_orb"] + LINT["banned_words_proposed"]
LO, HI = LINT["rules"]["R1_short"]["check_under_words"], LINT["rules"]["R1_length"]["max_words"]
LINE = re.compile(r'^>\s*"(.*)"\s*$')
ELL = re.compile(r"\.\.\.|…")


C10 = LINT["c10_tiers"]


def _word(w, text):
    # whole word, so "bombardment" never matches "bomb"; hyphens and slashes inside a term are literal
    return re.search(r"(?<![\w])" + re.escape(w) + r"(?![\w])", text, re.I)


def c10(text):
    """Legal c10: returns (block, review) hits for a line or a place name."""
    block = [w for w in C10["block"] if _word(w, text)]
    review = [w for w in C10["review"] if _word(w, text)]
    near = C10["review_near"]
    words = re.findall(r"[\w']+", text.lower())
    for i, w in enumerate(words):
        if w in near["words"]:
            span = words[max(0, i - near["window_words"]): i + near["window_words"] + 1]
            if any(c in span for c in near["casualty_words"]):
                review.append(f"{w} near a casualty word")
                break
    return block, review


GEM = LINT["gemini_review_2026_10_16"]


def speaker_of(heading):
    h = heading.lower()
    for key in GEM["speaker_bans"]:
        if key in h:
            return key
    if "anti-hero" in h or "rival" in h:
        return "rival"
    return None


CY = LINT["cyborg_ln04_ln05"]


def cyborg_people(line):
    """Legal ln04 and ln05: a Cyborg line never names people, a toll or a casualty. Returns (hard, soft)."""
    hard, soft = [], []
    for w in CY["people_toll_words"]:
        if re.search(r"(?<![\w])" + re.escape(w) + r"(?![\w])", line, re.I):
            hard.append(f"ln05: '{w}' is a people, toll or casualty word, banned in any Cyborg line")
    for w in CY["review_words"]:
        if re.search(r"(?<![\w])" + re.escape(w) + r"(?![\w])", line, re.I):
            soft.append(f"ln05 REVIEW '{w}' (a human reads: it must not be about people)")
    return hard, soft


TELLS = LINT.get("tells_machine", {}).get("rules", [])
TELL_RE = [(t["id"], t["name"], re.compile(t["pattern"], re.I if t["id"] not in ("T04", "T05", "T11") else 0)) for t in TELLS]
FILLER = next((r for i, n, r in TELL_RE if i == "T11"), None)
SHOW_TELLS = "--tells" in sys.argv
if SHOW_TELLS:
    sys.argv.remove("--tells")


def tells(line):
    """line-lint.json tells_machine: the patterns a machine can find (Orb, 2026-12-21). CHECK only, never a hard fail."""
    return [f"TELL {i} {n}" for i, n, r in TELL_RE if r.search(line)]


def batch_tells(name, lines):
    """tells_machine.batch, for one speaker block of a markdown batch: even length, filler openers, Rival shouts, Empress laugh share,
    palette tics. Returns CHECK strings."""
    out = []
    n = len(lines)
    if n >= 10:
        w = [len(x.split()) for x in lines]
        mean = sum(w) / n
        sd = math.sqrt(sum((x - mean) ** 2 for x in w) / n)
        band = max(sum(1 for x in w if lo <= x <= lo + 2) for lo in range(min(w), max(w) + 1))
        if sd < 2.0 or band / n > 0.6:
            out.append(f"B01 even length in '{name}': sd {sd:.1f}, {band} of {n} lines inside one three-word band")
    if n >= 6 and FILLER is not None:
        f = sum(1 for x in lines if FILLER.search(x))
        if f * 6 > n:
            out.append(f"B02 filler openers in '{name}': {f} of {n} (budget one in six)")
    who = speaker_of(name)
    if who == "rival" and n >= 5:
        s = sum(1 for x in lines if "!" in x)
        if s * 5 > n:
            out.append(f"B03 Rival shouts in '{name}': {s} of {n} lines have '!' (budget one in five)")
    if who == "empress" and n >= 6:
        s = sum(1 for x in lines if re.match(r"(Hahaha|Gahaha)", x))
        if s * 3 > n:
            out.append(f"B04 Empress laugh share in '{name}': {s} of {n} (budget one in three)")
    pal = {"rival": ["third-rate", "amateur", "warm-up", "rubble", "clown"], "empress": ["rat", "clown", "insect", "limb"],
           "cyborg": ["snack", "lunch", "protein", "calories", "chassis", "sensors"]}.get(who or "", [])
    if n >= 6:
        for p in pal:
            c = sum(1 for x in lines if re.search(r"\b" + re.escape(p) + r"\b", x, re.I))
            if c * 6 > n:
                out.append(f"B05 palette tic in '{name}': '{p}' in {c} of {n} lines (budget one in six)")
    return out


TG = {k: set(v.split()) for k, v in LINT["rules"]["R1_telegram"].items() if k != "why"}


def telegram(line):
    """R1_telegram: the first sentence with a word missing, or None. A short whole sentence passes."""
    for part in re.split(r"[.!?\u2026\u2014]+", line.replace("\u2019", "'")):
        w = re.findall(r"[\w'-]+", part.lower())
        if not w:
            continue
        if len(w) > 1 and w[0] in TG["dropped_subject"]:
            return f"'{part.strip()}' opens on a verb with no subject"
        if len(w) > 1 and w[0] not in TG["openers_ok"] and not any(x in TG["small_words"] or re.search(r"\w'(s|re|ve|ll|d|m|t)$", x) for x in w):
            return f"'{part.strip()}' has no small word"
    return None


LONG = LINT["rules"]["R1_long"]


def too_long(line, beat="", moment=""):
    """R1_long: the word count if a mid-exchange line runs over ten words, else 0. beat: a live-data beat name; moment: a sheet's words for it."""
    if beat in LONG["exempt_beats"] or any(re.search(r"\b" + w, moment, re.I) for w in LONG["exempt_moment_words"]):
        return 0
    n = len(re.sub(r"[^\w'\s-]", " ", line.replace("\u2019", "'")).split())
    return n if n > LONG["check_over_words"] else 0


def max_words(beat="", moment=""):
    """R1's hard stop: 25 where somebody has stopped to talk (a taunt, an intro, a last stand), else 15."""
    talk = beat in LONG["talk_beats"] or any(re.search(r"\b" + w, moment, re.I) for w in LONG["talk_moment_words"])
    return LONG["talk_max_words"] if talk else HI


def check(line, heading="", exempt=False, beat="", moment=""):
    """exempt: the line's source is Orb's own words (line-lint.json orb_own_exemption): R1 and R8 do not apply to it."""
    hard, soft = [], []
    who = speaker_of(heading)
    if who:
        h = heading.lower()
        for w in GEM["speaker_bans"][who]:
            if who == "empress" and w.startswith("guard") and "3v1" in h:
                continue
            if who == "protagonist" and w in ("sorry", "apologise", "apologize", "apology") and "after the fight" in h:
                continue
            if re.search(r"(?<![\w])" + re.escape(w) + r"(?![\w])", line, re.I):
                hard.append(f"Gemini bible: '{w}' is banned for {who}")
    if who == "cyborg":
        h5, s5 = cyborg_people(line)
        hard += h5
        soft += s5
    blk, rev = c10(line)
    for w in blk:
        hard.append(f"c10 block '{w}'")
    for w in rev:
        soft.append(f"c10 REVIEW '{w}' (a human reads this line)")
    n = len(line.split())
    if n == 0 or n > max_words(beat, moment):
        hard.append(f"R1 length {n}")
    elif n < LO:
        soft.append(f"R1 short: {n} words")
    for w in BANNED:
        if re.search(r"\b" + re.escape(w) + r"\b", line, re.I):
            hard.append(f"R3 banned word '{w}'")
    if re.search(r"\b(\w+)[,.!?] \1[,.!?] \1\b", line, re.I):
        hard.append("tell: a word said three times")
    if len(ELL.findall(line)) > 1:
        hard.append("R8 more than one ellipsis in a line")
    if exempt:
        hard = [h for h in hard if not (h.startswith("R1 length") or h.startswith("R8 "))]
    tg = telegram(line)
    if tg:
        soft.append(f"R1 telegram: {tg}")
    if not re.search(r"\w'\w", line):
        soft.append("R2 no contraction")
    if not re.search(r"\b(you|your|you're|you've|you'll|yours)\b", line, re.I):
        soft.append("R6 not said to the opponent")
    soft += tells(line)
    return hard, soft


def main(paths):
    failed = 0
    for p in paths:
        blocks, current, total, moment, nshort = {}, "(none)", 0, "", 0
        for i, raw in enumerate(open(p, encoding="utf-8"), 1):
            t = raw.rstrip("\n")
            if t.startswith("## "):
                current, moment = t[3:].strip(), ""
            elif re.match(r"^\*\*[^*]+\*\*\s*$", t):
                moment = t
            m = LINE.match(t)
            if not m:
                continue
            total += 1
            line = m.group(1)
            hard, soft = check(line, current, moment=moment)
            b = blocks.setdefault(current, {"n": 0, "ell": [], "all": []})
            b["n"] += 1
            b["all"].append((i, line))
            if ELL.search(line):
                b["ell"].append((i, line))
                print(f"{p}:{i}: CHECK ellipsis (hesitation, regret or performative exhaustion?)  {line}")
            long_n = too_long(line, moment=moment)
            if long_n:
                print(f"{p}:{i}: CHECK R1 long: {long_n} words in the exchange (ten or fewer)  {line}")
            nshort += any(s.startswith("R1 short") for s in soft)
            for s in soft:
                if s.startswith(("c10 REVIEW", "ln05 REVIEW", "TELL ", "R1 telegram", "R1 short")):
                    print(f"{p}:{i}: CHECK {s}  {line}")
            if hard:
                failed += 1
                print(f"{p}:{i}: FAIL {hard}  {line}")
        for name, b in blocks.items():
            for s in batch_tells(name, [ln for _, ln in b["all"]]):
                print(f"{p}: CHECK {s}")
            who = speaker_of(name)
            for title, tcap in GEM["title_caps_per_block"].get(who or "", {}).items():
                used = sum(len(re.findall(r"\b" + title + r"\b", ln, re.I)) for _, ln in b["all"])
                if used > tcap:
                    failed += 1
                    print(f"{p}: FAIL title budget in '{name}': '{title}' x{used} (cap {tcap})")
            cap = max(1, b["n"] // 10)
            if len(b["ell"]) > cap:
                failed += 1
                print(f"{p}: FAIL R8 ellipsis rate in '{name}': {len(b['ell'])} of {b['n']} lines (cap {cap})")
        if nshort:
            print(f"{p}: CHECK R1 short: {nshort} of {total} lines are under {LO} words")
        print(f"{p}: {total} lines")
    return 1 if failed else 0


HEAD_OF = {"PROTAGONIST": "## The Protagonist", "RIVAL": "## The rival (the Anti-hero)", "EMPRESS": "## The Empress", "CYBORG": "## The Cyborg"}
OWN = LINT.get("orb_own_exemption", {}).get("sources", [])
WAIVERS = LINT.get("orb_approved_waivers", {}).get("ids", {})
ROT = LINT["rules"].get("R10_rotation", {}).get("keywords", [])


def live(path):
    """Lint a data file whose beats hold lines with a source (data/narrative/live_barks.json). A line whose source is in
    orb_own_exemption.sources is exempt from R1 and R8 (and does not count in the ellipsis rate); all else is strict."""
    d = json.load(open(path, encoding="utf-8"))
    failed, total, exempt, nwaived, nlong, nshort = 0, 0, 0, 0, 0, 0
    blocks = {}
    seen_ids = set()
    names = list(d.get("beats", {}))
    for bk, b in d.get("beats", {}).items():
        for fid, ls in b.get("lines", {}).items():
            for l in ls:
                total += 1
                own = l.get("source", "") in OWN
                exempt += 1 if own else 0
                nlong += 1 if too_long(l["text"], beat=bk) else 0
                head = HEAD_OF.get(fid, "")
                hard, soft = check(l["text"], head, own, beat=bk)
                if l["id"] in seen_ids:
                    hard.append(f"duplicate line id {l['id']}")
                seen_ids.add(l["id"])
                waived = [h for h in hard if h in WAIVERS.get(l["id"], [])]
                hard = [h for h in hard if h not in WAIVERS.get(l["id"], [])]
                nwaived += len(waived)
                for s in soft:
                    nshort += s.startswith("R1 short")
                    if s.startswith(("R1 telegram", "R1 short")):
                        print(f"{path}: CHECK {s} [{bk}/{fid}] {l['text']}")
                blk = blocks.setdefault(head, {"n": 0, "ell": []})
                if not own:
                    blk["n"] += 1
                    if ELL.search(l["text"]):
                        blk["ell"].append(l["text"])
                if ELL.search(l["text"]):
                    print(f"{path}: CHECK ellipsis{' (Orb own words, exempt)' if own else ''} [{bk}/{fid}] {l['text']}")
                for s in soft:
                    if s.startswith(("c10 REVIEW", "ln05 REVIEW")) or (SHOW_TELLS and s.startswith("TELL ")):
                        print(f"{path}: CHECK {s} [{bk}/{fid}] {l['text']}")
                if hard:
                    failed += 1
                    print(f"{path}: FAIL {hard} [{bk}/{fid}] {l['text']}")
    for head, b in blocks.items():
        cap = max(1, b["n"] // 10)
        if len(b["ell"]) > cap:
            failed += 1
            print(f"{path}: FAIL R8 ellipsis rate in '{head}': {len(b['ell'])} of {b['n']} non-exempt lines (cap {cap})")
    # R10: a rotation keyword said by one fighter in two neighbouring beats (the file's beat order)
    for fid in HEAD_OF:
        for kw in ROT:
            hit = [i for i, bk in enumerate(names)
                   if any(re.search(r"\b" + kw + r"\b", l["text"], re.I) for l in d["beats"][bk].get("lines", {}).get(fid, []) if l.get("source", "") not in OWN)]
            for a, c in zip(hit, hit[1:]):
                if c - a == 1:
                    failed += 1
                    print(f"{path}: FAIL R10 rotation: {fid} says '{kw}' in back-to-back beats {names[a]} and {names[c]}")
    print(f"{path}: CHECK R1 long: {nlong} mid-exchange lines over ten words, waiting to be replaced (EP, 2026-12-21)")
    print(f"{path}: CHECK R1 short: {nshort} of {total} lines are under {LO} words")
    print(f"{path}: {total} lines, {exempt} exempt as Orb's own words, {nwaived} rule breaks waived by id, {failed} failing")
    return 1 if failed else 0


def names(path):
    """Check a place-name table (JSON {kind: [names]}) against the blocklist and the c10 tiers."""
    table = json.load(open(path, encoding="utf-8"))
    block = set(json.load(open(os.path.join(HERE, "pending", "place_names.json"), encoding="utf-8"))["blocklist_start"])
    bad = 0
    for kind, lst in table.items():
        for n in lst:
            b, r = c10(n)
            r = [w for w in r if w not in C10.get("review_ok_in_place_names", [])]
            if n.lower().replace(" ", "") in block or b or r or (kind != "landmark" and len(n) > 12):
                bad += 1
                print(f"{path}: FAIL {kind} '{n}' {b + r}")
    print(f"{path}: {sum(len(v) for v in table.values())} names, {bad} failing")
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--live":
        sys.exit(live(sys.argv[2]))
    if len(sys.argv) > 2 and sys.argv[1] == "--names":
        sys.exit(names(sys.argv[2]))
    sys.exit(main(sys.argv[1:]))

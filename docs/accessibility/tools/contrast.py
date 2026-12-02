"""Contrast of HUD and menu text, measured on stills (Accessibility, 2026-12-02).

    python docs/accessibility/tools/contrast.py <census.log> <jobs.json> [--out results.json]

census.log: the LINE rows printed by ui/tools/screen_sweep.gd with the two-line instrumentation in contrast-census.patch (every line of text with its rect and colour).
jobs.json: [{"still": "path.png", "state": "menu-modes", "only": "ui_menu"}]   every census line of that state is measured on that still (same size, same layout; "only" keeps one widget's lines), or
           [{"still": "path.png", "role": "caption", "fg": "#f4f1ea", "rect": [x, y, w, h]}]   one hand-given rect.

Method (WCAG 2.x contrast ratio). In the rect (grown 2 px), glyph pixels are those near the text colour's luminance; they and a 2 px fringe round them are set aside. What is left is the
backdrop. The ratio is between the text colour (alpha blended over the median backdrop) and the backdrop's worst 5%: its brightest for light text, its darkest for dark text. So a number is the
least readable part of that line's backdrop on that still, not an average. It says nothing about thin outlines, which are reported separately by the caller.
"""
import json
import sys

from PIL import Image, ImageFilter


def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lum(rgb):
    return 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2])


def ratio(a, b):
    hi, lo = max(a, b), min(a, b)
    return (hi + 0.05) / (lo + 0.05)


def parse(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)), (int(h[6:8], 16) / 255.0 if len(h) >= 8 else 1.0)


def measure(im, rect, fg_hex):
    x, y, w, h = rect
    box = (max(0, x - 2), max(0, y - 1), min(im.width, x + w + 2), min(im.height, y + h + 1))
    crop = im.crop(box).convert('RGB')
    px = list(crop.get_flattened_data())
    if not px:
        return None
    fg, alpha = parse(fg_hex)
    lums = [lum(p) for p in px]
    med = sorted(lums)[len(lums) // 2]
    # the colour actually drawn: alpha over the typical backdrop
    med_px = px[lums.index(med)]
    eff = tuple(round(alpha * fg[i] + (1 - alpha) * med_px[i]) for i in range(3))
    lf = lum(eff)
    light = lf > med
    cut = med + 0.45 * (lf - med)      # nearer the text than this: glyph or its fringe
    mask = Image.new('L', crop.size, 0)
    mask.putdata([255 if ((l > cut) if light else (l < cut)) else 0 for l in lums])
    mask = mask.filter(ImageFilter.MaxFilter(3))
    back = [l for l, m in zip(lums, mask.get_flattened_data()) if m == 0]
    glyph = sum(1 for m in mask.get_flattened_data() if m) / len(px)
    if len(back) < max(8, len(px) * 0.08):
        return None
    back.sort()
    worst = back[int(len(back) * 0.95) - 1] if light else back[int(len(back) * 0.05)]
    mid = back[len(back) // 2]
    return {'worst': round(ratio(lf, worst), 2), 'median': round(ratio(lf, mid), 2), 'glyph_share': round(glyph, 2), 'light_text': light, 'back_lum': round(worst, 3)}


def main():
    census, jobs = sys.argv[1], json.load(open(sys.argv[2], encoding='utf-8'))
    out_path = sys.argv[sys.argv.index('--out') + 1] if '--out' in sys.argv else None
    lines = [json.loads(l[5:]) for l in open(census, encoding='utf-8', errors='replace') if l.startswith('LINE ')]
    results = []
    for job in jobs:
        im = Image.open(job['still']).convert('RGB')
        if 'state' in job:
            seen = set()
            for ln in lines:
                if ln['state'] != job['state'] or ln['at'].startswith('ui_text.gd') or not ln['at'].startswith(job.get('only', '')):
                    continue
                key = (ln['x'], ln['y'], ln['text'])
                if key in seen:
                    continue
                seen.add(key)
                m = measure(im, (ln['x'], ln['y'], ln['w'], ln['h']), ln['col'])
                if m:
                    results.append(dict(m, still=job['still'], state=job['state'], at=ln['at'], col=ln['col'], fs=ln['fs'], ol=ln['ol'], text=ln['text']))
        else:
            m = measure(im, job['rect'], job['fg'])
            if m:
                results.append(dict(m, still=job['still'], role=job['role'], col=job['fg']))
    if out_path:
        json.dump(results, open(out_path, 'w', encoding='utf-8'), indent=1)
    for r in sorted(results, key=lambda r: r['worst'])[:int(sys.argv[sys.argv.index('--top') + 1]) if '--top' in sys.argv else 40]:
        print(f"{r['worst']:6.2f} (median {r['median']:5.2f}) {r.get('role') or r.get('state')} {r.get('at', '')} fg={r['col']} fs={r.get('fs', '')} ol={r.get('ol', '')} {r.get('text', '')[:36]!r} {r['still'].split('stills/')[-1]}")


if __name__ == '__main__':
    main()

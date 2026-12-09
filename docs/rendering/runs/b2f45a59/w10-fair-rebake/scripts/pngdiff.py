# scratch: where two captured frames differ (bbox, count, the largest channel step), and a 4x crop pair of a region as one PNG (no dependencies)
import struct, zlib, sys
def png(p):
    d = open(p, 'rb').read(); i = 8; idat = b''
    while i < len(d):
        n = struct.unpack('>I', d[i:i+4])[0]; t = d[i+4:i+8]; c = d[i+8:i+8+n]
        if t == b'IHDR': w, h, bd, ct = struct.unpack('>IIBB', c[:10])
        elif t == b'IDAT': idat += c
        i += 12 + n
    raw = zlib.decompress(idat); bpp = 4 if ct == 6 else 3; st = w * bpp
    out = bytearray(); prev = bytearray(st); p = 0
    for y in range(h):
        f = raw[p]; p += 1; line = bytearray(raw[p:p+st]); p += st
        if f == 1:
            for x in range(bpp, st): line[x] = (line[x] + line[x-bpp]) & 255
        elif f == 2:
            for x in range(st): line[x] = (line[x] + prev[x]) & 255
        elif f == 3:
            for x in range(st): line[x] = (line[x] + ((line[x-bpp] if x >= bpp else 0) + prev[x]) // 2) & 255
        elif f == 4:
            for x in range(st):
                a = line[x-bpp] if x >= bpp else 0; b = prev[x]; c = prev[x-bpp] if x >= bpp else 0
                pa = abs(b - c); pb = abs(a - c); pc = abs(a + b - 2 * c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        out += line; prev = line
    return w, h, bpp, out
def wpng(p, w, h, rgb):
    raw = b''.join(b'\x00' + bytes(rgb[y*w*3:(y+1)*w*3]) for y in range(h))
    def ch(t, c): return struct.pack('>I', len(c)) + t + c + struct.pack('>I', zlib.crc32(t + c) & 0xffffffff)
    open(p, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw, 6)) + ch(b'IEND', b''))
if __name__ == "__main__":
    a, b = sys.argv[1], sys.argv[2]
    w, h, bpp, A = png(a); _, _, _, B = png(b)
    n = 0; x0 = y0 = 10**9; x1 = y1 = -1; mx = 0
    cols = [0] * (w // 64 + 1); rows = [0] * (h // 64 + 1)
    for y in range(h):
        for x in range(w):
            i = (y * w + x) * bpp
            d = max(abs(A[i] - B[i]), abs(A[i+1] - B[i+1]), abs(A[i+2] - B[i+2]))
            if d:
                n += 1; mx = max(mx, d); x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y)
                cols[x // 64] += 1; rows[y // 64] += 1
    print("%d px differ, bbox x %d-%d y %d-%d, the largest step %d; by 64-px column %s; by 64-px row %s" % (n, x0, x1, y0, y1, mx, cols, rows))
    if len(sys.argv) > 3:   # crop x,y,w,h at 4x: A above B
        cx, cy, cw, chh = [int(v) for v in sys.argv[3].split(',')]; out = sys.argv[4]
        S = int(sys.argv[5]) if len(sys.argv) > 5 else 4; OW = cw * S; OH = (chh * S) * 2 + 8; rgb = bytearray(OW * OH * 3)
        for k, src in enumerate([A, B]):
            for yy in range(chh * S):
                for xx in range(OW):
                    i = ((cy + yy // S) * w + cx + xx // S) * bpp; o = ((k * (chh * S + 8) + yy) * OW + xx) * 3
                    rgb[o:o+3] = src[i:i+3]
        wpng(out, OW, OH, rgb); print("crop ->", out)

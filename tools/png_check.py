#!/usr/bin/env python3
"""Decodifica un PNG (RGB/RGBA 8-bit) y muestrea pixeles de los bordes."""
import sys, zlib, struct

def paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc: return a
    if pb <= pc: return b
    return c

def decode(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "no es PNG"
    pos = 8
    width = height = bitdepth = colortype = None
    idat = b""
    while pos < len(data):
        ln = struct.unpack(">I", data[pos:pos+4])[0]
        typ = data[pos+4:pos+8]
        chunk = data[pos+8:pos+8+ln]
        if typ == b"IHDR":
            width, height, bitdepth, colortype = struct.unpack(">IIBB", chunk[:10])
        elif typ == b"IDAT":
            idat += chunk
        elif typ == b"IEND":
            break
        pos += 12 + ln
    assert bitdepth == 8, "bit depth %d no soportado" % bitdepth
    nch = {0:1, 2:3, 3:1, 4:2, 6:4}[colortype]
    raw = zlib.decompress(idat)
    stride = width * nch
    out = bytearray(height * stride)
    prev = bytearray(stride)
    p = 0
    for y in range(height):
        f = raw[p]; p += 1
        line = bytearray(raw[p:p+stride]); p += stride
        if f == 1:
            for i in range(nch, stride): line[i] = (line[i] + line[i-nch]) & 255
        elif f == 2:
            for i in range(stride): line[i] = (line[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride):
                a = line[i-nch] if i >= nch else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i-nch] if i >= nch else 0
                c = prev[i-nch] if i >= nch else 0
                line[i] = (line[i] + paeth(a, prev[i], c)) & 255
        out[y*stride:(y+1)*stride] = line
        prev = line
    return width, height, nch, out

def px(out, nch, w, x, y):
    i = (y*w + x)*nch
    return tuple(out[i:i+3])

if __name__ == "__main__":
    for path in sys.argv[1:]:
        w, h, nch, out = decode(path)
        print("== %s %dx%d ch=%d ==" % (path, w, h, nch))
        # Bordes: esquinas y puntos medios de cada borde.
        pts = {
            "TL": (5, 5), "TR": (w-6, 5), "BL": (5, h-6), "BR": (w-6, h-6),
            "top-mid": (w//2, 5), "bot-mid": (w//2, h-6),
            "left-mid": (5, h//2), "right-mid": (w-6, h//2),
            "centro": (w//2, h//2),
        }
        for name, (x, y) in pts.items():
            r, g, b = px(out, nch, w, x, y)
            negro = (r < 12 and g < 12 and b < 12)
            print("  %-10s (%4d,%4d) rgb=(%3d,%3d,%3d) %s" % (name, x, y, r, g, b, "NEGRO!" if negro else "ok"))
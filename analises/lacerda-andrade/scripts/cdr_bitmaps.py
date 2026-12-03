"""Extrai os bitmaps crus (Bitmaps.dat) de um .cdr X4+ para PNG. Uso: cdr_bitmaps.py <cdr> <saida_dir> <prefixo>"""
import zipfile, struct, re, sys, os, numpy as np
from PIL import Image
cdr, out, pref = sys.argv[1:4]
z = zipfile.ZipFile(cdr)
# X4+ novo: content/data/Bitmaps.dat; formato antigo: tudo em content/riffData.cdr
names = [n for n in z.namelist() if n.endswith(("Bitmaps.dat", "riffData.cdr"))]
if not names: sys.exit(f"sem Bitmaps.dat/riffData.cdr em {cdr}: {z.namelist()[:8]}")
b = z.read(names[0])
if b.startswith(b"RIFF") and b"CPng" in b[:200]:  # riffData antigo: corpo zlib depois de cmpr/CPng
    import zlib
    k = b.find(b"CPng") + 8
    b = zlib.decompressobj().decompress(b[k:])
pat = re.compile(rb"(?=(.{4})(.{4})\x01\x00\x00\x00(\x01|\x08|\x18|\x20)\x00\x00\x00(.{4})(.{4}))", re.S)
recs = []
for m in pat.finditer(b):
    w, h = struct.unpack("<II", m.group(1) + m.group(2)); bpp = m.group(3)[0]
    rb_, ds = struct.unpack("<II", m.group(4) + m.group(5))
    if 16 < w < 20000 and 16 < h < 20000 and rb_ == ((w * bpp + 31) // 32) * 4 and ds == rb_ * h:
        recs.append((m.start(), w, h, bpp, rb_))
os.makedirs(out, exist_ok=True); k = 0
for j, (pos, w, h, bpp, rb_) in enumerate(recs):
    if bpp not in (24, 32) or w * h < 150 * 150: continue
    px = np.frombuffer(b, np.uint8, rb_ * h, pos + 56).reshape(h, rb_)[:, : w * bpp // 8].reshape(h, w, bpp // 8)
    px = px[::-1]  # linhas de baixo para cima (como BMP)
    if bpp == 24: im = Image.fromarray(px[:, :, ::-1].copy(), "RGB")
    else: im = Image.frombytes("CMYK", (w, h), px.tobytes()).convert("RGB")
    nx = recs[j + 1] if j + 1 < len(recs) else None
    if nx and nx[1:3] == (w, h) and nx[3] == 8:  # máscara alfa logo depois
        a = np.frombuffer(b, np.uint8, nx[4] * h, nx[0] + 56).reshape(h, nx[4])[::-1, :w]
        bg = Image.new("RGB", (w, h), "white"); bg.paste(im, mask=Image.fromarray(a.copy())); im = bg
    im.save(f"{out}/{pref}_{k:02d}_{w}x{h}_{bpp}.png"); k += 1
print(cdr, len(recs), "registros,", k, "imagens")

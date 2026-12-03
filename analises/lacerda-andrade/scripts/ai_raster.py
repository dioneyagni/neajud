"""Extrai rasters (%AI5_BeginRaster) do PostScript nativo de um .ai, com posição na página.
Uso: ai_raster.py <ai> <saida_dir>. Grava x_NN_WxH_24.png e posicoes.json."""
import re, sys, os, zlib, binascii, json, numpy as np
from PIL import Image
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
b = open(src, "rb").read()
def nativo(b):
    """Corpo nativo: stream único ASCIIHex+Flate (export do Corel) ou AIPrivateData* concatenados (Illustrator)."""
    m = re.search(rb"/Filter \[/ASCIIHexDecode /FlateDecode \]\r?\n/Length (\d+)\r?\n>>\s*stream\r?\n", b)
    if m:
        hx = re.sub(rb"\s", b"", b[m.end():m.end() + int(m.group(1))]).rstrip(b">")
        return zlib.decompressobj().decompress(binascii.unhexlify(hx[: len(hx) // 2 * 2]))
    refs = {int(k): int(v) for k, v in re.findall(rb"/AIPrivateData(\d+) (\d+) 0 R", b)}
    partes = []
    for k in sorted(refs):
        mm = re.search(rb"[\r\n]" + str(refs[k]).encode() + rb" 0 obj\s*<<[^>]*?/Length (\d+)[^>]*>>\s*stream\r?\n", b)
        partes.append(b[mm.end():mm.end() + int(mm.group(1))])
    data = b"".join(partes)
    for marca in (b"%AI12_CompressedData", b"%AI24_ZStandard_Data"):
        i = data.find(marca)
        if i < 0: continue
        corpo = data[i + len(marca):]
        if b"ZStandard" in marca:
            import zstandard; return zstandard.ZstdDecompressor().decompressobj().decompress(corpo)
        return zlib.decompressobj().decompress(corpo)
    return data
raw = nativo(b)
pat = re.compile(rb"\[ ?([-\d. ]+?) ?\] 0 0 ([\d ]+)\r?\n%%BeginData: (\d+)\r?\nXI\r?\n")
pos = []; k = 0
for m in pat.finditer(raw):
    mat = [float(x) for x in m.group(1).split()]; ns = [int(x) for x in m.group(2).split()]
    # w h W H bits tipo alfa reservado binascii ...
    w, h, bits, tipo, alpha, binasc = ns[0], ns[1], ns[4], ns[5], ns[6], ns[8]
    if bits != 8 or w * h < 250 * 150: continue
    fim = raw.find(b"%%EndData", m.end())
    bloco = raw[m.end():fim]
    nc = {1: 1, 3: 3, 4: 4}.get(tipo, 4) + alpha
    if binasc == 0 and bloco[:1] == b"%": px = binascii.unhexlify(re.sub(rb"[%\s]", b"", bloco))
    else: px = bloco
    if len(px) < w * h * nc: print("curto", w, h, len(px), w * h * nc); continue
    a = np.frombuffer(px[: w * h * nc], np.uint8).reshape(h, w, nc)
    if tipo == 4: im = Image.fromarray(np.ascontiguousarray(a[:, :, alpha:alpha + 4] if alpha else a[:, :, :4]), "CMYK").convert("RGB")
    elif tipo == 3: im = Image.fromarray(np.ascontiguousarray(a[:, :, alpha:alpha + 3] if alpha else a[:, :, :3]), "RGB")
    else: im = Image.fromarray(a[:, :, 0], "L").convert("RGB")
    nome = f"x_{k:02d}_{w}x{h}_24.png"; im.save(os.path.join(out, nome)); k += 1
    pos.append(dict(img=nome, x=mat[4], y=mat[5], esc=mat[0], w=w, h=h))
json.dump(pos, open(os.path.join(out, "posicoes.json"), "w"), indent=0)
print(src, k, "imagens")

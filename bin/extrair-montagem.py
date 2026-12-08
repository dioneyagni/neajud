#!/usr/bin/env python3
"""Extrai as fotos de uma montagem .cdr ou .ai, sem Corel nem Illustrator.

Uso: bin/extrair-montagem.py <arquivo> <pasta_de_saida>
Grava foto_NN.tif (RGB, LZW) e escreve na saída padrão um JSON com a lista
[{"arquivo", "largura", "altura", "x", "y"}] na ordem da página (de cima para
baixo, da esquerda para a direita; sem posição, a ordem do arquivo).
Código de saída: 0 ok (lista possivelmente vazia), 2 uso ou formato que não se
lê, 3 dependência ausente. Etapa 2.14 (2/3); referência: analises/lacerda-andrade
(branch docs/analise-lacerda-andrade), cdr_bitmaps.py e ai_raster.py.
"""
import binascii
import json
import os
import re
import struct
import sys
import zipfile
import zlib

import numpy as np
from PIL import Image

MIN_CDR = 150 * 150
MIN_AI = 250 * 150
REGISTRO = re.compile(rb"(?=(.{4})(.{4})\x01\x00\x00\x00(\x01|\x08|\x18|\x20)\x00\x00\x00(.{4})(.{4}))", re.S)


def corpo_do_cdr(caminho):
    """Bytes de Bitmaps.dat (X4+) ou do riffData.cdr (antigo, zlib depois de CPng)."""
    z = zipfile.ZipFile(caminho)
    nomes = [n for n in z.namelist() if n.endswith(("Bitmaps.dat", "riffData.cdr"))]
    if not nomes:
        raise ValueError(f"sem Bitmaps.dat nem riffData.cdr em {caminho}: {z.namelist()[:8]}")
    b = z.read(nomes[0])
    if b.startswith(b"RIFF") and b"CPng" in b[:200]:
        b = zlib.decompressobj().decompress(b[b.find(b"CPng") + 8:])
    return b


def registros_do_cdr(b):
    """(posição, largura, altura, bits, bytes por linha) de cada bitmap achado."""
    achados = []
    for m in REGISTRO.finditer(b):
        w, h = struct.unpack("<II", m.group(1) + m.group(2))
        bpp = m.group(3)[0]
        linha, total = struct.unpack("<II", m.group(4) + m.group(5))
        if 16 < w < 20000 and 16 < h < 20000 and linha == ((w * bpp + 31) // 32) * 4 and total == linha * h:
            achados.append((m.start(), w, h, bpp, linha))
    return achados


def foto_do_cdr(b, reg, seguinte):
    pos, w, h, bpp, linha = reg
    px = np.frombuffer(b, np.uint8, linha * h, pos + 56).reshape(h, linha)
    px = px[:, : w * bpp // 8].reshape(h, w, bpp // 8)[::-1]
    if bpp == 24:
        im = Image.fromarray(px[:, :, ::-1].copy(), "RGB")
    else:
        im = Image.frombytes("CMYK", (w, h), px.tobytes()).convert("RGB")
    if seguinte and seguinte[1:3] == (w, h) and seguinte[3] == 8:
        a = np.frombuffer(b, np.uint8, seguinte[4] * h, seguinte[0] + 56).reshape(h, seguinte[4])[::-1, :w]
        fundo = Image.new("RGB", (w, h), "white")
        fundo.paste(im, mask=Image.fromarray(a.copy()))
        im = fundo
    return im


def fotos_do_cdr(caminho):
    b = corpo_do_cdr(caminho)
    regs = registros_do_cdr(b)
    fotos = []
    for i, reg in enumerate(regs):
        if reg[3] in (24, 32) and reg[1] * reg[2] >= MIN_CDR:
            fotos.append((foto_do_cdr(b, reg, regs[i + 1] if i + 1 < len(regs) else None), None, None))
    return fotos


def postscript_do_ai(b):
    """PostScript nativo: stream ASCIIHex+Flate (Corel) ou AIPrivateData* (Illustrator)."""
    m = re.search(rb"/Filter \[/ASCIIHexDecode /FlateDecode \]\r?\n/Length (\d+)\r?\n>>\s*stream\r?\n", b)
    if m:
        hx = re.sub(rb"\s", b"", b[m.end():m.end() + int(m.group(1))]).rstrip(b">")
        return zlib.decompressobj().decompress(binascii.unhexlify(hx[: len(hx) // 2 * 2]))
    refs = {int(k): int(v) for k, v in re.findall(rb"/AIPrivateData(\d+) (\d+) 0 R", b)}
    dados = b"".join(trecho_do_stream(b, refs[k]) for k in sorted(refs))
    return descomprimido(dados)


def trecho_do_stream(b, numero):
    mm = re.search(rb"[\r\n]" + str(numero).encode() + rb" 0 obj\s*<<[^>]*?/Length (\d+)[^>]*>>\s*stream\r?\n", b)
    if not mm:
        raise ValueError(f"objeto {numero} do AIPrivateData não encontrado")
    return b[mm.end():mm.end() + int(mm.group(1))]


def descomprimido(dados):
    for marca in (b"%AI12_CompressedData", b"%AI24_ZStandard_Data"):
        i = dados.find(marca)
        if i < 0:
            continue
        if b"ZStandard" in marca:
            import zstandard
            return zstandard.ZstdDecompressor().decompressobj().decompress(dados[i + len(marca):])
        return zlib.decompressobj().decompress(dados[i + len(marca):])
    return dados


def foto_do_ai(raw, m):
    mat = [float(x) for x in m.group(1).split()]
    ns = [int(x) for x in m.group(2).split()]
    w, h, bits, tipo, alfa, binasc = ns[0], ns[1], ns[4], ns[5], ns[6], ns[8]
    if bits != 8 or w * h < MIN_AI:
        return None
    bloco = raw[m.end():raw.find(b"%%EndData", m.end())]
    px = binascii.unhexlify(re.sub(rb"[%\s]", b"", bloco)) if binasc == 0 and bloco[:1] == b"%" else bloco
    nc = {1: 1, 3: 3, 4: 4}.get(tipo, 4) + alfa
    if len(px) < w * h * nc:
        return None
    a = np.frombuffer(px[: w * h * nc], np.uint8).reshape(h, w, nc)
    if tipo == 4:
        im = Image.fromarray(np.ascontiguousarray(a[:, :, alfa:alfa + 4]), "CMYK").convert("RGB")
    elif tipo == 3:
        im = Image.fromarray(np.ascontiguousarray(a[:, :, alfa:alfa + 3]), "RGB")
    else:
        im = Image.fromarray(a[:, :, 0], "L").convert("RGB")
    return im, mat[4], mat[5]


def fotos_do_ai(caminho):
    raw = postscript_do_ai(open(caminho, "rb").read())
    padrao = re.compile(rb"\[ ?([-\d. ]+?) ?\] 0 0 ([\d ]+)\r?\n%%BeginData: (\d+)\r?\nXI\r?\n")
    achadas = [foto_do_ai(raw, m) for m in padrao.finditer(raw)]
    return [f for f in achadas if f]


def ordenadas(fotos):
    """De cima para baixo (y maior primeiro no PostScript), depois da esquerda para a direita."""
    if not fotos or fotos[0][1] is None:
        return fotos
    return sorted(fotos, key=lambda f: (-round(f[2] / 40), f[1]))


def gravar(fotos, pasta):
    os.makedirs(pasta, exist_ok=True)
    saida = []
    for i, (im, x, y) in enumerate(ordenadas(fotos)):
        nome = f"foto_{i:02d}.tif"
        im.save(os.path.join(pasta, nome), compression="tiff_lzw")
        saida.append({"arquivo": nome, "largura": im.width, "altura": im.height, "x": x, "y": y})
    return saida


def main(argv):
    if len(argv) != 3:
        print("uso: extrair-montagem.py <arquivo> <pasta_de_saida>", file=sys.stderr)
        return 2
    caminho, pasta = argv[1:3]
    try:
        leitor = fotos_do_cdr if caminho.lower().endswith(".cdr") else fotos_do_ai
        print(json.dumps(gravar(leitor(caminho), pasta)))
    except ImportError as erro:
        print(f"dependência ausente ao ler {caminho}: {erro}", file=sys.stderr)
        return 3
    except (ValueError, zipfile.BadZipFile, zlib.error, struct.error, binascii.Error, OSError) as erro:
        print(f"não consegui ler {caminho}: {type(erro).__name__}: {erro}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

#!/usr/bin/env python3
"""Converte uma montagem .cdr em PDF vetorial com o desenho INTEIRO.

Uso: bin/montagem-para-pdf.py <arquivo.cdr> <saida.pdf>
Os conversores genéricos exportam só a página do Corel e cortam o que passa
dela. Aqui: libcdr (cdr2xhtml) lê o .cdr em SVG, uma página por vez; o
enquadramento é o do CONTEÚDO (caminhos, imagens e textos), não o da página;
cairosvg gera o PDF (texto continua texto, fotos viram imagem); várias páginas
são juntas pelo Ghostscript. Escreve na saída padrão {"paginas": N}.
Código de saída: 0 ok, 2 arquivo que não se lê, 3 ferramenta ausente
(cdr2xhtml, cairosvg ou gs). Etapa 2.14, conversão.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

FOLGA = 4
LARGURA_DO_CARACTERE = 0.55


def paginas_do_svg(svg):
    """Cada <svg:svg> que o cdr2xhtml escreve é uma página do .cdr."""
    return [p[: p.rindex("</svg:svg>") + 10] for p in re.split(r"(?=<svg:svg )", svg)[1:]]


def sem_prefixo(pagina):
    return pagina.replace("<svg:", "<").replace("</svg:", "</").replace("xmlns:svg=", "xmlns=")


def extremos_de_textos(pagina):
    pontos = []
    for m in re.finditer(r'<text x="(-?[\d.]+)" y="(-?[\d.]+)">(.*?)</text>', pagina, re.S):
        x, y, miolo = float(m.group(1)), float(m.group(2)), m.group(3)
        tamanho = max([float(t) for t in re.findall(r'font-size="([\d.]+)"', miolo)] or [12.0])
        letras = len(re.sub(r"<[^>]*>|\s+", "", miolo))
        pontos += [(x, y - tamanho), (x + letras * tamanho * LARGURA_DO_CARACTERE, y)]
    return pontos


def extremos_de_imagens(pagina):
    pontos = []
    for m in re.finditer(r'<image x="(-?[\d.]+)" y="(-?[\d.]+)" width="([\d.]+)" height="([\d.]+)"', pagina):
        x, y, w, h = map(float, m.groups())
        pontos += [(x, y), (x + w, y + h)]
    return pontos


def caixa_do_conteudo(pagina):
    """(x0, y0, x1, y1) de tudo que a página desenha, ou None se está vazia."""
    pontos = [(float(x), float(y)) for x, y in re.findall(r"[MLCQ]\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)", pagina)]
    pontos += extremos_de_imagens(pagina) + extremos_de_textos(pagina)
    if not pontos:
        return None
    xs, ys = [p[0] for p in pontos], [p[1] for p in pontos]
    return min(xs), min(ys), max(xs), max(ys)


def enquadrada(pagina):
    caixa = caixa_do_conteudo(pagina)
    if not caixa:
        return pagina
    x0, y0, x1, y1 = caixa[0] - FOLGA, caixa[1] - FOLGA, caixa[2] + FOLGA, caixa[3] + FOLGA
    medidas = f'width="{x1 - x0:.2f}" height="{y1 - y0:.2f}" viewBox="{x0:.2f} {y0:.2f} {x1 - x0:.2f} {y1 - y0:.2f}"'
    return re.sub(r'width="[^"]*" height="[^"]*" viewBox="[^"]*"', medidas, pagina, count=1)


def svg_do_cdr(caminho):
    try:
        feito = subprocess.run(["cdr2xhtml", caminho], capture_output=True, check=False)
    except FileNotFoundError as erro:
        raise ImportError("cdr2xhtml (pacote libcdr-tools) não encontrado") from erro
    if feito.returncode != 0:
        raise ValueError(f"cdr2xhtml saiu com {feito.returncode}: {feito.stderr.decode(errors='replace').strip()}")
    return feito.stdout.decode("utf-8", errors="replace")


def pdf_da_pagina(svg, destino):
    import cairosvg
    cairosvg.svg2pdf(bytestring=svg.encode("utf-8"), write_to=destino)


def juntar(pdfs, destino):
    if len(pdfs) == 1:
        shutil.move(pdfs[0], destino)
        return
    try:
        subprocess.run(["gs", "-q", "-dNOPAUSE", "-dBATCH", "-sDEVICE=pdfwrite", "-o", destino, *pdfs], check=True)
    except FileNotFoundError as erro:
        raise ImportError("gs (ghostscript) não encontrado") from erro


def converter(caminho, destino):
    paginas = paginas_do_svg(svg_do_cdr(caminho))
    if not paginas:
        raise ValueError(f"nenhuma página lida em {caminho}")
    with tempfile.TemporaryDirectory(prefix="montagem-pdf-") as pasta:
        pdfs = []
        for i, pagina in enumerate(paginas):
            pdfs.append(os.path.join(pasta, f"p{i:03d}.pdf"))
            pdf_da_pagina(enquadrada(sem_prefixo(pagina)), pdfs[-1])
        juntar(pdfs, destino)
    return len(paginas)


def main(argv):
    if len(argv) != 3:
        print("uso: montagem-para-pdf.py <arquivo.cdr> <saida.pdf>", file=sys.stderr)
        return 2
    try:
        print(json.dumps({"paginas": converter(argv[1], argv[2])}))
    except ImportError as erro:
        print(f"ferramenta ausente ao converter {argv[1]}: {erro}", file=sys.stderr)
        return 3
    except (ValueError, OSError, subprocess.CalledProcessError) as erro:
        print(f"não consegui converter {argv[1]}: {type(erro).__name__}: {erro}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

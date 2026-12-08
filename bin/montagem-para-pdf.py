#!/usr/bin/env python3
"""Converte uma montagem .cdr em PDF vetorial com o desenho INTEIRO.

Uso: bin/montagem-para-pdf.py <arquivo.cdr> <saida.pdf>
Os conversores genéricos exportam só a página do Corel e cortam o que passa
dela. Aqui: o libcdr (cdr2xhtml-neajud, o libcdr com o patch do projeto, ver
bin/instalar-libcdr e a issue #261) lê o .cdr em SVG, uma página por vez; o
enquadramento é o do CONTEÚDO, não o da página; cairosvg gera o PDF (texto
continua texto, fotos viram imagem); várias páginas são juntas pelo Ghostscript.

CorelDRAW 18+: a arte de um PowerClip fica numa lista (clpt) à parte, que o
libcdr corrigido desenha como uma página extra, a PRIMEIRA. A ligação com o
contêiner não está decodificada: a regra é "o contêiner é o maior contorno da
página em que a arte cai". Sem a regra, a arte vai numa página à parte; sem o
libcdr corrigido, o PDF só traz o contorno. Em ambos há um aviso.

Escreve na saída padrão {"paginas": N, "aviso": null | "texto"}.
Código de saída: 0 ok, 2 arquivo que não se lê, 3 ferramenta ausente
(cdr2xhtml, cairosvg ou gs). Etapa 2.14, conversão.
"""
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_DA_FERRAMENTA = os.environ.get("NEAJUD_LIBCDR_BIN", os.path.join(RAIZ, "vendor", "libcdr", "bin"))
FERRAMENTA_CORRIGIDA = "cdr2xhtml-neajud"
FOLGA = 4
LARGURA_DO_CARACTERE = 0.55
ENCAIXE_MINIMO = 0.5
CAMINHO_SVG = re.compile(r'<path d="(.*?)"\s*style="(.*?)"\s*/>', re.S)
AVISO_SEM_FERRAMENTA = ("Este arquivo guarda a arte num formato que o conversor padrão não lê: "
                        "o PDF só traz o contorno. Instale o libcdr corrigido (bin/instalar-libcdr).")
AVISO_SEM_REGRA = ("A arte não coube em nenhum contorno do arquivo e foi para uma página à parte, "
                   "sem recorte.")


def localizar_ferramenta():
    """(comando, corrigida): o libcdr do projeto, se instalado; senão o do sistema."""
    propria = os.path.join(PASTA_DA_FERRAMENTA, FERRAMENTA_CORRIGIDA)
    if os.access(propria, os.X_OK):
        return propria, True
    achada = shutil.which(FERRAMENTA_CORRIGIDA)
    return (achada, True) if achada else ("cdr2xhtml", False)


def tem_arte_em_clpt(caminho):
    """True se o root.dat tem a lista clpt (a arte de PowerClip do CorelDRAW 18+)."""
    try:
        with zipfile.ZipFile(caminho) as z:
            return b"clpt" in _tipos_de_lista(z.read("content/root.dat"))
    except KeyError:
        return False


def _tipos_de_lista(riff):
    """Tipos das listas do nível do documento (só lê cabeçalhos)."""
    tipos = []
    off = 12
    while off + 12 <= len(riff):
        tag, tamanho = riff[off:off + 4], struct.unpack("<I", riff[off + 4:off + 8])[0]
        if tag == b"LIST":
            tipos.append(riff[off + 8:off + 12])
            if riff[off + 8:off + 12] == b"doc ":
                tipos += _filhos(riff, off + 12, off + 8 + tamanho)
        off += 8 + tamanho + (tamanho & 1)
    return tipos


def _filhos(riff, off, fim):
    tipos = []
    while off + 12 <= fim:
        tag, tamanho = riff[off:off + 4], struct.unpack("<I", riff[off + 4:off + 8])[0]
        if tag == b"LIST":
            tipos.append(riff[off + 8:off + 12])
        off += 8 + tamanho + (tamanho & 1)
    return tipos


def paginas_do_svg(svg):
    """Cada <svg:svg> que o cdr2xhtml escreve é uma página."""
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


def caixa_dos_pontos(pontos):
    if not pontos:
        return None
    xs, ys = [p[0] for p in pontos], [p[1] for p in pontos]
    return min(xs), min(ys), max(xs), max(ys)


def pontos_de_caminho(d):
    return [(float(x), float(y)) for x, y in re.findall(r"[MLCQ]\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)", d)]


def caixa_do_conteudo(pagina):
    """(x0, y0, x1, y1) de tudo que a página desenha, ou None se está vazia."""
    pontos = pontos_de_caminho(pagina) + extremos_de_imagens(pagina) + extremos_de_textos(pagina)
    return caixa_dos_pontos(pontos)


def enquadrada(pagina):
    caixa = caixa_do_conteudo(pagina)
    if not caixa:
        return pagina
    x0, y0, x1, y1 = caixa[0] - FOLGA, caixa[1] - FOLGA, caixa[2] + FOLGA, caixa[3] + FOLGA
    medidas = f'width="{x1 - x0:.2f}" height="{y1 - y0:.2f}" viewBox="{x0:.2f} {y0:.2f} {x1 - x0:.2f} {y1 - y0:.2f}"'
    return re.sub(r'width="[^"]*" height="[^"]*" viewBox="[^"]*"', medidas, pagina, count=1)


def area(caixa):
    return max(0.0, caixa[2] - caixa[0]) * max(0.0, caixa[3] - caixa[1])


def encaixe(arte, contorno):
    """Fração da caixa da arte que cai dentro da caixa do contorno."""
    dentro = (max(arte[0], contorno[0]), max(arte[1], contorno[1]), min(arte[2], contorno[2]), min(arte[3], contorno[3]))
    return area(dentro) / area(arte) if area(arte) else 0.0


def maior_contorno(pagina):
    """(inicio, fim, d, caixa) do caminho de maior caixa da página, ou None."""
    achados = []
    for m in CAMINHO_SVG.finditer(pagina):
        caixa = caixa_dos_pontos(pontos_de_caminho(m.group(1)))
        if caixa:
            achados.append((area(caixa), m.start(), m.end(), m.group(1), caixa))
    if not achados:
        return None
    _, inicio, fim, d, caixa = max(achados)
    return inicio, fim, d, caixa


def com_ids_proprios(trecho):
    """Prefixa os ids da arte (e as referências a eles) para não colidirem com os da página
    que a recebe. Uma passagem só: a arte pode ter dezenas de MB."""
    return re.sub(r'(\bid="|url\(#|href="#)([^"\)]+)', lambda m: f"{m.group(1)}arte-{m.group(2)}", trecho)


def miolo(svg):
    return re.sub(r"^<svg[^>]*>", "", svg.strip())[: -len("</svg>")]


def com_arte_recortada(pagina, contorno, arte):
    """A arte, recortada pelo contorno, logo depois dele (entre o fundo e o que vem por cima)."""
    inicio, fim, d, _ = contorno
    recorte = f'<clipPath id="neajud-recorte"><path d="{d}"/></clipPath>'
    camada = f'{recorte}<g clip-path="url(#neajud-recorte)">{com_ids_proprios(miolo(arte))}</g>'
    return pagina[:fim] + camada + pagina[fim:]


def encaixar_arte(arte, reais):
    """(paginas, aviso): a arte recortada no contorno que a recebe, ou em página à parte."""
    caixa_da_arte = caixa_do_conteudo(arte)
    melhor = None
    for i, pagina in enumerate(reais):
        contorno = maior_contorno(pagina)
        if contorno and caixa_da_arte and (melhor is None or encaixe(caixa_da_arte, contorno[3]) > melhor[0]):
            melhor = (encaixe(caixa_da_arte, contorno[3]), i, contorno)
    if not melhor or melhor[0] < ENCAIXE_MINIMO:
        return reais + [arte], AVISO_SEM_REGRA
    _, i, contorno = melhor
    enquadrada_antes = enquadrada(reais[i])
    contorno = maior_contorno(enquadrada_antes)
    reais = list(reais)
    reais[i] = com_arte_recortada(enquadrada_antes, contorno, arte)
    return reais, None


def montar_paginas(svg, corrigida, tem_clpt):
    paginas = [sem_prefixo(p) for p in paginas_do_svg(svg)]
    if not paginas:
        raise ValueError("nenhuma página lida")
    if not tem_clpt:
        return [enquadrada(p) for p in paginas], None
    if not corrigida:
        return [enquadrada(p) for p in paginas], AVISO_SEM_FERRAMENTA
    if len(paginas) < 2:
        return [enquadrada(p) for p in paginas], None
    paginas, aviso = encaixar_arte(paginas[0], paginas[1:])
    return [p if "neajud-recorte" in p else enquadrada(p) for p in paginas], aviso


def svg_do_cdr(caminho, ferramenta):
    try:
        feito = subprocess.run([ferramenta, caminho], capture_output=True, check=False)
    except FileNotFoundError as erro:
        raise ImportError(f"{os.path.basename(ferramenta)} (libcdr) não encontrado") from erro
    if feito.returncode != 0:
        raise ValueError(f"{os.path.basename(ferramenta)} saiu com {feito.returncode}: {feito.stderr.decode(errors='replace').strip()}")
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
    ferramenta, corrigida = localizar_ferramenta()
    paginas, aviso = montar_paginas(svg_do_cdr(caminho, ferramenta), corrigida, tem_arte_em_clpt(caminho))
    with tempfile.TemporaryDirectory(prefix="montagem-pdf-") as pasta:
        pdfs = []
        for i, pagina in enumerate(paginas):
            pdfs.append(os.path.join(pasta, f"p{i:03d}.pdf"))
            pdf_da_pagina(pagina, pdfs[-1])
        juntar(pdfs, destino)
    return {"paginas": len(paginas), "aviso": aviso}


def main(argv):
    if len(argv) != 3:
        print("uso: montagem-para-pdf.py <arquivo.cdr> <saida.pdf>", file=sys.stderr)
        return 2
    try:
        print(json.dumps(converter(argv[1], argv[2])))
    except ImportError as erro:
        print(f"ferramenta ausente ao converter {argv[1]}: {erro}", file=sys.stderr)
        return 3
    except (ValueError, OSError, zipfile.BadZipFile, subprocess.CalledProcessError) as erro:
        print(f"não consegui converter {argv[1]}: {type(erro).__name__}: {erro}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

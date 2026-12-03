"""Liga fotos da montagem a TIFFs: 1º pelo número (desempate por cor), 2º TIFFs com nome de cor pela cor.
Correção do usuário 03/12/2026: em números repetidos (Vegas 02, 02-2…) a ordem do CDR trocava as cores —
dentro do mesmo número a ligação agora é pela cor (atribuição ótima, scipy linear_sum_assignment)."""
import re, numpy as np
from scipy.optimize import linear_sum_assignment
from cor import dist
INF = 1e6
def norm(fn):
    s = re.sub(r"\s*-\s*Copy\s*\d+$", "", fn, flags=re.I)
    return re.sub(r"\.tiff?$", "", s, flags=re.I).strip()
def chave_num(nome):
    """'36-04-02' -> ('36', 4, '02'); '38-07-v2' -> ('38', 7, ''); nome de cor -> (tam, None, cor)."""
    m = re.match(r"^(36|38|40)?[\s-]*(.*)$", nome); tam, resto = m.group(1) or "", m.group(2).strip(" -.,")
    m2 = re.fullmatch(r"(\d+)(?:[-\s]+(\d+))?(?:[-\s]*(v\d+))?[-\s]*", resto)
    if m2: return tam, int(m2.group(1)), (m2.group(2) or "")
    if resto == "" or re.fullmatch(r"-*", resto): return tam, None, "(sem nº)"
    return tam, None, resto.lower()
BLOCO = {"36": "F", "40": "M", "38": "*", "": "*"}
def bloco_ok(a, b): return a in ("*", "?") or b in ("*", "?") or a == b
def atribuir(fotos, tifs, custo, limite):
    """Atribuição ótima foto×TIFF; devolve pares (i_foto, j_tif, custo) com custo < limite."""
    if not fotos or not tifs: return []
    C = np.array([[custo(f, t) for t in tifs] for f in fotos])
    li, co = linear_sum_assignment(C)
    return [(i, j, C[i, j]) for i, j in zip(li, co) if C[i, j] < limite]
def ligar(fotos, ents, forcados=None, lim_cor=26):
    """fotos: dicts {n, bloco, sig}; ents: dicts {tam, n, suf, bloco, sig}. Grava f['num'] e f['cor'] (índices de ents)."""
    forcados = forcados or {}
    for f in fotos: f["num"] = None; f["cor"] = None; f["dnum"] = f["dcor"] = None
    livres = set(range(len(ents)))
    for i, j in forcados.items(): fotos[i]["cor"] = j; livres.discard(j)
    # 1) números: grupos (número) → cor decide quem é quem
    grupos = {}
    for i, f in enumerate(fotos):
        if f["n"] is not None and f["bloco"] != "B": grupos.setdefault(f["n"], []).append(i)
    for n, fi in grupos.items():
        tj = [j for j in livres if ents[j]["n"] == n]
        def c(i, j): return dist(fotos[i]["sig"], ents[j]["sig"]) if bloco_ok(fotos[i]["bloco"], ents[j]["bloco"]) else INF
        for a, b, d in atribuir(fi, tj, c, INF / 2):
            fotos[fi[a]]["num"] = tj[b]; fotos[fi[a]]["dnum"] = round(d, 1); livres.discard(tj[b])
    # 2) nomes de cor (e números que sobraram sem foto) pela cor, no mesmo bloco
    tj = [j for j in livres if ents[j]["n"] is None]
    fi = [i for i, f in enumerate(fotos) if f["bloco"] != "B" and f["cor"] is None]
    def c2(i, j): return dist(fotos[i]["sig"], ents[j]["sig"]) if bloco_ok(fotos[i]["bloco"], ents[j]["bloco"]) else INF
    for a, b, d in atribuir(fi, tj, c2, lim_cor):
        fotos[fi[a]]["cor"] = tj[b]; fotos[fi[a]]["dcor"] = round(d, 1); livres.discard(tj[b])
    # 3) números que sobraram × fotos ainda sem arquivo (ex.: foto 93 × 36-94), pela cor
    tj = [j for j in livres if ents[j]["n"] is not None]
    fi = [i for i, f in enumerate(fotos) if f["bloco"] != "B" and f["cor"] is None and f["num"] is None]
    for a, b, d in atribuir(fi, tj, c2, lim_cor):
        fotos[fi[a]]["cor"] = tj[b]; fotos[fi[a]]["dcor"] = round(d, 1); livres.discard(tj[b])
    return livres

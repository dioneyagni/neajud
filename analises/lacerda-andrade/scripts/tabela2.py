"""Tabela v2: Solicitação (foto da montagem) × Arquivo (TIFF) × catálogo, ligação por número + cor. Uso: tabela2.py <W>"""
import sys, os, re, io, glob, json, base64, hashlib, html, runpy, collections, colorsys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from cor import ler, dominantes
from ligar import ligar, norm, chave_num, BLOCO
W = sys.argv[1]; R = runpy.run_path(os.path.join(HERE, "rotulos.py")); ROT, AUSTIN_COR = R["ROT"], R["AUSTIN_COR"]
rows = json.load(open(os.path.join(W, "analise.json"), encoding="utf-8")); E = html.escape
cas = json.load(open(os.path.join(W, "casamentos_tif.json"), encoding="utf-8"))
meta = json.load(open(os.path.join(W, "cat_crops", "meta.json"), encoding="utf-8")); PAG = {}
for c in meta: PAG.setdefault(c["crop"][:3], c["pagina"])
ORDEM = ["2722 Mod 12", "2723 Mod 5", "2742 Mod 15", "2744 Austin", "2745 London", "2746 Brooklyn", "2747 Hanover",
         "2750 Miami", "2751 Vegas", "2759 Madri", "2761 Seol", "Mod 9", "Bronx", "Cairo"]
POR_COR = {"2742 Mod 15", "2744 Austin", "2750 Miami", "2751 Vegas", "2761 Seol"}  # pedido do usuário: ordenar pelas cores
SUBS = ("raiz", "nop", "v1", "rep", "cat", "bronx")
ST = {"raiz": ("atual", "ok"), "nop": ("NOP", "nop"), "rep": ("reposição", "out"), "cat": ("cat", "out"),
      "v1": ("v1 · não aprovada", "nop"), "bronx": ("pasta bronx", "out")}
NB = {"F": "fem", "M": "masc", "B": "base", "?": "?", "*": "38"}

def b64(path, lado=230):
    if not path or not os.path.exists(path): return ""
    im = Image.open(path).convert("RGB"); im.thumbnail((lado, lado)); buf = io.BytesIO(); im.save(buf, "JPEG", quality=78)
    return "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode()
def thumb(r): return os.path.join(W, "thumbs", hashlib.sha1(r["rel"].encode()).hexdigest()[:12] + ".jpg")
def sig(path):
    if not os.path.exists(path): return None
    im = ler(path); return dominantes(im) or dominantes(im, tirar_claros=False)
def matiz(s):
    """Chave de ordenação por cor: a cor dominante mais saturada; neutros (preto/cinza/branco) no fim."""
    if s is None: return (9, 0, 0)
    c, w = s; best = None
    for (L, a, b), p in zip(c, w):
        r, g, bb = [x / 255 for x in __import__("cv2").cvtColor(__import__("numpy").uint8([[[L, a, b]]]), __import__("cv2").COLOR_LAB2RGB)[0, 0]]
        h, l, sat = colorsys.rgb_to_hls(r, g, bb); peso = sat * p
        if best is None or peso > best[0]: best = (peso, h, l)
    if best[0] < 0.05: return (8, 0, -best[2])
    return (int(best[1] * 12) % 12, 0, best[1])

def entidades(mod):
    """TIFFs do NAS agrupados por arte (mesmo nome sem sufixo v1/v2)."""
    rs = [r for r in rows if r["modelo"] == mod and r["src"] == "nas" and r.get("w") and r["size"] > 0
          and r["sub"].split("/")[0] in SUBS and r["esc"] not in ("REF", "REF40")]
    if mod == "2742 Mod 15": rs = [r for r in rs if not re.fullmatch(r"38-original", norm(r["fn"]), re.I)]
    g = collections.defaultdict(list)
    # arte = nome sem o sufixo de versão (v1/v2); '40', '40--' e '10', '10-' são artes diferentes
    for r in rs: g[re.sub(r"[-\s]*v\d+$", "", norm(r["fn"]).lower())].append(r)
    ents = []
    for nome, lst in g.items():
        tam, n, suf = chave_num(norm(lst[0]["fn"]))
        lst.sort(key=lambda r: (SUBS.index(r["sub"].split("/")[0]), r["fn"]))
        ents.append(dict(tam=tam, n=n, suf=suf, bloco=BLOCO.get(tam, "*"), files=lst, sig=sig(thumb(lst[0]))))
    return ents
todos = [r for r in rows if r.get("w") and r["size"] > 0]
por_nome = collections.defaultdict(list)
for r in todos: por_nome[(r["modelo"], norm(r["fn"]).lower())].append(r)
def cel_tif(r, extra=""):
    vs = {}
    for x in sorted(por_nome[(r["modelo"], norm(r["fn"]).lower())], key=lambda x: x["mtime"]): vs.setdefault(x.get("qhash"), x)
    vs = sorted(vs.values(), key=lambda x: x["mtime"]); st, cls = ST.get(r["sub"].split("/")[0], (r["sub"], "out"))
    hist = " → ".join(f'{x["mtime"][8:10]}/{x["mtime"][5:7]} {x["esc"]}' + ("" if x["src"] == "nas" else "·lix") for x in vs)
    img = b64(thumb(r), 200)
    return (f'<div class=tif>{"<img src=" + img + ">" if img else ""}<div><b>{E(norm(r["fn"]))}.tif</b> '
            f'<span class="st {cls}">{st}</span>{extra}<br><span class=mut>{E(r["sub"])} · {r["w"]}×{r["h"]} · {E(r["esc"])}</span><br>'
            f'<span class=mut>{len(vs)} versão(ões): {E(hist)}</span></div></div>')
def cel_ent(e, como):
    return "".join(cel_tif(r, (f' <span class="st lig">{como}</span>' if k == 0 else "")) for k, r in enumerate(e["files"]))
def cel_cat(ents):
    best = min((cas[r["rel"]][0] for e in ents for r in e["files"] if cas.get(r["rel"])), default=None)
    if not best or best[0] > 22: return '<span class=mut>—</span>'
    return (f'<img src="{b64(os.path.join(W, "cat_crops", best[1]), 240)}"><div class=cap><span class="st sug">sugestão por cor</span>'
            f' dist. {best[0]}<br><span class=mut>{E(PAG.get(best[1][:3], ""))}</span></div>')

out = []; P = out.append; resumo = []; DBG = []
for mod in ORDEM:
    ents = entidades(mod); fotos = []
    for _, (d, cdr, rot) in [(k, v) for k, v in ROT.items() if k.strip() == mod]:
        for f in sorted(glob.glob(os.path.join(W, "cdr_bitmaps", d, "*_24.png"))):
            i = int(os.path.basename(f)[2:4])
            if i not in rot: continue
            t = rot[i]; num = int(re.sub(r"\D", "", t[0])) if re.search(r"\d", t[0]) else None
            bl = "*" if mod == "2742 Mod 15" and t[1] != "B" else t[1]
            fotos.append(dict(cdr=cdr, i=i, f=f, rot=t[0], bloco=bl, corlab=(t[2] if len(t) > 2 else ""), n=num, sig=sig(f)))
    forc = {}
    if mod == "2744 Austin":
        for k, f in enumerate(fotos):
            nome = AUSTIN_COR.get(f["i"]); j = next((j for j, e in enumerate(ents) if e["n"] is None and e["suf"] == nome), None)
            if j is not None: forc[k] = j
    livres = ligar(fotos, ents, forc)
    if mod in POR_COR: fotos.sort(key=lambda f: (f["bloco"] != "B", {"F": 0, "*": 0, "?": 1, "M": 2}.get(f["bloco"], 3), matiz(f["sig"])))
    else: fotos.sort(key=lambda f: {"B": 0, "F": 1, "*": 1, "?": 2, "M": 3}.get(f["bloco"], 4))
    P(f'<section class=mod id="{E(mod.replace(" ", "_"))}"><h2>{E(mod)}</h2>' + ('<p class=mut>Linhas ordenadas por cor dentro de cada bloco.</p>' if mod in POR_COR else ""))
    P('<table><thead><tr><th>Bloco</th><th>Solicitação — foto da montagem</th><th>Arquivo — TIFF correspondente</th><th>Tênis pronto — catálogo</th></tr></thead><tbody>')
    n_ok = n_sem = 0
    for f in fotos:
        lab = "modelo base" if f["rot"] == "base" else ("nº " + f["rot"] if f["rot"] else "sem número")
        foto = (f'<img src="{b64(f["f"], 260)}"><div class=cap><b>{E(lab)}</b>{" · " + E(f["corlab"]) if f["corlab"] else ""}'
                f'<br><span class=mut>{E(f["cdr"])} · imagem {f["i"]}</span></div>')
        lig = []
        if f["num"] is not None: lig.append((ents[f["num"]], "pelo número" + (f' · cor {f["dnum"]}' if f["dnum"] is not None else "")))
        if f["cor"] is not None: lig.append((ents[f["cor"]], "pela cor" + (f' · dist. {f["dcor"]}' if f["dcor"] is not None else " (manual)")))
        DBG.append((mod, f["f"], f["rot"], [thumb(e["files"][0]) for e, _ in lig], [c for _, c in lig]))
        if lig: tc = "".join(cel_ent(e, como) for e, como in lig); n_ok += 1
        elif f["bloco"] == "B": tc = '<span class=mut>— (imagem do modelo base)</span>'
        else: tc = '<span class="st sem">sem TIFF</span>'; n_sem += 1
        P(f'<tr class="b{f["bloco"]}"><td class=bl>{NB.get(f["bloco"], f["bloco"])}</td><td class=foto>{foto}</td><td>{tc}</td><td class=cat>{cel_cat([e for e, _ in lig])}</td></tr>')
    sobras = sorted((ents[j] for j in livres), key=lambda e: (e["bloco"], matiz(e["sig"]) if mod in POR_COR else (e["n"] or 999, e["suf"])))
    for e in sobras:
        sem = "nome de cor sem foto parecida na montagem" if e["n"] is None else "número sem foto na montagem extraída"
        if not fotos: sem = "sem montagem extraída para este modelo"
        bl = e["bloco"]
        P(f'<tr class="b{bl} sobra"><td class=bl>{NB.get(bl, bl)}</td><td class=foto><div class=semimg>{E(sem)}</div></td><td>{cel_ent(e, "")}</td><td class=cat>{cel_cat([e])}</td></tr>')
    P("</tbody></table></section>")
    resumo.append((mod, sum(1 for f in fotos if f["bloco"] != "B"), n_ok, n_sem, len(sobras)))
    print(mod, resumo[-1][1:], flush=True)
CSS = open(os.path.join(HERE, "tabela_css.txt"), encoding="utf-8").read()
cab = ['<!doctype html><html lang=pt-br><meta charset=utf-8><title>Lacerda Andrade — solicitação × arquivo × catálogo</title>',
       f'<style>{CSS}</style><body><h1>Lacerda Andrade — solicitação × arquivo × tênis pronto (v2)</h1>',
       '<p class=mut>v2 de 03/12/2026. Fotos da montagem extraídas dos .cdr e dos .ai (Mod 5, Brooklyn, Miami, Bronx). '
       'Ligação: <b>pelo número</b> (e, quando o número se repete, a <b>cor</b> decide qual foto é qual arquivo); TIFFs com nome de cor ligados <b>pela cor</b> à foto mais parecida do mesmo bloco. '
       'Uma foto pode ter dois arquivos: o numerado antigo (NOP / v1) e o refeito com nome de cor. Mod 5: os pedidos numerados de out/2026 estão em <code>v1</code>. '
       'Catálogo: sugestão automática por cor — conferir.</p>',
       '<nav>' + " ".join(f'<a href="#{m.replace(" ", "_")}">{E(m)}</a>' for m in ORDEM) +
       '<label><input type=radio name=b onclick="document.body.className=\'\'" checked> todos</label><label><input type=radio name=b onclick="document.body.className=\'soF\'"> só fem</label><label><input type=radio name=b onclick="document.body.className=\'soM\'"> só masc</label></nav>',
       '<h2>Resumo</h2><table class=res><tr><th>Modelo</th><th>Fotos na montagem</th><th>com TIFF</th><th>sem TIFF</th><th>TIFFs sem foto</th></tr>']
cab += [f'<tr><td>{E(m)}</td><td>{a}</td><td>{b}</td><td>{c}</td><td>{d}</td></tr>' for m, a, b, c, d in resumo] + ["</table>"]
dst = os.path.join(W, "tabela_solicitacao_arquivo_catalogo_v2.html")
open(dst, "w", encoding="utf-8").write("\n".join(cab + out) + "</body></html>"); print(dst, os.path.getsize(dst) // 1024, "KB")

json.dump(DBG, open(os.path.join(W, "ligacoes_v2.json"), "w", encoding="utf-8"), ensure_ascii=False)

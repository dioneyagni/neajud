"""Sugere o recorte do catálogo (mesmo modelo) com cores mais próximas de cada TIFF atual. Uso: casar_tif.py <W>"""
import sys, os, json, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from cor import ler, dominantes, dist
W = sys.argv[1]; pags = json.load(open(os.path.join(W, "casamentos.json"), encoding="utf-8"))["pags"]
cat = json.load(open(os.path.join(W, "cat_crops", "meta.json"), encoding="utf-8"))
rows = json.load(open(os.path.join(W, "analise.json"), encoding="utf-8"))
por_mod = {}
for c in cat:
    pi = int(c["crop"][1:3]); mod = pags.get(str(pi))
    if not mod or pi == 30: continue
    s = dominantes(ler(os.path.join(W, "cat_crops", c["crop"])))
    if s is not None: por_mod.setdefault(mod, []).append((c["crop"], s))
res = {}
for r in rows:
    if r["src"] != "nas" or not r.get("w") or r["size"] == 0 or r["modelo"] not in por_mod: continue
    t = os.path.join(W, "thumbs", hashlib.sha1(r["rel"].encode()).hexdigest()[:12] + ".jpg")
    if not os.path.exists(t): continue
    s = dominantes(ler(t), tirar_claros=False)
    res[r["rel"]] = sorted((round(dist(s, cs), 1), n) for n, cs in por_mod[r["modelo"]])[:3]
json.dump(res, open(os.path.join(W, "casamentos_tif.json"), "w", encoding="utf-8"), indent=0)
json.dump({m: [n for n, _ in v] for m, v in por_mod.items()}, open(os.path.join(W, "cat_por_mod.json"), "w", encoding="utf-8"), indent=0)
print(len(res))

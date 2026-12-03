"""Sugere o recorte do catálogo (mesmo modelo) mais parecido em cor com cada foto da montagem. Uso: casar2.py <W>"""
import sys, os, glob, json, runpy
sys.path.insert(0, os.path.dirname(__file__)); from cor import ler, dominantes, dist
W = sys.argv[1]; ROT = runpy.run_path(os.path.join(os.path.dirname(__file__), "rotulos.py"))["ROT"]
PAG = {0: "2745 London", 1: "2745 London", 2: "2746 Brooklyn", 3: "2746 Brooklyn", 4: "2722 Mod 12", 5: "2722 Mod 12",
       6: "2745 London", 10: "2747 Hanover", 20: "2742 Mod 15", 21: "2742 Mod 15", 22: "2759 Madri", 23: "2759 Madri",
       24: "2759 Madri", 25: "2723 Mod 5", 26: "2744 Austin", 27: "2744 Austin", 28: "2722 Mod 12", 29: "2745 London",
       30: "2745 London", 31: "2746 Brooklyn", 32: "2746 Brooklyn"}
cat = json.load(open(os.path.join(W, "cat_crops", "meta.json"), encoding="utf-8"))
por_mod = {}
for c in cat:
    pi = int(c["crop"][1:3]); mod = PAG.get(pi)
    if not mod or pi in (30,): continue  # p30 = mesma página que p00
    sig = dominantes(ler(os.path.join(W, "cat_crops", c["crop"])))
    if sig is not None: por_mod.setdefault(mod, []).append((c["crop"], sig))
res = {}
for mod, (d, cdr, rot) in ROT.items():
    cands = por_mod.get(mod.strip(), [])
    for f in sorted(glob.glob(os.path.join(W, "cdr_bitmaps", d, "*_24.png"))):
        i = int(os.path.basename(f)[2:4])
        if i not in rot or not cands: continue
        s = dominantes(ler(f))
        res[f"{mod.strip()}|{d}|{i}"] = sorted((round(dist(s, cs), 1), n) for n, cs in cands)[:3]
json.dump({"pags": PAG, "res": res}, open(os.path.join(W, "casamentos.json"), "w", encoding="utf-8"), indent=0)
print({m: len(v) for m, v in por_mod.items()}, len(res))

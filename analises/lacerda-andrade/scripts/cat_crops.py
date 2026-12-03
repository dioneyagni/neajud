"""Recorta cada tênis das páginas do catálogo (prints do WhatsApp). Uso: cat_crops.py <W>"""
import sys, os, glob, json, cv2, numpy as np
W = sys.argv[1]; out = os.path.join(W, "cat_crops"); os.makedirs(out, exist_ok=True)
pags = sorted(glob.glob(os.path.join(W, "fotos2", "*.jpeg"))) + sorted(glob.glob(os.path.join(W, "cdr", "lixeira", "bx*.jpeg")))
meta = []
for pi, p in enumerate(pags):
    im = cv2.imdecode(np.fromfile(p, np.uint8), cv2.IMREAD_COLOR)
    hsv = cv2.cvtColor(im, cv2.COLOR_BGR2HSV)
    fundo = (im.min(axis=2) > 225)
    m = (~fundo).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    H, Wd = m.shape
    for k in range(1, n):
        x, y, w, h, a = st[k]
        if w < Wd * 0.22 or h < 50 or w / h < 1.1 or w / h > 3.4 or w > Wd * 0.95: continue
        reg = im[y:y + h, x:x + w]
        if (hsv[y:y + h, x:x + w, 1] > 60).mean() < 0.05 and reg.mean() > 120 and (reg.std() < 25): continue
        nome = f"p{pi:02d}_{y:04d}_{x:04d}.png"
        cv2.imencode(".png", reg)[1].tofile(os.path.join(out, nome))
        meta.append(dict(crop=nome, pagina=os.path.basename(p), x=int(x), y=int(y), w=int(w), h=int(h)))
json.dump(meta, open(os.path.join(out, "meta.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(pags), "páginas,", len(meta), "recortes")

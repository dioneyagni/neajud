"""Miniaturas (só leitura no NAS) dos TIFFs atuais. Uso: thumbs.py <W>"""
import json, sys, os, hashlib, io, numpy as np, tifffile
from PIL import Image, ImageCms
W = sys.argv[1]; ROOT = "//TRUENAS/servidor/00 DESENVOLVIMENTO/LOCALIZADOS/LACERDA ANDRADE"
out = os.path.join(W, "thumbs"); os.makedirs(out, exist_ok=True)
rows = json.load(open(os.path.join(W, "analise.json"), encoding="utf-8"))
sel = [r for r in rows if r["src"] == "nas" and r.get("w") and r["size"] > 0 and "arquivos" not in r["sub"].lower()]
srgb = ImageCms.createProfile("sRGB"); cache = {}
for i, r in enumerate(sel):
    dst = os.path.join(out, hashlib.sha1(r["rel"].encode()).hexdigest()[:12] + ".jpg")
    if os.path.exists(dst): continue
    try:
        Image.MAX_IMAGE_PIXELS = None
        im = Image.open(os.path.join(ROOT, r["rel"]))  # Pillow lê LZW sem imagecodecs
        icc = im.info.get("icc_profile"); im.load()
        im.thumbnail((420, 520))
        if im.mode == "CMYK":
            try:
                key = hashlib.sha1(icc).hexdigest() if icc else None
                if key not in cache:
                    cache[key] = ImageCms.buildTransform(ImageCms.ImageCmsProfile(io.BytesIO(icc)), srgb, "CMYK", "RGB")
                im = ImageCms.applyTransform(im, cache[key])
            except Exception:
                im = im.convert("RGB")
        im.convert("RGB").save(dst, quality=85)
    except Exception as e:
        print("falhou", r["rel"], type(e).__name__, e, flush=True)
    if i % 20 == 0: print(i, len(sel), flush=True)
print("fim", len(sel))

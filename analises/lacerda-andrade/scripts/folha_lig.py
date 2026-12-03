import json, sys, os
from PIL import Image, ImageDraw
W, mods = sys.argv[1], sys.argv[2].split(",")
D = [d for d in json.load(open(os.path.join(W, "ligacoes_v2.json"), encoding="utf-8")) if d[0] in mods]
S = 170; sh = Image.new("RGB", (S * 6, ((len(D) + 1) // 2) * (S // 2 + 16)), "white"); dr = ImageDraw.Draw(sh)
for k, (mod, f, rot, ts, cs) in enumerate(D):
    x0 = (k % 2) * S * 3; y = (k // 2) * (S // 2 + 16)
    for c, p in enumerate([f] + ts[:2]):
        im = Image.open(p).convert("RGB"); im.thumbnail((S - 6, S // 2)); sh.paste(im, (x0 + c * S, y + 14))
    dr.text((x0 + 2, y), f"{mod[:10]} {rot} | " + " ; ".join(os.path.basename(t)[:6] + " " + c[-12:] for t, c in zip(ts, cs)), fill="red")
sh.save(os.path.join(W, "_lig_" + mods[0].replace(" ", "_") + ".png"))

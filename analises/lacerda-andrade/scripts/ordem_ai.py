"""Ordena as imagens de um ai_* pela posição na página (cima→baixo, esq→dir) e monta folha de contato."""
import json, sys, os
from PIL import Image, ImageDraw
def ordenar(d):
    pos = json.load(open(os.path.join(d, "posicoes.json")))
    for p in pos: p["topo"] = p["y"]  # y do PostScript cresce para cima
    pos.sort(key=lambda p: -p["topo"]); linhas = []
    for p in pos:
        if linhas and abs(linhas[-1][0]["topo"] - p["topo"]) < 60: linhas[-1].append(p)
        else: linhas.append([p])
    return [p for l in linhas for p in sorted(l, key=lambda p: p["x"])]
if __name__ == "__main__":
    for d in sys.argv[1:]:
        ps = ordenar(d); Wc = 5; S = 300; R = S * 3 // 5
        sh = Image.new("RGB", (Wc * S, ((len(ps) + Wc - 1) // Wc) * (R + 16)), "white"); dr = ImageDraw.Draw(sh)
        for i, p in enumerate(ps):
            im = Image.open(os.path.join(d, p["img"])); im.thumbnail((S - 6, R)); x, y = (i % Wc) * S, (i // Wc) * (R + 16)
            sh.paste(im, (x, y + 16)); dr.text((x + 2, y + 2), f'#{i} {p["img"][:4]} ({p["x"]:.0f},{p["y"]:.0f})', fill="red")
        sh.save(d.rstrip("/\\") + "_sheet.png"); print(d, len(ps))

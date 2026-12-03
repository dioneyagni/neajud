"""Análise por modelo: escalas, versões (linhagem XMP) e linha do tempo."""
import json, re, sys, collections

W = sys.argv[1]
rows = json.load(open(W + r"\inventario.json", encoding="utf-8"))

MODELOS = [  # (chave, regex da pasta de 1º nível)
    ("2722 Mod 12", r"^(2722|mod_12|mod 12)"), ("2723 Mod 5", r"^(2723|mod_5)"),
    ("2742 Mod 15", r"^(2742|mod_15)"), ("2744 Austin", r"^(2744|austi)"),
    ("2745 London", r"^(2745|london)"), ("2746 Brooklyn", r"^(2746|brooklyn)"),
    ("2747 Hanover", r"^(2747|hanover)"), ("2750 Miami", r"^(2750|miam)"),
    ("2751 Vegas", r"^(2751|vegas)"), ("2759 Madri", r"^(2759|madri)"),
    ("2761 Seol", r"^(2761|seol)"), ("Bronx", r"^bronk"), ("Cairo", r"^cairo"),
    ("Mod 9", r"^mod_9"), ("Amostras", r"^amostras"), ("02 (refs)", r"^02$"),
]
ESCALA = {"2641x3378": "A36", "2757x3536": "A38", "2848x3745": "A40",
          "2641x3366": "B36", "2859x3709": "B40", "2757x3571": "P38",
          "2688x3426": "C36", "2792x3595": "C38", "2901x3773": "C40",
          "2683x3314": "REF", "2901x3649": "REF40", "2614x3294": "ORIG36",
          "2717x3461": "ORIG38", "2828x3641": "ORIG40"}

def parts(r): return r["rel"].split("\\")
def modelo(r):
    p = parts(r)
    if len(p) == 1: return "(raiz)"
    for k, rx in MODELOS:
        if re.search(rx, p[0], re.I): return k
    return "?" + p[0]
def sub(r):
    p = parts(r)[1:-1]
    return "/".join(p).lower() if p else "raiz"
def tam(r):
    fn = parts(r)[-1]
    m = re.match(r"\s*(36|38|40)\b", fn) or re.search(r"[-\s](36|38|40)\b", fn)
    if m: return m.group(1)
    e = ESCALA.get(f'{r.get("w")}x{r.get("h")}', "")
    return e[-2:] if e[-2:] in ("36", "38", "40") else "?"

for r in rows:
    r["modelo"] = modelo(r); r["sub"] = sub(r); r["tam"] = tam(r)
    r["fn"] = parts(r)[-1]
    if "w" in r:
        r["esc"] = ESCALA.get(f'{r["w"]}x{r["h"]}', f'{r["w"]}x{r["h"]}')
        r["iids"] = [h[1] for h in r["history"]]
        r["last"] = r["iids"][-1] if r["iids"] else None

# linhagem: B deriva de A se o último instanceID de A aparece no histórico de B (e não é o último de B)
tifs = [r for r in rows if "w" in r]
by_last = collections.defaultdict(list)
for r in tifs: by_last[r["last"]].append(r)
for r in tifs:
    r["pai"] = None
    for iid in reversed(r["iids"][:-1]):
        if iid in by_last:
            r["pai"] = by_last[iid][0]; break
    r["copias"] = [x for x in by_last[r["last"]] if x is not r]

def ident(r): return f'[{r["src"][0].upper()}] {r["rel"]}'

out = []
P = out.append
for k, _ in MODELOS + [("(raiz)", "")]:
    rs = [r for r in rows if r["modelo"] == k]
    if not rs: continue
    P(f"\n======== {k} ========")
    pastas = collections.Counter((r["src"], parts(r)[0] if len(parts(r)) > 1 else "") for r in rs)
    P("pastas: " + "; ".join(f"{s}:{p}({n})" for (s, p), n in sorted(pastas.items())))
    # fontes
    for r in sorted((r for r in rs if re.search(r"\.(cdr|ai|pdf|eps|zip|bak|jpe?g|png)", r["fn"], re.I) or "." not in r["fn"][-6:]), key=lambda r: r["mtime"]):
        if "w" in r: continue
        P(f'  FONTE {r["mtime"][:16]} {r["size"]/1e6:7.1f}MB {ident(r)}')
    # escalas ao longo do tempo
    esc = collections.defaultdict(list)
    for r in rs:
        if "w" in r and r["size"]: esc[r["esc"]].append(r["mtime"][:10])
    for e, ds in sorted(esc.items()):
        P(f"  ESCALA {e:6} n={len(ds):3}  {min(ds)}..{max(ds)}")
    # tiffs em ordem de data
    for r in sorted((r for r in rs if "w" in r), key=lambda r: (r["mtime"], r["rel"])):
        pai = r["pai"]
        ptxt = ""
        if pai is not None:
            ptxt = f' <= {ident(pai)}' + (f' ({pai["esc"]})' if pai["esc"] != r["esc"] else "")
        cp = len(r["copias"])
        P(f'  {r["mtime"][:16]} {r["esc"]:6} {r["sub"][:12]:12} {ident(r)}{"  copias="+str(cp) if cp else ""}{ptxt}')
    vazios = [r for r in rs if r["size"] == 0]
    if vazios: P(f"  ({len(vazios)} arquivos vazios na lixeira)")

open(W + r"\por_modelo.txt", "w", encoding="utf-8").write("\n".join(out))
json.dump([{k: v for k, v in r.items() if k not in ("pai", "copias", "history")} | {
    "pai": ident(r["pai"]) if r.get("pai") else None, "n_copias": len(r.get("copias", []))} for r in rows],
    open(W + r"\analise.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("ok", len(out))

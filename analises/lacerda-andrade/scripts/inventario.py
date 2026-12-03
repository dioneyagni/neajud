"""Inventário somente-leitura da pasta LACERDA ANDRADE (NAS + lixeira).
Gera inventario.json com metadados de cada arquivo (TIFF: dimensões, dpi, XMP)."""
import hashlib, json, os, re, sys, datetime as dt
import tifffile

ROOTS = {
    "nas": r"\\TRUENAS\servidor\00 DESENVOLVIMENTO\LOCALIZADOS\LACERDA ANDRADE",
    "lixeira": r"\\TRUENAS\servidor\.recycle\desenho\00 DESENVOLVIMENTO\LOCALIZADOS\LACERDA ANDRADE",
}
OUT = sys.argv[1]

def quick_hash(path, size):
    h = hashlib.sha1(str(size).encode())
    with open(path, "rb") as f:
        h.update(f.read(262144))
        if size > 524288:
            f.seek(-262144, 2)
            h.update(f.read())
    return h.hexdigest()[:16]

def xmp_fields(x):
    def g(pat):
        m = re.search(pat, x, re.S)
        return m.group(1) if m else None
    hist = re.findall(r'stEvt:action="([^"]*)"[^>]*?stEvt:instanceID="([^"]*)"[^>]*?stEvt:when="([^"]*)"(?:[^>]*?stEvt:softwareAgent="([^"]*)")?(?:[^>]*?stEvt:changed="([^"]*)")?', x)
    if not hist:  # forma em elementos
        hist = re.findall(r'<stEvt:action>([^<]*)</stEvt:action>\s*(?:<stEvt:instanceID>([^<]*)</stEvt:instanceID>)?\s*(?:<stEvt:when>([^<]*)</stEvt:when>)?', x)
    anc = re.findall(r'<rdf:li>([^<]*)</rdf:li>', g(r'<photoshop:DocumentAncestors>(.*?)</photoshop:DocumentAncestors>') or "")
    return {
        "doc_id": g(r'xmpMM:DocumentID[=>]"?([^"<]+)'),
        "inst_id": g(r'xmpMM:InstanceID[=>]"?([^"<]+)'),
        "orig_id": g(r'xmpMM:OriginalDocumentID[=>]"?([^"<]+)'),
        "derived_doc": g(r'stRef:documentID[=>]"?([^"<]+)'),
        "derived_inst": g(r'stRef:instanceID[=>]"?([^"<]+)'),
        "create": g(r'xmp:CreateDate[=>]"?([^"<]+)'),
        "modify": g(r'xmp:ModifyDate[=>]"?([^"<]+)'),
        "creator_tool": g(r'xmp:CreatorTool[=>]"?([^"<]+)'),
        "icc": g(r'photoshop:ICCProfile[=>]"?([^"<]+)'),
        "colormode": g(r'photoshop:ColorMode[=>]"?([^"<]+)'),
        "history": [list(h) for h in hist],
        "ancestors": len(anc),
    }

def tiff_info(path):
    with tifffile.TiffFile(path) as t:
        p = t.pages[0]
        tags = p.tags
        def tv(name):
            v = tags.get(name)
            return v.value if v else None
        xr = tv("XResolution"); unit = tv("ResolutionUnit")
        dpi = None
        if xr:
            dpi = xr[0] / xr[1] if isinstance(xr, tuple) else float(xr)
            if unit is not None and int(unit) == 3:
                dpi *= 2.54
        info = {
            "w": p.imagewidth, "h": p.imagelength, "dpi": round(dpi, 2) if dpi else None,
            "spp": p.samplesperpixel, "photometric": str(p.photometric).split(".")[-1],
            "compression": str(p.compression).split(".")[-1], "pages": len(t.pages),
            "software": tv("Software"), "datetime": tv("DateTime"),
            "has_layers": 37724 in tags,  # ImageSourceData (camadas Photoshop)
        }
        x = tv("XMP")
        if x:
            if isinstance(x, bytes):
                x = x.decode("utf-8", "replace")
            info.update(xmp_fields(x))
        return info

rows = []
for src, root in ROOTS.items():
    for dp, dns, fns in os.walk(root):
        for fn in fns:
            path = os.path.join(dp, fn)
            rel = os.path.relpath(path, root)
            st = os.stat(path)
            r = {"src": src, "rel": rel, "size": st.st_size,
                 "mtime": dt.datetime.fromtimestamp(st.st_mtime).isoformat(timespec="seconds"),
                 "ctime": dt.datetime.fromtimestamp(st.st_ctime).isoformat(timespec="seconds")}
            try:
                if st.st_size > 0:
                    r["qhash"] = quick_hash(path, st.st_size)
                    if re.search(r"\.tiff?($| - Copy)", fn, re.I):
                        r.update(tiff_info(path))
            except Exception as e:
                r["erro"] = f"{type(e).__name__}: {e}"
            rows.append(r)
    print(src, "ok", flush=True)

with open(OUT, "w", encoding="utf-8") as f:
    json.dump(rows, f, ensure_ascii=False, indent=1)
print(len(rows), "linhas")

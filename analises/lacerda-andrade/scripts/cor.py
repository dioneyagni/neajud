"""Assinatura de cor (cores dominantes em Lab) para casar foto da montagem, TIFF e catálogo do mesmo modelo."""
import cv2, numpy as np
def ler(p): return cv2.imdecode(np.fromfile(p, np.uint8), cv2.IMREAD_COLOR)
def mascara(im):
    borda = np.concatenate([im[:3].reshape(-1, 3), im[-3:].reshape(-1, 3), im[:, :3].reshape(-1, 3), im[:, -3:].reshape(-1, 3)])
    fundo = np.median(borda, 0)
    m = (np.abs(im.astype(int) - fundo).max(2) > 30)
    return m
def dominantes(im, k=5, tirar_claros=True):
    """Cores dominantes do cabedal: ignora fundo e tons quase brancos/creme (solado)."""
    im = cv2.resize(im, (160, int(160 * im.shape[0] / im.shape[1]) or 1), interpolation=cv2.INTER_AREA)
    lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).reshape(-1, 3).astype(np.float32)
    m = mascara(im).reshape(-1)
    if tirar_claros: m &= ~((lab[:, 0] > 215) & (np.abs(lab[:, 1] - 128) < 10) & (np.abs(lab[:, 2] - 128) < 18))
    px = lab[m]
    if len(px) < 50: return None
    _, lb, c = cv2.kmeans(px, k, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 20, 1.0), 3, cv2.KMEANS_PP_CENTERS)
    w = np.bincount(lb.ravel(), minlength=k) / len(lb)
    return c, w
def dist(a, b):
    if a is None or b is None: return 999
    (ca, wa), (cb, wb) = a, b
    d = np.sqrt(((ca[:, None] - cb[None]) ** 2).sum(2))
    return float((d.min(1) * wa).sum() + (d.min(0) * wb).sum()) / 2

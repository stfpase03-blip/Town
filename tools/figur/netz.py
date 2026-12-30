"""Netz-Werkzeuge: schneiden, verfeinern, glaetten, in Textur abbilden."""
import numpy as np

class Teil:
    """P Punkte, W Gewichte (dicht), F Dreiecke, UV je Dreiecks-Ecke, X Zusatzwerte je Punkt."""
    def __init__(s, P, W, F, UV, X=None):
        s.P, s.W, s.F, s.UV = P, W, F, UV
        s.X = X if X is not None else P.copy()

    def kompakt(s):
        u, inv = np.unique(s.F, return_inverse=True)
        s.P, s.W, s.X = s.P[u], s.W[u], s.X[u]
        s.F = inv.reshape(-1, 3)
        return s

def normalen(P, F):
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    N = np.zeros_like(P)
    for k in range(3):
        np.add.at(N, F[:, k], n)
    return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)

def schneide(t, f):
    """behaelt f >= 0; Dreiecke werden genau an der Linie geschnitten."""
    P = list(t.P); W = list(t.W); X = list(t.X); neu = {}
    def mitte(a, b):
        k = (min(a, b), max(a, b))
        u = f[a] / (f[a] - f[b])
        if k not in neu:
            neu[k] = len(P)
            P.append(t.P[a] + (t.P[b] - t.P[a]) * u); W.append(t.W[a] + (t.W[b] - t.W[a]) * u); X.append(t.X[a] + (t.X[b] - t.X[a]) * u)
        return neu[k], u
    F = []; UV = []
    for tri, uv in zip(t.F, t.UV):
        drin = f[tri] >= 0
        if drin.all():
            F.append(tri); UV.append(uv); continue
        if not drin.any():
            continue
        ring = []
        for i in range(3):
            a, b = tri[i], tri[(i + 1) % 3]
            if drin[i]:
                ring.append((a, uv[i]))
            if drin[i] != drin[(i + 1) % 3]:
                m, u = mitte(a, b)
                ring.append((m, uv[i] + (uv[(i + 1) % 3] - uv[i]) * u))
        for i in range(1, len(ring) - 1):
            F.append([ring[0][0], ring[i][0], ring[i + 1][0]]); UV.append([ring[0][1], ring[i][1], ring[i + 1][1]])
    return Teil(np.array(P), np.array(W), np.array(F), np.array(UV), np.array(X)).kompakt()

def teile(t):
    """jedes Dreieck in vier."""
    P = list(t.P); W = list(t.W); X = list(t.X); neu = {}
    def mitte(a, b):
        k = (min(a, b), max(a, b))
        if k not in neu:
            neu[k] = len(P)
            P.append((t.P[a] + t.P[b]) / 2); W.append((t.W[a] + t.W[b]) / 2); X.append((t.X[a] + t.X[b]) / 2)
        return neu[k]
    F = []; UV = []
    for (a, b, c), (ua, ub, uc) in zip(t.F, t.UV):
        ab, bc, ca = mitte(a, b), mitte(b, c), mitte(c, a)
        uab, ubc, uca = (ua + ub) / 2, (ub + uc) / 2, (uc + ua) / 2
        F += [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]
        UV += [[ua, uab, uca], [uab, ub, ubc], [uca, ubc, uc], [uab, ubc, uca]]
    return Teil(np.array(P), np.array(W), np.array(F), np.array(UV), np.array(X))

def raender(F):
    z = {}
    for tri in F:
        for i in range(3):
            k = tuple(sorted((tri[i], tri[(i + 1) % 3])))
            z[k] = z.get(k, 0) + 1
    return [k for k, n in z.items() if n == 1]

def glaette(t, n, k=.5):
    """Laplace; Randpunkte nur entlang des Randes."""
    E = np.concatenate([t.F[:, [0, 1]], t.F[:, [1, 2]], t.F[:, [2, 0]]])
    E = np.concatenate([E, E[:, ::-1]])
    R = raender(t.F)
    if R:
        R = np.array(R); R = np.concatenate([R, R[:, ::-1]])
        rand = np.zeros(len(t.P), bool); rand[R[:, 0]] = True
        E = np.concatenate([E[~rand[E[:, 0]]], R])
    cnt = np.zeros(len(t.P)); np.add.at(cnt, E[:, 0], 1)
    cnt = np.maximum(cnt, 1)[:, None]
    for _ in range(n):
        S = np.zeros_like(t.P); np.add.at(S, E[:, 0], t.P[E[:, 1]])
        t.P = t.P + k * (S / cnt - t.P)

def rauschen(P, f, seed=0):
    """3D-Wertrauschen 0..1 an den Punkten P, f Zellen je Meter."""
    Q = P * f
    i = np.floor(Q).astype(np.int64); r = Q - i; r = r * r * (3 - 2 * r)
    def h(a, b, c):
        x = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791) ^ (seed * 2654435761)
        x = (x ^ (x >> 13)) * 1274126177
        return ((x ^ (x >> 16)) & 0xffff) / 65535.0
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (r[..., 0] if dx else 1 - r[..., 0]) * (r[..., 1] if dy else 1 - r[..., 1]) * (r[..., 2] if dz else 1 - r[..., 2])
                out = out + w * h(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz)
    return out

def stufe(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def abbild(t, S, werte, faces=None):
    """Werte je Punkt in die Textur malen (S x S). Gibt Bild und Maske, Rand 6 Pixel aufgeweitet."""
    F = t.F if faces is None else t.F[faces]; UV = t.UV if faces is None else t.UV[faces]
    out = np.zeros((S, S, werte.shape[1]), np.float32); da = np.zeros((S, S), bool)
    Q = np.stack([UV[..., 0] * S, (1 - UV[..., 1]) * S], -1)
    for tri, q in zip(F, Q):
        lo = np.maximum(np.floor(q.min(0) - 1).astype(int), 0); hi = np.minimum(np.ceil(q.max(0) + 1).astype(int), S)
        if (hi <= lo).any():
            continue
        a, b, c = q
        d = (b[0]-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9:
            continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        w1 = ((X-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(Y-a[1])) / d
        w2 = ((b[0]-a[0])*(Y-a[1]) - (X-a[0])*(b[1]-a[1])) / d
        w0 = 1 - w1 - w2
        e = -.6 / max(np.sqrt(abs(d)), 1)
        m = (w0 > e) & (w1 > e) & (w2 > e)
        if not m.any():
            continue
        s = out[lo[1]:hi[1], lo[0]:hi[0]]
        s[m] = (w0[..., None]*werte[tri[0]] + w1[..., None]*werte[tri[1]] + w2[..., None]*werte[tri[2]])[m]
        da[lo[1]:hi[1], lo[0]:hi[0]][m] = True
    import cv2
    voll = da.copy()
    k = np.ones((3, 3), np.uint8)
    for _ in range(6):
        d = cv2.dilate(out, k)
        d = d.reshape(out.shape)
        neu = cv2.dilate(voll.astype(np.uint8), k).astype(bool) & ~voll
        out[neu] = d[neu]
        voll |= neu
    return out, da

"""Zutaten fuer die eigene Figur. Koerper und Kleidung sind die der Spielfigur (figuren/figur.gd, mann.glb);
hier entstehen nur: Gesicht mit Schminke (kopf_haut.jpg), Locken und das Geraet am Ruecken (kopf.glb).
python3 -I tools/figur/bauen.py   (braucht numpy, scipy, opencv)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from scipy.spatial import cKDTree
import roh, glb, farben
from netz import *

# ============ Koerper: die Spielfigur (gleiche Grafik wie das Spiel), ============
GJ, GB = roh.GJ, roh.GB
GELENKE = GJ['skins'][0]['joints']
def _bn(k):
    n = GJ['nodes'][GELENKE[k]]['name']
    if 'leaf' in n:
        n = GJ['nodes'][roh.ELTERN[GELENKE[k]]]['name']
    return roh.BN.index({'Head': 'head', 'root': 'pelvis'}.get(n, n))
NACH_BN = np.array([_bn(k) for k in range(len(GELENKE))])
ALT = np.array([roh.welt(roh.KNOTEN[b])[:3, 3] for b in roh.BN])     # Gelenke der Spielfigur

def netz_aus(name):
    m = [m for m in GJ['meshes'] if m['name'] == name][0]['primitives'][0]
    a = m['attributes']
    P = roh.acc(GJ, GB, a['POSITION']).astype(float)
    uv = roh.acc(GJ, GB, a['TEXCOORD_0']).astype(float); uv[:, 1] = 1 - uv[:, 1]
    ji = NACH_BN[roh.acc(GJ, GB, a['JOINTS_0']).astype(int)]
    jw = roh.acc(GJ, GB, a['WEIGHTS_0']).astype(float)
    if jw.max() > 1.5:
        jw = jw / (65535.0 if jw.max() > 255 else 255.0)
    F = roh.acc(GJ, GB, m['indices']).astype(int).reshape(-1, 3)
    return P, roh.dicht(ji, jw), uv, F

mass, SOHLE = 1.0, 0.0            # gleiche Groesse wie die Spielfigur (skaliert wird im Spiel)
def fertig(P):
    return P * mass + np.array([0, SOHLE, 0])

P, W, uv, F = netz_aus('Sphere.005_Retopology.004')
_, erst, inv = np.unique(np.round(P, 4), axis=0, return_index=True, return_inverse=True)   # an den Nahtstellen verschweissen
UVF = uv[F]; F = inv.reshape(-1)[F]; P = P[erst]; W = W[erst]
F_ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F = F[F_ok]; UVF = UVF[F_ok]

Pm = fertig(P); Jn = fertig(ALT)
G = {b: Jn[i] for i, b in enumerate(roh.BN)}
koerper = Teil(Pm, W, F, UVF)
pz = G['pelvis'][2]
KN = normalen(Pm, F)
kbaum = cKDTree(Pm)
def gewicht_von(P):
    return koerper.W[kbaum.query(P)[1]]

def teil_px(name):
    P, W, uv, F = netz_aus(name)
    return fertig(P), W, uv, F

augen = teil_px('Face.001')
AL = augen[0][augen[0][:, 0] > 0].mean(0)      # linkes Auge der Figur
AR = augen[0][augen[0][:, 0] < 0].mean(0)
AY = (AL[1] + AR[1]) / 2; AZ = (AL[2] + AR[2]) / 2
NECK = G['neck_01']; SCH = G['upperarm_l']; KOPF = G['head']
X_HAND = G['hand_l'][0]
def hals_z(y):
    return np.interp(y, [NECK[1], KOPF[1]], [NECK[2], KOPF[2]])

# ============ Geraet auf dem Ruecken, sitzt auf dem T-Shirt ============
hemd = koerper.P + KN * .012                      # so weit traegt das Shirt im Spiel auf
GY = G['spine_03'][1] + .015
RG = .062
ruecken = hemd[KN[:, 2] < -.3]
GZ = ruecken[np.hypot(ruecken[:, 0], ruecken[:, 1] - GY) < .05, 2].min()
rand_z = cKDTree(ruecken[:, :2]); hz = ruecken[:, 2]

def gitter(P, zu=False):
    """P[reihen, spalten, 3] -> Punkte, Dreiecke"""
    a, b, _ = P.shape
    F = []
    for i in range(a - 1):
        for k in range(b if zu else b - 1):
            p, q = i * b + k, i * b + (k + 1) % b
            F += [[p, q, q + b], [p, q + b, p + b]]
    return P.reshape(-1, 3), np.array(F)

def lathe(profil, n=48):
    """profil: [(radius, tiefe nach hinten)] um die Achse -z"""
    w = np.linspace(0, 2 * np.pi, n + 1)[:-1]
    R = np.array([np.column_stack([np.cos(w) * r, GY + np.sin(w) * r, np.full(n, GZ - t_)]) for r, t_ in profil])
    return R

def richte(P, F, ref):
    """Dreiecke so drehen, dass sie im Mittel von ref weg zeigen (Funktion Mitte->Richtung)."""
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    m = P[F].mean(1)
    return F if np.einsum('ij,ij->i', n, ref(m)).sum() > 0 else F[:, ::-1]

nach_hinten = lambda m: np.tile([0, 0, -1.0], (len(m), 1))

def hart(R, zu=True):
    """harte Kanten: jeder Ring-Streifen fuer sich."""
    P = []; F = []
    for i in range(len(R) - 1):
        Q, FF = gitter(R[i:i + 2], zu)
        F += list(FF + len(P)); P += list(Q)
    P = np.array(P)
    return P, richte(P, np.array(F), nach_hinten)

metall = lathe([(.064, -.012), (.064, .006), (.060, .011), (.051, .0115), (.049, .008), (.045, .003), (.039, .003), (.037, .008), (.033, .010), (.018, .010), (.016, .007), (.011, .007), (.009, .012), (.0001, .013)])
boden_R = lathe([(.066, -.008), (.0001, -.008)])
MP, MF = hart(metall)
BoP, BoF = hart(boden_R)
schrauben = []
for k in range(8):
    a = k * np.pi / 4 + np.pi / 8
    c = np.array([np.cos(a) * .0555, GY + np.sin(a) * .0555, GZ])
    w = np.linspace(0, 2 * np.pi, 9)[:-1]
    R = np.array([np.column_stack([c[0] + np.cos(w) * r, c[1] + np.sin(w) * r, np.full(8, GZ - t_)]) for r, t_ in [(.0035, .011), (.0032, .0138), (.0001, .0142)]])
    schrauben.append(hart(R))
# Armausgaenge: vier flache Klappen
klappen = []
for k in range(4):
    a = k * np.pi / 2 + np.pi / 4
    w = np.linspace(a - .5, a + .5, 9)
    R = np.array([np.column_stack([np.cos(w) * r, GY + np.sin(w) * r, np.full(9, GZ - t_)]) for r, t_ in [(.0215, .0095), (.0222, .0122), (.0305, .0122), (.0312, .0095)]])
    klappen.append(hart(R, False))

wk = np.linspace(0, 2 * np.pi, 57)[:-1]
def wand(r, raus):
    q = np.column_stack([np.cos(wk) * r, GY + np.sin(wk) * r])
    d, i = rand_z.query(q, k=4)
    return np.column_stack([q, hz[i].mean(1) - raus])
rim = np.array([wand(RG + .016, .0005), wand(RG + .012, .0045), wand(RG + .005, .0055), wand(RG - .001, .003), np.column_stack([np.cos(wk) * (RG - .0005), GY + np.sin(wk) * (RG - .0005), np.full(56, GZ + .006)])])
rim_P, rim_F = gitter(rim, True)
rim_F = richte(rim_P, rim_F, nach_hinten)
naht = np.array([wand(RG + .0098, .0052), wand(RG + .0088, .0062), wand(RG + .0078, .0052)])
naht_P, naht_F = gitter(naht, True)
naht_F = richte(naht_P, naht_F, nach_hinten)

# ============ Haare ============
rng = np.random.default_rng(7)
kopf_w = koerper.W[:, roh.BN.index('head')]
zc = koerper.P[(kopf_w > .9) & (koerper.P[:, 1] > AY)][:, 2].mean()
def haaransatz(P):
    """>0 wo Haare wachsen"""
    a = np.abs(np.arctan2(P[:, 0], P[:, 2] - zc))
    h = np.interp(a, [0, .5, .85, 1.15, 1.45, 1.75, 2.2, 3.15], [.066, .062, .045, .008, .022, -.012, -.055, -.062])
    return P[:, 1] - (AY + h)
ohr = (np.abs(koerper.P[:, 0]) > .07) & (np.abs(koerper.P[:, 1] - AY + .015) < .035) & (np.abs(koerper.P[:, 2] - zc) < .03)
kopf = (kopf_w > .6) & (haaransatz(koerper.P) > 0) & ~ohr
kf = koerper.F[kopf[koerper.F].all(1)]
A_ = koerper.P[kf]
flaeche = np.linalg.norm(np.cross(A_[:, 1] - A_[:, 0], A_[:, 2] - A_[:, 0]), axis=1)
nah_ = (koerper.P[:, 1] > NECK[1] - .12)
hbaum = cKDTree(koerper.P[nah_]); hN = KN[nah_]; hP = koerper.P[nah_]
def raus(p, ab):
    d, i = hbaum.query(p, k=6)
    w = 1 / (d + .004); w /= w.sum()
    q = (hP[i] * w[:, None]).sum(0); n = (hN[i] * w[:, None]).sum(0); n /= np.linalg.norm(n)
    t_ = (p - q) @ n
    if t_ < ab and d[0] < .09:
        p = p + n * min(ab - t_, .012)
    return p, n

# Eine glatte, runde Form (wie die Haare der Spielfigur), weiche grosse Wellen, keine einzelnen Straehnen
kopf_ = koerper.P[(koerper.W[:, roh.BN.index('head')] > .6) & (koerper.P[:, 1] > AY - .01)]
kopf_ = kopf_[np.abs(kopf_[:, 0]) < .1]
TOP = kopf_[:, 1].max(); CY = AY + .012
ring_ = kopf_[np.abs(kopf_[:, 1] - AY - .03) < .025]
RX = np.percentile(np.abs(ring_[:, 0]), 97)
ZV = ring_[:, 2].max(); ZH = ring_[:, 2].min(); ZM = (ZV + ZH) / 2; RZ = (ZV - ZH) / 2
na, nt = 128, 40
A = np.linspace(-np.pi, np.pi, na, endpoint=False)
def kurve(a, p):
    return np.interp(np.abs(a), [p_[0] for p_ in p], [p_[1] for p_ in p])
unten = AY + kurve(A, [(0, .082), (.45, .076), (.8, .058), (1.05, .028), (1.35, -.040), (1.8, -.085), (np.pi, -.095)])
unten += np.where(np.abs(A) < .9, -.020 * np.exp(-((A - .42) / .28) ** 2) + .006 * np.exp(-((A + .1) / .2) ** 2), 0)     # Schwung zur Seite
unten += .006 * np.sin(A * 8 + .6) * stufe(.9, 1.4, np.abs(A))                                               # runde Spitzen
for _ in range(2):
    unten = (np.roll(unten, 1) + 2 * unten + np.roll(unten, -1)) / 4
G_ = np.zeros((nt, na, 3))
for k, a in enumerate(A):
    s_, c_ = np.sin(a), np.cos(a)
    tief = unten[k] < CY
    for j in range(nt):
        t_ = j / (nt - 1)
        ry = TOP - CY
        if not tief:
            phi = t_ * np.arccos(np.clip((unten[k] - CY) / ry, -1, 1)); y = CY + ry * np.cos(phi); q = np.sin(phi); ab = 0.0
        elif t_ < .5:
            phi = t_ / .5 * np.pi / 2; y = CY + ry * np.cos(phi); q = np.sin(phi); ab = 0.0
        else:
            u = (t_ - .5) / .5; y = CY + (unten[k] - CY) * u; q = 1.0; ab = u
        dick = .009
        welle = .002 * np.sin(a * 8 + y * 30)
        flare = .004 * np.sin(np.pi * .62 * ab) * stufe(.9, 1.8, abs(a))
        rx = RX + dick + welle + flare
        rz = RZ + dick + welle + flare + (.006 if c_ < 0 else 0)
        ende = stufe(.86, 1.0, t_)                                  # Rand rundet sich nach innen
        rx -= ende * (dick * .75); rz -= ende * (dick * .75)
        p = np.array([s_ * rx * q, y + (dick * np.cos(t_ * np.pi / 2) if t_ < .5 else 0), ZM + c_ * rz * q])
        if y > CY - .06 and j > 0:
            p, _n = raus(p, dick * (1 - .7 * ende) * .8)
        G_[j, k] = p
for _ in range(3):
    G_[1:-1] = (G_[:-2] + 2 * G_[1:-1] + G_[2:]) / 4
    G_[1:] = (np.roll(G_, 1, 1)[1:] + 2 * G_[1:] + np.roll(G_, -1, 1)[1:]) / 4
G_[0] = G_[0].mean(0)
# Innenseite am Rand, damit man nicht durchsieht
innen = []
for d_, hoch in ((.010, .002), (.018, .016), (.022, .040)):
    R_ = G_[-1].copy()
    q_ = R_[:, [0, 2]] - np.array([0, ZM]); q_ /= np.linalg.norm(q_, axis=1, keepdims=True)
    R_[:, 0] -= q_[:, 0] * d_; R_[:, 2] -= q_[:, 1] * d_; R_[:, 1] += hoch
    innen.append(R_)
G_ = np.concatenate([G_, np.array(innen)])
haar_P = G_.reshape(-1, 3)
haar_F = []
for j in range(len(G_) - 1):
    for k in range(na):
        p, q = j * na + k, j * na + (k + 1) % na
        haar_F += [[p, q + na, q], [p, p + na, q + na]]
haar_F = np.array(haar_F)
haar_N = normalen(haar_P, haar_F)
haar_N[:na] = [0, 1, 0]
haar_UV = np.array([[k / na, min(j / (nt - 1), 1)] for j in range(len(G_)) for k in range(na)])
haar_W = np.zeros((len(haar_P), roh.NB)); haar_W[:, roh.BN.index('head')] = 1
# unten darf es mit Hals und Schultern gehen
lose = stufe(AY - .02, AY - .11, haar_P[:, 1])[:, None]
haar_W = haar_W * (1 - .6 * lose); haar_W[:, roh.BN.index('neck_01')] += .6 * lose[:, 0]
haar_netze = []

# ---- Locken ----
SX = -.014                                            # Scheitel etwas neben der Mitte
rl = np.random.default_rng(5)
def oben_y(x, z):
    m = (np.abs(kopf_[:, 0] - x) < .02) & (np.abs(kopf_[:, 2] - z) < .02)
    return kopf_[m, 1].max() if m.any() else TOP - .02

def locke(P0, P1, P2, P3, breit, welle, phase, hoch):
    n_s, n_r = 22, 8
    ts = np.linspace(0, 1, n_s)
    pts = []
    for t_ in ts:
        p = (1 - t_) ** 3 * P0 + 3 * (1 - t_) ** 2 * t_ * P1 + 3 * (1 - t_) * t_ ** 2 * P2 + t_ ** 3 * P3
        if p[1] > CY - .05:
            p, _n = raus(p, .008 + hoch * np.sin(np.pi * min(1, t_ * 1.1)) + .004 * min(1, t_ * 4))
        pts.append(p)
    pts = np.array(pts)
    for _ in range(3):
        pts[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4
    T = np.gradient(pts, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    aus = pts - np.array([0, CY - .01, ZM]); aus[:, 1] *= .6
    N = aus - T * np.einsum('ij,ij->i', aus, T)[:, None]; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    Q = np.cross(T, N)
    # Wellen und am Ende eine Locke
    w_ = welle * 1.9 * stufe(.08, .42, ts)
    pts = pts + Q * (np.sin(ts * 11.5 + phase) * w_)[:, None] + N * (np.cos(ts * 11.5 + phase) * w_ * .8)[:, None]
    e = stufe(.72, 1.0, ts)
    pts = pts + N * (e ** 2 * .022)[:, None] + np.array([0, 1.0, 0]) * (e ** 2.5 * .024)[:, None]
    T = np.gradient(pts, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    N = aus - T * np.einsum('ij,ij->i', aus, T)[:, None]; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    Q = np.cross(T, N)
    br = breit * (.55 + .45 * stufe(0, .25, ts)) * np.clip(1 - ts ** 3.5, 0, 1) + .0018
    w = np.linspace(0, 2 * np.pi, n_r, endpoint=False)
    ringe = pts[:, None, :] + Q[:, None, :] * (np.cos(w) * br[:, None])[..., None] + N[:, None, :] * (np.sin(w) * br[:, None] * .6)[..., None]
    P = ringe.reshape(-1, 3); F = []
    for i in range(n_s - 1):
        for k in range(n_r):
            a_, b_ = i * n_r + k, i * n_r + (k + 1) % n_r
            F += [[a_, b_, b_ + n_r], [a_, b_ + n_r, a_ + n_r]]
    F = np.array(F)
    m = P[F].mean(1); mitte = pts[F.min(1) // n_r]
    if np.einsum('ij,ij->i', np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), m - mitte).sum() < 0:
        F = F[:, ::-1]
    u0 = rl.random()
    UV = np.array([[u0 + .045 * abs(np.cos(w_k / 2)), t_] for t_ in ts for w_k in w])
    return P, F, UV

def punkt(a, y, ab):
    """Punkt aussen um den Kopf: Winkel a (0 = vorne), Hoehe y, Abstand ab."""
    return np.array([np.sin(a) * (RX + ab), y, ZM + np.cos(a) * (RZ + ab)])

locken = []
for seite in (1, -1):
    # vom Scheitel nach vorn-aussen und zur Seite
    for i, z in enumerate(np.linspace(ZV - .012, ZH + .03, 11)):
        for lage in range(2):
            u = i / 10
            P0 = np.array([SX + seite * (.001 + .004 * lage), oben_y(SX, z) + .004, z + rl.normal(0, .004)])
            a_e = seite * (1.12 + 1.35 * u ** .9 + rl.normal(0, .12) + .12 * lage)
            y_e = AY + rl.uniform(-.105, -.050) - .040 * u - .02 * lage
            P3 = punkt(a_e, y_e, .026 + rl.uniform(0, .016))
            P1 = P0 + np.array([seite * (.055 + .01 * lage), .046 - .016 * lage, .018 * (1 - u) - .012 * u])
            P2 = punkt(seite * (abs(a_e) - .18), AY + .068 - .03 * u, .052 - .012 * lage)
            locken.append(locke(P0, P1, P2, P3, rl.uniform(.019, .027), rl.uniform(.007, .012), rl.uniform(0, 6.3), .022 - .009 * lage))
# Hinterkopf
for i, a_e in enumerate(np.linspace(2.15, 2 * np.pi - 2.15, 13)):
    for lage in range(2):
        a_ = a_e + rl.normal(0, .08) + .12 * lage
        P0 = np.array([SX * .5 + .02 * np.sin(a_), TOP - .004, ZM - .025 + .015 * np.cos(a_)])
        y_e = AY + rl.uniform(-.14, -.10) + .045 * lage
        P3 = punkt(a_, y_e, .024 + rl.uniform(0, .018))
        locken.append(locke(P0, punkt(a_, TOP + .004, -.02), punkt(a_, CY + .02, .052 - .014 * lage), P3, rl.uniform(.022, .029), rl.uniform(.007, .012), rl.uniform(0, 6.3), .012))
# zwei Straehnen fallen in die Stirn
for seite, dx in ((1, .058), (-1, .072)):
    P0 = np.array([SX, oben_y(SX, ZV - .02) + .006, ZV - .02])
    P3 = np.array([SX + seite * (dx + .012), AY + .035, ZV + .002])
    locken.append(locke(P0, P0 + [seite * .03, .035, .022], P3 + [-seite * .006, .045, .022], P3, .014, .005, 1.0 + seite, .012))

teile_P = [haar_P]; teile_F = [haar_F]; teile_UV = [haar_UV]; n0 = len(haar_P)
for P, F, UV in locken:
    teile_P.append(P); teile_F.append(F + n0); teile_UV.append(UV); n0 += len(P)
haar_P = np.concatenate(teile_P); haar_F = np.concatenate(teile_F); haar_UV = np.concatenate(teile_UV)
haar_N = normalen(haar_P, haar_F)
haar_W = np.zeros((len(haar_P), roh.NB)); haar_W[:, roh.BN.index('head')] = 1
lose = stufe(AY - .02, AY - .11, haar_P[:, 1])[:, None]
haar_W = haar_W * (1 - .6 * lose); haar_W[:, roh.BN.index('neck_01')] += .6 * lose[:, 0]

farben.alles(globals())

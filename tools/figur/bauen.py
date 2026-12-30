"""Baut die eigene Figur -> modelle/figuren/held.glb
python3 -I tools/figur/bauen.py   (braucht numpy, scipy, opencv)
Koerper = die Spielfigur mann.glb; Kleidung, Haare, Schminke und Geraet entstehen hier."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from scipy.spatial import cKDTree, ConvexHull
import roh, glb
from netz import *

HOCH = 1.69          # Scheitel ueber dem Boden (ohne Haare)
SOHLE = .014

# ============ Koerper: die Spielfigur (gleiche Grafik wie das Spiel), schlanker ============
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

mass = HOCH / netz_aus('Sphere.005_Retopology.004')[0][:, 1].max()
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

def brauen():
    return teil_px('Brauen')

augen = teil_px('Face.001')
AL = augen[0][augen[0][:, 0] > 0].mean(0)      # linkes Auge der Figur
AR = augen[0][augen[0][:, 0] < 0].mean(0)
AY = (AL[1] + AR[1]) / 2; AZ = (AL[2] + AR[2]) / 2
NECK = G['neck_01']; SCH = G['upperarm_l']; KOPF = G['head']
X_HAND = G['hand_l'][0]
print('Augen', AL.round(3), 'Hals', NECK.round(3), 'Kopf', KOPF.round(3), 'Schulter', SCH.round(3), 'Hand', X_HAND.round(3), 'Huefte', G['pelvis'].round(3))
mitte_ = Pm[(np.abs(Pm[:, 0]) < .006) & (Pm[:, 2] > 0) & (Pm[:, 1] < AY) & (Pm[:, 1] > AY - .13)]
print('Profil', [(round(float(p[1] - AY), 3), round(float(p[2] - AZ), 3)) for p in mitte_[np.argsort(-mitte_[:, 1])]])

def hals_z(y):
    return np.interp(y, [NECK[1], KOPF[1]], [NECK[2], KOPF[2]])

def arm_achse(x):
    """Mitte des Arms bei x (beide Seiten)."""
    ax = np.abs(x)
    xs = [G['upperarm_l'][0], G['lowerarm_l'][0], G['hand_l'][0]]
    y = np.interp(ax, xs, [G['upperarm_l'][1], G['lowerarm_l'][1], G['hand_l'][1]])
    z = np.interp(ax, xs, [G['upperarm_l'][2], G['lowerarm_l'][2], G['hand_l'][2]])
    return y, z

def bein_achse(y):
    ys = [G['foot_l'][1], G['calf_l'][1], G['thigh_l'][1]]
    x = np.interp(y, ys, [G['foot_l'][0], G['calf_l'][0], G['thigh_l'][0]])
    z = np.interp(y, ys, [G['foot_l'][2], G['calf_l'][2], G['thigh_l'][2]])
    return x, z

def falte(P, mitte, breit, welle, amp):
    return amp * np.exp(-((mitte) / breit) ** 2) * np.sin(welle)

# ============ Jacke ============
Y_SAUM = G['pelvis'][1] - .035
X_BUND = X_HAND - .012
Y_KRAGEN = NECK[1] + .052
def feld_jacke(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    vorn_ = stufe(-.01, .045, z - hals_z(y))
    oben = Y_KRAGEN - .038 * vorn_ - y
    return np.minimum(np.minimum(y - Y_SAUM, X_BUND - np.abs(x)), oben)

def rund(t, unten, oben, achse_z, luft):
    """Rumpf / Huefte als glatte Form: je Winkel eine Linie ohne Dellen (keine Muskeln, keine Hueftdellen)."""
    P = t.P
    nw_, nh = 72, int((oben - unten) / .012) + 2
    Q = P[(P[:, 1] > unten - .03) & (P[:, 1] < oben + .03) & (np.abs(P[:, 0]) < .23)]
    R = np.zeros((nh, nw_))
    hy = np.linspace(unten, oben, nh); wx = np.linspace(-np.pi, np.pi, nw_ + 1)[:-1]
    for i, y in enumerate(hy):
        m = np.abs(Q[:, 1] - y) < .022
        if m.sum() < 3:
            continue
        E = ConvexHull(np.column_stack([Q[m, 0], Q[m, 2] - achse_z])).equations     # gespannter Stoff
        for k, w in enumerate(wx):
            d = np.array([np.sin(w), np.cos(w)])
            n = E[:, :2] @ d
            R[i, k] = np.min(-E[n > 1e-6, 2] / n[n > 1e-6])
    for i in range(nh):
        if R[i].max() == 0:
            R[i] = R[i - 1]
    for k in range(nw_):                                # je Winkel nach aussen fuellen statt einsinken
        hull = []
        for i in range(nh):
            while len(hull) > 1 and (R[hull[-1], k] - R[hull[-2], k]) * (i - hull[-2]) <= (R[i, k] - R[hull[-2], k]) * (hull[-1] - hull[-2]):
                hull.pop()
            hull.append(i)
        R[:, k] = np.interp(np.arange(nh), hull, R[hull, k])
    for _ in range(4):
        R = (np.roll(R, 1, 1) + 2 * R + np.roll(R, -1, 1)) / 4
    a = np.arctan2(P[:, 0], P[:, 2] - achse_z)
    fi = np.clip((P[:, 1] - unten) / (oben - unten) * (nh - 1), 0, nh - 1.001)
    fk = ((a + np.pi) / (2 * np.pi) * nw_) % nw_
    i0 = fi.astype(int); k0 = fk.astype(int) % nw_; u = fi - i0; v_ = fk - np.floor(fk); k1 = (k0 + 1) % nw_
    Rv = R[i0, k0] * (1 - u) * (1 - v_) + R[i0 + 1, k0] * u * (1 - v_) + R[i0, k1] * (1 - u) * v_ + R[i0 + 1, k1] * u * v_
    return a, Rv + luft

jacke = schneide(koerper, feld_jacke(koerper.P))
jacke = teile(jacke)
P0 = jacke.P.copy(); N0 = normalen(P0, jacke.F)
x, y = P0[:, 0], P0[:, 1]
arm = stufe(.165, .235, np.abs(x)) * stufe(SCH[1] - .2, SCH[1] - .09, y)
glaette(jacke, 30, .6)
luft = .016 - .004 * arm
tief = np.einsum('ij,ij->i', jacke.P - P0, N0)
jacke.P += N0 * np.maximum(luft - tief, 0)[:, None]
glaette(jacke, 6)
P = jacke.P
# Rumpf glatt
a_, Rv = rund(jacke, Y_SAUM, SCH[1] - .06, G['spine_02'][2], .006)
m_ = (1 - stufe(.15, .2, np.abs(P[:, 0]))) * (1 - stufe(SCH[1] - .14, SCH[1] - .07, P[:, 1])) * stufe(Y_SAUM + .02, Y_SAUM + .07, P[:, 1])
P[:, 0] += (np.sin(a_) * Rv - P[:, 0]) * m_; P[:, 2] += (G['spine_02'][2] + np.cos(a_) * Rv - P[:, 2]) * m_
# Aermel als Roehren
ay, az = arm_achse(P[:, 0])
ry, rz = P[:, 1] - ay, P[:, 2] - az
r = np.hypot(ry, rz) + 1e-9
r0 = np.hypot(P0[:, 1] - arm_achse(P0[:, 0])[0], P0[:, 2] - arm_achse(P0[:, 0])[1])
ax = np.abs(P[:, 0])
rohr = np.interp(ax, [.2, G['lowerarm_l'][0], X_BUND - .09, X_BUND - .055], [.060, .050, .047, .046])
ziel = np.maximum(rohr, r0 + .009)
bund = stufe(X_BUND - .05, X_BUND - .038, ax)
ziel = ziel * (1 - bund) + (r0 + .0055) * bund
rn = r * (1 - arm) + ziel * arm
P[:, 1] = ay + ry / r * rn; P[:, 2] = az + rz / r * rn
# Saum: Bund liegt an, darueber faellt der Stoff etwas ueber
ub = 1 - stufe(Y_SAUM + .045, Y_SAUM + .06, P[:, 1])
eng = P0 + N0 * .022
P += (eng - P) * (ub * (1 - arm))[:, None]
bausch = np.exp(-((P[:, 1] - Y_SAUM - .09) / .03) ** 2) * (1 - arm)
quer = P[:, [0, 2]] - np.array([0, G['spine_01'][2]])
quer /= np.linalg.norm(quer, axis=1, keepdims=True) + 1e-9
P[:, 0] += quer[:, 0] * .011 * bausch; P[:, 2] += quer[:, 1] * .011 * bausch
glaette(jacke, 2)
# Kragen: Teil der Jacke, ein Stueck
def kragen_form(P):
    za = hals_z(P[:, 1]); x, z = P[:, 0].copy(), P[:, 2] - za
    a = np.arctan2(x, z); r = np.hypot(x, z) + 1e-9
    k = stufe(NECK[1] - .055, NECK[1] - .005, P[:, 1]) * (r < .15) * (np.abs(x) < .12)
    ziel = .064 + .004 * np.cos(a) + .006 * stufe(NECK[1], Y_KRAGEN, P[:, 1])
    nr_ = r * (1 - k) + ziel * k
    P[:, 0] = x / r * nr_; P[:, 2] = za + z / r * nr_
    return k
kragen_form(jacke.P)
glaette(jacke, 3)
kk = kragen_form(jacke.P)
o_ = stufe(NECK[1] - .03, NECK[1] + .04, jacke.P[:, 1]) * (kk > .2)
neu_ = np.zeros_like(jacke.W); neu_[:, roh.BN.index('neck_01')] = .55; neu_[:, roh.BN.index('spine_03')] = .45
jacke.W = jacke.W + (neu_ - jacke.W) * o_[:, None]
# Falten
P = jacke.P; N = normalen(P, jacke.F)
ay, az = arm_achse(P[:, 0]); ang = np.arctan2(P[:, 2] - az, P[:, 1] - ay); ax = np.abs(P[:, 0])
um = np.arctan2(P[:, 0], P[:, 2] - G['spine_01'][2])
kn = (rauschen(P, 22, 5) - .5) * 2
ell = G['lowerarm_l'][0]
d = np.zeros(len(P))
d += arm * np.exp(-((ax - ell) / .055) ** 2) * np.sin((ax - ell) * 190 + 2.2 * np.sin(ang) + kn * 2) * .0065
d += arm * np.exp(-((ax - (X_BUND - .075)) / .03) ** 2) * np.sin(ax * 260 + ang * 2 + kn * 2) * .0045
d += arm * np.exp(-((ax - .25) / .05) ** 2) * np.sin(ax * 150 - ang * 2 + kn * 2) * .0035
d += (1 - arm) * np.exp(-((P[:, 1] - Y_SAUM - .11) / .05) ** 2) * np.sin(P[:, 1] * 150 + np.sin(um * 3) * 2.4 + kn * 3) * .005
achsel = np.exp(-(((ax - .15) / .06) ** 2) - ((P[:, 1] - SCH[1] + .1) / .08) ** 2)
d += achsel * np.sin((P[:, 1] + ax * .9) * 170 + kn * 2) * .0045
d += (rauschen(P, 14, 9) - .5) * .006 * (1 - ub)
d *= 1 - stufe(NECK[1] - .06, NECK[1] - .02, P[:, 1])
d *= .65
jacke.P = P + N * d[:, None]
jacke.falte = d

# ============ Hose ============
Y_OBEN = G['pelvis'][1] + .065
Y_BUND = .088
def feld_hose(P):
    f = np.minimum(Y_OBEN - P[:, 1], P[:, 1] - Y_BUND)
    return np.where(np.abs(P[:, 0]) < .34, f, -1)
hose = teile(schneide(koerper, feld_hose(koerper.P)))
P0 = hose.P.copy(); N0 = normalen(P0, hose.F)
glaette(hose, 24, .6)
tief = np.einsum('ij,ij->i', hose.P - P0, N0)
hose.P += N0 * np.maximum(.014 - tief, 0)[:, None]
P = hose.P
SCHRITT = G['thigh_l'][1] - .085
a_, Rv = rund(hose, SCHRITT - .05, Y_OBEN, G['pelvis'][2], .012)
m_ = stufe(SCHRITT - .05, SCHRITT + .06, P[:, 1]) * (1 - .7 * stufe(Y_OBEN - .05, Y_OBEN, P[:, 1]))
P[:, 0] += (np.sin(a_) * Rv - P[:, 0]) * m_; P[:, 2] += (G['pelvis'][2] + np.cos(a_) * Rv - P[:, 2]) * m_
seite = np.sign(P0[:, 0] + 1e-9)
bx, bz = bein_achse(P[:, 1]); rx, rz = P[:, 0] - seite * bx, P[:, 2] - bz
r = np.hypot(rx, rz) + 1e-9
b0x, b0z = bein_achse(P0[:, 1]); r0 = np.hypot(P0[:, 0] - seite * b0x, P0[:, 2] - b0z)
rohr = np.interp(P[:, 1], [.13, .17, .3, G['calf_l'][1], SCHRITT], [.074, .086, .086, .092, .108])
ziel = np.maximum(rohr, r0 + .016)
bund = 1 - stufe(Y_BUND + .03, Y_BUND + .042, P[:, 1])
ziel = ziel * (1 - bund) + (r0 + .008) * bund
m = 1 - stufe(SCHRITT - .09, SCHRITT + .03, P[:, 1])
rn = r * (1 - m) + ziel * m
P[:, 0] = seite * bx + rx / r * rn; P[:, 2] = bz + rz / r * rn
innen = (P[:, 1] < SCHRITT - .02) & (P[:, 0] * seite < .005)
P[innen, 0] = seite[innen] * .005
glaette(hose, 2)
P = hose.P; N = normalen(P, hose.F)
bx, bz = bein_achse(P[:, 1]); ang = np.arctan2(P[:, 0] - seite * bx, P[:, 2] - bz) * seite
kn = (rauschen(P, 20, 11) - .5) * 2
knie = G['calf_l'][1]
d = np.zeros(len(P))
d += np.exp(-((P[:, 1] - knie) / .07) ** 2) * np.sin((P[:, 1] - knie) * 150 + 2 * np.sin(ang) + kn * 2.5) * .0065
stau = np.exp(-((P[:, 1] - Y_BUND - .085) / .05) ** 2)
d += stau * np.sin(P[:, 1] * 230 + ang * 1.6 + kn * 2.5) * .0065
d += np.exp(-((P[:, 1] - SCHRITT) / .06) ** 2) * np.sin((P[:, 1] - np.abs(P[:, 0]) * .8) * 190 + kn * 2) * .004 * (P[:, 2] > 0)
d += (rauschen(P, 13, 3) - .5) * .007 * (1 - bund) * m
d *= .65
hose.P = P + N * d[:, None]
hose.falte = d

# Kragen: aus dem Halsrand der Jacke hochgezogen
def rand_schleifen(t):
    nb = {}
    for a, b in raender(t.F):
        nb.setdefault(a, []).append(b); nb.setdefault(b, []).append(a)
    gesehen = set(); aus = []
    for start in nb:
        if start in gesehen:
            continue
        weg = [start]; gesehen.add(start)
        while True:
            n = [k for k in nb[weg[-1]] if k not in gesehen]
            if not n:
                break
            weg.append(n[0]); gesehen.add(n[0])
        aus.append(np.array(weg))
    return aus

hals_rand = max((l for l in rand_schleifen(jacke) if np.abs(jacke.P[l, 0]).max() < .17 and jacke.P[l, 1].mean() > NECK[1] - .12), key=len)
L_ = jacke.P[hals_rand].copy()
a0 = np.arctan2(L_[:, 0], L_[:, 2] - hals_z(L_[:, 1]))
if np.angle(np.exp(1j * np.diff(a0))).sum() < 0:
    hals_rand = hals_rand[::-1]; L_ = L_[::-1]
# Halsrand glatt ziehen; die unterste Kragenreihe sind genau diese Punkte (keine Luecke)
al = np.unwrap(np.arctan2(jacke.P[hals_rand, 0], jacke.P[hals_rand, 2] - hals_z(jacke.P[hals_rand, 1])))
yl = jacke.P[hals_rand, 1].copy(); rl = np.hypot(jacke.P[hals_rand, 0], jacke.P[hals_rand, 2] - hals_z(yl))
for _ in range(10):
    yl = (np.roll(yl, 1) + 2 * yl + np.roll(yl, -1)) / 4
    rl = (np.roll(rl, 1) + 2 * rl + np.roll(rl, -1)) / 4
jacke.P[hals_rand] = np.column_stack([np.sin(al) * rl, yl, hals_z(yl) + np.cos(al) * rl])
win = al; nw = len(win); unten_y = yl; unten_r = rl
vorn_ = stufe(.2, 1.0, np.cos(win))
oben_y = np.maximum(NECK[1] + .088 - .036 * vorn_, unten_y + .036)
halsr = .062 + .004 * np.cos(win)
ringe = []
for t_, dr in [(0, None), (.3, .008), (.65, .004), (1.0, .006), (1.05, .002), (.96, -.002), (.5, -.001)]:
    y = unten_y + (oben_y - unten_y) * t_
    r = unten_r if dr is None else halsr + dr + (unten_r - halsr) * max(0, 1 - t_ / .65) * (1 if t_ < .65 else 0)
    ringe.append(np.column_stack([np.sin(win) * r, y, hals_z(y) + np.cos(win) * r]))
ringe = np.array(ringe)
kr_P = ringe.reshape(-1, 3)
kr_F = []
for i in range(len(ringe) - 1):
    for k in range(nw):
        p, q = i * nw + k, i * nw + (k + 1) % nw
        kr_F += [[p, q, q + nw], [p, q + nw, p + nw]]
kr_F = np.array(kr_F)
kr_UV = np.array([[w * .075 / .12, p * .6] for p in np.linspace(0, 1, len(ringe)) for w in win])

# Geraet: Loch in der Jacke
GY = G['spine_03'][1] + .015
RG = .062
hinten = (np.abs(jacke.P[:, 0]) < .03) & (np.abs(jacke.P[:, 1] - GY) < .03) & (jacke.P[:, 2] < G['spine_03'][2])
GZ = jacke.P[hinten, 2].min()
rand_z = cKDTree(jacke.P[:, :2][jacke.P[:, 2] < G['spine_03'][2]])
hz = jacke.P[:, 2][jacke.P[:, 2] < G['spine_03'][2]]
jacke.X = np.column_stack([jacke.P[:, 0], jacke.P[:, 1], jacke.falte])
f = np.where(jacke.P[:, 2] < G['spine_03'][2], np.hypot(jacke.P[:, 0], jacke.P[:, 1] - GY) - RG, 1)
jacke = schneide(jacke, f)
jacke.falte = jacke.X[:, 2]

# ============ Koerper, nur was man sieht ============
deck = np.maximum(feld_jacke(koerper.P), feld_hose(koerper.P))
_r = np.hypot(koerper.P[:, 0], koerper.P[:, 2] - hals_z(koerper.P[:, 1]))
unter_ = ((koerper.P[:, 1] < NECK[1] - .004) | ((koerper.P[:, 1] < NECK[1] + .032) & (_r > .058))) & (np.abs(koerper.P[:, 0]) < X_BUND - .02)
weg = unter_[koerper.F].all(1) | (deck[koerper.F] > .012).all(1) | (koerper.P[koerper.F][..., 1] < .075).all(1)
_m = koerper.P[koerper.F].mean(1)                     # alles unterhalb der Kragenmitte ist bedeckt
_rm = np.hypot(_m[:, 0], _m[:, 2] - hals_z(_m[:, 1]))
weg = weg | (((_m[:, 1] < NECK[1] + .022) | ((_m[:, 1] < NECK[1] + .075) & (_rm > .066) & (_m[:, 2] < hals_z(_m[:, 1]) + .045))) & (np.abs(_m[:, 0]) < X_BUND - .03))
# unter dem Geraet bleibt nichts sichtbar
haut_F = koerper.F[~weg]; haut_UV = koerper.UV[~weg]

def gitter(P, zu=False):
    """P[reihen, spalten, 3] -> Punkte, Dreiecke"""
    a, b, _ = P.shape
    F = []
    for i in range(a - 1):
        for k in range(b if zu else b - 1):
            p, q = i * b + k, i * b + (k + 1) % b
            F += [[p, q, q + b], [p, q + b, p + b]]
    return P.reshape(-1, 3), np.array(F)

def nur_oben(P):
    W = np.zeros((len(P), roh.NB))
    W[:, roh.BN.index('neck_01')] = .55; W[:, roh.BN.index('spine_03')] = .45
    return W

# ============ Schuhe ============
def schuh(s):
    fuss = koerper.P[(koerper.P[:, 0] * s > 0) & (koerper.P[:, 1] < .12) & (koerper.P[:, 0] * s < .3)]
    tief_ = fuss[fuss[:, 1] < .07]
    z0, z1 = tief_[:, 2].min() - .008, tief_[:, 2].max() + .012
    n = 22
    zs = np.linspace(z0, z1, n)
    links = []; rechts = []; top = []
    for z in zs:
        m = tief_[np.abs(tief_[:, 2] - z) < .022]
        if len(m) == 0:
            m = tief_[np.argsort(np.abs(tief_[:, 2] - z))[:6]]
        links.append(m[:, 0].min()); rechts.append(m[:, 0].max())
        mm = fuss[np.abs(fuss[:, 2] - z) < .02]
        top.append(mm[:, 1].max() if len(mm) else m[:, 1].max())
    def gl(a, k=3):
        a = np.array(a)
        for _ in range(k):
            a[1:-1] = (a[:-2] + 2 * a[1:-1] + a[2:]) / 4
        return a
    links, rechts, top = gl(links), gl(rechts), gl(top)
    hinten_mitte = G['foot_l'][2]
    top = np.minimum(top + .009, .108)
    top = np.where(zs < hinten_mitte + .03, np.maximum(top, .098 - .5 * np.maximum(zs - hinten_mitte, 0)), top)
    top = gl(top, 2)
    cx = (links + rechts) / 2; hw = (rechts - links) / 2 + .007
    ende = np.minimum(np.clip((zs - z0) / .035, 0, 1), np.clip((z1 - zs) / .05, 0, 1))
    hw = hw * (.45 + .55 * np.sqrt(ende))
    top = .028 + (top - .028) * (.55 + .45 * np.sqrt(ende))
    winkel = np.linspace(0, np.pi, 17)
    ober = np.array([np.column_stack([cx[i] + hw[i] * np.sign(np.cos(winkel)) * np.abs(np.cos(winkel)) ** .65,
                                     .027 + (top[i] - .027) * np.abs(np.sin(winkel)) ** .8,
                                     np.full(len(winkel), zs[i])]) for i in range(n)])
    wk = np.linspace(0, 2 * np.pi, 33)[:-1]
    sohle = []
    for i in range(n):
        h = hw[i] + .0045
        xr = cx[i] + h * np.sign(np.cos(wk)) * np.abs(np.cos(wk)) ** .3
        yr = .015 + .0145 * np.sign(np.sin(wk)) * np.abs(np.sin(wk)) ** .35
        yr = yr + .008 * stufe(z1 - .05, z1, zs[i])          # Spitze hebt sich
        sohle.append(np.column_stack([xr, yr, np.full(len(wk), zs[i])]))
    ober[:, :, 1] += (.008 * stufe(z1 - .05, z1, zs))[:, None]
    def zu_(G_):
        P_, F_ = gitter(G_, zu=False if G_.shape[1] == 17 else True)
        P_ = list(P_); F_ = list(F_); b = G_.shape[1]
        for reihe, um_ in ((0, False), (G_.shape[0] - 1, True)):
            c = len(P_); P_.append(G_[reihe].mean(0))
            for k in range(b if b != 17 else b - 1):
                p, q = reihe * b + k, reihe * b + (k + 1) % b
                F_.append([c, p, q] if um_ else [c, q, p])
        return np.array(P_), np.array(F_)
    OP, OF = zu_(ober); SP, SF = zu_(np.array(sohle))
    OF = richte(OP, OF, lambda m: m - np.column_stack([np.interp(m[:, 2], zs, cx), np.full(len(m), .04), m[:, 2]]))
    SF = richte(SP, SF, lambda m: m - np.column_stack([np.interp(m[:, 2], zs, cx), np.full(len(m), .015), m[:, 2]]))
    # Schnuersenkel und Kragen am Einstieg
    band = []; BF = []
    for k in range(5):
        i = 9 + k * 2
        for dz in (0,):
            z = zs[i]; h = top[i] + .0015 + .008 * stufe(z1 - .05, z1, z)
            a = len(band)
            for xx, yy in ((-.6, -.004), (0, .0015), (.6, -.004)):
                band += [[cx[i] + hw[i] * xx, h + yy, z - .004], [cx[i] + hw[i] * xx, h + yy, z + .004]]
            BF += [[a, a + 1, a + 3], [a, a + 3, a + 2], [a + 2, a + 3, a + 5], [a + 2, a + 5, a + 4]]
    return OP, OF, SP, SF, np.array(band), np.array(BF)

# ============ Geraet auf dem Ruecken ============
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

import farben
farben.alles(globals())

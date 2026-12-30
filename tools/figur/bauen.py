"""Baut die eigene Figur -> modelle/figuren/ich.glb
python3 -I tools/figur/bauen.py   (braucht numpy, scipy, opencv; FU = Ordner von Fighting-Underground)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from scipy.spatial import cKDTree
import roh, glb
from netz import *

HOCH = 1.69          # Scheitel ueber dem Boden (ohne Haare)
SOHLE = .014

# ============ Koerper ============
v = roh.punkte(); J = roh.gelenke(v)
vi = roh.A('body.vi').astype(int)
bt = roh.A('body.t').astype(int).reshape(-1, 3)
buv = roh.A('body.uv').reshape(-1, 2).astype(float)
bw = roh.dicht(roh.A('body.ji').reshape(-1, 4).astype(int), roh.A('body.jw').reshape(-1, 4).astype(float))
WV = np.zeros((len(v), roh.NB)); WV[vi] = bw
ids = np.unique(vi)
stell, Jn = roh.umstellen(v, J)
Pm = stell(v[ids], WV[ids])
boden = v[ids, 1].min()
mass = HOCH / (Pm[:, 1].max() - boden)
pz = roh.welt(roh.KNOTEN['pelvis'])[2, 3]
schub = np.array([0, -boden, -Jn[0, 2]])
def fertig(P):
    return (P + schub) * mass + np.array([0, SOHLE, pz])
Pm = fertig(Pm); Jn = fertig(Jn)
G = {b: Jn[i] for i, b in enumerate(roh.BN)}
nr = np.full(len(v), -1); nr[ids] = np.arange(len(ids))
F = nr[vi[bt]]
koerper = Teil(Pm, WV[ids], F, buv[bt])
KN = normalen(Pm, F)
kbaum = cKDTree(Pm)
def gewicht_von(P):
    return koerper.W[kbaum.query(P)[1]]

BI, BA = roh.pack('brauen')
def teil_px(name):
    A = roh.A if f'px.{name}.i' in roh.I['a'] else BA
    i3 = A(f'px.{name}.i').astype(int).reshape(-1, 3); w = A(f'px.{name}.w').reshape(-1, 3); o = A(f'px.{name}.o').reshape(-1, 3)
    P = (v[i3] * w[..., None]).sum(1) + o
    W = roh.dicht(A(f'px.{name}.ji').reshape(-1, 4).astype(int), A(f'px.{name}.jw').reshape(-1, 4).astype(float))
    return fertig(stell(P, W)), W, A(f'px.{name}.uv').reshape(-1, 2).astype(float), A(f'px.{name}.t').astype(int).reshape(-1, 3)

augen = teil_px('eyes')
AL = augen[0][augen[0][:, 0] > 0].mean(0)      # linkes Auge der Figur
AR = augen[0][augen[0][:, 0] < 0].mean(0)
AY = (AL[1] + AR[1]) / 2; AZ = (AL[2] + AR[2]) / 2
NECK = G['neck_01']; SCH = G['upperarm_l']
X_HAND = G['hand_l'][0]
print('Augen', AL.round(3), 'Hals', NECK.round(3), 'Schulter', SCH.round(3), 'Hand', X_HAND.round(3), 'Huefte', G['pelvis'].round(3))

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
def feld_jacke(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    r = np.hypot(x, z - NECK[2])
    ync = NECK[1] - .012 - .022 * stufe(.0, .05, z - NECK[2])
    hals = np.maximum(r - .068, ync - y)
    vorn_ = stufe(-.005, .045, z - NECK[2])
    hals = np.minimum(hals, NECK[1] + .045 - .062 * vorn_ - y)
    hals = np.where(P[:, 1] > NECK[1] + .05, -1, hals)
    return np.minimum(np.minimum(y - Y_SAUM, X_BUND - np.abs(x)), hals)

jacke = schneide(koerper, feld_jacke(koerper.P))
jacke = teile(jacke)
P0 = jacke.P.copy(); N0 = normalen(P0, jacke.F)
x, y = P0[:, 0], P0[:, 1]
arm = stufe(.165, .235, np.abs(x)) * stufe(SCH[1] - .2, SCH[1] - .09, y)
glaette(jacke, 60, .6)
luft = .020 - .008 * arm
tief = np.einsum('ij,ij->i', jacke.P - P0, N0)
jacke.P += N0 * np.maximum(luft - tief, 0)[:, None]
glaette(jacke, 6)
P = jacke.P
# gerader Schnitt: Taille nicht einziehen
rumpf = (1 - arm) * np.exp(-((P[:, 1] - G['spine_01'][1] - .04) / .11) ** 2)
q_ = P[:, [0, 2]] - np.array([0, G['spine_01'][2]]); q_ /= np.linalg.norm(q_, axis=1, keepdims=True) + 1e-9
P[:, 0] += q_[:, 0] * .016 * rumpf; P[:, 2] += q_[:, 1] * .006 * rumpf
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
eng = P0 + N0 * .012
P += (eng - P) * (ub * (1 - arm))[:, None]
bausch = np.exp(-((P[:, 1] - Y_SAUM - .09) / .03) ** 2) * (1 - arm)
quer = P[:, [0, 2]] - np.array([0, G['spine_01'][2]])
quer /= np.linalg.norm(quer, axis=1, keepdims=True) + 1e-9
P[:, 0] += quer[:, 0] * .011 * bausch; P[:, 2] += quer[:, 1] * .011 * bausch
glaette(jacke, 2)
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
glaette(hose, 14)
tief = np.einsum('ij,ij->i', hose.P - P0, N0)
hose.P += N0 * np.maximum(.0085 - tief, 0)[:, None]
P = hose.P
SCHRITT = G['thigh_l'][1] - .085
seite = np.sign(P0[:, 0] + 1e-9)
bx, bz = bein_achse(P[:, 1]); rx, rz = P[:, 0] - seite * bx, P[:, 2] - bz
r = np.hypot(rx, rz) + 1e-9
b0x, b0z = bein_achse(P0[:, 1]); r0 = np.hypot(P0[:, 0] - seite * b0x, P0[:, 2] - b0z)
rohr = np.interp(P[:, 1], [.13, .17, .3, G['calf_l'][1], SCHRITT], [.070, .074, .071, .077, .095])
ziel = np.maximum(rohr, r0 + .012)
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
hose.P = P + N * d[:, None]
hose.falte = d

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
weg = (deck[koerper.F] > .012).all(1) | (koerper.P[koerper.F][..., 1] < .075).all(1)
# unter dem Geraet bleibt nichts sichtbar
haut_F = koerper.F[~weg]; haut_UV = koerper.UV[~weg]

# ============ Kragen ============
def ringradius(winkel, y):
    nah = (np.abs(koerper.P[:, 1] - y) < .02) & (np.hypot(koerper.P[:, 0], koerper.P[:, 2] - NECK[2]) < .11)
    Q = koerper.P[nah] - [0, 0, NECK[2]]
    a = np.arctan2(Q[:, 0], Q[:, 2]); r = np.hypot(Q[:, 0], Q[:, 2])
    out = []
    for w in winkel:
        d = np.abs(np.angle(np.exp(1j * (a - w))))
        out.append(r[d < .3].max() if (d < .3).any() else np.median(r))
    o = np.array(out)
    for _ in range(6):
        o = np.maximum(o, (np.roll(o, 1) + np.roll(o, -1)) / 2)
    return o

def gitter(P, zu=False):
    """P[reihen, spalten, 3] -> Punkte, Dreiecke"""
    a, b, _ = P.shape
    F = []
    for i in range(a - 1):
        for k in range(b if zu else b - 1):
            p, q = i * b + k, i * b + (k + 1) % b
            F += [[p, q, q + b], [p, q + b, p + b]]
    return P.reshape(-1, 3), np.array(F)

nw = 64
win = np.linspace(0, 2 * np.pi, nw)
yb = NECK[1] - .028 - .022 * np.clip(np.cos(win), 0, 1)
rb = np.maximum(ringradius(win, NECK[1] - .005), .056)
ob = NECK[1] + .030 - .016 * np.clip(np.cos(win), 0, 1)
ringe = []
for t_, dr in [(0, .026), (.3, .017), (.65, .012), (1, .011), (1.04, .007), (.96, .003), (.5, .004)]:
    yy = yb + (ob - yb) * t_
    rr = rb + dr + (rauschen(np.column_stack([win, yy, win]), 3, 2) - .5) * .003
    ringe.append(np.column_stack([np.sin(win) * rr, yy, NECK[2] + np.cos(win) * rr]))
# unten vorne dicht an die Jacke legen
ringe = np.array(ringe)
jb = cKDTree(jacke.P)
ziel_ = jacke.P[jb.query(ringe[0])[1]]
aus_ = np.column_stack([np.sin(win), np.zeros(nw), np.cos(win)])
an_ = stufe(.0, .8, np.cos(win))[:, None]
ringe[0] += (ziel_ + aus_ * .003 - ringe[0]) * an_
for _ in range(12):
    ringe[0] = (np.roll(ringe[0], 1, 0) + 2 * ringe[0] + np.roll(ringe[0], -1, 0)) / 4
ringe[1] += ((ringe[0] + ringe[2]) / 2 - ringe[1]) * an_
kragen_P, kragen_F = gitter(ringe)
kragen_F = kragen_F[:, ::-1]
kragen_UV = np.array([[w * .075 / .12, p] for p in np.linspace(0, 1, 7) for w in win])

def nur_oben(P):
    W = np.zeros((len(P), roh.NB))
    t_ = stufe(NECK[1] - .03, NECK[1] + .03, P[:, 1])
    W[:, roh.BN.index('neck_01')] = .25 + .5 * t_; W[:, roh.BN.index('spine_03')] = .75 - .5 * t_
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

N_LOCKEN = 1300
m_ = koerper.P[kf].mean(1)
dicht_ = flaeche * (1 + 3.5 * ((np.abs(m_[:, 0] + .018) < .022) & (m_[:, 1] > AY + .06)))     # Scheitel dichter
wahl = rng.choice(len(kf), N_LOCKEN, p=dicht_ / dicht_.sum())
haar_P = []; haar_UV = []; haar_F = []; haar_N = []
kopf_mitte = np.array([0, AY + .02, zc])
for l_, f_ in enumerate(wahl):
    u1, u2 = rng.random(2)
    if u1 + u2 > 1:
        u1, u2 = 1 - u1, 1 - u2
    a, b, c = koerper.P[kf[f_]]
    w0 = a + (b - a) * u1 + (c - a) * u2
    az = np.arctan2(w0[0], w0[2] - zc); aa = abs(az)
    vorn = aa < .95 and w0[1] > AY + .04
    oben = w0[1] > AY + .085
    sx = 1.0 if w0[0] > -.018 else -1.0          # Scheitel etwas rechts
    lage = rng.random()
    if vorn:
        d_ = np.array([sx * rng.uniform(.65, 1.0), rng.uniform(-.1, .35), rng.uniform(.1, .5)]); L = rng.uniform(.085, .135)
    elif oben:
        d_ = np.array([np.sin(az) + sx * .5, .15, np.cos(az) * .7 - .2]); L = rng.uniform(.10, .155)
    elif aa < 2.1:
        d_ = np.array([np.sin(az) * .25, -1, -.45]); L = rng.uniform(.085, .14)
    else:
        d_ = np.array([np.sin(az) * .25, -1, -.1]); L = rng.uniform(.085, .145)
    d_ += rng.normal(0, .16, 3); d_ /= np.linalg.norm(d_)
    n_seg = 11; seg = L / n_seg
    ab = .004 + .022 * lage * (1.15 if oben else .8)
    p, n = raus(w0, .0015)
    pts = [p]; ns = [n]
    phase = rng.random() * 6.3; frq = rng.uniform(85, 130); amp = rng.uniform(.0035, .0075); dreh = rng.uniform(-1, 1)
    basis_p = p.copy()
    for s_ in range(1, n_seg + 1):
        t_ = s_ / n_seg
        d_ = d_ + np.array([0, -.19 if not vorn else -.15, 0]); d_ /= np.linalg.norm(d_)
        basis_p = basis_p + d_ * seg
        basis_p, n = raus(basis_p, ab * min(1, t_ * 2.2))
        seite_ = np.cross(d_, n); seite_ /= np.linalg.norm(seite_) + 1e-9
        s_m = t_ * L
        well = seite_ * np.sin(s_m * frq + phase) + n * np.cos(s_m * frq + phase) * .55 * dreh
        q = basis_p + well * amp * min(1, t_ * 1.8)
        q = q + rng.normal(0, .0006, 3)
        q, n = raus(q, .0025 + ab * .5 * min(1, t_ * 2))
        if vorn and q[2] > zc + .03 and q[1] < AY + .022 and abs(q[0]) < .066:   # nicht in die Augen
            q = q + np.array([sx * .008 * t_, AY + .022 - q[1], 0])
        pts.append(q); ns.append(n)
    # jede Locke: zwei schmale, spitz auslaufende Straehnen (deckend, ohne Durchsicht)
    for teil_ in (0, 1):
        breit = rng.uniform(.0044, .0072)
        spalte = rng.integers(4)
        vers = rng.normal(0, 1, 3); vers *= rng.uniform(.002, .0048) / np.linalg.norm(vers)
        start = len(haar_P)
        for s_, (p, n) in enumerate(zip(pts, ns)):
            t_ = s_ / n_seg
            dd = pts[min(s_ + 1, n_seg)] - pts[max(s_ - 1, 0)]
            q = np.cross(dd, n); q /= np.linalg.norm(q) + 1e-9
            br = breit * (1 - t_ ** 2.2) * (.5 + .5 * stufe(0, .2, t_)) + .00025
            pp = p + vers * (.25 + .75 * np.sin(t_ * 2.6 + teil_)) * (t_ > 0)
            nn = n * .55 + (p - kopf_mitte) / (np.linalg.norm(p - kopf_mitte) + 1e-9) * .45
            for k, e in enumerate((-1, 1)):
                haar_P.append(pp + q * e * br / 2); haar_N.append(nn / np.linalg.norm(nn))
                haar_UV.append([(spalte + .05 + .9 * k) / 4, t_])
        for s_ in range(n_seg):
            i = start + s_ * 2
            haar_F += [[i, i + 1, i + 3], [i, i + 3, i + 2]]
haar_P = np.array(haar_P); haar_N = np.array(haar_N); haar_UV = np.array(haar_UV); haar_F = np.array(haar_F)
# beide Seiten als eigene Dreiecke mit derselben Normale (bei "doppelseitig" dreht Godot sie um: schwarz)
haar_F = np.concatenate([haar_F, haar_F[:, ::-1]])
haar_W = np.zeros((len(haar_P), roh.NB)); haar_W[:, roh.BN.index('head')] = 1

import farben
farben.alles(globals())

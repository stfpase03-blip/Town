"""Zutaten fuer die eigene Figur. Koerper und Kleidung sind die der Spielfigur (figuren/figur.gd, mann.glb);
hier entstehen nur: sein Kopf (kopf.py), Turnschuhe und das Geraet am Ruecken (kopf.glb).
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

# ============ Schuhe ============
def schuh(s):
    fuss = koerper.P[(koerper.P[:, 0] * s > 0) & (koerper.P[:, 1] < .13) & (koerper.P[:, 0] * s < .3)]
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
    top = np.minimum(top + .012, .118)
    top = np.where(zs < hinten_mitte + .03, np.maximum(top, .112 - .5 * np.maximum(zs - hinten_mitte, 0)), top)
    top = gl(top, 2)
    cx = (links + rechts) / 2; hw = (rechts - links) / 2 + .010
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

# ============ Kopf ============
import kopf
kopf_teil = kopf.baue(globals(), os.environ.get('KOPF_ALLEIN'))

farben.alles(globals())

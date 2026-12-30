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

# ============ Haare ============
# Nach seinem Vorbild-Blatt (vier Ansichten), in Braun: Mittelscheitel, breite gewellte Straehnen
# mit Spitzen, Ohren frei, bis zum Nacken.
kopf_w = koerper.W[:, roh.BN.index('head')]
zc = koerper.P[(kopf_w > .9) & (koerper.P[:, 1] > AY)][:, 2].mean()
nah_ = (koerper.P[:, 1] > NECK[1] - .12)
hbaum = cKDTree(koerper.P[nah_]); hN = KN[nah_]; hP = koerper.P[nah_]
def haaransatz(P):
    """>0 wo Haare wachsen (fuer die Farbe auf der Haut)"""
    a = np.abs(np.arctan2(P[:, 0], P[:, 2] - zc))
    h = np.interp(a, [0, .5, .85, 1.15, 1.45, 1.75, 2.2, 3.15], [.066, .062, .048, .040, .040, -.012, -.055, -.062])
    return P[:, 1] - (AY + h)
def raus(p, ab):
    """Punkt mindestens ab ueber die Haut schieben."""
    for _ in range(3):
        d, i = hbaum.query(p, k=6)
        w = 1 / (d + .004); w /= w.sum()
        q = (hP[i] * w[:, None]).sum(0); n = (hN[i] * w[:, None]).sum(0); n /= np.linalg.norm(n)
        t_ = (p - q) @ n
        if t_ >= ab or d[0] > .09:
            break
        p = p + n * min(ab - t_, .014)
    return p

kopf_ = koerper.P[(kopf_w > .6) & (koerper.P[:, 1] > AY - .01)]
kopf_ = kopf_[np.abs(kopf_[:, 0]) < .1]
TOP = kopf_[:, 1].max(); CY = AY + .012
ring_ = kopf_[np.abs(kopf_[:, 1] - AY - .03) < .025]
RX = np.percentile(np.abs(ring_[:, 0]), 97)
ZV = ring_[:, 2].max(); ZH = ring_[:, 2].min(); ZM = (ZV + ZH) / 2; RZ = (ZV - ZH) / 2

def H(a, h, v):
    """Punkt um den Kopf: a = Winkel (0 vorne, + rechts im Bild), h = Hoehe ueber den Augen, v = Abstand."""
    a = np.radians(a); y = AY + h
    ry = TOP - CY + v
    k = np.sqrt(max(0.0, 1 - (max(0.0, y - CY) / ry) ** 2))
    rz = RZ + (.006 if np.cos(a) < 0 else 0)
    return np.array([np.sin(a) * (RX + v) * k, min(y, CY + ry), ZM + np.cos(a) * (rz + v) * k])

def catmull(K, n):
    K = np.array(K); K = np.vstack([2 * K[0] - K[1], K, 2 * K[-1] - K[-2]])
    laenge = np.r_[0, np.cumsum(np.linalg.norm(np.diff(K[1:-1], axis=0), axis=1))]
    out = []
    for s in np.linspace(0, laenge[-1], n):
        i = min(np.searchsorted(laenge, s, 'right') - 1, len(laenge) - 2)
        t = (s - laenge[i]) / (laenge[i + 1] - laenge[i] + 1e-9)
        p0, p1, p2, p3 = K[i:i + 4]
        out.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    return np.array(out), np.linspace(0, 1, n)

rl = np.random.default_rng(11)
locken = []
def locke(punkte, breit, dick=.42, welle=.0075, start=.55):
    """Eine gewellte, flache Straehne durch die Stuetzpunkte, spitz am Ende."""
    n_s, n_r = 30, 10
    pts, ts = catmull([p if isinstance(p, np.ndarray) else H(*p) for p in punkte], n_s)
    pts = np.array([raus(p, .006 + .004 * min(1, t * 3)) for p, t in zip(pts, ts)])
    for _ in range(2):
        pts[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4
    def rahmen(pts):
        T = np.gradient(pts, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
        aus = pts - np.array([0, CY - .02, ZM]); aus[:, 1] *= .5
        N = aus - T * np.einsum('ij,ij->i', aus, T)[:, None]; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        return T, N, np.cross(T, N)
    T, N, Q = rahmen(pts)
    # Wellen: alle Straehnen schwingen auf gleicher Hoehe, so entstehen zusammenhaengende Locken
    phase = (pts[:, 1] - AY) * 2 * np.pi / .066 + rl.normal(0, .35)
    w_ = welle * stufe(.10, .45, ts)
    seit = np.sign(Q[:, 0] * pts[:, 0] + Q[:, 2] * (pts[:, 2] - ZM) + 1e-9)
    pts = pts + Q * (np.sin(phase) * w_)[:, None] + N * (np.cos(phase) * w_ * .55)[:, None]
    T, N, Q = rahmen(pts)
    br = breit * (.30 + .70 * stufe(0, .28, ts)) * np.clip(1 - ts ** 2.6, 0, 1) + .0004
    w = np.linspace(0, 2 * np.pi, n_r, endpoint=False)
    ringe = pts[:, None, :] + Q[:, None, :] * (np.cos(w) * br[:, None])[..., None] + N[:, None, :] * (np.sin(w) * br[:, None] * dick)[..., None]
    P = ringe.reshape(-1, 3); F = []
    for i in range(n_s - 1):
        for k in range(n_r):
            a_, b_ = i * n_r + k, i * n_r + (k + 1) % n_r
            F += [[a_, b_, b_ + n_r], [a_, b_ + n_r, a_ + n_r]]
    F = np.array(F)
    m = P[F].mean(1); mitte = pts[F.min(1) // n_r]
    if np.einsum('ij,ij->i', np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), m - mitte).sum() < 0:
        F = F[:, ::-1]
    u0 = rl.integers(0, 16) / 16
    v_ = np.clip((TOP + .04 - P[:, 1]) / .27, 0, 1)
    UV = np.stack([u0 + (.5 - .5 * np.sin(np.tile(w, n_s))) / 16 * .96 + .001, v_], 1)
    locken.append((P, F, UV))

J = lambda x=3.0: rl.normal(0, x)
for s in (1, -1):                                   # beide Seiten
    S = lambda *p: [(s * a, h, v) for a, h, v in p]
    top = TOP - AY + .008
    # oben: Straehnen schraeg vom Mittelscheitel nach aussen-hinten (Fischgraet), Ohren bleiben frei
    locke(S((2, .078, .012), (28, .102, .038), (58, .086, .040), (86, .046, .042), (108, .030, .044), (124, -.004, .044), (118, -.048, .046), (134, -.090, .060)), .022)
    locke(S((2, .098, .014), (36, .116, .044), (72, .098, .048), (102, .068, .046), (124, .032, .044), (138, -.018, .046), (126, -.062, .048), (138, -.108, .064)), .025)
    locke(S((2, top + .004, .016), (55, .122, .046), (98, .100, .048), (126, .062, .046), (144, .012, .046), (134, -.042, .048), (148, -.096, .054), (136, -.128, .068)), .026)
    locke(S((178, top - .004, .016), (105, .118, .040), (134, .084, .046), (152, .030, .048), (145, -.030, .048), (158, -.082, .052), (148, -.126, .066)), .027)
    # seitliche Masse hinter dem Ohr, Spitzen schwingen nach aussen
    locke(S((100, .070, .020), (112, .034, .040), (116, -.014, .052), (104, -.058, .058), (108, -.092, .064), (94, -.112, .080)), .020)
    locke(S((112, .050, .018), (128, .006, .036), (124, -.046, .046), (112, -.086, .052), (118, -.118, .060), (104, -.140, .074)), .021)
    # Fuelle hinter den Ohren, von vorne sichtbar neben Wange und Hals
    locke(S((96, .078, .022), (112, .044, .048), (118, .000, .064), (112, -.042, .056), (116, -.078, .070), (102, -.098, .084)), .028)
    locke(S((120, .040, .026), (124, -.020, .044), (112, -.066, .044), (114, -.100, .056), (98, -.122, .068)), .026)
    # vorne am Gesicht: eine feine Locke in die Stirn und eine kurze Kotelette vor dem Ohr
    locke(S((6, .086, .014), (30, .092, .030), (50, .070, .030), (60, .040, .024), (54, .014, .020), (62, -.012, .024)), .0085, .5, .004, .7)
    locke(S((48, .082, .020), (68, .050, .026), (74, .018, .016), (73, -.014, .010), (76, -.042, .012)), .0075, .5, .003)
    # grosse Welle ueber der Schlaefe nach hinten
    locke(S((16, .096, .022), (46, .088, .040), (68, .060, .038), (92, .052, .036), (112, .012, .042), (100, -.022, .040)), .017)
    # untere Lage am Nacken
    for a in (132, 152, 170):
        locke(S((a, .050, .018), (a + J(), .004, .032), (a + J(5), -.050, .032), (a + J(6), -.096, .034), (a + J(9), -.132 + J(.008), .050)), .024)
    # Hinterkopf, obere Lage
    for a in (144, 164):
        locke(S((180, .100, .034), (a, .060, .048), (a + J(5), .000, .050), (a + J(6), -.060, .050), (a + J(8), -.112 + J(.008), .064)), .027)
locke([(180, TOP - AY + .012, .012), (178, .092, .040), (182, .030, .052), (176, -.040, .050), (183, -.105, .056), (174, -.142, .068)], .026)

# Oberkopf wie auf seinem Blatt von oben: vom Mittelscheitel schraeg nach aussen-hinten
def E(d, v):
    """Punkt auf der Kopfrundung in Richtung d, Abstand v."""
    d = d / np.linalg.norm(d)
    r = np.array([RX + v, TOP - CY + v, RZ + v])
    return np.array([0, CY, ZM]) + d * r
for i, th in enumerate((42, 66, 90, 114, 138)):
    for s in (1, -1):
        t_ = np.radians(th + rl.normal(0, 3) + (5 if s < 0 else 0))
        d0 = np.array([0.0, np.sin(t_), np.cos(t_)])
        a1 = np.radians(min(178, th * .85 + 62)); h1 = .30 - .10 * i / 4
        d1 = np.array([s * np.sin(a1), h1, np.cos(a1)])
        stuetz = []
        for u, v in ((0, .030), (.30, .050), (.62, .048), (.88, .046), (1.08, .060)):
            d = d0 * (1 - u) + d1 / np.linalg.norm(d1) * u
            if u == 0:
                d = d + [s * .03, 0, 0]
            stuetz.append(E(d, v))
        locke(stuetz, .020, .40, .0055)

# geschlossene Flaeche darunter, damit nirgends Haut oder Loch durchscheint
def grenze(a):
    return np.interp(abs(a), [0, 30, 50, 70, 80, 100, 112, 126, 145, 180], [.078, .068, .052, .038, .040, .038, .016, -.055, -.085, -.092])
na, nt = 96, 20
AW = np.linspace(-180, 180, na, endpoint=False)
G_ = np.array([[raus(H(a, TOP - AY + .03 - (TOP - AY + .03 - grenze(a)) * (j / (nt - 1)), (.016 + .020 * (1 - j / (nt - 1)) ** .5) if j < nt - 1 else .004), .004) for a in AW] for j in range(nt)])
P = G_.reshape(-1, 3); F = []
for j in range(nt - 1):
    for k in range(na):
        a_, b_ = j * na + k, j * na + (k + 1) % na
        F += [[a_, a_ + na, b_ + na], [a_, b_ + na, b_]]
F = np.array(F)
if np.einsum('ij,ij->i', np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), P[F].mean(1) - [0, CY, ZM]).sum() < 0:
    F = F[:, ::-1]
UV = np.stack([np.full(len(P), .25 + .2 / 16), np.clip((TOP + .04 - P[:, 1]) / .27, 0, 1)], 1)
locken.insert(0, (P, F, UV))

teile_P = []; teile_F = []; teile_UV = []; n0 = 0
for P, F, UV in locken:
    teile_P.append(P); teile_F.append(F + n0); teile_UV.append(UV); n0 += len(P)
haar_P = np.concatenate(teile_P); haar_F = np.concatenate(teile_F); haar_UV = np.concatenate(teile_UV)
haar_N = normalen(haar_P, haar_F)
haar_W = np.zeros((len(haar_P), roh.NB)); haar_W[:, roh.BN.index('head')] = 1
lose = stufe(AY - .02, AY - .11, haar_P[:, 1])[:, None]
haar_W = haar_W * (1 - .6 * lose); haar_W[:, roh.BN.index('neck_01')] += .6 * lose[:, 0]

farben.alles(globals())

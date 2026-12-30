"""Texturen (Haut mit Schminke, Stoff, Haare) und Zusammenbau der GLB."""
import numpy as np, cv2
import roh, glb
from netz import *

def jpg(a, q=92):
    return cv2.imencode('.jpg', cv2.cvtColor(np.clip(a * 255, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR), [1, q])[1].tobytes()

def png(a):
    a = np.clip(a * 255, 0, 255).astype(np.uint8)
    a = cv2.cvtColor(a, cv2.COLOR_RGBA2BGRA if a.shape[2] == 4 else cv2.COLOR_RGB2BGR)
    return cv2.imencode('.png', a, [cv2.IMWRITE_PNG_COMPRESSION, 9])[1].tobytes()

def lies(n):
    a = cv2.imread(roh.FU + n, cv2.IMREAD_UNCHANGED)
    a = cv2.cvtColor(a, cv2.COLOR_BGRA2RGBA if a.ndim == 3 and a.shape[2] == 4 else cv2.COLOR_BGR2RGB)
    return a.astype(np.float32) / 255

def normal_aus(h, staerke):
    """Hoehe (in Metern) -> Normalenbild; staerke = Pixel je Meter"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 * staerke
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2 * staerke
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * .5 + .5

def strecke(x, y, a, b):
    ax, ay = a; bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(x - ax - dx * t, y - ay - dy * t), t

def linie(d, breite):
    return 1 - stufe(breite * .5, breite, d)

GRAU = np.array([112, 114, 117]) / 255

def stoff(g, t, S, jacke):
    karte, da = abbild(t, S, np.column_stack([t.P, normalen(t.P, t.F), t.falte]))
    P = karte[..., :3].astype(np.float64); N = karte[..., 3:6]; fal = karte[..., 6]
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    G = g['G']; ax = np.abs(x)
    meliert = (rauschen(P, 520, 1) - .5) * .22 + (rauschen(P, 1100, 2) - .5) * .16 + (rauschen(P, 28, 3) - .5) * .07 + (rauschen(P, 6, 4) - .5) * .06
    hell = np.ones((S, S)) + meliert
    # Koernung des Gewebes: feine Maschen
    h = (rauschen(P, 650, 7) - .5) * .00045 + (rauschen(P, 90, 8) - .5) * .0005
    dunkel = np.zeros((S, S)); steg = np.zeros((S, S))
    def naht(d, wo, steppen=True):
        nonlocal h, dunkel
        d = np.where(wo, d, 1.0)
        h = h - linie(d, .0022) * .0011 + linie(np.abs(d - .0042), .0016) * .0004
        dunkel = np.maximum(dunkel, linie(d, .0017) * .34)
        if steppen:
            strich = (np.sin((x * 2.1 + y * 3.3 + z * 2.7) * 1300) > -.2)
            dunkel = np.maximum(dunkel, linie(np.abs(d - .0058), .0011) * .26 * strich)
    def bund(wo, um, teil):
        nonlocal h, hell
        rippe = np.sin(um / teil * 2 * np.pi)
        h = np.where(wo, h + rippe * .00075, h)
        hell = np.where(wo, hell * (.9 + .07 * rippe), hell)
    if jacke:
        ay_, az_ = g['arm_achse'](x)
        arm = (ax > .2) & (y > g['SCH'][1] - .17)
        ang = np.arctan2(z - az_, y - ay_)
        r = np.hypot(z - az_, y - ay_)
        vorn = (z > G['spine_01'][2]) & (N[..., 2] > .1)
        um = np.arctan2(x, z - G['spine_01'][2])
        # Buendchen
        sb = (y < g['Y_SAUM'] + .052) & ~arm
        bund(sb, um * .15, .0052)
        ab = arm & (ax > g['X_BUND'] - .045)
        bund(ab, ang * .035, .0046)
        naht(np.abs(y - g['Y_SAUM'] - .055), ~arm)
        naht(np.abs(ax - g['X_BUND'] + .048), arm)
        naht(np.abs(z - G['spine_02'][2]), (ax < .2) & (np.abs(N[..., 0]) > .75) & (y < g['SCH'][1] - .09))
        naht(np.abs(ax - .178 - (y - g['SCH'][1]) * .12), (y > g['SCH'][1] - .13) & (ax < .24))
        naht(np.abs(np.abs(ang) - np.pi) * r, arm)
        naht(np.abs(z - (g['SCH'][2] - .012)), (ax < .175) & (ax > .05) & (y > g['SCH'][1]) & (N[..., 1] > .5), False)
        # Taschen: schraege Eingriffe mit Leiste
        for s in (1, -1):
            d, _ = strecke(x * s, y, (.082, g['Y_SAUM'] + .185), (.128, g['Y_SAUM'] + .085))
            d = np.where(vorn, d, 1.0)
            leiste = linie(np.abs(d), .0085)
            h += leiste * .0013
            dunkel = np.maximum(dunkel, linie(d, .0022) * .75)
            naht(np.abs(d - .0085), vorn & (d < .02), False)
        # Reissverschluss
        zz = vorn & (y > g['Y_SAUM']) & (ax < .03) & (y < g['NECK'][1] + .02)
        band = zz & (ax < .0085)
        zahn = np.sin(y / .0042 * 2 * np.pi + np.where(x > 0, 0, np.pi))
        h = np.where(band, .0006 + (zahn > 0) * .0011 * (ax < .0042), h)
        h += (zz & (ax >= .0085) & (ax < .016)) * .0009
        naht(np.abs(ax - .0162), zz, True)
    else:
        bx_, bz_ = g['bein_achse'](y)
        s = np.sign(x + 1e-9)
        ang = np.arctan2((x - s * bx_) * s, z - bz_)          # 0 vorn, +pi/2 aussen
        r = np.hypot(x - s * bx_, z - bz_)
        cb = y < g['Y_BUND'] + .04
        bund(cb, ang * .05, .0046)
        ob = y > g['Y_OBEN'] - .045
        bund(ob, np.arctan2(x, z) * .14, .0055)
        naht(np.abs(y - g['Y_BUND'] - .043), True)
        unten = y < g['SCHRITT']
        naht(np.abs(ang - np.pi / 2) * r, unten | (y < g['SCHRITT'] + .1) & (ax > .08))
        naht(np.abs(ang + np.pi / 2) * r, unten, False)
        naht(ax, (y > g['SCHRITT'] - .03) & (ax < .02))
        vorn = z > G['pelvis'][2]
        for s_ in (1, -1):
            d, _ = strecke(x * s_, y, (.105, g['Y_OBEN'] - .055), (.162, g['Y_OBEN'] - .2))
            d = np.where(vorn, d, 1.0)
            h += linie(d, .0085) * .0013
            dunkel = np.maximum(dunkel, linie(d, .0022) * .7)
            naht(np.abs(d - .0085), vorn & (d < .02), False)
    hell *= 1 + np.clip(fal * 26, -.2, .1)              # Falten: Taeler dunkler
    farbe = GRAU * np.clip(hell, .5, 1.4)[..., None] * (1 - dunkel)[..., None]
    if jacke:
        zahn = (np.sin(y / .0042 * 2 * np.pi + np.where(x > 0, 0, np.pi)) > 0) & band & (ax < .0042)
        metall = np.where(zahn[..., None], np.array([.36, .37, .39]), np.array([.16, .16, .17]))
        farbe = np.where((band & (ax < .0042))[..., None], metall, farbe)
        farbe = np.where((band & (ax >= .0042))[..., None], farbe * .78, farbe)
    farbe[~da] = GRAU
    stk = S / 2.0      # Pixel je Meter in der Textur (ungefaehr)
    stk = stk * 1.35
    return farbe, normal_aus(cv2.GaussianBlur(h.astype(np.float32), (0, 0), .7), stk)

def meliert_kachel(n=256):
    r = np.random.default_rng(3)
    a = cv2.GaussianBlur(r.random((n, n)).astype(np.float32), (0, 0), .8)
    a = (a - a.mean()) / a.std()
    b = cv2.GaussianBlur(r.random((n, n)).astype(np.float32), (0, 0), 3)
    b = (b - b.mean()) / b.std()
    return np.clip(GRAU * (1 + a * .06 + b * .03)[..., None], 0, 1)

# ============ Haut mit Schminke ============
def haut(g):
    S = 2048
    haut0 = lies('mann0_d.jpg'); haut0 = cv2.resize(haut0, (S, S))
    k = g['koerper']; W = k.W
    oben = W[:, roh.BN.index('head')] + W[:, roh.BN.index('neck_01')]
    fk = np.where((oben[k.F] > .3).all(1))[0]
    karte, da = abbild(k, S, np.column_stack([k.P, normalen(k.P, k.F)]), faces=fk)
    P = karte[..., :3].astype(np.float64); N = karte[..., 3:6]
    x, y, z = P[..., 0], P[..., 1] - g['AY'], P[..., 2] - g['AZ']
    AL, AR = g['AL'], g['AR']; ex = (AL[0] - AR[0]) / 2

    # Haut: etwas blasser und muede
    grau = haut0 @ np.array([.3, .59, .11])
    c = haut0 * .82 + grau[..., None] * .18
    poren = grau - cv2.GaussianBlur(grau.astype(np.float32), (0, 0), 3)
    vorn = stufe(-.055, -.02, z) * da
    def fleck(cx, cy, rx, ry, weich=.45):
        d = np.hypot((x - cx) / rx, (y - cy) / ry)
        return 1 - stufe(1 - weich, 1 + weich, d)
    n1 = rauschen(P, 70, 21); n2 = rauschen(P, 210, 22); n3 = rauschen(P, 620, 23)
    # Wischspuren: in eine Richtung langgezogenes Rauschen
    Q = np.stack([(x + y * .9) * 260, (y - x * .9) * 34, P[..., 2] * 90], -1)
    wisch = rauschen(Q, 1.0, 24)
    zerr = np.stack([rauschen(P, 130, 31) - .5, rauschen(P, 130, 32) - .5], -1) * .0065
    xr, yr = x + zerr[..., 0], y + zerr[..., 1]

    def male(maske, farbe, deck, abrieb=.5):
        nonlocal c, matt
        korn = np.clip(1 - abrieb * (stufe(.45, .8, n1) * .75 + stufe(.55, .85, n2) * .5 + stufe(.6, .9, wisch) * .5), 0, 1)
        a = np.clip(maske * deck * korn * (.86 + .28 * n3) + poren * 1.6 * maske, 0, .96) * vorn
        f = np.array(farbe) / 255
        # Farbe liegt auf der Haut: deren Poren bleiben sichtbar
        c = c * (1 - a[..., None]) + np.clip(f + poren[..., None] * .9, 0, 1) * a[..., None]
        matt = np.maximum(matt, a)
    matt = np.zeros((S, S))

    # 1. weisse Clown-Grundierung: deckt das Gesicht, am Rand ausgefranst und abgerieben
    xa, ya = xr + (n2 - .5) * .006, yr + (n1 - .5) * .008
    d_o = np.hypot(xa / .068, (ya + .022) / np.where(ya > -.022, .098, .100))
    oval = 1 - stufe(.90, 1.06, d_o)
    kahl = fleck(.022, .066, .030, .016, .8) * .45 + fleck(-.040, -.070, .016, .022, .8) * .55 + fleck(.0, -.036, .010, .012, .8) * .35
    male(np.clip(oval - kahl, 0, 1), (208, 203, 194), .93, .40)
    # 2. schwarze, verwaschene Ringe um die Augen wie tiefe Augenringe: weich auslaufend, unten schwer
    RY = -.0045
    for sx, gr in ((-1, 1.0), (1, 1.07)):
        mx = sx * (ex + .001)
        xw, yw = x + zerr[..., 0] * 1.4, y + zerr[..., 1] * 1.4
        def weich(ox, oy, rx, ry, kante):
            return 1 - stufe(1 - kante, 1 + kante, np.hypot((xw - ox) / rx, (yw - oy) / ry))
        male(weich(mx, RY, .0245 * gr, .0180 * gr, .60) * (.75 + .5 * n1), (38, 34, 36), .72, .45)
        male(weich(mx + sx * .002, -.0165 * gr, .019 * gr, .0100 * gr, .95), (44, 36, 40), .62, .65)
        male(weich(mx, -.001, .0170, .0100, .55), (17, 14, 16), .9, .22)
    # an einer Stelle nach unten verwaschen
    d, t_ = strecke(xr, yr, (ex + .008, -.018), (ex + .012, -.036))
    male((1 - stufe(.0012, .0065, d)) * (1 - .8 * t_), (40, 34, 37), .5, .75)
    # 3. roter Clown-Mund: groesser als die Lippen gemalt, Ecken haengen - ernst, kein Grinsen
    MY = -.069
    u_ = np.clip(np.abs(xr) / .039, 0, 1)
    mitte_ = MY - .010 * u_ ** 2.2
    halb = .0122 * (1 - u_ ** 2) ** .5 + .0012
    mund = (1 - stufe(-.0018, .0032, np.abs(yr - mitte_) - halb)) * (1 - stufe(.035, .043, np.abs(xr)))
    male(mund, (128, 32, 32), .93, .40)
    for sx in (-1, 1):
        d, t_ = strecke(xr, yr, (sx * .030, MY - .006), (sx * .041, MY - .019))
        male((1 - stufe(.0015, .0060, d)) * (1 - .6 * t_), (112, 30, 32), .7, .7)
    spalt = (1 - stufe(.0006, .0024, np.abs(yr - (MY - .008 * u_ ** 2.2)))) * (np.abs(x) < .032)
    male(spalt, (46, 16, 20), .75, .3)
    # muede Schatten unter den Augen
    for sx in (-1, 1):
        u = fleck(sx * ex, -.015, .017, .006, 1.0) * vorn * .28
        c = c * (1 - u[..., None] * np.array([.5, .65, .6]))
    # Kopfhaut unter den Haaren dunkelbraun
    haar = stufe(-.008, .012, g['haaransatz'](P.reshape(-1, 3)).reshape(S, S) + (n2 - .5) * .012) * da
    haar *= 1 - (np.abs(x) > .07) * (np.abs(y + .015) < .033) * (np.abs(P[..., 2] - g['zc']) < .03)
    c = c * (1 - haar[..., None] * .9) + np.array([70, 48, 33]) / 255 * (.8 + .4 * n3[..., None]) * haar[..., None] * .9

    rau = lies('mann0_r.jpg')
    rau = cv2.resize(rau, (S, S)); rau = rau[..., 0] if rau.ndim == 3 else rau
    rau = np.clip(.74 + (rau - rau.mean()) * .4, .6, .86)
    rau = rau * (1 - matt) + (.82 + (n3 - .5) * .2) * matt
    rau = np.maximum(rau, haar * .8)
    orm = np.stack([np.ones_like(rau), rau, np.zeros_like(rau)], -1)
    nm = cv2.resize(lies('mann0_n.jpg'), (S, S))
    return c, nm, cv2.resize(orm.astype(np.float32), (1024, 1024))

# ============ Haar-Bild ============
def haarbild():
    """vier Straehnen-Muster nebeneinander, deckend: feine Laengsstreifen in Brauntoenen"""
    W, H = 256, 256
    r = np.random.default_rng(11)
    f = np.zeros((H, W, 3), np.float32) + np.array([.155, .102, .067], np.float32)
    y = np.arange(H)
    for x0 in range(W):
        for _ in range(2):
            ton = np.array([.20, .132, .086]) * r.uniform(.55, 1.45)
            if r.random() < .06:
                ton = np.array([.32, .23, .15])
            a = np.clip(.5 + .7 * np.sin(y / H * r.uniform(2, 9) + r.random() * 6.3), 0, 1)[:, None]
            f[:, x0] = f[:, x0] * (1 - a) + ton * a
    glanz = 1 + .22 * np.exp(-((y / H - .34) / .17) ** 2) - .25 * np.exp(-(y / H / .12) ** 2)
    return np.clip(f * glanz[:, None, None], 0, 1)

def alles(g):
    o = glb.Glb(); o.vorbereiten()
    k = g['koerper']
    def mit_uv(P, W, F, UV3):
        """Ecken mit verschiedener UV trennen; Normalen ueber die Naht glatt."""
        N = normalen(P, F)
        key = np.concatenate([F.reshape(-1, 1), np.round(UV3.reshape(-1, 2) * 1e5)], 1)
        u, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        vi = F.reshape(-1)[first]
        uv = UV3.reshape(-1, 2)[first].copy(); uv[:, 1] = 1 - uv[:, 1]
        return P[vi], N[vi], uv, W[vi], inv.reshape(-1, 3)
    def einfach(P, F, W=None, UV=None):
        W = g['gewicht_von'](P) if W is None else W
        UV = np.zeros((len(P), 2)) if UV is None else UV
        return P, normalen(P, F), UV, W, F
    def fest(P, F, knochen):
        W = np.zeros((len(P), roh.NB)); W[:, roh.BN.index(knochen)] = 1
        return einfach(P, F, W)

    print('Haut ...')
    c, nm, orm = haut(g)
    m_haut = o.material('haut', rau=1.0, metall=1.0, bild=o.bild(jpg(c), 'image/jpeg'), normal=o.bild(jpg(nm, 94), 'image/jpeg'), orm=o.bild(jpg(orm), 'image/jpeg'))
    o.mats[m_haut]['pbrMetallicRoughness']['metallicFactor'] = 0.0
    o.netz('Haut', [mit_uv(k.P, k.W, g['haut_F'], g['haut_UV']) + (m_haut,)])

    def augteil(name, tup, mat):
        P, W, uv, F = tup
        uv = uv.copy(); uv[:, 1] = 1 - uv[:, 1]
        o.netz(name, [(P, normalen(P, F), uv, W, F, mat)])
    auge = lies('eye2.png')
    augteil('Augen', g['augen'], o.material('auge', farbe=(.6, .66, .66), rau=.22, bild=o.bild(png(auge[..., :3]), 'image/png')))
    for n, datei, ton in (('Brauen', 'brow4.png', (.17, .11, .07)), ('Wimpern', 'lash.png', (.05, .035, .03))):
        b = lies(datei)
        al = b[..., 3] if b.shape[2] == 4 else b.mean(-1)
        t = np.dstack([np.ones(al.shape + (3,)) * ton, np.clip(al * (.8 if n == 'Brauen' else 1.3), 0, 1)])
        augteil(n, g['teil_px']('brow4' if n == 'Brauen' else 'lash'), o.material(n.lower(), rau=.8, bild=o.bild(png(t), 'image/png'), maske=True, doppelt=True))

    print('Stoff ...')
    for name, t, S, ist_jacke in (('Jacke', g['jacke'], 2048, True), ('Hose', g['hose'], 1536, False)):
        farbe, n = stoff(g, t, S, ist_jacke)
        mat = o.material(name.lower(), rau=.93, bild=o.bild(jpg(farbe, 90), 'image/jpeg'), normal=o.bild(jpg(n, 92), 'image/jpeg'), doppelt=True)
        o.netz(name, [mit_uv(t.P, t.W, t.F, t.UV) + (mat,)])
    kachel = o.bild(jpg(meliert_kachel()), 'image/jpeg')
    m_kr = o.material('kragen', rau=.93, bild=kachel, doppelt=True)
    m_rand = o.material('einfassung', farbe=(.62, .62, .63), rau=.9, bild=kachel, doppelt=True)
    m_naht = o.material('steppnaht', farbe=(.07, .072, .075), rau=.8, doppelt=True)
    m_zip = o.material('zipper', farbe=(.09, .092, .1), rau=.35, metall=.85)
    # Reissverschluss: Schieber oben am Kragen
    oben = g['kragen_P'].reshape(7, -1, 3)[2, 0]          # Schieber vorne oben am Kragen
    zf = oben[2] + .0045; zy = oben[1] - .004
    def quader(c_, gr):
        ecken = np.array([[sx, sy, sz] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]) * np.array(gr) / 2 + c_
        P = []; F = []
        for q in ([0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]):
            a = len(P); P += list(ecken[q]); F += [[a, a + 1, a + 2], [a, a + 2, a + 3]]
        return np.array(P), np.array(F)
    zp1 = quader((0, zy, zf), (.011, .012, .006)); zp2 = quader((0, zy - .016, zf + .001), (.006, .020, .003))
    wo = g['nur_oben'](zp1[0])
    uvk = g['kragen_UV']
    o.netz('Kragen', [einfach(g['kragen_P'], g['kragen_F'], g['nur_oben'](g['kragen_P']), uvk) + (m_kr,)])
    kP = g['kragen_P'].reshape(7, -1, 3)          # Reissverschluss laeuft den Kragen hinauf
    mitte_ = [kP[i, 0] for i in range(4)]
    zier = []
    for p, q in zip(mitte_[:-1], mitte_[1:]):
        a_, b_ = p + [0, 0, .0022], q + [0, 0, .0022]
        P_ = np.array([a_ + [-.0024, 0, 0], a_ + [.0024, 0, 0], b_ + [.0024, 0, 0], b_ + [-.0024, 0, 0]])
        F_ = np.array([[0, 1, 2], [0, 2, 3]])
        zier.append(einfach(P_, F_, g['nur_oben'](P_)) + (m_naht,))
    o.netz('Zip', [einfach(*zp1, W=wo) + (m_zip,), einfach(*zp2, W=wo) + (m_zip,)] + zier)

    m_met = o.material('dunkelmetall', farbe=(.085, .09, .098), rau=.36, metall=.9)
    m_klappe = o.material('klappe', farbe=(.14, .147, .158), rau=.45, metall=.85)
    rimUV = np.column_stack([g['rim_P'][:, 0] / .12, g['rim_P'][:, 1] / .12])
    teile_ = [fest(g['MP'], g['MF'], 'spine_03') + (m_met,), fest(g['BoP'], g['BoF'], 'spine_03') + (m_met,)]
    teile_ += [fest(P_, F_, 'spine_03') + (m_klappe,) for P_, F_ in g['schrauben'] + g['klappen']]
    o.netz('Geraet', teile_)
    W3 = np.tile(np.eye(roh.NB)[roh.BN.index('spine_03')], (len(g['rim_P']), 1))
    W4 = np.tile(np.eye(roh.NB)[roh.BN.index('spine_03')], (len(g['naht_P']), 1))
    o.netz('Einfassung', [einfach(g['rim_P'], g['rim_F'], W3, rimUV) + (m_rand,), einfach(g['naht_P'], g['naht_F'], W4) + (m_naht,)])

    print('Schuhe ...')
    m_ob = o.material('schuh', farbe=(.012, .0125, .0135), rau=.9, metall=.6, doppelt=True)
    m_so = o.material('sohle', farbe=(.007, .007, .0075), rau=.95, metall=.6, doppelt=True)
    m_sn = o.material('senkel', farbe=(.008, .008, .009), rau=.9, metall=.6, doppelt=True)
    flaechen = []
    for s in (1, -1):
        OP, OF, SP, SF, BP, BF = g['schuh'](s)
        for P_, F_, mm in ((OP, OF, m_ob), (SP, SF, m_so), (BP, BF, m_sn)):
            flaechen.append(einfach(P_, F_) + (mm,))
    for mm in (m_ob, m_so, m_sn):
        o.mats[mm]['extensions'] = {'KHR_materials_specular': {'specularFactor': .25}}
    o.netz('Schuhe', flaechen)

    m_haar = o.material('haar', rau=.72, metall=.45, bild=o.bild(jpg(haarbild()), 'image/jpeg'))
    o.netz('Haare', [(g['haar_P'], g['haar_N'], g['haar_UV'], g['haar_W'], g['haar_F'], m_haar)])
    ziel = roh.SPIEL + '/modelle/figuren/ich.glb'
    o.schreibe(ziel, g['Jn'])
    import os
    tri = sum(o.acc[p['indices']]['count'] // 3 for m in o.meshes for p in m['primitives'])
    print('fertig', os.path.getsize(ziel) // 1024, 'KB', tri, 'Dreiecke')
    for m in o.meshes:
        print(' ', m['name'], sum(o.acc[p['indices']]['count'] // 3 for p in m['primitives']))

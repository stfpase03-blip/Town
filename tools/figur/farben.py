"""Gesicht mit Schminke, Haar-Farbe und Zusammenbau von kopf.glb."""
import numpy as np, cv2
import roh, glb
from netz import *

def jpg(a, q=92):
    return cv2.imencode('.jpg', cv2.cvtColor(np.clip(a * 255, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR), [1, q])[1].tobytes()

def strecke(x, y, a, b):
    ax, ay = a; bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(x - ax - dx * t, y - ay - dy * t), t

def spielbild(n):
    a = cv2.imread(roh.SPIEL + '/modelle/figuren/' + n)
    return cv2.cvtColor(a, cv2.COLOR_BGR2RGB).astype(np.float32) / 255

# ============ Haut mit Schminke ============
def haut(g):
    S = 2048
    haut0 = cv2.resize(spielbild('mann_2.jpg'), (S, S), interpolation=cv2.INTER_CUBIC)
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
        korn = np.clip(1 - .3 * abrieb * (stufe(.45, .8, n1) * .75 + stufe(.55, .85, n2) * .5 + stufe(.6, .9, wisch) * .5), 0, 1)
        a = np.clip(maske * deck * korn * (.95 + .1 * n3) + poren * .4 * maske, 0, .96) * vorn
        f = np.array(farbe) / 255
        # Farbe liegt auf der Haut: deren Poren bleiben sichtbar
        c = c * (1 - a[..., None]) + np.clip(f + poren[..., None] * .35, 0, 1) * a[..., None]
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

    return c

# ============ Haar-Bild ============
def haarbild():
    """gemalt wie auf seinem Vorbild: 16 Straehnen-Toene nebeneinander (quer: Mitte hell, Rand dunkel),
    von oben nach unten ein heller Schimmer oben und in der Mitte"""
    W, H = 1024, 512
    u, v = np.meshgrid(np.arange(W) / W * 16, np.arange(H) / H)
    n = np.floor(u); q = u - n                       # q: 0 aussen Mitte, 1 Innenseite
    ton = .90 + .20 * ((n * 7) % 16) / 15
    hell = ton * (1.10 - .48 * stufe(.12, .75, q))
    hell *= 1 + .07 * np.sin(q * 38 + n * 2 + 3 * np.sin(v * 7 + n))
    hell *= 1 + .34 * np.exp(-((v - .17 - .02 * np.sin(n * 2)) / .06) ** 2) + .18 * np.exp(-((v - .55 - .04 * np.sin(n * 3)) / .07) ** 2)
    hell *= 1 - .20 * stufe(.78, 1.0, v)
    return np.clip(np.array([.300, .185, .105]) * hell[..., None], 0, 1)

def alles(g):
    o = glb.Glb(); o.vorbereiten()
    ziel = roh.SPIEL + '/modelle/figuren/'
    open(ziel + 'kopf_haut.jpg', 'wb').write(jpg(haut(g)))

    def fest(P, F, mat):
        W = np.zeros((len(P), roh.NB)); W[:, roh.BN.index('spine_03')] = 1
        return P, normalen(P, F), np.zeros((len(P), 2)), W, F, mat
    m_met = o.material('dunkelmetall', farbe=(.085, .09, .098), rau=.36, metall=.9)
    m_klappe = o.material('klappe', farbe=(.14, .147, .158), rau=.45, metall=.85)
    teile_ = [fest(g['MP'], g['MF'], m_met), fest(g['BoP'], g['BoF'], m_met)]
    teile_ += [fest(P_, F_, m_klappe) for P_, F_ in g['schrauben'] + g['klappen']]
    o.netz('Geraet', teile_)
    m_rand = o.material('einfassung', farbe=(.085, .008, .016), rau=.9, doppelt=True)
    m_naht = o.material('steppnaht', farbe=(.02, .002, .005), rau=.8, doppelt=True)
    o.netz('Einfassung', [fest(g['rim_P'], g['rim_F'], m_rand), fest(g['naht_P'], g['naht_F'], m_naht)])
    # weisse Turnschuhe
    m_ob = o.material('schuh', farbe=(.80, .79, .76), rau=.8, doppelt=True)
    m_so = o.material('sohle', farbe=(.62, .60, .56), rau=.9, doppelt=True)
    m_sn = o.material('senkel', farbe=(.36, .36, .37), rau=.9, doppelt=True)
    flaechen = []
    for s_ in (1, -1):
        OP, OF, SP, SF, BP, BF = g['schuh'](s_)
        for P_, F_, mm in ((OP, OF, m_ob), (SP, SF, m_so), (BP, BF, m_sn)):
            flaechen.append((P_, normalen(P_, F_), np.zeros((len(P_), 2)), g['gewicht_von'](P_), F_, mm))
    o.netz('Schuhe', flaechen)

    m_haar = o.material('haar', rau=.8, bild=o.bild(jpg(haarbild(), 94), 'image/jpeg'), doppelt=True)
    o.netz('Haare', [(g['haar_P'], g['haar_N'], g['haar_UV'], g['haar_W'], g['haar_F'], m_haar)])
    o.schreibe(ziel + 'kopf.glb', g['Jn'])
    print('fertig')

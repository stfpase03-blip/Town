"""Farben und Zusammenbau von kopf.glb (Kopf, Turnschuhe, Geraet)."""
import numpy as np, cv2
import roh, glb
from netz import *

def jpg(a, q=92):
    return cv2.imencode('.jpg', cv2.cvtColor(np.clip(a * 255, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR), [1, q])[1].tobytes()

def alles(g):
    o = glb.Glb(); o.vorbereiten()
    ziel = roh.SPIEL + '/modelle/figuren/'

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

    P_, N_, UV_, W_, F_, bild = g['kopf_teil']
    m_kopf = o.material('kopf', rau=.85, bild=o.bild(jpg(bild / 255., 94), 'image/jpeg'))
    o.netz('Kopf', [(P_, N_, UV_, W_, F_, m_kopf)], uv2=g['schwung'])
    o.schreibe(ziel + 'kopf.glb', g['Jn'])
    print('fertig')

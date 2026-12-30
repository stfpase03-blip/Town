"""Sein eigenes Kopfmodell (kopf_original.glb; Schminke bearbeitet mit schminke.js -> kopf_schminke.glb):
mehr Tiefe, Nase/Wangen/Kinn vor, weiche Normalen, Drehpunkt am Halsansatz, auf den Koerper gesetzt."""
import json, struct, os
import numpy as np, cv2
from scipy.spatial import cKDTree
import roh
from netz import *

HIER = os.path.dirname(os.path.abspath(__file__))
TIEFE = 1.28                    # Faktor von vorne nach hinten
HALS_Y = -.185                  # Halsansatz im Modell: hier liegt der Drehpunkt

def lade(pfad):
    b = open(pfad, 'rb').read(); L = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + L]); B = b[28 + L:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
        t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
        return np.frombuffer(B, t, a['count'] * n, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n)
    p = j['meshes'][0]['primitives'][0]; v = j['bufferViews'][j['images'][0]['bufferView']]
    bild = cv2.imdecode(np.frombuffer(B[v['byteOffset']:v['byteOffset'] + v['byteLength']], np.uint8), 1)[..., ::-1]
    return acc(p['attributes']['POSITION']).astype(float), acc(p['attributes']['TEXCOORD_0']).astype(float), acc(p['indices']).reshape(-1, 3).astype(int), bild

def glatt_n(P, F):
    """Weiche Normalen, auch ueber die Naehte der Textur (dort liegen Punkte doppelt)."""
    _, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True); inv = inv.reshape(-1)
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    S = np.zeros((inv.max() + 1, 3))
    for k in range(3):
        np.add.at(S, inv[F[:, k]], n)
    S /= np.linalg.norm(S, axis=1, keepdims=True) + 1e-12
    return S[inv]

def forme(P, N):
    """Tiefe strecken und das Gesicht nach vorne woelben."""
    P = P.copy(); x, y = P[:, 0].copy(), P[:, 1].copy()
    f = 1.10 + (TIEFE - 1.10) * stufe(-.20, -.09, y)            # Hals und Kragen weniger als der Kopf
    vorn = stufe(.05, .11, P[:, 2]) * stufe(-.1, .35, N[:, 2])  # nur Gesicht
    P[:, 2] = (P[:, 2] + .03) * f - .03
    def beule(cx, cy, rx, ry, h):
        P[:, 2] += h * vorn * np.exp(-((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)
    beule(.004, .035, .016, .040, .008)                         # Nasenruecken
    for s in (1, -1):
        beule(.004 + s * .062, .012, .026, .022, .009)          # Wangenknochen
    beule(.004, -.100, .036, .022, .012)                        # Kinn
    return P

def schreibe(pfad, P, N, UV, F, bild):
    """Der Kopf allein als GLB, Drehpunkt (0,0,0) am Halsansatz."""
    png = cv2.imencode('.png', bild[..., ::-1])[1].tobytes()
    teile = [P.astype('<f4').tobytes(), N.astype('<f4').tobytes(), UV.astype('<f4').tobytes(), F.astype('<u4').tobytes(), png]
    bv = []; o = 0; blob = b''
    for t in teile:
        bv.append({'buffer': 0, 'byteOffset': o, 'byteLength': len(t)}); t += b'\0' * (-len(t) % 4); blob += t; o += len(t)
    j = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'Kopf', 'mesh': 0}],
         'meshes': [{'name': 'Kopf', 'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2}, 'indices': 3, 'material': 0}]}],
         'materials': [{'name': 'kopf', 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0, 'roughnessFactor': .85}}],
         'textures': [{'source': 0}], 'images': [{'bufferView': 4, 'mimeType': 'image/png'}], 'bufferViews': bv, 'buffers': [{'byteLength': o}],
         'accessors': [{'bufferView': 0, 'componentType': 5126, 'count': len(P), 'type': 'VEC3', 'min': P.astype('<f4').min(0).tolist(), 'max': P.astype('<f4').max(0).tolist()},
                       {'bufferView': 1, 'componentType': 5126, 'count': len(P), 'type': 'VEC3'}, {'bufferView': 2, 'componentType': 5126, 'count': len(P), 'type': 'VEC2'},
                       {'bufferView': 3, 'componentType': 5125, 'count': F.size, 'type': 'SCALAR'}]}
    J = json.dumps(j).encode(); J += b' ' * (-len(J) % 4)
    open(pfad, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(J) + o) + struct.pack('<I4s', len(J), b'JSON') + J + struct.pack('<I4s', o, b'BIN\0') + blob)

HAUTTON = np.array([0xda, 0xb6, 0xcc]) / 255      # derselbe Wert steht in figuren/ich.gd
GROSS = .645                    # passend zu Augen und Kinn der Spielfigur
def baue(g, allein=None):
    P, UV, F, bild = lade(HIER + '/kopf_schminke.glb')
    P = forme(P, glatt_n(P, F)); P[:, 1] -= HALS_Y; P[:, 2] += .02; P[:, 0] -= .003
    if allein:
        schreibe(allein, P, glatt_n(P, F), UV, F, bild)
    # Hemdkragen des Modells weg: das T-Shirt hat die Figur schon
    H, B = bild.shape[:2]; w = cv2.GaussianBlur(bild, (0, 0), 2).astype(int)
    c = w[np.clip((UV[:, 1] * H).astype(int), 0, H - 1), np.clip((UV[:, 0] * B).astype(int), 0, B - 1)]
    haut = (P[:, 1] < .10) & (c[:, 0] > 90) & (c[:, 0] - c[:, 2] > 25)
    ist_haar = (c[:, 0] < 95) & (c[:, 0] - c[:, 2] > 7) & ((P[:, 2] < .0) | (P[:, 1] > .06))
    hemd = (P[:, 1] < .06) & ~haut & ~ist_haar
    F = F[~hemd[F].any(1)]
    # auf den Koerper setzen
    Q = P * GROSS; Q[:, 1] += 1.655 + HALS_Y * GROSS; Q[:, 2] -= .048
    W = np.zeros((len(Q), roh.NB)); W[:, roh.BN.index('head')] = 1
    lose = stufe(1.63, 1.55, Q[:, 1]) * .5
    W *= (1 - lose)[:, None]; W[:, roh.BN.index('neck_01')] += lose
    # Hals: unten genau auf den Koerper legen, damit kein Spalt bleibt
    fein = np.concatenate([g['koerper'].P[g['F']].mean(1), g['koerper'].P, (g['koerper'].P[g['F']] + np.roll(g['koerper'].P[g['F']], 1, 1)).reshape(-1, 3) / 2])
    fN = np.concatenate([g['KN'][g['F']].mean(1), g['KN'], (g['KN'][g['F']] + np.roll(g['KN'][g['F']], 1, 1)).reshape(-1, 3) / 2])
    d, i = cKDTree(fein).query(Q, k=6); k = 1 / (d + .002); k /= k.sum(1, keepdims=True)
    q = (fein[i] * k[..., None]).sum(1); n = (fN[i] * k[..., None]).sum(1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    an = stufe(1.605, 1.555, Q[:, 1]) * haut
    # der Rand taucht unter die Koerperhaut, so entsteht eine glatte Linie
    ziel = q + n * (.0025 - .0085 * stufe(1.566, 1.546, Q[:, 1]))[:, None]
    Q = Q * (1 - an[:, None]) + ziel * an[:, None]
    F = F[~(~ist_haar & (Q[:, 1] < 1.535))[F].all(1)]          # was tief unter der Haut steckt, weg
    W = np.where(haut[:, None], W * (1 - an[:, None]) + g['gewicht_von'](Q) * an[:, None], W)
    # Haare schwingen im Spiel (shader/haar.gdshader): 0 am Haaransatz und an der Haut, 1 an lockeren Stellen
    fest_ = cKDTree(Q[~ist_haar & (P[:, 1] > .02)]).query(Q)[0]
    schwung = np.where(ist_haar, stufe(.004, .055, fest_), 0) * (.45 + .55 * stufe(1.80, 1.66, Q[:, 1]))
    g['schwung'] = np.column_stack([schwung, schwung * 0])
    print('Hals', haut.sum(), 'tiefster', Q[haut][:, 1].min().round(3), 'Hautfarbe', np.median(c[haut & (P[:, 1] < .04)], 0))
    # Haut am Halsrand geht in die Farbe des Koerpers ueber
    kt = cv2.imread(roh.SPIEL + '/modelle/figuren/mann_2.jpg')[..., ::-1].astype(float)
    ecke = g['UVF'].reshape(-1, 2); kx = kt[np.clip(((1 - ecke[:, 1]) * kt.shape[0]).astype(int), 0, kt.shape[0] - 1), np.clip((ecke[:, 0] * kt.shape[1]).astype(int), 0, kt.shape[1] - 1)]
    kf = np.zeros((len(g['koerper'].P), 3)); z = np.zeros(len(kf)); np.add.at(kf, g['F'].reshape(-1), kx); np.add.at(z, g['F'].reshape(-1), 1); kf /= np.maximum(z, 1)[:, None]
    nah = cKDTree(g['koerper'].P).query(Q, k=8)[1]
    farbe = kf[nah].mean(1) * HAUTTON
    misch = stufe(1.615, 1.560, Q[:, 1]) * haut
    uv1 = UV.copy(); uv1[:, 1] = 1 - uv1[:, 1]
    karte, da = abbild(Teil(Q, W, F, uv1[F]), H, np.column_stack([farbe, misch]), faces=np.where(haut[F].all(1))[0])
    m = (karte[..., 3] * da)[..., None]
    t = bild.astype(float); t = t * (1 - m) + karte[..., :3] * m
    # dunkle Haare in Braun aufhellen (im Spiel wirken sie sonst schwarz); Schminke ist kuehl, die bleibt
    warm = stufe(3, 9, cv2.GaussianBlur((t[..., 0] - t[..., 2]).astype(np.float32), (0, 0), 1.5)) * stufe(95, 60, t[..., 0])
    warm = cv2.GaussianBlur(warm.astype(np.float32), (0, 0), 1.2)[..., None]
    t += warm * (np.array([40, 23, 10]) * (1 - np.clip(t[..., :1] / 110, 0, 1)))
    return Q, glatt_n(Q, F), UV, W, F, np.clip(t, 0, 255).astype(np.uint8)

"""Rohdaten: MakeHuman-Koerper (CC0, aus Fighting-Underground) auf das Spiel-Skelett bringen."""
import json, base64, struct, os
import numpy as np

FU = os.environ.get('FU', '/home/user/stfpase03-blip/fighting-underground') + '/a/'
HIER = os.path.dirname(os.path.abspath(__file__))
SPIEL = os.path.dirname(os.path.dirname(HIER))

def pack(n):
    j = json.load(open(FU + n + '.daten.json'))
    b = base64.b64decode(j['daten']); I = j['info']
    def A(k):
        o, l, t = I['a'][k]
        return np.frombuffer(b, t, l, o).copy()
    return I, A

I, A = pack('mensch')
BN = I['bones']; PAR = I['par']; NB = len(BN)

def punkte(muskel=.36, gewicht=.36, groesse=.5, gesicht=(('face.m3', .55), ('mo.blink', .3))):
    v = A('v0').astype(np.float64)
    def add(n, w):
        if abs(w) < 1e-4 or n not in I['tg']:
            return
        t = I['tg'][n]; s = t['s'] * w
        if t['sp']:
            ix = A(f'tg.{n}.i').astype(int); d = A(f'tg.{n}.d').reshape(-1, 3)
            v.reshape(-1, 3)[ix] += d * s
        else:
            d = A('tg.' + n); v[:len(d)] += d * s
    two = lambda x: [1 - 2 * x, 2 * x, 0] if x < .5 else [0, 2 - 2 * x, 2 * x - 1]
    for i, a in enumerate(two(muskel)):
        for k, b in enumerate(two(gewicht)):
            add(f'm.g{i}{k}', a * b)
    add('m.caucasian', 1)
    add('m.hi' if groesse > .5 else 'm.lo', abs(groesse - .5) * 2)
    for n, w in gesicht:
        add(n, w)
    return v.reshape(-1, 3)

def gelenke(v):
    ri = A('rig.i').astype(int); R = I['rig']
    return np.array([v[ri[R[b * 2]:R[b * 2 + 1]]].mean(0) for b in range(NB)])

# ---------------- Skelett aus dem Spiel ----------------
def lies_glb(p):
    d = open(p, 'rb').read()
    L = struct.unpack('<I', d[12:16])[0]
    return json.loads(d[20:20 + L]), d[28 + L:]

GJ, GB = lies_glb(SPIEL + '/modelle/figuren/mann.glb')

def acc(j, B, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    T = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride')
    if st and st != n * T().itemsize:
        return np.array([np.frombuffer(B, T, n, o + k * st) for k in range(a['count'])])
    return np.frombuffer(B, T, a['count'] * n, o).reshape(a['count'], n).copy()

def qmat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y*y + z*z), 2 * (x*y - z*w), 2 * (x*z + y*w)],
                     [2 * (x*y + z*w), 1 - 2 * (x*x + z*z), 2 * (y*z - x*w)],
                     [2 * (x*z - y*w), 2 * (y*z + x*w), 1 - 2 * (x*x + y*y)]])

ELTERN = {}
for i, n in enumerate(GJ['nodes']):
    for c in n.get('children', []):
        ELTERN[c] = i
KNOTEN = {n.get('name'): i for i, n in enumerate(GJ['nodes'])}
KNOTEN['head'] = KNOTEN['Head']
_g = {}
def welt(i):
    if i not in _g:
        n = GJ['nodes'][i]
        M = np.eye(4)
        M[:3, :3] = qmat(n.get('rotation', [0, 0, 0, 1])) * np.array(n.get('scale', [1, 1, 1]))
        M[:3, 3] = n.get('translation', [0, 0, 0])
        _g[i] = welt(ELTERN[i]) @ M if i in ELTERN else M
    return _g[i]

def drehung(a, b):
    """kuerzeste Drehung von Richtung a nach b"""
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b)
    v = np.cross(a, b); c = a @ b
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)

def umstellen(v, J):
    """MakeHuman (A-Haltung) in die Ruhehaltung des Spiel-Skeletts drehen.
    Gibt neue Punkte-Funktion und neue Gelenke zurueck."""
    Q = np.array([welt(KNOTEN[b])[:3, 3] for b in BN])
    R = [np.eye(3)] * NB
    ziel = {'upperarm': 'lowerarm', 'lowerarm': 'hand', 'hand': 'middle_01', 'thigh': 'calf', 'calf': 'foot'}
    for i, b in enumerate(BN):
        s = b[-2:]
        stamm = b[:-2]
        if stamm in ziel:
            k = BN.index(ziel[stamm] + s)
            R[i] = drehung(J[k] - J[i], Q[k] - Q[i])
        elif stamm.startswith(('thumb', 'index', 'middle', 'ring', 'pinky')):
            R[i] = R[BN.index('hand' + s)]
    Jn = J.copy()
    for i, p in enumerate(PAR):
        if p >= 0:
            Jn[i] = Jn[p] + R[p] @ (J[i] - J[p])
    def stell(P, W):
        aus = np.zeros_like(P)
        for i in range(NB):
            w = W[:, i]
            m = w > 0
            if m.any():
                aus[m] += w[m, None] * ((P[m] - J[i]) @ R[i].T + Jn[i])
        return aus / W.sum(1)[:, None]
    return stell, Jn

def dicht(ji, jw):
    W = np.zeros((len(ji), NB))
    for k in range(4):
        np.add.at(W, (np.arange(len(ji)), ji[:, k]), jw[:, k])
    return W / W.sum(1)[:, None]

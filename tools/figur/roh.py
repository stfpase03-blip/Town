"""Das Skelett der Spielfigur (modelle/figuren/mann.glb): Knochen, Gelenkorte, Netze lesen."""
import json, struct, os
import numpy as np

HIER = os.path.dirname(os.path.abspath(__file__))
SPIEL = os.path.dirname(os.path.dirname(HIER))

BN = ['pelvis', 'spine_01', 'spine_02', 'spine_03', 'neck_01', 'head', 'clavicle_l', 'upperarm_l', 'lowerarm_l', 'hand_l', 'thigh_l', 'calf_l', 'foot_l', 'ball_l', 'clavicle_r', 'upperarm_r', 'lowerarm_r', 'hand_r', 'thigh_r', 'calf_r', 'foot_r', 'ball_r', 'thumb_01_l', 'thumb_02_l', 'thumb_03_l', 'index_01_l', 'index_02_l', 'index_03_l', 'middle_01_l', 'middle_02_l', 'middle_03_l', 'ring_01_l', 'ring_02_l', 'ring_03_l', 'pinky_01_l', 'pinky_02_l', 'pinky_03_l', 'thumb_01_r', 'thumb_02_r', 'thumb_03_r', 'index_01_r', 'index_02_r', 'index_03_r', 'middle_01_r', 'middle_02_r', 'middle_03_r', 'ring_01_r', 'ring_02_r', 'ring_03_r', 'pinky_01_r', 'pinky_02_r', 'pinky_03_r']
NB = len(BN)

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

def dicht(ji, jw):
    W = np.zeros((len(ji), NB))
    for k in range(4):
        np.add.at(W, (np.arange(len(ji)), ji[:, k]), jw[:, k])
    return W / W.sum(1)[:, None]

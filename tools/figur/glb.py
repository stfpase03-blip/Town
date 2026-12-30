"""Schreibt die GLB: Skelett und Bewegungen aus mann.glb, neue Netze und Texturen."""
import json, struct, copy
import numpy as np
import roh

class Glb:
    def __init__(s):
        s.B = bytearray(); s.acc = []; s.views = []; s.meshes = []; s.mats = []; s.images = []; s.tex = []

    def view(s, data, target=None):
        while len(s.B) % 4:
            s.B.append(0)
        v = {'buffer': 0, 'byteOffset': len(s.B), 'byteLength': len(data)}
        if target:
            v['target'] = target
        s.B += data; s.views.append(v)
        return len(s.views) - 1

    def a(s, arr, typ, target=None, minmax=False):
        arr = np.ascontiguousarray(arr)
        ct = {np.float32: 5126, np.uint16: 5123, np.uint8: 5121, np.uint32: 5125}[arr.dtype.type]
        o = {'bufferView': s.view(arr.tobytes(), target), 'componentType': ct, 'count': len(arr), 'type': typ}
        if minmax:
            x = arr.reshape(len(arr), -1)
            o['min'] = x.min(0).tolist(); o['max'] = x.max(0).tolist()
        s.acc.append(o)
        return len(s.acc) - 1

    def bild(s, daten, mime):
        s.images.append({'bufferView': s.view(daten), 'mimeType': mime})
        s.tex.append({'source': len(s.images) - 1, 'sampler': 0})
        return len(s.tex) - 1

    def material(s, name, farbe=(1, 1, 1), rau=.8, metall=0.0, bild=None, normal=None, orm=None, maske=False, doppelt=False):
        pbr = {'baseColorFactor': list(farbe) + [1], 'roughnessFactor': rau, 'metallicFactor': metall}
        if bild is not None:
            pbr['baseColorTexture'] = {'index': bild}
        if orm is not None:
            pbr['metallicRoughnessTexture'] = {'index': orm}
        m = {'name': name, 'pbrMetallicRoughness': pbr, 'doubleSided': doppelt}
        if normal is not None:
            m['normalTexture'] = {'index': normal}
        if maske:
            m['alphaMode'] = 'MASK'; m['alphaCutoff'] = .4
        s.mats.append(m)
        return len(s.mats) - 1

    def netz(s, name, flaechen, uv2=None):
        """flaechen: Liste (P, N, UV, W dicht, Dreiecke, Material)"""
        prims = []
        for P, N, UV, W, F, mat in flaechen:
            ix = np.argsort(-W, 1)[:, :4]
            w = np.take_along_axis(W, ix, 1); w = w / w.sum(1, keepdims=True)
            ji = s.gelenk_nr[ix].astype(np.uint16)
            ji[w <= 0] = 0
            prims.append({'attributes': {
                'POSITION': s.a(P.astype(np.float32), 'VEC3', 34962, True), 'NORMAL': s.a(N.astype(np.float32), 'VEC3', 34962),
                'TEXCOORD_0': s.a(UV.astype(np.float32), 'VEC2', 34962), 'JOINTS_0': s.a(ji, 'VEC4', 34962),
                'WEIGHTS_0': s.a(w.astype(np.float32), 'VEC4', 34962)},
                'indices': s.a(F.astype(np.uint32).reshape(-1), 'SCALAR', 34963), 'material': mat})
            if uv2 is not None:
                prims[-1]['attributes']['TEXCOORD_1'] = s.a(uv2.astype(np.float32), 'VEC2', 34962)
        s.meshes.append({'name': name, 'primitives': prims})

    def vorbereiten(s):
        J = roh.GJ
        s.gelenke = J['skins'][0]['joints']
        namen = [J['nodes'][i]['name'] for i in s.gelenke]
        s.gelenk_nr = np.array([namen.index('Head' if b == 'head' else b) for b in roh.BN])

    def schreibe(s, pfad, Jn):
        """Jn: neue Gelenkorte (MakeHuman-Reihenfolge) in Spiel-Koordinaten."""
        J = roh.GJ
        nodes = copy.deepcopy(J['nodes'])
        ziel = {roh.KNOTEN[b]: Jn[i] for i, b in enumerate(roh.BN)}
        neu = {}
        def g(i):
            if i not in neu:
                alt = roh.welt(i)
                M = alt.copy()
                if i in ziel:
                    M[:3, 3] = ziel[i]
                elif i in roh.ELTERN and nodes[i].get('name', '').lower().find('leaf') >= 0:
                    e = roh.ELTERN[i]
                    M[:3, 3] = g(e)[:3, 3] + alt[:3, 3] - roh.welt(e)[:3, 3]
                neu[i] = M
                if i in roh.ELTERN:
                    L = np.linalg.inv(g(roh.ELTERN[i])) @ M
                    nodes[i]['translation'] = L[:3, 3].tolist()
                else:
                    nodes[i]['translation'] = M[:3, 3].tolist()
            return neu[i]
        for i in s.gelenke:
            g(i)
        inv = np.stack([np.linalg.inv(g(i)).T for i in s.gelenke]).astype(np.float32).reshape(-1, 16)

        # Bewegungen uebernehmen; nur die Huefte hat Wege: auf die neue Hoehe bringen
        pel = roh.KNOTEN['pelvis']
        alt_rest = np.array(J['nodes'][pel]['translation']); neu_rest = np.array(nodes[pel]['translation'])
        mass = g(pel)[1, 3] / roh.welt(pel)[1, 3]
        anims = []
        for an in J['animations']:
            samp = []; kan = []
            for c in an['channels']:
                sm = an['samplers'][c['sampler']]
                t = roh.acc(J, roh.GB, sm['input']).astype(np.float32)
                o = roh.acc(J, roh.GB, sm['output'])
                pfadname = c['target']['path']
                if pfadname == 'translation':
                    o = (neu_rest + (o - alt_rest) * mass).astype(np.float32)
                elif pfadname == 'scale':
                    continue
                elif o.dtype != np.float32:
                    o = o.astype(np.float32)
                samp.append({'input': s.a(t.reshape(-1), 'SCALAR', None, True), 'output': s.a(o, 'VEC3' if o.shape[1] == 3 else 'VEC4'),
                             'interpolation': sm.get('interpolation', 'LINEAR')})
                kan.append({'sampler': len(samp) - 1, 'target': c['target']})
            anims.append({'name': an['name'], 'samplers': samp, 'channels': kan})

        arm = [i for i, n in enumerate(nodes) if n.get('name') == 'Armature'][0]
        alte = [i for i, n in enumerate(nodes) if 'mesh' in n]
        kinder = [c for c in nodes[arm]['children'] if c not in alte]
        for i in alte:
            nodes[i] = {'name': 'leer%d' % i}
        for k, m in enumerate(s.meshes):
            if k < len(alte):
                nodes[alte[k]] = {'name': m['name'], 'mesh': k, 'skin': 0}
                kinder.append(alte[k])
            else:
                nodes.append({'name': m['name'], 'mesh': k, 'skin': 0})
                kinder.append(len(nodes) - 1)
        nodes[arm]['children'] = kinder

        skin = {'joints': s.gelenke, 'inverseBindMatrices': s.a(inv, 'MAT4')}
        if 'skeleton' in J['skins'][0]:
            skin['skeleton'] = J['skins'][0]['skeleton']
        d = {'asset': {'version': '2.0'}, 'extensionsUsed': ['KHR_materials_specular'], 'scene': 0, 'scenes': J['scenes'], 'nodes': nodes, 'meshes': s.meshes,
             'skins': [skin], 'animations': anims, 'materials': s.mats, 'images': s.images, 'textures': s.tex,
             'samplers': [{'magFilter': 9729, 'minFilter': 9987}], 'accessors': s.acc, 'bufferViews': s.views,
             'buffers': [{'byteLength': len(s.B)}]}
        js = json.dumps(d, separators=(',', ':')).encode()
        js += b' ' * (-len(js) % 4)
        while len(s.B) % 4:
            s.B.append(0)
        with open(pfad, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(s.B)))
            f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
            f.write(struct.pack('<II', len(s.B), 0x004E4942)); f.write(s.B)

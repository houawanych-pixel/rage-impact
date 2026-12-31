"""Small GLB reader/writer for the fighter models (one skin, plain float data)."""
import json, struct, numpy as np
DT = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: 'u1'}; W = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
class Glb:
    def __init__(s, path):
        b = open(path, 'rb').read(); l = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20 + l]); s.b = b[28 + l:]
    def get(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; t = np.dtype(DT[a['componentType']]); k = W[a['type']]; st = v.get('byteStride') or t.itemsize * k
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0); n = a['count']
        raw = np.frombuffer(s.b, 'u1', st * (n - 1) + t.itemsize * k, o); idx = np.arange(n)[:, None] * st + np.arange(t.itemsize * k)
        r = np.frombuffer(raw[idx].tobytes(), t).reshape(n, k).copy()
        return r / np.iinfo(t).max if a.get('normalized') else r
    def put(s, i, arr):
        """Replace accessor i with new data in a new buffer view."""
        arr = np.asarray(arr); arr = arr.reshape(len(arr), -1); k = {1: 'SCALAR', 2: 'VEC2', 3: 'VEC3', 4: 'VEC4', 16: 'MAT4'}[arr.shape[1]]
        ct = {'f': 5126, 'u': {1: 5121, 2: 5123, 4: 5125}.get(arr.dtype.itemsize)}[arr.dtype.kind]; s.b += b'\0' * (-len(s.b) % 4)
        s.j['bufferViews'].append({'buffer': 0, 'byteOffset': len(s.b), 'byteLength': arr.nbytes}); s.b += arr.tobytes()
        a = {'bufferView': len(s.j['bufferViews']) - 1, 'componentType': ct, 'count': len(arr), 'type': k}
        if k == 'VEC3': a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
        s.j['accessors'][i] = a
    def save(s, path):
        # drop views nobody uses any more
        used = sorted({a['bufferView'] for a in s.j['accessors'] if 'bufferView' in a} | {i['bufferView'] for i in s.j.get('images', []) if 'bufferView' in i}); new = b''; mp = {}; vs = []
        for u in used:
            v = dict(s.j['bufferViews'][u]); d = s.b[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]; new += b'\0' * (-len(new) % 4); v['byteOffset'] = len(new); new += d; mp[u] = len(vs); vs.append(v)
        for a in s.j['accessors'] + [i for i in s.j.get('images', []) if 'bufferView' in i]:
            if 'bufferView' in a: a['bufferView'] = mp[a['bufferView']]
        new += b'\0' * (-len(new) % 4); s.j['bufferViews'] = vs; s.j['buffers'] = [{'byteLength': len(new)}]; t = json.dumps(s.j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
        open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(new)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(new), b'BIN\0') + new)
    def skin(s): return s.j['skins'][0]
    def world(s):
        N = s.j['nodes']; par = {c: i for i, n in enumerate(N) for c in n.get('children', [])}
        def loc(n):
            if 'matrix' in n: return np.array(n['matrix']).reshape(4, 4).T
            x, y, z, w = n.get('rotation', [0, 0, 0, 1]); R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]); m = np.eye(4); m[:3, :3] = R * np.array(n.get('scale', [1, 1, 1])); m[:3, 3] = n.get('translation', [0, 0, 0]); return m
        def g(i): return g(par[i]) @ loc(N[i]) if i in par else loc(N[i])
        return [g(i) for i in range(len(N))]

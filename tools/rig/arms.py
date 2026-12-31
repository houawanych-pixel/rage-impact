"""Finds the real shoulder, elbow, wrist, knuckles, fingertip and thumb of each arm from the shape of the mesh."""
import sys, glob, numpy as np; sys.path.insert(0, 'tools/rig'); from glb import Glb
KEY = {'shoulder': ('shoulder',), 'upper': ('upper_arm', 'upperarm'), 'fore': ('forearm', 'lowerarm'), 'hand': ('hand',)}
def side(n):
    s = n.lower(); return 'L' if s.startswith(('left', 'l_')) or s.endswith('.l') else 'R' if s.startswith(('right', 'r_')) or s.endswith('.r') else ''
def joint(names, key, sd): return next(i for i, n in enumerate(names) if side(n) == sd and any(k in n.lower() for k in KEY[key]) and not (key == 'hand' and 'thumb' in n.lower()))
class Body:
    def __init__(s, path):
        s.g = g = Glb(path); s.prim = p = g.j['meshes'][0]['primitives'][0]; s.P = g.get(p['attributes']['POSITION']).astype(float); s.F = g.get(p['indices']).reshape(-1, 3).astype(int)
        J = g.get(p['attributes']['JOINTS_0']).astype(int); W = g.get(p['attributes']['WEIGHTS_0']).astype(float); s.js = g.skin()['joints']; s.names = [g.j['nodes'][x]['name'] for x in s.js]
        s.D = np.zeros((len(s.P), len(s.js)))
        for k in range(4): np.add.at(s.D, (np.arange(len(s.P)), J[:, k]), W[:, k])
        s.D /= s.D.sum(1, keepdims=True); s.B = np.linalg.inv(g.get(g.skin()['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)); s.H = np.ptp(s.P[:, 1])
def unit(v): return v / (np.linalg.norm(v) + 1e-12)
def analyse(b, sd):
    ix = {k: joint(b.names, k, sd) for k in KEY}; S, E, H = (b.B[ix[k]][:3, 3] for k in ('upper', 'fore', 'hand')); mass = b.D[:, [ix['upper'], ix['fore'], ix['hand']]].sum(1); m = mass > .5
    Q = b.P[m]; hq = b.P[b.D[:, ix['hand']] > .5]; ax = unit(E - S); ah = unit(hq.mean(0) - E)
    tip = hq[np.argsort(hq @ ah)[-6:]].mean(0); L = np.linalg.norm(tip - S); a = unit(tip - S)
    t = (Q - S) @ a / L; prof = []
    for x in np.linspace(.3, 1, 57):
        q = Q[abs(t - x) < .02]
        if len(q) < 5: prof.append(np.nan); continue
        c = q - q.mean(0); c -= np.outer(c @ a, a); prof.append(np.sqrt((c ** 2).sum(1).mean()) / L)
    return dict(ix=ix, S=S, E=E, H=H, tip=tip, a=a, L=L, t=t, m=m, prof=np.array(prof), xs=np.linspace(.3, 1, 57), oldE=(E - S) @ a / L, oldH=(H - S) @ a / L)
if __name__ == '__main__':
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt; from matplotlib.collections import PolyCollection
    fs = sorted(glob.glob('assets/characters/*.glb')); fig, ax = plt.subplots(6, 6, figsize=(26, 20)); ax = ax.ravel()
    for n, f in enumerate(fs):
        b = Body(f)
        for k, sd in enumerate('LR'):
            r = analyse(b, sd); A = ax[n * 2 + k]; fm = r['m'][b.F].all(1); T = b.P[b.F[fm]] - r['S']; up = np.array([0, 0, 1.]); y = unit(np.cross(up, r['a'])); pts = np.stack([T @ r['a'], T @ y], -1) / r['L']; o = np.argsort((T @ np.cross(r['a'], y)).mean(1)); nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9; sh = np.clip(.5 + .5 * (nn @ np.cross(r['a'], y)), 0, 1)
            A.add_collection(PolyCollection(pts[o], facecolors=[(s, s, s) for s in sh[o]], edgecolors='none')); A.plot(r['xs'], r['prof'] * 2 - .5, 'b'); A.axvline(r['oldE'], color='orange'); A.axvline(r['oldH'], color='r'); A.set_xlim(-.1, 1.05); A.set_ylim(-.5, .35); A.set_xticks(np.arange(0, 1.01, .1)); A.grid(alpha=.3); A.set_title(f'{f[18:-4]} {sd}')
    plt.tight_layout(); plt.savefig('/tmp/arms.png', dpi=60)

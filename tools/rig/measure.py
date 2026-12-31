"""Holes, seams and arm sizes of every fighter: python3 tools/rig/measure.py"""
import sys, glob, numpy as np; sys.path.insert(0, 'tools/rig'); from glb import Glb; from collections import Counter, defaultdict
def topo(P, F):
    u, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True); inv = inv.ravel(); e = Counter()
    for f in inv[F]:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            if f[a] != f[b]: e[(f[a], f[b])] += 1
    nx = defaultdict(list)
    for a, b in e:
        if (b, a) not in e: nx[a].append(b)
    return u, inv, nx
def islands(nx):
    adj = defaultdict(set)
    for a in nx:
        for b in nx[a]: adj[a].add(b); adj[b].add(a)
    seen = set(); out = []
    for a in adj:
        if a in seen: continue
        seen.add(a); q = [a]; L = [a]
        while q:
            for y in adj[q.pop()]:
                if y not in seen: seen.add(y); q.append(y); L.append(y)
        out.append(L)
    return out
if __name__ == '__main__':
    for n in sorted(glob.glob('assets/characters/*.glb')):
        g = Glb(n); p = g.j['meshes'][0]['primitives'][0]; A = {k: g.get(v) for k, v in p['attributes'].items()}; F = g.get(p['indices']).reshape(-1, 3); P = A['POSITION']; u, inv, nx = topo(P, F); I = islands(nx)
        W = A['WEIGHTS_0']; J = A['JOINTS_0'].astype(int); nj = len(g.skin()['joints']); D = np.zeros((len(P), nj))
        for k in range(4): np.add.at(D, (np.arange(len(P)), J[:, k]), W[:, k])
        s = np.zeros((len(u), nj)); np.add.at(s, inv, D); mis = np.abs(D - s[inv] / np.bincount(inv)[inv, None]).max(1); Gw = g.world(); jn = [g.j['nodes'][x]['name'] for x in g.skin()['joints']]; pos = {a: Gw[x][:3, 3] for a, x in zip(jn, g.skin()['joints'])}
        AL = {'upper_arm.L': 'L_Upperarm', 'forearm.L': 'L_Forearm', 'hand.L': 'L_Hand', 'upper_arm.R': 'R_Upperarm', 'forearm.R': 'R_Forearm', 'hand.R': 'R_Hand'}; nm = lambda b: 'DEF-' + b if 'DEF-' + b in pos else AL[b]; ln = lambda a, b: np.linalg.norm(pos[nm(a)] - pos[nm(b)]); h = np.ptp(P[:, 1])
        def girth(b):
            i = jn.index(nm(b)); m = D[:, i] > .6; return 0 if m.sum() < 9 else np.sort(np.linalg.svd(P[m] - P[m].mean(0), compute_uv=False) / m.sum()**.5)[1] / h
        print(f"{n[18:-4]:9} holes {len(I):3} biggest {max(map(len, I), default=0):3} seam {int((mis > .05).sum()):4} | arm L/R " + ' '.join(f"{ln(a + '.L', b + '.L') / h:.3f}/{ln(a + '.R', b + '.R') / h:.3f}" for a, b in (('upper_arm', 'forearm'), ('forearm', 'hand'))) + ' girth ' + ' '.join(f"{girth(b + '.L'):.3f}/{girth(b + '.R'):.3f}" for b in ('upper_arm', 'forearm', 'hand')), 'w0>.6: %.2f' % (W.max(1) > .6).mean())

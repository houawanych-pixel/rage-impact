"""Brings the arms, hands and feet of a re-rigged fighter to human proportions, mesh and joints together.
   python3 tools/rig/proportion.py <re-rigged folder> <out folder>     (run once, right after rerig.py)"""
import sys, os, numpy as np; sys.path.insert(0, os.path.dirname(__file__)); from arms import Body, joint, side, unit
# length and thickness: (upper arm), (forearm); size of the hand; size of the foot
SIZE = dict(granite=((.82, .84), (.82, .76), .66, .78), brick=((.90, .90), (.90, .88), .76, .92))
def fit(name, src, out):
    b = Body(src); g = b.g; n = b.names; (ul, ug), (fl, fg), hs, fs = SIZE[name]; nb = len(n); old = np.array([m[:3, 3] for m in b.B]); new = old.copy(); M = [np.eye(3) for _ in n]; N = g.j['nodes']
    par = {c: i for i, x in enumerate(N) for c in x.get('children', [])}; at = {x: i for i, x in enumerate(b.js)}
    along = lambda d, l, t: np.eye(3) * t + np.outer(d, d) * (l - t)
    def under(i):      # joint i and everything below it, top down
        o = [i]
        for k in o: o += [at[c] for c in N[b.js[k]].get('children', []) if c in at]
        return o
    for sd in 'LR':
        u, f, h = (joint(n, k, sd) for k in ('upper', 'fore', 'hand')); du = unit(old[f] - old[u]); df = unit(old[h] - old[f]); tw = {k: n.index(k + '.' + sd) for k in ('twu0', 'twu1', 'twf1', 'twf2')}
        M[u] = along(du, ul, ug); M[tw['twu0']] = along(du, ul, ug * .3 + .7); M[tw['twu1']] = along(du, ul, ug * .75 + .25)
        new[f] = old[u] + M[u] @ (old[f] - old[u]); fw = min(1, fg * .5 + ug * .5); M[f] = along(df, fl, fw); M[tw['twf1']] = along(df, fl, fg); M[tw['twf2']] = along(df, fl, (fg + hs) / 2)
        for k in ('twf1', 'twf2'): new[tw[k]] = new[f]
        new[h] = new[f] + M[f] @ (old[h] - old[f])
        for k in under(h): M[k] = np.eye(3) * hs; new[k] = new[h] + hs * (old[k] - old[h])
        ft = next(i for i, x in enumerate(n) if side(x) == sd and 'foot' in x.lower())
        for k in under(ft): M[k] = np.diag([fs, 1, fs]); new[k] = old[ft] + M[k] @ (old[k] - old[ft])
    P = b.P; Q = np.zeros_like(P)
    for i in range(nb): Q += b.D[:, i:i + 1] * (new[i] + (P - old[i]) @ M[i].T)
    Gw = g.world(); T = Gw[b.js[0]] @ np.linalg.inv(b.B[0]); B2 = [m.copy() for m in b.B]
    for i in range(nb): B2[i][:3, 3] = new[i]
    todo = [i for i in range(nb) if np.linalg.norm(new[i] - old[i]) > 1e-7 or (par.get(b.js[i]) in at and np.linalg.norm(new[at[par[b.js[i]]]] - old[at[par[b.js[i]]]]) > 1e-7)]
    # parents first, so every joint is placed below an already moved one
    depth = lambda x: 0 if x not in par else 1 + depth(par[x])
    for i in sorted(todo, key=lambda i: depth(b.js[i])):
        l = np.linalg.inv(g.world()[par[b.js[i]]]) @ np.append((T @ np.append(new[i], 1))[:3], 1); N[b.js[i]]['translation'] = l[:3].tolist()
    err = max(np.abs((T @ np.append(new[i], 1))[:3] - g.world()[b.js[i]][:3, 3]).max() for i in range(nb)); assert err < 2e-2, err
    g.put(b.prim['attributes']['POSITION'], Q.astype('<f4')); g.put(g.skin()['inverseBindMatrices'], np.stack([np.linalg.inv(m).T.ravel() for m in B2]).astype('<f4')); g.save(out); print(name, 'joint error %.5f' % err)
if __name__ == '__main__':
    for k in SIZE: fit(k, f'{sys.argv[1]}/{k}.glb', f'{sys.argv[2]}/{k}.glb')

"""Re-rigs the arms of the fighters and closes holes in their skin.
   python3 tools/rig/rerig.py <folder with original glbs> <out folder> [names...]
   - elbow and wrist go where they are on the body (the auto rig put the wrist on the knuckles)
   - twist bones: the upper arm and forearm roll along their length instead of wringing at the joint
   - two joints per finger and thumb, so a hand can close to a fist (c, tip, knuckle and palm only mark places)
   - arm weights that leaked onto the body are given back, holes are closed, skin is seen from both sides"""
import sys, os, glob, numpy as np; sys.path.insert(0, os.path.dirname(__file__)); from arms import Body, analyse, unit, joint; from measure import topo
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components, dijkstra; from scipy.spatial import cKDTree; from PIL import Image; import io
# where the wrist is, as a part of the way from shoulder to fingertip (read off the arm plots of arms.py)
WRIST = dict(anvil=.72, badger=.54, bore=.71, brick=.655, dao=.75, drakus=.77, granite=.64, guard=.74, hollow=.73, inkwell=.71, jin=.71, lucky=.70, mambo=.69, mech=.71, rhee=.70, tether=.67, vesper=.755,
             cinder=.65, copper=.70, doorman=.69, halo=.70, kite=.68, mercuria=.68, nettle=.66, spare=.67)
ELBOW = dict(spare=.27)      # a big forearm shell: the elbow sits above it
DBG = set(os.environ.get('DBG', '').split(','))
MITTEN = {'granite', 'drakus', 'guard', 'hollow', 'vesper', 'spare'}      # thumb = the part that splits off nearest the wrist
PALMS_FRONT = {'rhee', 'inkwell', 'anvil', 'jin', 'lucky', 'mambo', 'vesper', 'cinder', 'doorman', 'halo', 'kite', 'mercuria', 'nettle'}      # made with the palms to the front: the thumb is the top finger
NOFIST = {'badger'}      # claws, nothing to close
smooth = lambda x: (lambda c: c * c * (3 - 2 * c))(np.clip(x, 0, 1))
def swing(a, b):
    v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def branches(sg, h, keep):
    """Fingertips = high points of h that stay apart for a while on the way down to the palm. Also where each one joins the hand."""
    par = {}; best = {}; out = {}
    def find(x):
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for v in np.argsort(-h):
        v = int(v); par[v] = v; best[v] = v
        for y in sg.indices[sg.indptr[v]:sg.indptr[v + 1]]:
            if int(y) not in par: continue
            p, q = find(v), find(int(y))
            if p == q: continue
            if h[best[p]] < h[best[q]]: p, q = q, p
            if h[best[q]] - h[v] > keep: out[best[q]] = h[v]
            par[q] = p
    roots = {find(x) for x in par}; top = max(roots, key=lambda r: h[best[r]]); out[best[top]] = 0
    for r in roots:
        if r != top and h[best[r]] > .3 * h.max(): out[best[r]] = 0
    k = list(out); return k, [out[x] for x in k]
def rig(name, src, out, thumbs=None):
    found = {}
    b = Body(src); g = b.g; P = b.P; F = b.F; D = b.D; nb = len(b.js); u, inv, nx = topo(P, F); G = inv[F]; nu = len(u)
    ed = np.concatenate([G[:, [0, 1]], G[:, [1, 2]], G[:, [2, 0]]]); ed = ed[ed[:, 0] != ed[:, 1]]; el = np.linalg.norm(u[ed[:, 0]] - u[ed[:, 1]], axis=1); adj = coo_matrix((el, (ed[:, 0], ed[:, 1])), (nu, nu)).tocsr(); adj = adj.maximum(adj.T)
    Du = np.zeros((nu, nb)); np.add.at(Du, inv, D); Du /= np.bincount(inv)[:, None]
    # loose crumbs move with whatever they sit on
    nc, lab = connected_components(adj, directed=False); cnt = np.bincount(lab); big = cnt[lab] >= 40; tree = cKDTree(u[big]); crumbs = np.where(~big)[0]
    for c in np.unique(lab[crumbs]):
        k = np.where(lab == c)[0]; Du[k] = Du[np.where(big)[0][tree.query(u[k].mean(0))[1]]]
    bones = []; extra = []        # (name, parent joint index or new name, origin)
    R = {sd: analyse(b, sd) for sd in 'LR'}; left = unit(R['L']['S'] - R['R']['S']); info = {}
    for sd in 'LR':
        r = R[sd]; ix = r['ix']; arm = [ix['upper'], ix['fore'], ix['hand']]; S = r['S']; a = r['a']; L = r['L']; mass = Du[:, arm].sum(1)
        # arm weight on parts not joined to the arm goes back to the shoulder
        core = mass > .5; sub = adj[core][:, core]; _, lab = connected_components(sub, directed=False); ids = np.where(core)[0]; hand = Du[ids, ix['hand']] > .5; main = np.bincount(lab[hand]).argmax(); stray = ids[(lab != main)]
        near = np.linalg.norm((u[stray] - S) - np.outer((u[stray] - S) @ a, a), axis=1) < .1 * b.H; stray = stray[~near & ((u[stray] - S) @ a < .5 * L)]
        bb = Du[stray][:, arm].sum(1); Du[np.ix_(stray, arm)] = 0; Du[stray, ix['shoulder']] += bb; mass = Du[:, arm].sum(1); inarm = mass > .5
        def centre(t, w=.025):
            q = u[inarm & (abs((u - S) @ a / L - t) < w)]; q = q[np.linalg.norm((q - q.mean(0)), axis=1) < 2 * np.median(np.linalg.norm(q - q.mean(0), axis=1))]
            c = (q.min(0) + q.max(0)) / 2 * .5 + np.median(q, 0) * .5; return c + a * (t * L - (c - S) @ a)
        tw = WRIST[name]; te = ELBOW.get(name, tw * .53) if name != 'badger' else r['oldE']; E = centre(te) * .6 + (S + a * te * L) * .4 ; H = centre(tw)
        t = (u - S) @ a / L; ue = unit(E - S); uf = unit(H - E); rad = lambda T: np.sqrt(((lambda q: ((q - q.mean(0)) - np.outer((q - q.mean(0)) @ a, a)) ** 2)(u[inarm & (abs(t - T) < .03)])).sum(1).mean()) / L
        # ---- hand frame
        hv = np.where(inarm & (t > tw))[0]; tips_dir = unit(r['tip'] - H); T = swing(uf, left if sd == 'L' else -left); fwd = np.cross(left, [0, 1., 0]); prior = T.T @ unit(fwd + np.array([0, .8, 0]))
        sg = adj[hv][:, hv]; x = (u[hv] - H) @ tips_dir; root = np.argsort(x)[:max(6, len(x) // 40)]; geo = dijkstra(sg, indices=root, min_only=True); geo[~np.isfinite(geo)] = 0
        tips, saddle = branches(sg, geo, .1 * geo.max())
        side_ = prior - tips_dir * (prior @ tips_dir); side_ = unit(side_); tp = u[hv[tips]] - H; xmax = (tp @ tips_dir).max()
        gap = np.array([min([np.linalg.norm(q - z) for j, z in enumerate(tp) if j != i], default=0) for i, q in enumerate(tp)]) / L; sc = gap - .5 * (tp @ tips_dir) / L - .15 * np.array(saddle) / geo.max(); up_ = tp @ side_; bad = np.array([up_[i] < np.mean(np.delete(up_, i)) if len(up_) > 1 else False for i in range(len(up_))]); sc = sc - 5 * bad; saddle_ = [9e8 if q else z for q, z in zip(bad, saddle)]; th = int(np.argmin([z if z > 0 else 9e9 for z in saddle_])) if name in MITTEN else int(np.argmax(sc))
        if name in PALMS_FRONT:
            uw = unit(np.array([0, 1., 0]) - tips_dir * tips_dir[1]); long_ = (tp @ tips_dir) > .3 * xmax; th = int(np.argmax(np.where(long_, tp @ uw, -9)))
        if thumbs is None: found[sd] = (u[hv[tips[th]]], saddle[th] / geo.max()); continue
        kt = int(np.argmin(np.linalg.norm(u[hv] - thumbs[sd], axis=1))); d_ = [np.linalg.norm(u[hv[k]] - thumbs[sd]) for k in tips]
        if min(d_) < .03 * L: th = int(np.argmin(d_))
        else: tips.append(kt); saddle.append(0); th = len(tips) - 1; tp = u[hv[tips]] - H
        thumb_ok = name not in NOFIST and len(tips) > 1
        if name in DBG: print(name, sd, [(round(float(q @ side_ / L), 3), round(float(q @ np.cross(tips_dir, side_) / L), 3), round(float(q @ tips_dir / L), 3), round(float(z / geo.max()), 2)) for q, z in zip(tp, saddle)], 'pick', th)
        fing = np.array([k for i, k in enumerate(tips) if not (thumb_ok and i == th) and (tp[i] @ tips_dir) > .55 * xmax]); X = unit(u[hv[fing]].mean(0) - H) if len(fing) else tips_dir
        if len(fing) >= 3: c = u[hv[fing]] - u[hv[fing]].mean(0); c -= np.outer(c @ X, X); Z = np.linalg.svd(c)[2][0]; Z = unit(Z - X * (Z @ X)); Z *= np.sign(Z @ side_) or 1
        else: Z = side_
        if thumb_ok and Z @ (tp[th] - (u[hv[fing]] - H).mean(0)) < 0: Z = -Z
        if not thumb_ok and Z @ side_ < .35: Z = unit(side_ - X * (side_ @ X))
        N = np.cross(X, Z) * (1 if sd == 'L' else -1)      # out of the palm
        hx = (u[hv] - H) @ X; hz = (u[hv] - H) @ Z; hl = np.percentile(hx, 99); W = np.zeros((nu, 9)); K = ['twu0', 'twu1', 'twf1', 'twf2', 'grip1', 'grip2', 'grip3', 'thumb1', 'thumb2']
        # ---- arm weights along the bone
        s1 = np.clip(((u - S) @ ue) / np.linalg.norm(E - S), 0, 1); s2 = np.clip(((u - E) @ uf) / np.linalg.norm(H - E), 0, 1); re = max(.03, min(.09, rad(te) * .75)); rw = .028
        elb = smooth((t - te + re) / (2 * re)); wr = smooth((t - tw + rw) / (2 * rw)); up = 1 - elb; fo = elb * (1 - wr); ha = elb * wr
        A = {'twu0': up * np.clip(1 - 2 * s1, 0, 1), 'twu1': up * (1 - abs(2 * s1 - 1)), 'upper': up * np.clip(2 * s1 - 1, 0, 1), 'fore': fo * np.clip(1 - 2 * s2, 0, 1), 'twf1': fo * (1 - abs(2 * s2 - 1)), 'twf2': fo * np.clip(2 * s2 - 1, 0, 1), 'hand': ha}
        org = {'twu0': S, 'twu1': S, 'twf1': E, 'twf2': E}; par = {'twu0': 'upper', 'twu1': 'upper', 'twf1': 'fore', 'twf2': 'fore'}
        if name not in NOFIST:
            fin = np.zeros(nu); fin[hv] = 1; thm = np.zeros(nu)
            if thumb_ok:
                tipv = u[hv[tips[th]]]; near = dijkstra(sg, indices=[tips[th]])[0]; others = dijkstra(sg, indices=fing, min_only=True) if len(fing) else np.full(len(hv), 1e9); near = np.minimum(near, 1e6); others = np.minimum(others, 2e6)
                base = H + X * hl * .16 + Z * np.percentile(hz[hx < .3 * hl], 80) * .55 if (hx < .3 * hl).sum() > 3 else H + X * hl * .2; tl = np.linalg.norm(tipv - base); td = unit(tipv - base); along = (u[hv] - base) @ td / tl; off = np.linalg.norm((u[hv] - base) - np.outer((u[hv] - base) @ td, td), axis=1)
                thm[hv] = smooth((others - near) / (.35 * tl) + .5) * smooth(along / .45) * (off < .55 * tl)
                for k in tips:      # a spare digit beside the thumb: sink it into the hand
                    if k != tips[th] and hx[k] < .56 * hl and len(tips) > 5:
                        dk = np.minimum(dijkstra(sg, indices=[k])[0], 1e6); ln_ = geo[k] - saddle[tips.index(k)]; ring_ = abs(dk - ln_) < .3 * ln_
                        if ring_.sum() > 2: w_ = smooth((ln_ - dk) / (.3 * ln_)) * .97; root_ = u[hv[ring_]].mean(0); u[hv] += (root_ - u[hv]) * w_[:, None]; P[:] = np.where(np.isin(inv, hv)[:, None], u[inv], P); print('   spare digit removed:', name, sd)
                org['thumb1'] = base; org['thumb2'] = base + (tipv - base) * .55; par['thumb1'] = 'hand'; par['thumb2'] = 'thumb1'; al = np.zeros(nu); al[hv] = along; h2 = smooth((al - .55 + .12) / .24); A['thumb1'] = ha * thm * (1 - h2); A['thumb2'] = ha * thm * h2; info[sd] = dict(td=td)
            # every finger has its own two joints
            ft = [k for i, k in enumerate(tips) if not (thumb_ok and i == th) and hx[k] > .56 * hl][:5]; gd = np.array([np.minimum(dijkstra(sg, indices=[k])[0], 1e6) for k in ft]); own = gd.argmin(0); q = ha * (1 - thm); A['hand'] = q.copy()
            for n_, k in enumerate(ft):
                tx = hx[k]; m_ = own == n_; tipp = u[hv[k]]; w_ = .05 * hl
                def ctr(xx, old):
                    p = u[hv[m_ & (abs(hx - xx) < .06 * hl) & (thm[hv] < .3)]]; return (p.min(0) + p.max(0)) / 2 if len(p) > 3 else old
                xa = max(tx * .52, .36 * hl) if len(ft) > 1 else .5 * tx; xb = xa + (tx - xa) * .5; ln = H + (tipp - H) * (xa / tx); pa = ctr(xa, ln); pb = ctr(xb, (pa + tipp) / 2)
                da = unit(pb - pa); db = unit(tipp - pb); wa = np.zeros(nu); wb = np.zeros(nu); w_ = .1 * (tx - xa) + 1e-6; sa = (u[hv] - pa) @ da; sb = (u[hv] - pb) @ db
                wa[hv] = m_ * smooth((sa + w_) / (2 * w_)); wb[hv] = m_ * smooth((sb + w_) / (2 * w_)); wb = np.minimum(wa, wb)
                nm_ = f'f{n_}'; org[nm_ + 'a'] = pa; org[nm_ + 'b'] = pb; org[nm_ + 'c'] = tipp; par[nm_ + 'a'] = 'hand'; par[nm_ + 'b'] = nm_ + 'a'; par[nm_ + 'c'] = nm_ + 'b'
                A['hand'] -= q * wa; A[nm_ + 'a'] = q * (wa - wb); A[nm_ + 'b'] = q * wb; A[nm_ + 'c'] = np.zeros(nu)
            if thumb_ok: org['thumbtip'] = tipv; par['thumbtip'] = 'thumb2'; A['thumbtip'] = np.zeros(nu)
            org['knuckle'] = H + X * hl * .5; par['knuckle'] = 'hand'; A['knuckle'] = np.zeros(nu)
        elif True: pass
        org['palm'] = H + Z * hl * .4; par['palm'] = 'hand'; A['palm'] = np.zeros(nu)      # marks the thumb side of the palm
        for k in arm: Du[:, k] = 0
        for k, w in A.items():
            if k in ix: Du[:, ix[k]] += mass * w
        for k in org: extra.append((k + '.' + sd, ix[par[k]] if par[k] in ix else par[k] + '.' + sd, org[k], mass * A[k]))
        info.setdefault(sd, {}).update(E=E, H=H, ix=ix, X=X, Z=Z, N=N, thumb=thumb_ok, tips=len(tips), S=S)
    if thumbs is None:      # both hands must agree on the thumb: mirror the clearer one
        mid = (R['L']['S'] + R['R']['S']) / 2; mir = lambda p: p - 2 * left * ((p - mid) @ left); l, r = found['L'], found['R']; T_ = {'L': l[0], 'R': r[0]}
        if name not in MITTEN | PALMS_FRONT and np.linalg.norm(mir(l[0]) - r[0]) > .08 * R['L']['L']: print('  hands disagree:', name); T_ = {'L': mir(r[0]), 'R': r[0]} if r[1] < l[1] else {'L': l[0], 'R': mir(l[0])}
        if name == 'hollow': T_ = {'L': mir(r[0]), 'R': r[0]}
        return rig(name, src, out, T_)
    # ---- put the joints into the file
    N_ = g.j['nodes']; Gw = g.world(); pos_nodes = {x: Gw[x].copy() for x in b.js}; M = Gw[b.js[0]] @ np.linalg.inv(b.B[0]); newB = [m.copy() for m in b.B]   # mesh space -> node world
    err = max(np.abs(Gw[x] @ np.linalg.inv(b.B[i]) - M).max() for i, x in enumerate(b.js)); assert err < 2e-2 * max(1, np.abs(M).max()), (name, err)
    par_n = {c: i for i, n in enumerate(N_) for c in n.get('children', [])}
    for sd in 'LR':
        for k, p in (('fore', 'E'), ('hand', 'H')): newB[info[sd]['ix'][k]][:3, 3] = info[sd][p]
    def setpos(i):      # node translation so the joint sits at its new place, turn kept
        x = b.js[i]; pw = cur(par_n[x]); l = np.linalg.inv(pw) @ np.append((M @ np.append(newB[i][:3, 3], 1))[:3], 1); N_[x]['translation'] = l[:3].tolist()
    def cur(n): return g.world()[n]
    for i in (info[s]['ix'][k] for s in 'LR' for k in ('fore', 'hand')): setpos(i)
    idx = {}; Bs = list(newB); cols = [Du]
    for nm, pa, o, w in extra:
        pi = pa if isinstance(pa, (int, np.integer)) else idx[pa]; m = Bs[pi].copy(); m[:3, 3] = o; idx[nm] = len(Bs); Bs.append(m); cols.append(w[:, None])
        l = np.linalg.inv(Bs[pi]) @ np.append(o, 1); N_.append({'name': nm, 'translation': l[:3].tolist()}); me = len(N_) - 1; pn = b.js[pi]; N_[pn].setdefault('children', []).append(me); b.js.append(me)
    Wt = np.concatenate(cols, 1)[inv]
    # ---- holes
    newP = [P]; A0 = {k: g.get(v) for k, v in b.prim['attributes'].items()}; NN = A0['NORMAL'].astype(float); UV = A0['TEXCOORD_0'].astype(float); addF = []; addP = []; addN = []; addU = []; addW = []; filled = 0; left_ = 0
    de = {}
    for f in F:
        for i, j in ((0, 1), (1, 2), (2, 0)): de.setdefault((inv[f[i]], inv[f[j]]), []).append((f[i], f[j]))
    mt = g.j['materials'][b.prim['material']]['pbrMetallicRoughness'].get('baseColorTexture'); im = g.j['images'][g.j['textures'][mt['index']]['source']]; v_ = g.j['bufferViews'][im['bufferView']]; px = np.asarray(Image.open(io.BytesIO(g.b[v_.get('byteOffset', 0):v_.get('byteOffset', 0) + v_['byteLength']])).convert('RGB')).astype(float)
    col = lambda uv: px[np.clip((uv[:, 1] % 1 * px.shape[0]).astype(int), 0, px.shape[0] - 1), np.clip((uv[:, 0] % 1 * px.shape[1]).astype(int), 0, px.shape[1] - 1)]
    open_ = {}
    for (p, q), v in de.items():
        if p != q and (q, p) not in de: open_.setdefault(p, []).append(q)
    while open_:
        s = next(iter(open_)); loop = [s]; c = s
        while c in open_:
            nxs = open_[c]; q = nxs.pop(); 
            if not nxs: del open_[c]
            c = q
            if c in loop: loop = loop[loop.index(c):]; break
            loop.append(c)
        else: continue
        if len(loop) < 3: continue
        L3 = u[loop]; size = np.linalg.norm(np.ptp(L3, 0)) / b.H
        if len(loop) > 60 or size > .16: left_ += 1; continue
        filled += 1; cp = L3.mean(0); cw = np.concatenate(cols, 1)[loop].mean(0)
        ring = set(loop)      # colour: what most of the skin around the hole looks like
        for _ in range(2): ring |= {int(y) for k in ring for y in adj.indices[adj.indptr[k]:adj.indptr[k + 1]]}
        rv = np.where(np.isin(inv, list(ring)))[0]; rc = col(UV[rv]); med = np.median(rc, 0); flat = UV[rv[np.argmin(np.abs(rc - med).sum(1))]]
        for i in range(len(loop)):
            p, q = loop[i], loop[(i + 1) % len(loop)]; a_, b_ = de[(p, q)][0]; n0 = len(P) + len(addP); addP.append(cp); nn = NN[a_] + NN[b_]; addN.append(unit(nn)); addU.append((UV[a_] + UV[b_]) / 2); addW.append(cw); 
            if np.abs(col(np.array([(UV[a_] + UV[b_]) / 2, UV[a_], UV[b_]])) - med).max() < 40: addF.append([b_, a_, n0]); continue
            addU[-1] = flat
            for k in (b_, a_): addP.append(P[k]); addN.append(NN[k]); addU.append(flat); addW.append(Wt[k])
            addF.append([n0 + 1, n0 + 2, n0])
    if addF: P = np.vstack([P, addP]); NN = np.vstack([NN, addN]); UV = np.vstack([UV, addU]); Wt = np.vstack([Wt, addW]); F = np.vstack([F, addF])
    o = np.argsort(-Wt, 1)[:, :4]; w = np.take_along_axis(Wt, o, 1); bad = w.sum(1) < 1e-6; w[bad, 0] = 1; w /= w.sum(1, keepdims=True); o[w < 1e-4] = 0; w[w < 1e-4] = 0
    at = b.prim['attributes']; g.put(at['POSITION'], P.astype('<f4')); g.put(at['NORMAL'], NN.astype('<f4')); g.put(at['TEXCOORD_0'], UV.astype('<f4')); g.put(at['JOINTS_0'], o.astype('u1')); g.put(at['WEIGHTS_0'], w.astype('<f4')); g.put(b.prim['indices'], F.ravel().astype('<u2' if len(P) < 65535 else '<u4'))
    g.put(g.skin()['inverseBindMatrices'], np.stack([np.linalg.inv(m).T.ravel() for m in Bs]).astype('<f4')); g.skin()['joints'] = b.js
    for m in g.j['materials']: m['doubleSided'] = True
    g.save(out); print(f"{name:8} holes closed {filled:3} left {left_:2} | tips {info['L']['tips']}/{info['R']['tips']} thumb {info['L']['thumb']}/{info['R']['thumb']} | thumb side vs guess {info['L']['Z'] @ unit(swing(unit(info['L']['H']-info['L']['E']), left).T @ np.array([0,1.,1])):.2f}/{info['R']['Z'] @ unit(swing(unit(info['R']['H']-info['R']['E']), -left).T @ np.array([0,1.,1])):.2f}")
if __name__ == '__main__':
    src, out = sys.argv[1:3]
    for f in sorted(glob.glob(src + '/*.glb')):
        n = os.path.basename(f)[:-4]
        if n in WRIST and (len(sys.argv) < 4 or n in sys.argv[3:]): rig(n, f, f'{out}/{n}.glb')

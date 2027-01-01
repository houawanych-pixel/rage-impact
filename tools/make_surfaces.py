#!/usr/bin/env python3
"""Paints the surfaces of stages 6 and 7 (snow, ice, ship steel, deck planks): colour, bumps, and roughness (green) + metal (blue). All tile."""
import numpy as np; from PIL import Image
N = 1024; rng = np.random.default_rng(7); Y, X = np.mgrid[0:N, 0:N] / N
def noise(f, oct=5, keep=.5, sx=1, sy=1):
    out = np.zeros((N, N)); a = 1; tot = 0
    for o in range(oct):
        nx, ny = max(1, int(f * sx)), max(1, int(f * sy)); g = rng.random((ny, nx)); u = X * nx; v = Y * ny; i = u.astype(int); j = v.astype(int); s = u - i; t = v - j; s = s * s * (3 - 2 * s); t = t * t * (3 - 2 * t)
        p = lambda a_, b_: g[(j + b_) % ny, (i + a_) % nx]
        out += a * ((p(0, 0) * (1 - s) + p(1, 0) * s) * (1 - t) + (p(0, 1) * (1 - s) + p(1, 1) * s) * t); tot += a; a *= keep; f *= 2
    return out / tot
def cells(n):
    pts = rng.random((n, 2)); d1 = np.full((N, N), 9.); d2 = d1.copy(); idx = np.zeros((N, N), int)
    for k, (a, b) in enumerate(pts):
        dx = np.abs(X - a); dx = np.minimum(dx, 1 - dx); dy = np.abs(Y - b); dy = np.minimum(dy, 1 - dy); d = np.hypot(dx, dy); c = d < d1; d2 = np.where(c, d1, np.minimum(d2, d)); idx = np.where(c, k, idx); d1 = np.where(c, d, d1)
    return d1, d2, idx
mix = lambda a, b, t: np.asarray(a) * (1 - t[..., None]) + np.asarray(b) * t[..., None]
def save(n, c, h, rough, metal, power):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * power; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * power; l = np.sqrt(dx * dx + dy * dy + 1); nm = np.stack([-dx / l, dy / l, 1 / l], -1) * .5 + .5
    w = lambda a, k, q: Image.fromarray((np.clip(a, 0, 1) * 255).astype('u1')).save(f'assets/environments/{n}_{k}.jpg', quality=q)
    w(c, 'c', 86); w(nm, 'n', 86); w(np.stack([np.ones((N, N)), np.broadcast_to(rough, (N, N)), np.broadcast_to(metal, (N, N))], -1)[::2, ::2], 'm', 82)
S = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
# snow: soft drifts blown one way, a little sparkle, blue in the hollows
d = noise(4, 5, .5, 1, 2); r = .5 + .5 * np.sin((Y * 9 + noise(3, 3) * 2.2) * 2 * np.pi); r *= S(.35, .65, noise(3, 3)); fine = noise(128, 2); h = d * .7 + r * .1 + fine * .05
c = mix([.50, .58, .72], [.72, .78, .88], S(.25, .7, h)) + ((rng.random((N, N)) > .9985) * .12)[..., None]; save('snow', c, h, .82 - .2 * fine, 0, 26)
# ice: deep blue plates, white cracks at their edges and thin scratches
d1, d2, idx = cells(20); e = d2 - d1 + (noise(16, 4) - .5) * .018; crack = 1 - S(.0, .007, np.abs(e)); d3, d4, _ = cells(90); hair = (1 - S(0, .0035, d4 - d3)) * S(.45, .7, noise(4, 3)); cloud = noise(5, 6, .6); tone = rng.random(20)[idx] * .35
c = mix([.07, .19, .30], [.27, .47, .58], S(.3, .72, cloud * .8 + tone * .5)); c = mix(c, [.66, .80, .88], np.clip(crack * .75 + hair * .4 + S(.62, .8, cloud) * .25, 0, 1)); save('ice', c, cloud * .25 - crack * .12 - hair * .04, .14 + .35 * np.clip(crack + S(.55, .8, cloud), 0, 1), .05, 16)
# ship steel: welded plates, rivets, paint worn to rust that runs down from the seams
gx, gy = X * 4 % 1, Y * 4 % 1; row = (Y * 4).astype(int); gx = (X * 2 + row * .25) % 1; ed = np.minimum(np.minimum(gx, 1 - gx) * 2, np.minimum(gy, 1 - gy)); weld = 1 - S(.008, .028, ed)
rv = np.zeros((N, N)); u = (X * 32 % 1 - .5) / 32; v = (Y * 4 % 1); near = np.minimum(np.abs(v - .07), np.abs(v - .93)) / 4; q = np.hypot(u, near); rv = 1 - S(.0035, .0055, q)
wear = noise(6, 6, .62); runs = noise(40, 3, .5, 1, .06) * (1 - gy) ** .7; rust = S(.60, .74, wear * .72 + runs * .38 + weld * .10); pat = noise(3, 4)
c = mix([.50, .53, .56], [.62, .65, .67], S(.3, .7, pat)); c = mix(c, mix([.24, .10, .05], [.50, .24, .10], noise(24, 4)), rust); c *= (1 - .45 * weld)[..., None] * (.92 + .16 * noise(64, 3))[..., None]; save('hull', c, -weld * .5 + rv * .35 - rust * .1 + wear * .04, .42 + .4 * rust, .55 * (1 - rust), 9)
# deck: wet planks with dark tar in the joints
P = 8; k = (X * P).astype(int); px = X * P % 1; off = rng.random(P)[k]; py = (Y * 2 + off) % 1; board = (k * 7 + ((Y * 2 + off).astype(int) % 2) * 3) % 16; tone = rng.random(16)[board]; joint = np.maximum(1 - S(.02, .05, np.minimum(px, 1 - px)), 1 - S(.003, .009, np.minimum(py, 1 - py)))
grain = noise(8, 5, .6, 16, .5); c = mix([.20, .145, .105], [.42, .32, .235], np.clip(grain * .75 + tone * .45 - .1, 0, 1)); c = mix(c, [.045, .04, .04], joint); wet = S(.5, .68, noise(4, 4)); c *= (1 - .28 * wet)[..., None]; save('deck', c, grain * .18 - joint * .5, .68 - .45 * wet, 0, 9)

"""Blight high-detail creature kit (M2 redo, 2026-12-11).

Creatures are sculpted as signed distance fields (smooth unions of ellipsoids and round cones, noise-displaced
skin, carved cavities), meshed with marching cubes, vertex-painted (palette, mottling, veins, blood, baked
ambient occlusion) and exported for Godot's 3D renderer. Units: metres; x = forward (f), y = right (r), z = up.
Deterministic: every random choice comes from seeded hash noise.
"""
import json
import struct

import numpy as np
from scipy import ndimage
from skimage import measure


def srgb(c):
    """8-bit sRGB triple -> linear float (Godot shades in linear space)."""
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# Materials: name -> (sRGB colour, roughness, specular, emission code 0 none / 0.5 molten / 1.0 control glow)
MATS = {
    "fungus": ((214, 204, 180), 0.42, 0.5, 0.0),
    "fungus_dk": ((150, 136, 112), 0.7, 0.3, 0.0),
    "bone": ((222, 206, 160), 0.35, 0.55, 0.0),
    "root": ((112, 96, 78), 0.7, 0.3, 0.0),
    "root_dk": ((62, 50, 42), 0.5, 0.4, 0.0),
    "flesh": ((178, 42, 38), 0.18, 0.7, 0.0),
    "flesh_dk": ((128, 26, 28), 0.2, 0.7, 0.0),
    "gill": ((204, 74, 64), 0.15, 0.75, 0.0),
    "slime": ((206, 198, 156), 0.05, 0.9, 0.0),
    "blood": ((110, 10, 12), 0.08, 0.85, 0.0),
    "spore": ((214, 188, 92), 0.6, 0.3, 0.0),
    "ychitin": ((172, 146, 96), 0.5, 0.4, 0.0),
    "black": ((34, 30, 32), 0.42, 0.55, 0.0),
    "black_hi": ((58, 52, 54), 0.5, 0.5, 0.0),
    "chamber": ((104, 30, 40), 0.12, 0.8, 0.0),
    "molten": ((255, 120, 28), 0.3, 0.5, 0.5),
    "molten_hot": ((255, 196, 92), 0.3, 0.5, 0.5),
    "slurry": ((236, 170, 40), 0.06, 0.9, 0.5),
    "slurry_dk": ((170, 100, 20), 0.1, 0.8, 0.0),
    "glow": ((255, 170, 60), 0.3, 0.5, 1.0),
    "membrane": ((226, 214, 176), 0.08, 0.85, 0.0),
    "concrete": ((150, 148, 140), 0.92, 0.2, 0.0),
    "metal": ((84, 92, 76), 0.55, 0.45, 0.0),
    "wood": ((112, 82, 56), 0.85, 0.2, 0.0),
    "dirt": ((88, 72, 52), 0.95, 0.1, 0.0),
    "uniform": ((96, 104, 74), 0.88, 0.2, 0.0),
    "plate": ((70, 76, 56), 0.7, 0.3, 0.0),
    "helmet": ((84, 92, 66), 0.6, 0.35, 0.0),
    "skin": ((198, 152, 122), 0.5, 0.35, 0.0),
    "gun": ((44, 46, 44), 0.4, 0.55, 0.0),
    "deadskin": ((176, 150, 138), 0.35, 0.5, 0.0),
    "web": ((226, 222, 206), 0.3, 0.6, 0.0),
    "fog": ((196, 194, 176), 1.0, 0.0, 0.0),
    "coat": ((104, 88, 62), 0.9, 0.15, 0.0),
    "steel": ((60, 62, 64), 0.5, 0.45, 0.0),
    "scrap": ((124, 84, 56), 0.8, 0.3, 0.0),
    "hivis": ((214, 112, 32), 0.7, 0.25, 0.0),
    "sc_black": ((30, 32, 36), 0.55, 0.4, 0.0),
    "sc_grey": ((124, 126, 130), 0.5, 0.45, 0.0),
    "sc_green": ((96, 255, 130), 0.3, 0.5, 0.5),
    "jeans": ((58, 78, 112), 0.9, 0.15, 0.0),
    "shirt_r": ((150, 48, 44), 0.85, 0.15, 0.0),
    "shirt_w": ((200, 196, 184), 0.85, 0.15, 0.0),
    "shirt_y": ((196, 160, 60), 0.85, 0.15, 0.0),
    "shirt_b": ((60, 92, 140), 0.85, 0.15, 0.0),
    "hair": ((52, 38, 30), 0.8, 0.2, 0.0),
    "vh_green": ((52, 112, 46), 0.45, 0.5, 0.0),
    "vh_black": ((24, 28, 22), 0.45, 0.5, 0.0),
    "vh_belly": ((150, 160, 96), 0.5, 0.4, 0.0),
    "vh_bronze": ((150, 104, 52), 0.35, 0.6, 0.0),
    "vh_venom": ((190, 240, 40), 0.3, 0.5, 0.5),
    "vh_eye": ((210, 236, 40), 0.3, 0.6, 0.5),
    "fur_tan": ((156, 118, 74), 0.95, 0.1, 0.0),
    "fur_dk": ((54, 44, 36), 0.95, 0.1, 0.0),
    "fur_grey": ((122, 118, 108), 0.95, 0.1, 0.0),
    "fur_brown": ((94, 64, 40), 0.95, 0.1, 0.0),
    "fur_red": ((150, 98, 60), 0.95, 0.1, 0.0),
    "hide_blk": ((38, 34, 32), 0.8, 0.2, 0.0),
    "hide_wht": ((206, 200, 188), 0.8, 0.2, 0.0),
    "hoof": ((40, 36, 32), 0.5, 0.4, 0.0),
    "nose": ((28, 24, 24), 0.3, 0.6, 0.0),
    "vest": ((84, 92, 66), 0.75, 0.25, 0.0),
    "grass": ((86, 112, 62), 0.95, 0.1, 0.0),
    "grass_dk": ((62, 84, 46), 0.95, 0.1, 0.0),
    "crop": ((196, 172, 98), 0.9, 0.15, 0.0),
    "crop_dead": ((120, 96, 62), 0.95, 0.1, 0.0),
    "leaf": ((62, 94, 50), 0.9, 0.15, 0.0),
    "water": ((52, 84, 98), 0.05, 0.9, 0.0),
    "scum": ((150, 146, 92), 0.6, 0.4, 0.0),
    "rock": ((104, 100, 94), 0.9, 0.2, 0.0),
    "rock_dk": ((62, 60, 58), 0.9, 0.2, 0.0),
    "char": ((30, 26, 24), 0.95, 0.1, 0.0),
    "ash": ((120, 116, 110), 0.95, 0.1, 0.0),
}
MAT_ID = {k: i + 1 for i, k in enumerate(MATS)}
ID_MAT = {v: k for k, v in MAT_ID.items()}


# ------------------------------------------------------------------ noise
def _hash(ix, iy, iz, seed):
    h = np.sin(ix * 127.1 + iy * 311.7 + iz * 74.7 + seed * 17.13) * 43758.5453
    return h - np.floor(h)


def vnoise(x, y, z, seed=0):
    xi, yi, zi = np.floor(x), np.floor(y), np.floor(z)
    xf, yf, zf = x - xi, y - yi, z - zi
    u, v, w = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf), zf * zf * (3 - 2 * zf)
    c = {}
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                c[dx, dy, dz] = _hash(xi + dx, yi + dy, zi + dz, seed)
    x00 = c[0, 0, 0] + (c[1, 0, 0] - c[0, 0, 0]) * u
    x10 = c[0, 1, 0] + (c[1, 1, 0] - c[0, 1, 0]) * u
    x01 = c[0, 0, 1] + (c[1, 0, 1] - c[0, 0, 1]) * u
    x11 = c[0, 1, 1] + (c[1, 1, 1] - c[0, 1, 1]) * u
    y0 = x00 + (x10 - x00) * v
    y1 = x01 + (x11 - x01) * v
    return y0 + (y1 - y0) * w


def fbm(x, y, z, freq=1.0, octaves=4, seed=0):
    s, a, n = 0.0, 1.0, 0.0
    for o in range(octaves):
        s = s + a * vnoise(x * freq, y * freq, z * freq, seed + o * 31)
        n += a
        a *= 0.5
        freq *= 2.03
    return s / n


def ridged(x, y, z, freq=1.0, seed=0):
    return 1.0 - np.abs(2.0 * vnoise(x * freq, y * freq, z * freq, seed) - 1.0)


def hn(i, j, seed):
    """Deterministic scalar noise 0..1."""
    return float(_hash(float(i), float(j), 0.0, seed))


# ------------------------------------------------------------------ primitives: (sdf(X, Y, Z), aabb)
def rot(yaw=0.0, pitch=0.0, roll=0.0):
    """Rotation matrix; columns are the local axes in world space (yaw about z, pitch nose-up about y)."""
    cy, sy, cp, sp, cr, sr = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll)
    rz = np.array([[cy, -sy, 0], [sy, cy, 0], [0, 0, 1]])
    ry = np.array([[cp, 0, -sp], [0, 1, 0], [sp, 0, cp]])
    rx = np.array([[1, 0, 0], [0, cr, -sr], [0, sr, cr]])
    return rz @ ry @ rx


def ellipsoid(c, r, R=None):
    c, r = np.asarray(c, float), np.asarray(r, float)

    def f(X, Y, Z):
        px, py, pz = X - c[0], Y - c[1], Z - c[2]
        if R is not None:
            px, py, pz = (R[0, 0] * px + R[1, 0] * py + R[2, 0] * pz, R[0, 1] * px + R[1, 1] * py + R[2, 1] * pz,
                          R[0, 2] * px + R[1, 2] * py + R[2, 2] * pz)
        k0 = np.sqrt((px / r[0]) ** 2 + (py / r[1]) ** 2 + (pz / r[2]) ** 2)
        k1 = np.sqrt((px / r[0] ** 2) ** 2 + (py / r[1] ** 2) ** 2 + (pz / r[2] ** 2) ** 2)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)

    e = r.max()
    return f, (c - e, c + e)


def rcone(a, b, ra, rb):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ra, rb = max(ra, 1e-4), max(rb, 1e-4)
    ba = b - a
    l2 = float(ba @ ba)
    if l2 < 1e-8:
        return ellipsoid(a, (ra, ra, ra))
    rr = ra - rb
    a2 = l2 - rr * rr
    if a2 <= 1e-8:
        return ellipsoid(a if ra > rb else b, (max(ra, rb),) * 3)
    il2 = 1.0 / l2

    def f(X, Y, Z):
        px, py, pz = X - a[0], Y - a[1], Z - a[2]
        y = px * ba[0] + py * ba[1] + pz * ba[2]
        z = y - l2
        cx, cy, cz = px * l2 - ba[0] * y, py * l2 - ba[1] * y, pz * l2 - ba[2] * y
        x2 = cx * cx + cy * cy + cz * cz
        y2, z2 = y * y * l2, z * z * l2
        k = np.sign(rr) * rr * rr * x2
        d1 = np.sqrt(x2 + z2) * il2 - rb
        d2 = np.sqrt(x2 + y2) * il2 - ra
        d3 = (np.sqrt(np.maximum(x2 * a2 * il2, 0.0)) + y * rr) * il2 - ra
        return np.where(np.sign(z) * a2 * z2 > k, d1, np.where(np.sign(y) * a2 * y2 < k, d2, d3))

    e = max(ra, rb)
    return f, (np.minimum(a, b) - e, np.maximum(a, b) + e)


def rbox(c, h, r=0.02, R=None):
    """Rounded box: centre c, half extents h, corner radius r."""
    c, h = np.asarray(c, float), np.asarray(h, float)

    def f(X, Y, Z):
        px, py, pz = X - c[0], Y - c[1], Z - c[2]
        if R is not None:
            px, py, pz = (R[0, 0] * px + R[1, 0] * py + R[2, 0] * pz, R[0, 1] * px + R[1, 1] * py + R[2, 1] * pz,
                          R[0, 2] * px + R[1, 2] * py + R[2, 2] * pz)
        qx, qy, qz = np.abs(px) - h[0] + r, np.abs(py) - h[1] + r, np.abs(pz) - h[2] + r
        out = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2 + np.maximum(qz, 0) ** 2)
        return out + np.minimum(np.maximum(qx, np.maximum(qy, qz)), 0) - r

    e = np.linalg.norm(h)
    return f, (c - e, c + e)


def bez(p0, p1, p2, p3, n=8):
    p0, p1, p2, p3 = (np.asarray(p, float) for p in (p0, p1, p2, p3))
    t = np.linspace(0.0, 1.0, n + 1)[:, None]
    u = 1 - t
    return p0 * u ** 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ** 3


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


# ------------------------------------------------------------------ the sculpt volume
class Sculpt:
    def __init__(self, lo, hi, vox):
        self.lo = np.asarray(lo, float)
        self.vox = vox
        self.n = (np.ceil((np.asarray(hi, float) - self.lo) / vox).astype(int) + 1)
        self.field = np.full(self.n, 5.0, np.float32)
        self.dist = np.full(self.n, 5.0, np.float32)
        self.mat = np.zeros(self.n, np.uint8)

    def _grid(self, lo, hi):
        i0 = np.clip(np.floor((np.asarray(lo) - self.lo) / self.vox).astype(int), 0, self.n - 1)
        i1 = np.clip(np.ceil((np.asarray(hi) - self.lo) / self.vox).astype(int) + 1, 0, self.n)
        if np.any(i1 <= i0):
            return None
        sl = tuple(slice(int(a), int(b)) for a, b in zip(i0, i1))
        ax = [self.lo[d] + np.arange(i0[d], i1[d]) * self.vox for d in range(3)]
        X, Y, Z = np.meshgrid(*ax, indexing="ij")
        return sl, X, Y, Z

    def add(self, prim, mat, k=0.0, disp=None, op="u", margin=0.0):
        f, (lo, hi) = prim
        pad = k + self.vox * 3 + margin + (disp[0] * 2.5 if disp else 0.0)
        g = self._grid(lo - pad, hi + pad)
        if g is None:
            return
        sl, X, Y, Z = g
        d = f(X, Y, Z)
        if disp:
            amp, freq, seed = disp
            band = np.abs(d) < amp * 3.0 + self.vox * 3
            if band.any():
                d[band] += (fbm(X[band], Y[band], Z[band], freq, 4, seed) - 0.5) * 2.0 * amp
        d = d.astype(np.float32)
        fv = self.field[sl]
        if op == "u":
            nf = smin(fv, d, k) if k > 0 else np.minimum(fv, d)
            dv = self.dist[sl]
            m = d < dv
            mv = self.mat[sl]
            mv[m] = MAT_ID[mat]
            np.minimum(dv, d, out=dv)
            self.field[sl] = nf
        else:   # carve: d is the cutter; its walls take the material
            nf = smax(fv, -d, k) if k > 0 else np.maximum(fv, -d)
            m = (np.abs(d) < self.vox * 3 + k) & (fv < self.vox * 3 + k)
            mv = self.mat[sl]
            mv[m] = MAT_ID[mat]
            dv = self.dist[sl]
            dv[m] = np.abs(d[m])
            self.field[sl] = nf

    def chain(self, pts, radii, mat, k=0.0, disp=None):
        for i in range(len(pts) - 1):
            self.add(rcone(pts[i], pts[i + 1], radii[i], radii[i + 1]), mat, k, disp)

    def roots(self, pts, radii, mat, twist=2.5, strands=3, k=0.035, disp=None, seed=0):
        """A limb made of twisted root strands around the centreline pts (radius radii)."""
        pts = np.asarray(pts, float)
        n = len(pts)
        for j in range(strands):
            sp = []
            sr = []
            for i in range(n):
                d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
                d /= np.linalg.norm(d)
                u = np.cross(d, [0, 0, 1.0])
                if np.linalg.norm(u) < 0.2:
                    u = np.cross(d, [1.0, 0, 0])
                u /= np.linalg.norm(u)
                v = np.cross(d, u)
                a = 2 * np.pi * j / strands + twist * i / (n - 1) * 2 * np.pi + hn(j, i, seed) * 0.3
                sp.append(pts[i] + (u * np.cos(a) + v * np.sin(a)) * radii[i] * 0.48)
                sr.append(radii[i] * (0.6 + 0.12 * hn(j, i + 9, seed)))
            self.chain(sp, sr, mat, k, disp)

    # -------------------------------------------------------------- mesh, paint, export
    def sample(self, P):
        idx = ((P - self.lo) / self.vox).T
        return ndimage.map_coordinates(self.field, idx, order=1, mode="nearest")

    def mesh(self, paint=None):
        for ax in range(3):   # close the surface at the volume edges
            for e in (0, -1):
                sl = [slice(None)] * 3
                sl[ax] = e
                self.field[tuple(sl)] = np.maximum(self.field[tuple(sl)], self.vox)
        verts, faces, _, _ = measure.marching_cubes(self.field, 0.0, spacing=(self.vox,) * 3)
        verts = verts + self.lo
        gx, gy, gz = np.gradient(self.field, self.vox)
        idx = ((verts - self.lo) / self.vox).T
        n = np.stack([ndimage.map_coordinates(g, idx, order=1, mode="nearest") for g in (gx, gy, gz)], 1)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        mi = np.clip(np.rint(idx.T).astype(int), 0, self.n - 1)
        mat = self.mat[mi[:, 0], mi[:, 1], mi[:, 2]]
        # Fill unknown materials from the nearest voxel that has one.
        if (mat == 0).any():
            known = self.mat > 0
            _, ind = ndimage.distance_transform_edt(~known, return_indices=True)
            near = self.mat[ind[0], ind[1], ind[2]]
            mat = np.where(mat == 0, near[mi[:, 0], mi[:, 1], mi[:, 2]], mat)
        col = np.zeros((len(verts), 3))
        rough = np.zeros(len(verts))
        spec = np.zeros(len(verts))
        emis = np.zeros(len(verts))
        for mid, name in ID_MAT.items():
            m = mat == mid
            if m.any():
                c, r, s, e = MATS[name]
                col[m] = srgb(c)
                rough[m], spec[m], emis[m] = r, s, e
        names = np.array([ID_MAT.get(int(m), "fungus") for m in mat])
        V = {"p": verts, "n": n, "col": col, "rough": rough, "spec": spec, "emis": emis, "mat": names}
        # Mottling and pores on organic, non-emissive surfaces.
        x, y, z = verts[:, 0], verts[:, 1], verts[:, 2]
        org = emis == 0
        mot = 0.8 + 0.4 * fbm(x, y, z, 4.0, 3, 5)
        col[org] *= mot[org, None]
        pores = (vnoise(x * 38, y * 38, z * 38, 9) > 0.86) & org
        col[pores] *= 0.45
        if paint is not None:
            paint(V)
        # Baked ambient occlusion from the distance field.
        ao = np.ones(len(verts))
        for dd, w in ((0.03, 0.9), (0.08, 0.6), (0.18, 0.35), (0.35, 0.2)):
            s = self.sample(verts + n * dd)
            ao -= w * np.clip((dd - s) / dd, 0.0, 1.0)
        ao = np.clip(ao, 0.3, 1.0)
        lit = V["emis"] > 0.75
        wet = np.isin(V["mat"], ["flesh", "flesh_dk", "gill", "slime", "blood", "bone", "ychitin", "chamber"])
        col = V["col"] * np.where(lit[:, None], 1.0, np.where(wet[:, None], ao[:, None] ** 0.55, ao[:, None]))
        V["col"] = col
        V["faces"] = faces
        return V


def export(path, V):
    """Godot coordinates: X = forward, Y = up, Z = right. The axis swap mirrors, so winding is flipped."""
    p, n = V["p"], V["n"]
    gp = np.stack([p[:, 0], p[:, 2], p[:, 1]], 1).astype(np.float32)
    gn = np.stack([n[:, 0], n[:, 2], n[:, 1]], 1).astype(np.float32)
    col = np.concatenate([np.clip(V["col"], 0, 1), V["emis"][:, None]], 1).astype(np.float32)
    uv = np.stack([V["rough"], V["spec"]], 1).astype(np.float32)
    faces = V["faces"].astype(np.int32)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<ii", len(gp), len(faces)))
        for a in (gp, gn, col, uv, faces):
            fh.write(np.ascontiguousarray(a).tobytes())
    return {"verts": int(len(gp)), "tris": int(len(faces))}


# ------------------------------------------------------------------ shared paint helpers
def blend(V, mask_w, name):
    """Blends vertex colour (and wetness) toward material `name` by weight mask_w (0..1)."""
    c, r, s, _ = MATS[name]
    w = np.clip(mask_w, 0, 1)[:, None]
    V["col"] = V["col"] * (1 - w) + srgb(c) * w
    V["rough"] = V["rough"] * (1 - w[:, 0]) + r * w[:, 0]
    V["spec"] = V["spec"] * (1 - w[:, 0]) + s * w[:, 0]


def veins(V, mats, freq, thresh, name, seed, glow=False):
    p = V["p"]
    on = np.isin(V["mat"], mats)
    rd = ridged(p[:, 0], p[:, 1], p[:, 2], freq, seed) * 0.7 + ridged(p[:, 0], p[:, 1], p[:, 2], freq * 2.1, seed + 3) * 0.3
    w = np.clip((rd - thresh) / (1 - thresh), 0, 1) * on
    blend(V, w * 1.4, name)
    if glow:
        V["emis"] = np.where(w > 0.35, MATS[name][3], V["emis"])
    return w


def blood(V, centre, radius, seed, drip=0.0, strength=1.0):
    """Blood splatter around centre (falls off with distance, broken by noise), plus drips running downward."""
    p = V["p"]
    d = np.linalg.norm(p - np.asarray(centre), axis=1) / radius
    nz = fbm(p[:, 0], p[:, 1], p[:, 2], 7.0, 3, seed)
    w = np.clip((1.0 - d) * 1.6 + (nz - 0.5) * 1.6, 0, 1)
    if drip > 0:
        st = vnoise(p[:, 0] * 14, p[:, 1] * 14, p[:, 2] * 1.5, seed + 7)
        below = np.clip((np.asarray(centre)[2] + radius * 0.3 - p[:, 2]) / drip, 0, 1)
        lat = np.linalg.norm((p - np.asarray(centre))[:, :2], axis=1) < radius * 1.1
        w = np.maximum(w, (st > 0.72) * below * lat)
    em = V["emis"] < 0.75
    blend(V, w * strength * em, "blood")


class GoreSet:
    """Collects small, fine-detail ops (victims, gore) and sculpts them in fine-grained clusters so they survive
    next to huge, coarse-grained creatures. Same add/chain interface as Sculpt."""
    def __init__(self, vox=0.025, cell=3.0):
        self.ops, self.vox, self.cell = [], vox, cell

    def add(self, prim, mat, k=0.0, disp=None, op="u", margin=0.0):
        self.ops.append((prim, mat, k, disp, op))

    def chain(self, pts, radii, mat, k=0.0, disp=None):
        for i in range(len(pts) - 1):
            self.add(rcone(pts[i], pts[i + 1], radii[i], radii[i + 1]), mat, k, disp)

    def mesh(self, paint=None):
        groups = {}
        for o in self.ops:
            lo, hi = o[0][1]
            key = tuple(np.floor(((np.asarray(lo) + np.asarray(hi)) / 2) / self.cell).astype(int))
            groups.setdefault(key, []).append(o)
        parts = []
        for ops in groups.values():
            lo = np.min([np.asarray(o[0][1][0]) for o in ops], 0) - 0.25
            hi = np.max([np.asarray(o[0][1][1]) for o in ops], 0) + 0.25
            lo[2] = max(lo[2], -0.05)
            S = Sculpt(lo, hi, self.vox)
            for prim, mat, k, disp, op in ops:
                S.add(prim, mat, k, disp, op)
            if (S.field < 0).any():
                parts.append(S.mesh(paint))
        if not parts:
            return None
        V = {"faces": []}
        off = 0
        for key in ("p", "n", "col", "rough", "spec", "emis", "mat"):
            V[key] = np.concatenate([P[key] for P in parts])
        V["faces"] = np.concatenate([P["faces"] + sum(len(Q["p"]) for Q in parts[:i]) for i, P in enumerate(parts)])
        return V

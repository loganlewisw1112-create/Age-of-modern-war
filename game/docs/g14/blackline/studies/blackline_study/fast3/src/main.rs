// Pixel port of the game's GDScript drawing (g7_cn_mesh.render_z + shadow, pix.Canvas, render.gd _down, g7_cn_lib.selout, g6_lib.tint).
// bl3: moving things over a baked scene (see dump3.gd, raidvid.py).  bl3 bake <dump> <out prefix> k:ss:w:h:px:py:yaw   |   bl3 frames <dump> <plan.txt> <threads>
// from fast/src/main.rs, which stays as it is: bl <dump> <outdir> <threads> <view>...   view = name:yaw_deg:k:ss:cw:ch:px:py:every   -> outdir/name_%03d.png (frame / every)
use std::{fs, io::BufWriter, sync::atomic::{AtomicUsize, Ordering}};
type V3 = [f32; 3];
type V2 = [f32; 2];
#[derive(Clone, Copy)]
struct Col { r: f32, g: f32, b: f32, a: f32 }
fn col(r: f32, g: f32, b: f32, a: f32) -> Col { Col { r, g, b, a } }
fn blend(d: Col, o: Col) -> Col {
    let sa = 1.0 - o.a; let a = d.a * sa + o.a;
    if a == 0.0 { return col(0., 0., 0., 0.); }
    col((d.r * d.a * sa + o.r * o.a) / a, (d.g * d.a * sa + o.g * o.a) / a, (d.b * d.a * sa + o.b * o.a) / a, a)
}
fn u8c(v: f32) -> u8 { (v as f64 * 255.0).clamp(0.0, 255.0) as u8 }
struct Cv { w: i32, h: i32, img: Vec<u8>, mask: Vec<f32>, hard: Vec<bool>, team: bool, ds: i32, dw: i32, dirty: Vec<bool> }
impl Cv {
    fn new(w: i32, h: i32) -> Cv { Cv { w, h, img: vec![0; (w * h * 4) as usize], mask: vec![0.0; (w * h) as usize], hard: vec![false; (w * h) as usize], team: false, ds: 0, dw: 0, dirty: vec![] } }
    fn track(&mut self, ss: i32) { self.ds = ss; self.dw = self.w / ss; self.dirty = vec![false; ((self.w / ss) * (self.h / ss)) as usize]; }
    fn get(&self, i: usize) -> Col { let p = &self.img[i * 4..i * 4 + 4]; col((p[0] as f64 / 255.) as f32, (p[1] as f64 / 255.) as f32, (p[2] as f64 / 255.) as f32, (p[3] as f64 / 255.) as f32) }
    fn set(&mut self, i: usize, c: Col) { self.img[i * 4..i * 4 + 4].copy_from_slice(&[u8c(c.r), u8c(c.g), u8c(c.b), u8c(c.a)]); }
    fn px(&mut self, x: i32, y: i32, mut c: Col) {
        if x < 0 || y < 0 || x >= self.w || y >= self.h { return; }
        let i = (y * self.w + x) as usize; if self.ds > 0 { self.dirty[((y / self.ds) * self.dw + x / self.ds) as usize] = true; }
        let a0 = c.a;      // how much this pixel covers what is under it
        if a0 >= 0.6 { self.hard[i] = true; }      // painted solid at least once; smoke and fire that only pile up are not
        if c.a < 0.995 { c = blend(self.get(i), c); }
        if self.team { let l = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; self.set(i, col(l, l, l, c.a)); self.mask[i] = 1.0; }
        else { self.set(i, c); self.mask[i] = if a0 >= 0.995 { 0.0 } else { self.mask[i] * (1.0 - a0) }; }
    }
}
fn hn(x: i64, y: i64, s: i64) -> f64 {
    let mut h = (x.wrapping_mul(374761393).wrapping_add(y.wrapping_mul(668265263)).wrapping_add(s.wrapping_mul(1442695041))) & 0xFFFFFFFF;
    h = ((h ^ (h >> 13)).wrapping_mul(1274126177)) & 0xFFFFFFFF;
    h ^= h >> 16;
    (h & 0xFFFF) as f64 / 65535.0
}
const VIEW: V3 = [0.6124, 0.6124, 0.5];
fn dot(a: V3, b: V3) -> f32 { a[0] * b[0] + a[1] * b[1] + a[2] * b[2] }
fn depth(w: V3) -> f32 { dot(w, VIEW) }
fn cross2(a: V2, b: V2) -> f32 { a[0] * b[1] - a[1] * b[0] }
fn sub2(a: V2, b: V2) -> V2 { [a[0] - b[0], a[1] - b[1]] }
fn scr(o: V2, w: V3) -> V2 {
    let p = [(w[0] as f64 / 4.0) as f32, (w[1] as f64 / 4.0) as f32, (w[2] as f64 * 9.8) as f32];
    [(o[0] as f64 + (p[0] as f64 - p[1] as f64) * 32.0) as f32, (o[1] as f64 + (p[0] as f64 + p[1] as f64) * 16.0 - p[2] as f64) as f32]
}
fn tone(n: V3) -> i32 {
    let l = ((0.5f32 * 0.5 + 0.35 * 0.35 + 0.79 * 0.79) as f32).sqrt();
    let d = dot(n, [-0.5 / l, 0.35 / l, 0.79 / l]);
    if d > 0.93 { 4 } else if d > 0.72 { 3 } else if d > 0.35 { 2 } else if d > -0.6 { 1 } else { 0 }
}
struct Face { flags: u32, rp: usize, t: i32, dt: i32, n: V3, c: V3, w: Vec<V3> }
struct Dec { k: u32, team: bool, col: Col, n: V3, p: Vec<V3> }
struct Part { layer: f32, bias: f32, sum: V3, n: f32, f: Vec<Face>, d: Vec<Dec>, body: bool }
struct Rd<'a> { b: &'a [f32], i: usize }
impl<'a> Rd<'a> {
    fn f(&mut self) -> f32 { self.i += 1; self.b[self.i - 1] }
    fn v(&mut self) -> V3 { [self.f(), self.f(), self.f()] }
}
struct Xf { c: f64, s: f64, k: f64, m: Option<[f32; 12]> }      // m: x y z axes, origin
impl Xf {
    fn rot(&self, p: V3) -> V3 { match &self.m { Some(m) => std::array::from_fn(|i| m[i] * p[0] + m[3 + i] * p[1] + m[6 + i] * p[2]), None => p } }
    fn bare(&self) -> Xf { Xf { c: self.c, s: self.s, k: self.k, m: None } }
    fn ps(&self, p: V3, n: f32) -> V3 { let mut q = self.rot(p); if let Some(m) = &self.m { for i in 0..3 { q[i] += m[9 + i] * n; } } self.bare().p(q) }
    fn d(&self, p: V3) -> V3 { let p = self.rot(p); let (x, y) = (p[0] as f64, p[1] as f64); [(x * self.c - y * self.s) as f32, (x * self.s + y * self.c) as f32, p[2]] }
    fn p(&self, p: V3) -> V3 { if let Some(m) = &self.m { let q = self.rot(p); return self.bare().p([q[0] + m[9], q[1] + m[10], q[2] + m[11]]); } let q = self.d(p); [(q[0] as f64 * self.k) as f32, (q[1] as f64 * self.k) as f32, (q[2] as f64 * self.k) as f32] }
}
fn scene(r: &mut Rd, x: &Xf, body: bool, out: &mut Vec<Part>) {
    {
        let np = r.f() as usize;
        for _ in 0..np {
            let (layer, bias) = (r.f(), r.f()); let s0 = r.v(); let n = r.f(); let sum = x.ps(s0, n); let nf = r.f() as usize; let nd = r.f() as usize;
            let mut p = Part { layer, bias, sum, n, f: Vec::with_capacity(nf), d: Vec::with_capacity(nd), body };
            for _ in 0..nf {
                let flags = r.f() as u32; let rp = r.f() as usize; let t = r.f() as i32; let dt = r.f() as i32;
                let n = x.d(r.v()); let c = x.p(r.v()); let m = r.f() as usize;
                let w = (0..m).map(|_| x.p(r.v())).collect();
                p.f.push(Face { flags, rp, t, dt, n, c, w });
            }
            for _ in 0..nd {
                let mut k = r.f() as u32; let team = r.f() > 0.5; let c = col(r.f(), r.f(), r.f(), r.f()); let n = x.d(r.v()); let m = r.f() as usize;
                let mut pts: Vec<V3> = vec![];
                if k == 3 { // soft patch facing the camera
                    let a = r.v(); let rad = r.v()[0] as f64; k = 2;
                    let v = VIEW; let ul = ((v[0] * v[0] + v[1] * v[1]) as f64).sqrt();
                    let u = [v[1] as f64 / ul, -v[0] as f64 / ul, 0.0];
                    let vl = (dot(v, v) as f64).sqrt(); let vn = [v[0] as f64 / vl, v[1] as f64 / vl, v[2] as f64 / vl];
                    let w = [u[1] * vn[2] - u[2] * vn[1], u[2] * vn[0] - u[0] * vn[2], u[0] * vn[1] - u[1] * vn[0]];
                    let c0 = x.p(a);
                    for i in 0..10 { let t = std::f64::consts::TAU * i as f64 / 10.0; let (ct, st) = (t.cos() * rad * x.k, t.sin() * rad * x.k);
                        pts.push([(c0[0] as f64 + u[0] * ct + w[0] * st) as f32, (c0[1] as f64 + u[1] * ct + w[1] * st) as f32, (c0[2] as f64 + u[2] * ct + w[2] * st) as f32]); }
                } else { for _ in 0..m { pts.push(x.p(r.v())); } }
                p.d.push(Dec { k, team, col: c, n, p: pts });
            }
            out.push(p);
        }
    }
}
fn spans(pts: &[V2], w: i32, h: i32, mut f: impl FnMut(i32, i32, i32)) {
    if pts.len() < 3 { return; }
    let (mut lo, mut hi) = (f32::INFINITY, f32::NEG_INFINITY);
    for p in pts { lo = lo.min(p[1]); hi = hi.max(p[1]); }
    let n = pts.len(); let mut xs: Vec<f64> = Vec::with_capacity(8);
    for y in (lo.floor() as i32).max(0)..=(hi.ceil() as i32).min(h - 1) {
        let sy = y as f64 + 0.5; xs.clear();
        for i in 0..n { let a = pts[i]; let b = pts[(i + 1) % n]; let (ay, by) = (a[1] as f64, b[1] as f64);
            if (ay <= sy && by > sy) || (by <= sy && ay > sy) { xs.push(a[0] as f64 + (sy - ay) / (by - ay) * (b[0] as f64 - a[0] as f64)); } }
        xs.sort_by(|a, b| a.partial_cmp(b).unwrap());
        let mut k = 0;
        while k + 1 < xs.len() { let a = ((xs[k] - 0.5).ceil() as i32).max(0); let b = ((xs[k + 1] - 0.5).ceil() as i32).min(w); if a < b { f(y, a, b); } k += 2; }
    }
}
fn plane(p: &[V2], d: &[f32]) -> V3 {
    let (mut best, mut bi) = (0.0f32, 0usize);
    for i in 1..p.len().saturating_sub(1) { let ar = cross2(sub2(p[i], p[0]), sub2(p[i + 1], p[0])).abs(); if ar > best { best = ar; bi = i; } }
    if bi == 0 || best < 0.05 { return [0., 0., (d.iter().map(|q| *q as f64).sum::<f64>() / d.len().max(1) as f64) as f32]; }
    let e1 = sub2(p[bi], p[0]); let e2 = sub2(p[bi + 1], p[0]);
    let (d1, d2) = (d[bi] as f64 - d[0] as f64, d[bi + 1] as f64 - d[0] as f64);
    let (ax, ay, bx, by) = (e1[0] as f64, e1[1] as f64, e2[0] as f64, e2[1] as f64);
    let det = ax * by - ay * bx; let a = (d1 * by - d2 * ay) / det; let b = (ax * d2 - bx * d1) / det;
    [a as f32, b as f32, (d[0] as f64 - a * p[0][0] as f64 - b * p[0][1] as f64) as f32]
}
struct Sp { ox: i64, oy: i64 }
fn scan(cv: &mut Cv, zb: &mut [f32], pts: &[V2], pl: V3, c: Col, sp: Option<&Sp>, tol: f64, write: bool) {
    let (w, h) = (cv.w, cv.h);
    spans(pts, w, h, |y, a, b| for x in a..b {
        let d = pl[0] as f64 * (x as f64 + 0.5) + pl[1] as f64 * (y as f64 + 0.5) + pl[2] as f64; let i = (y * w + x) as usize;
        if d >= zb[i] as f64 - tol {
            if write && d > zb[i] as f64 { zb[i] = d as f32; }
            let q = if let Some(s) = sp { let k = 1.0 + (hn(x as i64 - s.ox + 4096, y as i64 - s.oy + 4096, 12) - 0.5) * 0.03;
                let m = |v: f32| (v as f64 * k).clamp(0.0, 1.0) as f32; col(m(c.r), m(c.g), m(c.b), c.a) } else { c };
            cv.px(x, y, q);
        }
    });
}
fn line(cv: &mut Cv, zb: &mut [f32], a: V2, b: V2, c: Col, da: f32, db: f32, tol: f64, write: bool) {
    let (mut x0, mut y0, x1, y1) = (a[0].floor() as i32, a[1].floor() as i32, b[0].floor() as i32, b[1].floor() as i32);
    let (dx, dy) = ((x1 - x0).abs(), -(y1 - y0).abs()); let sx = if x0 < x1 { 1 } else { -1 }; let sy = if y0 < y1 { 1 } else { -1 };
    let mut err = dx + dy; let n = 1.max(dx.max(-dy)); let mut s = 0;
    loop {
        if x0 >= 0 && y0 >= 0 && x0 < cv.w && y0 < cv.h {
            let d = da as f64 + (db as f64 - da as f64) * (s as f64 / n as f64); let i = (y0 * cv.w + x0) as usize;
            if d >= zb[i] as f64 - tol { if write && d > zb[i] as f64 { zb[i] = d as f32; } cv.px(x0, y0, c); }
        }
        if x0 == x1 && y0 == y1 { break; }
        let e2 = 2 * err; if e2 >= dy { err += dy; x0 += sx; } if e2 <= dx { err += dx; y0 += sy; } s += 1;
    }
}
fn face(cv: &mut Cv, zb: &mut [f32], f: &Face, body: bool, pal: &[[Col; 6]], o: V2, sp: &Sp) {
    let rp = &pal[f.rp]; let mut t = if f.t >= 0 { f.t } else { tone(f.n) };
    if f.t < 0 && f.c[2] < 0.95 && f.c[2] > 0.05 && !body { t -= 1; }
    t = (t + f.dt).clamp(0, 5);
    let pts: Vec<V2> = f.w.iter().map(|q| scr(o, *q)).collect(); let ds: Vec<f32> = f.w.iter().map(|q| depth(*q)).collect();
    let pl = plane(&pts, &ds); let n = pts.len(); let mut area = 0f64; let mut cen = [0f32; 2];
    for i in 0..n { area += cross2(pts[i], pts[(i + 1) % n]) as f64; cen[0] += pts[i][0]; cen[1] += pts[i][1]; }
    cen = [cen[0] / n as f32, cen[1] / n as f32]; area = area.abs() * 0.5;
    cv.team = f.flags & 1 != 0;
    scan(cv, zb, &pts, pl, rp[t as usize], if f.flags & 4 == 0 { Some(sp) } else { None }, 0.03, true);
    cv.team = false;
    if f.flags & 2 == 0 || area < 10.0 { return; }
    for i in 0..n { let (a, b) = (pts[i], pts[(i + 1) % n]); let e = sub2(b, a);
        if ((e[0] * e[0] + e[1] * e[1]) as f32).sqrt() < 1.5 { continue; }
        let l = (e[0] * e[0] + e[1] * e[1]).sqrt(); let mut nn = [e[1] / l, -e[0] / l];
        let m = [(a[0] + b[0]) * 0.5 - cen[0], (a[1] + b[1]) * 0.5 - cen[1]];
        if nn[0] * m[0] + nn[1] * m[1] < 0.0 { nn = [-nn[0], -nn[1]]; }
        let up = nn[0] * -0.55 + nn[1] * -0.83; let (da, db) = (ds[i], ds[(i + 1) % n]);
        if up > 0.45 { let c = rp[(t + 1).min(5) as usize]; line(cv, zb, a, b, col(c.r, c.g, c.b, 0.75), da, db, 0.05, false); }
        else if up < -0.6 { let c = rp[(t - 1).max(0) as usize]; line(cv, zb, a, b, col(c.r, c.g, c.b, 0.6), da, db, 0.05, false); }
    }
}
fn decal(cv: &mut Cv, zb: &mut [f32], d: &Dec, o: V2, write: bool) {
    cv.team = d.team; let s: Vec<V2> = d.p.iter().map(|q| scr(o, *q)).collect();
    match d.k {
        0 => line(cv, zb, s[0], s[1], d.col, depth(d.p[0]), depth(d.p[1]), 0.07, write),
        1 => { let (x, y) = (s[0][0].floor() as i32, s[0][1].floor() as i32); if x >= 0 && y >= 0 && x < cv.w && y < cv.h { let dd = depth(d.p[0]); let i = (y * cv.w + x) as usize;
            if dd as f64 >= zb[i] as f64 - 0.07 { if write && dd > zb[i] { zb[i] = dd; } cv.px(x, y, d.col); } } }
        _ => { let ds: Vec<f32> = d.p.iter().map(|q| depth(*q)).collect(); let pl = plane(&s, &ds); scan(cv, zb, &s, pl, d.col, None, 0.07, write) }
    }
    cv.team = false;
}
const SH: Col = Col { r: 0.03, g: 0.04, b: 0.03, a: 0.40 };
fn down(cv: &Cv, n: i32, hidef: bool, keep: Option<(&[bool], &[u8], &[bool])>) -> Cv {      // keep: untouched pixels come straight from the baked picture
    let (gain, lift) = if hidef { (1.55f64, 0.165f64) } else { (2.5, 0.20) };
    let (w, h) = (cv.w / n, cv.h / n); let mut out = Cv::new(w, h); let area = (n * n) as f64;
    for y in 0..h { for x in 0..w {
        if let Some((d, bi, bh)) = keep { let o = (y * w + x) as usize; if !d[o] { out.img[o * 4..o * 4 + 4].copy_from_slice(&bi[o * 4..o * 4 + 4]); out.hard[o] = bh[o]; continue; } }
        let (mut sum, mut solid, mut sh, mut red, mut tm, mut gas, mut ga, mut tw) = ([0f32; 3], 0, 0f64, 0, 0, [0f32; 3], 0f64, 0f32); let mut hd = 0; let (mut dk, mut da) = ([0f32; 3], 0f64);      // dk: dark smoke, which keeps its own see-through strength
        for j in 0..n { for i in 0..n { let q = ((y * n + j) * cv.w + x * n + i) as usize; if cv.img[q * 4 + 3] == 0 { continue; } let c = cv.get(q);
            if !cv.hard[q] && c.r.min(c.g).min(c.b) > 0.13 && c.r as f64 + c.g as f64 + c.b as f64 <= 0.9 { dk[0] += c.r * c.a; dk[1] += c.g * c.a; dk[2] += c.b * c.a; da += c.a as f64; }
            else if c.a > 0.6 { solid += 1; if cv.hard[q] { hd += 1; } sum[0] += c.r; sum[1] += c.g; sum[2] += c.b; if c.r as f64 > 0.7 && c.r as f64 > c.g as f64 * 2.2 { red += 1; } if cv.mask[q] > 0.0 { tm += 1; tw += cv.mask[q]; } }
            else if c.a > 0.0 && c.r as f64 + c.g as f64 + c.b as f64 > 0.9 { gas[0] += c.r * c.a; gas[1] += c.g * c.a; gas[2] += c.b * c.a; ga += c.a as f64; }
            else { sh += c.a as f64; } } }
        let o = (y * w + x) as usize;
        if solid as f64 >= area * 0.40 {
            let m = |v: f32| ((v / solid as f32 - 0.15) * gain as f32 + lift as f32) as f64;
            let mut c = col(m(sum[0]).clamp(0.05, 1.0) as f32, m(sum[1]).clamp(0.05, 1.0) as f32, m(sum[2]).clamp(0.055, 1.0) as f32, 1.0);
            if red as f64 >= area * 0.10 { c = col(1.0, 52. / 255., 38. / 255., 1.0); }
            let team = tm as f64 >= area * 0.28; let w1 = if team { tw / tm as f32 } else { 0.0 }; if team { let g = 152f32 / 255.; c = if w1 >= 1.0 { out.team = true; col(g, g, g, 1.0) } else { col(c.r + (g - c.r) * w1, c.g + (g - c.g) * w1, c.b + (g - c.b) * w1, 1.0) }; }
            out.px(x, y, c); out.hard[o] = hd * 2 >= solid; out.team = false; if team { out.mask[o] = w1; }
        } else if da / area > 0.03 && da > ga && da + ga > sh { let g = (da + ga) as f32; out.set(o, col((dk[0] + gas[0]) / g, (dk[1] + gas[1]) / g, (dk[2] + gas[2]) / g, ((da + ga) / area).min(0.92) as f32)); }
        else if ga / area > 0.03 && ga > sh { let g = ga as f32; out.set(o, col(gas[0] / g, gas[1] / g, gas[2] / g, (ga / area).min(0.55) as f32)); }
        else if sh / area > 0.12 { out.set(o, SH); }
    } }
    out
}
fn lit(c: Col) -> Col { // P.mix(_tone(c, 0.42, COLD, 0.12, 0.08), OUTLINE, 0.3)
    let (mx, mn) = (c.r.max(c.g).max(c.b), c.r.min(c.g).min(c.b)); let d = mx - mn;
    let s = if mx != 0.0 { d / mx } else { 0.0 };
    let mut h = if d == 0.0 { 0.0 } else { let q = if c.r == mx { (c.g - c.b) / d } else if c.g == mx { 2.0 + (c.b - c.r) / d } else { 4.0 + (c.r - c.g) / d }; let q = q / 6.0; if q < 0.0 { q + 1.0 } else { q } } as f64;
    if s as f64 > 0.04 { let dd = (0.62 - h + 0.5).rem_euclid(1.0) - 0.5; h = (h + dd * 0.12).rem_euclid(1.0); }
    let (s, v) = ((s as f64 + 0.08).clamp(0., 1.) as f32, (mx as f64 * 0.42).clamp(0., 1.) as f32);
    let hh = ((h as f32) * 6.0) % 6.0; let i = hh.floor(); let f = hh - i; let (p, q, t) = (v * (1. - s), v * (1. - s * f), v * (1. - s * (1. - f)));
    let (r, g, b) = match i as i32 { 0 => (v, t, p), 1 => (q, v, p), 2 => (p, v, t), 3 => (p, q, v), 4 => (t, p, v), _ => (v, p, q) };
    let l = |a: f32, b: f32| a + (b - a) * 0.3; col(l(r, 0.09), l(g, 0.10), l(b, 0.09), 1.0)
}
fn selout(cv: &mut Cv) {
    let src = cv.img.clone(); let (w, h) = (cv.w, cv.h); let op = |x: i32, y: i32| src[((y * w + x) * 4 + 3) as usize] >= 153;
    let ed = |x: i32, y: i32| op(x, y) && cv.hard[(y * w + x) as usize]; let mut todo: Vec<(usize, Col)> = vec![];      // no lines around smoke and fire
    for y in 0..h { for x in 0..w { if op(x, y) { continue; }
        let l = if x + 1 < w && ed(x + 1, y) { Some((x + 1, y)) } else if y + 1 < h && ed(x, y + 1) { Some((x, y + 1)) } else { None };
        let dark = (x > 0 && ed(x - 1, y)) || (y > 0 && ed(x, y - 1)); if l.is_none() && !dark { continue; }
        let mut c = col(0.09, 0.10, 0.09, 1.0);
        if let (Some((a, b)), false) = (l, dark) { let q = &src[((b * w + a) * 4) as usize..]; let f = |v: u8| (v as f64 / 255.) as f32; c = lit(col(f(q[0]), f(q[1]), f(q[2]), f(q[3]))); }
        todo.push(((y * w + x) as usize, c));
    } }
    for (i, c) in todo { cv.set(i, c); cv.mask[i] = 0.0; }
}
struct Mesh { b: Vec<f32>, r: f32 }
struct Base { w: i32, h: i32, img: Vec<u8>, z: Vec<f32>, hd: Vec<bool>, di: Vec<u8>, dh: Vec<bool> }      // a window of the baked scene
struct Vw { name: String, yaw: f64, k: f64, ss: i32, w: i32, h: i32, px: i32, py: i32 }
fn png_out(path: &str, w: i32, h: i32, img: &[u8]) {
    let mut e = png::Encoder::new(BufWriter::new(fs::File::create(path).unwrap()), w as u32, h as u32);
    e.set_color(png::ColorType::Rgba); e.set_depth(png::BitDepth::Eight); e.set_compression(png::Compression::Fast); e.write_header().unwrap().write_image_data(img).unwrap();
}
fn key(p: &Part) -> f64 { let n = p.n.max(1.0); depth([p.sum[0] / n, p.sum[1] / n, p.sum[2] / n]) as f64 + p.bias as f64 }
fn mid(d: &Dec) -> f64 { d.p.iter().map(|q| depth(*q) as f64).sum::<f64>() / d.p.len().max(1) as f64 }
fn shadow(sm: &mut [bool], parts: &[Part], o: V2, w: i32, h: i32, pl: f64, sun: [f64; 2]) {      // onto the level z = pl (already scaled)
    for p in parts { for f in &p.f {
        let pts: Vec<V2> = f.w.iter().map(|q| { let z = q[2] as f64 - pl; scr(o, [(q[0] as f64 + z * sun[0]) as f32, (q[1] as f64 + z * sun[1]) as f32, pl as f32]) }).collect();
        if f.w.iter().all(|q| (q[2] as f64) < pl - 0.02) { continue; }
        let mut ar = 0f64; for i in 0..pts.len() { ar += cross2(pts[i], pts[(i + 1) % pts.len()]) as f64; } if ar.abs() < 1.0 { continue; }
        spans(&pts, w, h, |y, a, b| for x in a..b { sm[(y * w + x) as usize] = true; });
    } }
}
fn solids(cv: &mut Cv, zb: &mut [f32], parts: &mut [Part], pal: &[[Col; 6]], o: V2, sp: &Sp) {
    parts.sort_by(|a, b| a.layer.partial_cmp(&b.layer).unwrap().then(key(a).partial_cmp(&key(b)).unwrap()));
    for p in parts.iter() {
        let mut fs: Vec<&Face> = p.f.iter().filter(|f| dot(f.n, VIEW) > 0.015).collect(); fs.sort_by(|a, b| depth(a.c).partial_cmp(&depth(b.c)).unwrap());
        for f in fs { face(cv, zb, f, p.body, pal, o, sp); }
        for d in &p.d { if d.n != [0., 0., 0.] && dot(d.n, VIEW) <= 0.015 { continue; } if d.col.a >= 0.98 { decal(cv, zb, d, o, true); } }
    }
}
fn softs(cv: &mut Cv, zb: &mut [f32], parts: &[Part], o: V2) {
    let mut late: Vec<&Dec> = vec![];
    for p in parts { for d in &p.d { if d.col.a < 0.98 && (d.n == [0., 0., 0.] || dot(d.n, VIEW) > 0.015) { late.push(d); } } }
    late.sort_by(|a, b| mid(a).partial_cmp(&mid(b)).unwrap());
    for d in late { decal(cv, zb, d, o, false); }
}
fn paint_team(cv: &mut Cv) { for i in 0..cv.mask.len() { if cv.mask[i] > 0.0 { let c = cv.get(i); let w = cv.mask[i]; let k = 0.45 + c.r as f64 * 0.9; let m = |t: u8| ((t as f64 / 255.) as f32 as f64 * k).clamp(0., 1.) as f32; cv.set(i, if w >= 1.0 { col(m(0x4f), m(0x7d), m(0xb0), c.a) } else { let q = |a: f32, b: f32| a + (b - a) * w; col(q(c.r, m(0x4f)), q(c.g, m(0x7d)), q(c.b, m(0xb0)), c.a) }); } } }
fn bytes<T>(v: &[T]) -> &[u8] { unsafe { std::slice::from_raw_parts(v.as_ptr() as *const u8, std::mem::size_of_val(v)) } }
fn sun() -> [f64; 2] { std::env::var("BL_SUN").ok().and_then(|s| { let q: Vec<f64> = s.split(',').filter_map(|x| x.parse().ok()).collect(); if q.len() == 2 { Some([q[0], q[1]]) } else { None } }).unwrap_or([0.42, -0.10]) }
struct Dump { fr: Vec<(usize, usize, usize)>, raw: Vec<u8>, pal: Vec<[Col; 6]>, mesh: Vec<Mesh> }
fn floats(raw: &[u8], i: usize, n: usize) -> Vec<f32> { raw[i..i + n * 4].chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect() }
fn load(path: &str) -> Dump {
    let raw = fs::read(path).unwrap(); let u = |i: usize| u32::from_le_bytes(raw[i..i + 4].try_into().unwrap()) as usize;
    let n = u(0); let mut i = 4; let mut fr = vec![];
    for _ in 0..n { let (id, sz) = (u(i), u(i + 4)); fr.push((id, i + 8, sz)); i += 8 + sz * 4; }
    let np = u(i); let pf = floats(&raw, i + 4, np * 18); i += 4 + np * 72;
    let pal = pf.chunks_exact(18).map(|c| std::array::from_fn(|k| col(c[k * 3], c[k * 3 + 1], c[k * 3 + 2], 1.0))).collect();
    let nm = u(i); i += 4; let mut mesh = vec![];
    for _ in 0..nm { let sz = u(i); let b = floats(&raw, i + 4, sz); i += 4 + sz * 4;
        let mut ps = vec![]; scene(&mut Rd { b: &b, i: 0 }, &Xf { c: 1.0, s: 0.0, k: 1.0, m: None }, true, &mut ps);
        let r = ps.iter().flat_map(|p| p.f.iter().flat_map(|f| f.w.iter())).fold(0f32, |a, v| a.max(dot(*v, *v))).sqrt(); mesh.push(Mesh { b, r }); }
    Dump { fr, raw, pal, mesh }
}
// frame record: parts of the scene, parts of the effects, then instances [mesh, n, plane.., 12 numbers]
// a plane of 900 + n is no plane: the thing is gone from building state nr n on (it leaves together with the floor it stands on)
fn items(b: &[f32], d: &Dump, v: &Vw, o: V2, w: i32, h: i32, st: i32) -> (Vec<Part>, Vec<Part>, Vec<(f64, usize, usize)>) {
    let kk = v.k * v.ss as f64; let y = v.yaw.to_radians(); let x = Xf { c: y.cos(), s: y.sin(), k: kk, m: None };
    let mut r = Rd { b, i: 0 }; let (mut s, mut e) = (vec![], vec![]); scene(&mut r, &x, true, &mut s); scene(&mut r, &x, false, &mut e);
    let mut sh = vec![(0.0, 0usize, s.len())]; let n = r.f() as usize;
    for _ in 0..n { let id = r.f() as usize; let np = r.f() as usize; let pl: Vec<f64> = (0..np).map(|_| r.f() as f64).collect(); let m: [f32; 12] = std::array::from_fn(|_| r.f());
        if pl.iter().any(|p| *p >= 900.0 && st >= *p as i32 - 900) { continue; } let me = &d.mesh[id]; let c = scr(o, x.p([m[9], m[10], m[11]])); let rr = me.r * kk as f32 * 13.0; let hz = m[11].max(0.0) * kk as f32 * 12.0;
        if c[0] + rr + hz * 1.6 < 0.0 || c[0] - rr - hz * 1.6 > w as f32 || c[1] + rr + hz * 1.6 < 0.0 || c[1] - rr > h as f32 { continue; }
        let a = s.len(); scene(&mut Rd { b: &me.b, i: 0 }, &Xf { c: x.c, s: x.s, k: x.k, m: Some(m) }, true, &mut s); for p in pl { if p < 900.0 { sh.push((p, a, s.len())); } } }
    (s, e, sh)
}
fn bake(d: &Dump, v: &Vw, out: &str) {
    let (w, h) = (v.w * v.ss, v.h * v.ss); let o = [(v.px * v.ss) as f32, (v.py * v.ss) as f32]; let b = floats(&d.raw, d.fr[0].1, d.fr[0].2);
    let (mut s, e, sh) = items(&b, d, v, o, w, h, -1); let kk = v.k * v.ss as f64; let mut cv = Cv::new(w, h); let mut zb = vec![-1.0e9f32; (w * h) as usize]; let sp = Sp { ox: o[0] as i64, oy: o[1] as i64 };
    { let mut sm = vec![false; (w * h) as usize]; for (p, a, z) in &sh { if *p == 0.0 { shadow(&mut sm, &s[*a..*z], o, w, h, *p * kk, sun()); } } for i in 0..sm.len() { if sm[i] { cv.set(i, SH); } } }
    solids(&mut cv, &mut zb, &mut s, &d.pal, o, &sp); softs(&mut cv, &mut zb, &s, o); softs(&mut cv, &mut zb, &e, o);
    let dn = down(&cv, v.ss, v.k >= 1.5, None);
    for (x, y) in [(".img", bytes(&cv.img)), (".z", bytes(&zb)), (".hd", bytes(&cv.hard)), (".di", bytes(&dn.img)), (".dh", bytes(&dn.hard))] { fs::write(format!("{out}{x}"), y).unwrap(); }
    fs::write(format!("{out}.txt"), format!("{} {}", v.w, v.h)).unwrap(); let mut p = dn; selout(&mut p); png_out(&format!("{out}.png"), p.w, p.h, &p.img);
}
fn window(pre: &str, ox: i32, oy: i32, v: &Vw) -> Base {      // cut the view's window out of the baked files
    use std::io::{Read, Seek, SeekFrom}; let t = fs::read_to_string(format!("{pre}.txt")).unwrap(); let q: Vec<i32> = t.split_whitespace().map(|x| x.parse().unwrap()).collect(); let (bw, bh) = (q[0], q[1]);
    assert!(ox >= 0 && oy >= 0 && ox + v.w <= bw && oy + v.h <= bh, "camera leaves the baked picture: {ox} {oy} of {bw} {bh}");
    let cut = |ext: &str, k: i32, sz: usize| -> Vec<u8> { let mut f = fs::File::open(format!("{pre}{ext}")).unwrap(); let (w, h, x, y, b) = ((v.w * k) as usize, (v.h * k) as usize, (ox * k) as usize, (oy * k) as usize, (bw * k) as usize);
        let mut o = vec![0u8; w * h * sz]; if w == b { f.seek(SeekFrom::Start((y * b * sz) as u64)).unwrap(); f.read_exact(&mut o).unwrap(); return o; }
        for r in 0..h { f.seek(SeekFrom::Start((((y + r) * b + x) * sz) as u64)).unwrap(); f.read_exact(&mut o[r * w * sz..(r + 1) * w * sz]).unwrap(); } o };
    let z = cut(".z", v.ss, 4).chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect(); let bo = |v: Vec<u8>| v.into_iter().map(|x| x != 0).collect::<Vec<bool>>();
    Base { w: v.w * v.ss, h: v.h * v.ss, img: cut(".img", v.ss, 4), z, hd: bo(cut(".hd", v.ss, 1)), di: cut(".di", 1, 4), dh: bo(cut(".dh", 1, 1)) }
}
fn draw(b: &[f32], d: &Dump, v: &Vw, ox: i32, oy: i32, g: &Base, st: i32) -> (Cv, Cv) {
    let (w, h) = (g.w, g.h); let o = [((v.px - ox) * v.ss) as f32, ((v.py - oy) * v.ss) as f32]; let kk = v.k * v.ss as f64; let (mut s, e, sh) = items(b, d, v, o, w, h, st);
    let mut cv = Cv { w, h, img: g.img.clone(), mask: vec![0.0; (w * h) as usize], hard: g.hd.clone(), team: false, ds: 0, dw: 0, dirty: vec![] }; cv.track(v.ss); let mut zb = g.z.clone();
    let mut pls: Vec<f64> = sh.iter().map(|q| q.0).collect(); pls.sort_by(|a, b| a.partial_cmp(b).unwrap()); pls.dedup();
    let mut done = vec![false; (w * h) as usize];
    for p in pls { let mut sm = vec![false; (w * h) as usize]; for (q, a, z) in &sh { if *q == p { shadow(&mut sm, &s[*a..*z], o, w, h, p * kk, sun()); } }
        for y in 0..h { let dep = 0.6124 * ((y as f64 + 0.5 - o[1] as f64) + 9.8 * p * kk) / 4.0 + 0.5 * p * kk; for x in 0..w { let i = (y * w + x) as usize; if !sm[i] || done[i] { continue; }
            let bare = zb[i] < -1.0e8; if bare && p != 0.0 { continue; } if !bare && (zb[i] as f64 - dep).abs() > 0.13 * kk { continue; }
            done[i] = true; cv.dirty[((y / v.ss) * cv.dw + x / v.ss) as usize] = true; let c = cv.get(i); if c.a < 0.02 { cv.set(i, SH); } else if c.a > 0.6 { let q = blend(c, SH); cv.set(i, q); } } } }
    let sp = Sp { ox: o[0] as i64, oy: o[1] as i64 }; solids(&mut cv, &mut zb, &mut s, &d.pal, o, &sp); softs(&mut cv, &mut zb, &s, o);
    let mut fx = Cv::new(w, h); fx.track(v.ss); let em = Cv::new(w / v.ss, h / v.ss);
    let mut e = e; { e.sort_by(|a, b| a.layer.partial_cmp(&b.layer).unwrap().then(key(a).partial_cmp(&key(b)).unwrap())); } solids(&mut fx, &mut zb, &mut e, &d.pal, o, &sp); softs(&mut fx, &mut zb, &e, o);
    let mut a = down(&cv, v.ss, v.k >= 1.5, Some((&cv.dirty, &g.di, &g.dh))); drop(cv); selout(&mut a); paint_team(&mut a);
    let b = down(&fx, v.ss, v.k >= 1.5, Some((&fx.dirty, &em.img, &em.hard))); (a, b)
}
fn lerp_img(a: &mut Cv, b: &Cv, t: f32) { for i in 0..a.img.len() / 4 { let (p, q) = (&a.img[i * 4..i * 4 + 4], &b.img[i * 4..i * 4 + 4]); if p == q { continue; } let (pa, qa) = (p[3] as f32 * (1.0 - t), q[3] as f32 * t); let s = pa + qa; let mut o = [0u8; 4]; if s > 0.0 { for c in 0..3 { o[c] = ((p[c] as f32 * pa + q[c] as f32 * qa) / s) as u8; } o[3] = s as u8; } a.img[i * 4..i * 4 + 4].copy_from_slice(&o); } }
fn main() {
    let a: Vec<String> = std::env::args().collect(); let d = load(&a[2]);
    if a[1] == "bake" { let q: Vec<f64> = a[4].split(':').map(|x| x.parse().unwrap()).collect(); bake(&d, &Vw { name: String::new(), k: q[0], ss: q[1] as i32, w: q[2] as i32, h: q[3] as i32, px: q[4] as i32, py: q[5] as i32, yaw: q[6] }, &a[3]); println!("OK baked"); return; }
    let j: usize = a[4].parse().unwrap(); let (mut vs, mut bs, mut fs_) = (vec![], std::collections::HashMap::new(), vec![]); let mut ord: Vec<String> = vec![];
    for l in fs::read_to_string(&a[3]).unwrap().lines() { let q: Vec<&str> = l.split('\t').collect(); let f = |i: usize| q[i].parse::<f64>().unwrap();
        match q[0] { "V" => vs.push(Vw { name: q[1].into(), yaw: f(2), k: f(3), ss: f(4) as i32, w: f(5) as i32, h: f(6) as i32, px: f(7) as i32, py: f(8) as i32 }), "B" => { if !ord.contains(&q[2].to_string()) { ord.push(q[2].into()); } bs.insert(format!("{}/{}", q[1], q[2]), q[3].to_string()); }
            "F" => fs_.push((f(1) as usize, q[2].to_string(), f(3) as i32, f(4) as i32, q[5].to_string(), q[6].to_string(), f(7) as f32, q[8].to_string())), _ => {} } }
    let next = AtomicUsize::new(0); let n = d.fr.len();
    std::thread::scope(|s| { for _ in 0..j { s.spawn(|| { let mut keep: Vec<(String, i32, i32, Base)> = vec![]; loop { let q = next.fetch_add(1, Ordering::Relaxed); if q >= n { break; } let (id, at, sz) = d.fr[q]; let b = floats(&d.raw, at, sz);
        for f in fs_.iter().filter(|f| f.0 == id) { let v = vs.iter().find(|v| v.name == f.1).unwrap();
            let mut one = |st: &str| -> (Cv, Cv) { let k = format!("{}/{}", f.1, st); if !keep.iter().any(|q| q.0 == k && q.1 == f.2 && q.2 == f.3) { keep.retain(|q| q.0 != k); if keep.len() > 3 { keep.remove(0); } keep.push((k.clone(), f.2, f.3, window(&bs[&k], f.2, f.3, v))); }
                let g = &keep.iter().find(|q| q.0 == k && q.1 == f.2 && q.2 == f.3).unwrap().3; draw(&b, &d, v, f.2, f.3, g, ord.iter().position(|q| q == st).unwrap() as i32) };
            let (mut lo, mut hi) = one(if f.6 >= 1.0 { &f.5 } else { &f.4 }); if f.6 > 0.0 && f.6 < 1.0 { let (l2, h2) = one(&f.5); lerp_img(&mut lo, &l2, f.6); lerp_img(&mut hi, &h2, f.6); }
            fs::write(format!("{}.lo", f.7), &lo.img).unwrap(); fs::write(format!("{}.hi", f.7), &hi.img).unwrap(); } } }); } });
    println!("OK {} frames", n);
}

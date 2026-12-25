// Pixel port of the game's GDScript drawing (g7_cn_mesh.render_z + shadow, pix.Canvas, render.gd _down, g7_cn_lib.selout, g6_lib.tint).
// bl <dump> <outdir> <threads> <view>...   view = name:yaw_deg:k:ss:cw:ch:px:py:every   -> outdir/name_%03d.png (frame / every)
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
struct Cv { w: i32, h: i32, img: Vec<u8>, mask: Vec<f32>, hard: Vec<bool>, team: bool }
impl Cv {
    fn new(w: i32, h: i32) -> Cv { Cv { w, h, img: vec![0; (w * h * 4) as usize], mask: vec![0.0; (w * h) as usize], hard: vec![false; (w * h) as usize], team: false } }
    fn get(&self, i: usize) -> Col { let p = &self.img[i * 4..i * 4 + 4]; col((p[0] as f64 / 255.) as f32, (p[1] as f64 / 255.) as f32, (p[2] as f64 / 255.) as f32, (p[3] as f64 / 255.) as f32) }
    fn set(&mut self, i: usize, c: Col) { self.img[i * 4..i * 4 + 4].copy_from_slice(&[u8c(c.r), u8c(c.g), u8c(c.b), u8c(c.a)]); }
    fn px(&mut self, x: i32, y: i32, mut c: Col) {
        if x < 0 || y < 0 || x >= self.w || y >= self.h { return; }
        let i = (y * self.w + x) as usize;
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
struct Xf { c: f64, s: f64, k: f64 }
impl Xf {
    fn d(&self, p: V3) -> V3 { let (x, y) = (p[0] as f64, p[1] as f64); [(x * self.c - y * self.s) as f32, (x * self.s + y * self.c) as f32, p[2]] }
    fn p(&self, p: V3) -> V3 { let q = self.d(p); [(q[0] as f64 * self.k) as f32, (q[1] as f64 * self.k) as f32, (q[2] as f64 * self.k) as f32] }
}
fn parse(b: &[f32], x: &Xf, yaw: f64) -> Vec<Part> {
    let mut r = Rd { b, i: 0 };
    let mut out = vec![];
    for sc in 0..2 {
        let np = r.f() as usize;
        for _ in 0..np {
            let (layer, bias) = (r.f(), r.f()); let sum = x.p(r.v()); let n = r.f(); let nf = r.f() as usize; let nd = r.f() as usize;
            let mut p = Part { layer, bias, sum, n, f: Vec::with_capacity(nf), d: Vec::with_capacity(nd), body: sc == 0 };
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
                    let c0 = x.p(a); let _ = yaw;
                    for i in 0..10 { let t = std::f64::consts::TAU * i as f64 / 10.0; let (ct, st) = (t.cos() * rad * x.k, t.sin() * rad * x.k);
                        pts.push([(c0[0] as f64 + u[0] * ct + w[0] * st) as f32, (c0[1] as f64 + u[1] * ct + w[1] * st) as f32, (c0[2] as f64 + u[2] * ct + w[2] * st) as f32]); }
                } else { for _ in 0..m { pts.push(x.p(r.v())); } }
                p.d.push(Dec { k, team, col: c, n, p: pts });
            }
            out.push(p);
        }
    }
    out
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
fn down(cv: &Cv, n: i32, hidef: bool) -> Cv {
    let (gain, lift) = if hidef { (1.55f64, 0.165f64) } else { (2.5, 0.20) };
    let (w, h) = (cv.w / n, cv.h / n); let mut out = Cv::new(w, h); let area = (n * n) as f64;
    for y in 0..h { for x in 0..w {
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
struct View { name: String, yaw: f64, k: f64, ss: i32, cw: f64, ch: f64, px: f64, py: f64, every: usize }
fn render(b: &[f32], v: &View, pal: &[[Col; 6]], path: &str) {
    let kk = v.k * v.ss as f64; let (w, h) = (((v.cw * v.k) as i32 + 14) * v.ss, ((v.ch * v.k) as i32 + 14) * v.ss);
    let o = [(((w / v.ss) as f64 * v.px) as i32 * v.ss) as f32, ((h as f64 * v.py) as i32) as f32];
    let y = v.yaw.to_radians(); let mut parts = parse(b, &Xf { c: y.cos(), s: y.sin(), k: kk }, y);
    let mut cv = Cv::new(w, h); let mut sm = vec![false; (w * h) as usize];
    let sun: [f64; 2] = std::env::var("BL_SUN").ok().and_then(|s| { let q: Vec<f64> = s.split(',').filter_map(|x| x.parse().ok()).collect(); if q.len() == 2 { Some([q[0], q[1]]) } else { None } }).unwrap_or([0.42f32 as f64, -(0.10f32 as f64)]); // BL_SUN=x,y : where the shadow of a point 1 m up falls (low sun)
    for p in parts.iter().filter(|p| p.body) { for f in &p.f {
        let pts: Vec<V2> = f.w.iter().map(|q| scr(o, [(q[0] as f64 + q[2] as f64 * sun[0]) as f32, (q[1] as f64 + q[2] as f64 * sun[1]) as f32, 0.0])).collect();
        let mut ar = 0f64; for i in 0..pts.len() { ar += cross2(pts[i], pts[(i + 1) % pts.len()]) as f64; } if ar.abs() < 1.0 { continue; }
        spans(&pts, w, h, |y, a, b| for x in a..b { sm[(y * w + x) as usize] = true; });
    } }
    for i in 0..sm.len() { if sm[i] { cv.set(i, SH); } }
    let mut zb = vec![-1.0e9f32; (w * h) as usize]; let sp = Sp { ox: o[0] as i64, oy: o[1] as i64 };
    let key = |p: &Part| { let n = p.n.max(1.0); depth([p.sum[0] / n, p.sum[1] / n, p.sum[2] / n]) as f64 + p.bias as f64 };
    parts.sort_by(|a, b| a.layer.partial_cmp(&b.layer).unwrap().then(key(a).partial_cmp(&key(b)).unwrap()));
    let mut late: Vec<&Dec> = vec![];
    for p in &parts {
        let mut fs: Vec<&Face> = p.f.iter().filter(|f| dot(f.n, VIEW) > 0.015).collect(); fs.sort_by(|a, b| depth(a.c).partial_cmp(&depth(b.c)).unwrap());
        for f in fs { face(&mut cv, &mut zb, f, p.body, pal, o, &sp); }
        for d in &p.d { if d.n != [0., 0., 0.] && dot(d.n, VIEW) <= 0.015 { continue; } if d.col.a < 0.98 { late.push(d); } else { decal(&mut cv, &mut zb, d, o, true); } }
    }
    let mid = |d: &Dec| d.p.iter().map(|q| depth(*q) as f64).sum::<f64>() / d.p.len().max(1) as f64;
    late.sort_by(|a, b| mid(a).partial_cmp(&mid(b)).unwrap());
    for d in late { decal(&mut cv, &mut zb, d, o, false); }
    if v.ss > 1 { cv = down(&cv, v.ss, v.k >= 1.5); }
    selout(&mut cv);
    for i in 0..cv.mask.len() { if cv.mask[i] > 0.0 { let c = cv.get(i); let w = cv.mask[i]; let k = 0.45 + c.r as f64 * 0.9; let m = |t: u8| ((t as f64 / 255.) as f32 as f64 * k).clamp(0., 1.) as f32; cv.set(i, if w >= 1.0 { col(m(0x4f), m(0x7d), m(0xb0), c.a) } else { let q = |a: f32, b: f32| a + (b - a) * w; col(q(c.r, m(0x4f)), q(c.g, m(0x7d)), q(c.b, m(0xb0)), c.a) }); } }
    let mut e = png::Encoder::new(BufWriter::new(fs::File::create(path).unwrap()), cv.w as u32, cv.h as u32);
    e.set_color(png::ColorType::Rgba); e.set_depth(png::BitDepth::Eight); e.set_compression(png::Compression::Fast);
    e.write_header().unwrap().write_image_data(&cv.img).unwrap();
}
fn main() {
    let a: Vec<String> = std::env::args().collect(); let raw = fs::read(&a[1]).unwrap(); let j: usize = a[3].parse().unwrap();
    let views: Vec<View> = a[4..].iter().map(|s| { let q: Vec<&str> = s.split(':').collect(); let f = |i: usize| q[i].parse::<f64>().unwrap();
        View { name: q[0].into(), yaw: f(1), k: f(2), ss: f(3) as i32, cw: f(4), ch: f(5), px: f(6), py: f(7), every: f(8) as usize } }).collect();
    let u = |i: usize| u32::from_le_bytes(raw[i..i + 4].try_into().unwrap()) as usize;
    let fl = |i: usize, n: usize| -> Vec<f32> { raw[i..i + n * 4].chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect() };
    let n = u(0); let mut i = 4; let mut fr = vec![];
    for _ in 0..n { let (id, sz) = (u(i), u(i + 4)); fr.push((id, i + 8, sz)); i += 8 + sz * 4; }
    let np = u(i); let pf = fl(i + 4, np * 18);
    let pal: Vec<[Col; 6]> = pf.chunks_exact(18).map(|c| std::array::from_fn(|k| col(c[k * 3], c[k * 3 + 1], c[k * 3 + 2], 1.0))).collect();
    fs::create_dir_all(&a[2]).unwrap(); let next = AtomicUsize::new(0);
    std::thread::scope(|s| { for _ in 0..j { s.spawn(|| loop { let q = next.fetch_add(1, Ordering::Relaxed); if q >= n { break; } let (id, at, sz) = fr[q]; let b = fl(at, sz);
        for v in &views { if id % v.every == 0 { render(&b, v, &pal, &format!("{}/{}_{:03}.png", a[2], v.name, id / v.every)); } } }); } });
    println!("OK rendered {} frames x {} views", n, views.len());
}

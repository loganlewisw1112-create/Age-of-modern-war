// clear <groups.bin> <rules.txt> : exact smallest gap between groups of triangles. Rule line: "a b min_gap note" (names may end in *), "box a", or # comment.
use std::{env, fs, thread};
type V = [f32; 3];
type Tri = [V; 3];
fn s(a: V, b: V) -> V { [a[0]-b[0], a[1]-b[1], a[2]-b[2]] }
fn p(a: V, b: V, t: f32) -> V { [a[0]+b[0]*t, a[1]+b[1]*t, a[2]+b[2]*t] }
fn d(a: V, b: V) -> f32 { a[0]*b[0]+a[1]*b[1]+a[2]*b[2] }
fn x(a: V, b: V) -> V { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
fn pt_tri(q: V, t: &Tri) -> V {
    let (a, b, c) = (t[0], t[1], t[2]);
    let (ab, ac, ap) = (s(b,a), s(c,a), s(q,a));
    let (d1, d2) = (d(ab,ap), d(ac,ap));
    if d1 <= 0.0 && d2 <= 0.0 { return a; }
    let bp = s(q,b); let (d3, d4) = (d(ab,bp), d(ac,bp));
    if d3 >= 0.0 && d4 <= d3 { return b; }
    let vc = d1*d4-d3*d2;
    if vc <= 0.0 && d1 >= 0.0 && d3 <= 0.0 { return p(a, ab, if d1-d3 > 0.0 { d1/(d1-d3) } else { 0.0 }); }
    let cp = s(q,c); let (d5, d6) = (d(ab,cp), d(ac,cp));
    if d6 >= 0.0 && d5 <= d6 { return c; }
    let vb = d5*d2-d1*d6;
    if vb <= 0.0 && d2 >= 0.0 && d6 <= 0.0 { return p(a, ac, if d2-d6 > 0.0 { d2/(d2-d6) } else { 0.0 }); }
    let va = d3*d6-d5*d4;
    if va <= 0.0 && d4-d3 >= 0.0 && d5-d6 >= 0.0 { let k = (d4-d3)+(d5-d6); return p(b, s(c,b), if k > 0.0 { (d4-d3)/k } else { 0.0 }); }
    let m = 1.0/(va+vb+vc);
    p(p(a, ab, vb*m), ac, vc*m)
}
fn seg_seg(p1: V, q1: V, p2: V, q2: V) -> (V, V) {
    let (d1, d2, r) = (s(q1,p1), s(q2,p2), s(p1,p2));
    let (a, e, f) = (d(d1,d1), d(d2,d2), d(d2,r));
    if a < 1e-12 && e < 1e-12 { return (p1, p2); }
    let (mut u, mut v);
    if a < 1e-12 { u = 0.0; v = (f/e).clamp(0.0,1.0); }
    else {
        let c = d(d1,r);
        if e < 1e-12 { v = 0.0; u = (-c/a).clamp(0.0,1.0); }
        else {
            let b = d(d1,d2); let m = a*e-b*b;
            u = if m > 1e-12 { ((b*f-c*e)/m).clamp(0.0,1.0) } else { 0.0 };
            v = (b*u+f)/e;
            if v < 0.0 { v = 0.0; u = (-c/a).clamp(0.0,1.0); } else if v > 1.0 { v = 1.0; u = ((b-c)/a).clamp(0.0,1.0); }
        }
    }
    (p(p1,d1,u), p(p2,d2,v))
}
fn seg_hits(a: V, b: V, t: &Tri) -> Option<V> {
    let dir = s(b,a); let (e1, e2) = (s(t[1],t[0]), s(t[2],t[0]));
    let h = x(dir,e2); let det = d(e1,h);
    if det.abs() < 1e-12 { return None; }
    let f = 1.0/det; let o = s(a,t[0]); let u = f*d(o,h);
    if !(0.0..=1.0).contains(&u) { return None; }
    let q = x(o,e1); let v = f*d(dir,q);
    if v < 0.0 || u+v > 1.0 { return None; }
    let k = f*d(e2,q);
    if (0.0..=1.0).contains(&k) { Some(p(a,dir,k)) } else { None }
}
fn tri_tri(a: &Tri, b: &Tri) -> (f32, V, V) {
    let mut best = (f32::MAX, a[0], b[0]);
    for i in 0..3 {
        if let Some(h) = seg_hits(a[i], a[(i+1)%3], b) { return (0.0, h, h); }
        if let Some(h) = seg_hits(b[i], b[(i+1)%3], a) { return (0.0, h, h); }
    }
    let mut take = |m: V, n: V| { let r = s(m,n); let q = d(r,r); if q < best.0 { best = (q, m, n); } };
    for i in 0..3 {
        take(a[i], pt_tri(a[i], b)); take(pt_tri(b[i], a), b[i]);
        for j in 0..3 { let (m, n) = seg_seg(a[i], a[(i+1)%3], b[j], b[(j+1)%3]); take(m, n); }
    }
    best
}
struct Node { lo: V, hi: V, a: usize, n: usize, l: usize, r: usize }
struct Bvh { t: Vec<Tri>, n: Vec<Node> }
fn build(mut t: Vec<Tri>) -> Bvh {
    let mut n = vec![]; let len = t.len();
    fn go(t: &mut [Tri], off: usize, n: &mut Vec<Node>) -> usize {
        let (mut lo, mut hi) = ([f32::MAX;3], [f32::MIN;3]);
        for q in t.iter() { for v in q { for k in 0..3 { lo[k] = lo[k].min(v[k]); hi[k] = hi[k].max(v[k]); } } }
        let id = n.len(); n.push(Node { lo, hi, a: off, n: t.len(), l: 0, r: 0 });
        if t.len() > 4 {
            let e = s(hi, lo); let k = if e[0] >= e[1] && e[0] >= e[2] { 0 } else if e[1] >= e[2] { 1 } else { 2 };
            let m = t.len()/2;
            t.select_nth_unstable_by(m, |a, b| (a[0][k]+a[1][k]+a[2][k]).total_cmp(&(b[0][k]+b[1][k]+b[2][k])));
            let (x1, x2) = t.split_at_mut(m);
            let l = go(x1, off, n); let r = go(x2, off+m, n); n[id].l = l; n[id].r = r;
        }
        id
    }
    if len > 0 { go(&mut t, 0, &mut n); }
    Bvh { t, n }
}
fn bb(a: &Node, b: &Node) -> f32 { let mut q = 0.0; for k in 0..3 { let g = (a.lo[k]-b.hi[k]).max(b.lo[k]-a.hi[k]).max(0.0); q += g*g; } q }
fn near(a: &Bvh, i: usize, b: &Bvh, j: usize, best: &mut (f32, V, V)) {
    let (m, n) = (&a.n[i], &b.n[j]);
    if best.0 <= 0.0 || bb(m, n) >= best.0 { return; }
    if m.l == 0 && n.l == 0 {
        for q in &a.t[m.a..m.a+m.n] { for r in &b.t[n.a..n.a+n.n] { let c = tri_tri(q, r); if c.0 < best.0 { *best = c; } } }
    } else if n.l == 0 || (m.l != 0 && m.n >= n.n) {
        let (l, r) = (m.l, m.r); let o = if bb(&a.n[l], n) <= bb(&a.n[r], n) { [l, r] } else { [r, l] };
        for k in o { near(a, k, b, j, best); }
    } else {
        let (l, r) = (n.l, n.r); let o = if bb(m, &b.n[l]) <= bb(m, &b.n[r]) { [l, r] } else { [r, l] };
        for k in o { near(a, i, b, k, best); }
    }
}
fn main() {
    let g: Vec<String> = env::args().collect();
    let raw = fs::read(&g[1]).unwrap(); let mut o = 0;
    let mut gs: Vec<(String, Bvh)> = vec![];
    let u = |o: &mut usize| { let v = u32::from_le_bytes(raw[*o..*o+4].try_into().unwrap()) as usize; *o += 4; v };
    while o < raw.len() {
        let l = u(&mut o); let name = String::from_utf8(raw[o..o+l].to_vec()).unwrap(); o += l;
        let c = u(&mut o); let mut t = vec![];
        for k in 0..c/9 { let mut q: Tri = [[0.0;3];3]; for i in 0..3 { for j in 0..3 { let z = o+(k*9+i*3+j)*4; q[i][j] = f32::from_le_bytes(raw[z..z+4].try_into().unwrap()); } } t.push(q); }
        o += c*4; gs.push((name, build(t)));
    }
    let hit = |pat: &str, n: &str| if let Some(h) = pat.strip_suffix('*') { n.starts_with(h) } else { pat == n };
    let rules = fs::read_to_string(&g[2]).unwrap(); let mut bad = 0; let mut all = 0;
    for line in rules.lines() {
        let w: Vec<&str> = line.split_whitespace().collect();
        if w.is_empty() || w[0].starts_with('#') { if !w.is_empty() { println!("{line}"); } continue; }
        if w[0] == "box" { for (n, b) in gs.iter().filter(|q| hit(w[1], &q.0)) { let r = &b.n[0]; println!("  box {n}: x {:.3}..{:.3}  y {:.3}..{:.3}  z {:.3}..{:.3}", r.lo[0], r.hi[0], r.lo[1], r.hi[1], r.lo[2], r.hi[2]); } continue; }
        let mut ps = vec![];
        for i in 0..gs.len() { if hit(w[0], &gs[i].0) { for j in 0..gs.len() { if i != j && hit(w[1], &gs[j].0) && !gs[i].1.t.is_empty() && !gs[j].1.t.is_empty() { ps.push((i, j)); } } } }
        if ps.is_empty() { println!("NOTHING MATCHES {line}"); bad += 1; continue; }
        let gr = &gs; let chunk = ps.len().div_ceil(8);
        let mut res: Vec<(f32, V, V, usize, usize)> = thread::scope(|sc| { let h: Vec<_> = ps.chunks(chunk).map(|c| sc.spawn(move || c.iter().map(|&(i, j)| { let mut b = (1e9, [0.0;3], [0.0;3]); near(&gr[i].1, 0, &gr[j].1, 0, &mut b); (b.0.sqrt(), b.1, b.2, i, j) }).collect::<Vec<_>>())).collect(); h.into_iter().flat_map(|q| q.join().unwrap()).collect() });
        res.sort_by(|a, b| a.0.total_cmp(&b.0));
        let need: f32 = w[2].parse().unwrap(); let r = res[0]; let ok = r.0 >= need; all += res.len(); if !ok { bad += 1; }
        println!("{} {:.3} m (need {:.2}) {} / {} at ({:.2},{:.2},{:.2})  {}  [{} pairs]", if ok { "ok  " } else { "FAIL" }, r.0, need, gs[r.3].0, gs[r.4].0, r.1[0], r.1[1], r.1[2], w[3..].join(" "), res.len());
        if !ok { for r in res.iter().skip(1).take(4).filter(|r| r.0 < need) { println!("       also {:.3} {} / {} at ({:.2},{:.2},{:.2})", r.0, gs[r.3].0, gs[r.4].0, r.1[0], r.1[1], r.1[2]); } }
    }
    println!("{} rules failed, {} pairs measured", bad, all);
}

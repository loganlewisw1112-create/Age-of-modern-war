// Still renderer for the war frigate: the project's own faceted camera and geometry, plus real cast shadows and corner shading.
// bl <dump> <out.png> <glow.png> <W> <H> <k> <ss> <ox> <oy>    ox, oy = where the ship's origin lands, in final pixels
use std::{fs, io::BufWriter};
type V3 = [f32; 3];
const VIEW: V3 = [0.6124, 0.6124, 0.5];
fn dot(a: V3, b: V3) -> f32 { a[0]*b[0]+a[1]*b[1]+a[2]*b[2] }
fn norm(a: V3) -> V3 { let l = dot(a,a).sqrt().max(1e-9); [a[0]/l,a[1]/l,a[2]/l] }
fn cross(a: V3, b: V3) -> V3 { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
struct Rd<'a> { b: &'a [f32], i: usize }
impl<'a> Rd<'a> { fn f(&mut self) -> f32 { self.i += 1; self.b[self.i-1] } fn v(&mut self) -> V3 { [self.f(), self.f(), self.f()] } }
struct Face { flags: u32, rp: usize, dt: i32, n: V3, w: Vec<V3> }
struct Dec { k: u32, team: bool, c: [f32;4], n: V3, p: Vec<V3>, part: usize }
fn spans(p: &[[f32;2]], w: i32, y0: i32, y1: i32, mut f: impl FnMut(i32,i32,i32)) {
    let (mut lo, mut hi) = (f32::INFINITY, f32::NEG_INFINITY); for q in p { lo = lo.min(q[1]); hi = hi.max(q[1]); }
    let mut xs: Vec<f32> = Vec::with_capacity(8);
    for y in (lo.floor() as i32).max(y0)..=(hi.ceil() as i32).min(y1-1) { let sy = y as f32 + 0.5; xs.clear();
        for i in 0..p.len() { let (a,b) = (p[i], p[(i+1)%p.len()]); if (a[1]<=sy && b[1]>sy) || (b[1]<=sy && a[1]>sy) { xs.push(a[0]+(sy-a[1])/(b[1]-a[1])*(b[0]-a[0])); } }
        xs.sort_by(|a,b| a.partial_cmp(b).unwrap()); let mut k = 0;
        while k+1 < xs.len() { let a = ((xs[k]-0.5).ceil() as i32).max(0); let b = ((xs[k+1]-0.5).ceil() as i32).min(w); if a<b { f(y,a,b); } k += 2; } }
}
fn plane(p: &[[f32;2]], d: &[f32]) -> [f64;3] {
    let c = |a:[f32;2],b:[f32;2],o:[f32;2]| ((a[0]-o[0]) as f64*(b[1]-o[1]) as f64-(a[1]-o[1]) as f64*(b[0]-o[0]) as f64);
    let (mut best, mut bi) = (0f64, 0); for i in 1..p.len()-1 { let a = c(p[i],p[i+1],p[0]).abs(); if a>best { best=a; bi=i; } }
    if bi==0 || best<0.02 { return [0.,0.,d.iter().map(|q| *q as f64).sum::<f64>()/d.len() as f64]; }
    let (ax,ay,bx,by) = ((p[bi][0]-p[0][0]) as f64,(p[bi][1]-p[0][1]) as f64,(p[bi+1][0]-p[0][0]) as f64,(p[bi+1][1]-p[0][1]) as f64);
    let (d1,d2) = ((d[bi]-d[0]) as f64,(d[bi+1]-d[0]) as f64); let det = ax*by-ay*bx; let a = (d1*by-d2*ay)/det; let b = (ax*d2-bx*d1)/det;
    [a,b,d[0] as f64-a*p[0][0] as f64-b*p[0][1] as f64]
}
struct Buf { w: i32, h: i32, y0: i32, z: Vec<f32>, c: Vec<[f32;3]>, n: Vec<V3>, m: Vec<u8> }   // m: 0 empty 1 lit 2 lamp, +4 team
fn main() {
    let a: Vec<String> = std::env::args().collect(); let g = |i: usize| a[i].parse::<f64>().unwrap();
    let raw = fs::read(&a[1]).unwrap(); let u = |i: usize| u32::from_le_bytes(raw[i..i+4].try_into().unwrap()) as usize;
    let fl = |i: usize, n: usize| -> Vec<f32> { raw[i..i+n*4].chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect() };
    let sz = u(8); let b = fl(12, sz); let i = 12+sz*4; let np = u(i); let pf = fl(i+4, np*18);
    let (ow, oh, k, ss) = (g(4) as i32, g(5) as i32, g(6), g(7) as i32); let kk = (k*ss as f64) as f32;
    let (w, h) = (ow*ss, oh*ss); let o = [(g(8)*ss as f64) as f32, (g(9)*ss as f64) as f32];
    let mut r = Rd { b: &b, i: 0 }; let sc = |p: V3| [p[0]*kk,p[1]*kk,p[2]*kk];
    let (mut faces, mut decs) = (vec![], vec![]);
    for part in 0..r.f() as usize { r.i += 6; let nf = r.f() as usize; let nd = r.f() as usize;
        for _ in 0..nf { let flags = r.f() as u32; let rp = r.f() as usize; r.f(); let dt = r.f() as i32; let n = r.v(); r.v(); let m = r.f() as usize; faces.push(Face { flags, rp, dt, n, w: (0..m).map(|_| sc(r.v())).collect() }); }
        for _ in 0..nd { let mut kd = r.f() as u32; let team = r.f()>0.5; let c = [r.f(),r.f(),r.f(),r.f()]; let n = r.v(); let m = r.f() as usize; let mut p = vec![];
            if kd==3 { let q = sc(r.v()); let rad = r.v()[0]*kk; kd = 4; let uu = norm([VIEW[1],-VIEW[0],0.]); let vv = cross(uu, norm(VIEW));
                for i in 0..20 { let t = std::f32::consts::TAU*i as f32/20.; p.push([q[0]+(uu[0]*t.cos()+vv[0]*t.sin())*rad, q[1]+(uu[1]*t.cos()+vv[1]*t.sin())*rad, q[2]+(uu[2]*t.cos()+vv[2]*t.sin())*rad]); } }
            else { for _ in 0..m { p.push(sc(r.v())); } }
            decs.push(Dec { k: kd, team, c, n, p, part }); } }
    let scr = |q: V3| [o[0]+(q[0]-q[1])*8., o[1]+(q[0]+q[1])*4.-q[2]*9.8]; let dep = |q: V3| dot(q, VIEW);
    // light: upper left and in front, in camera terms
    let v = norm(VIEW); let rt = norm([1.,-1.,0.]); let up = cross(v, rt); let up = if up[2]<0. { [-up[0],-up[1],-up[2]] } else { up };
    let l = norm([0,1,2].map(|i| rt[i]*-0.62+up[i]*0.66+v[i]*0.50)); let fill = norm([0,1,2].map(|i| rt[i]*0.8-up[i]*0.35+v[i]*0.45));
    // shadow map
    let l1 = norm(cross(l,[0.,0.,1.])); let l2 = cross(l,l1); let (mut lo, mut hi) = ([f32::INFINITY;2],[f32::NEG_INFINITY;2]);
    for f in &faces { for q in &f.w { let t=[dot(*q,l1),dot(*q,l2)]; for i in 0..2 { lo[i]=lo[i].min(t[i]); hi[i]=hi[i].max(t[i]); } } }
    let ms = (7000./(hi[0]-lo[0]).max(hi[1]-lo[1])).min(9.); let (mw,mh) = (((hi[0]-lo[0])*ms) as i32+3,((hi[1]-lo[1])*ms) as i32+3);
    let mut sm = vec![f32::NEG_INFINITY; (mw*mh) as usize];
    for f in &faces { if dot(f.n,l)>0. || f.n==[0.;3] || f.flags&8!=0 { continue; } let p: Vec<[f32;2]> = f.w.iter().map(|q| [(dot(*q,l1)-lo[0])*ms+1.,(dot(*q,l2)-lo[1])*ms+1.]).collect(); let d: Vec<f32> = f.w.iter().map(|q| dot(*q,l)).collect(); let pl = plane(&p,&d);
        spans(&p,mw,0,mh,|y,x0,x1| for x in x0..x1 { let q=(pl[0]*(x as f64+0.5)+pl[1]*(y as f64+0.5)+pl[2]) as f32; let i=(y*mw+x) as usize; if q>sm[i] { sm[i]=q; } }); }
    for f in &faces { if dot(f.n,l)<=0. || f.flags&8!=0 { continue; } let p: Vec<[f32;2]> = f.w.iter().map(|q| [(dot(*q,l1)-lo[0])*ms+1.,(dot(*q,l2)-lo[1])*ms+1.]).collect(); let d: Vec<f32> = f.w.iter().map(|q| dot(*q,l)).collect(); let pl = plane(&p,&d);
        spans(&p,mw,0,mh,|y,x0,x1| for x in x0..x1 { let q=(pl[0]*(x as f64+0.5)+pl[1]*(y as f64+0.5)+pl[2]) as f32-0.05*kk; let i=(y*mw+x) as usize; if q>sm[i] { sm[i]=q; } }); }
    let vis = |p: V3, n: V3| -> f32 { let off=0.45*kk+0.9/ms; let q=[p[0]+n[0]*off,p[1]+n[1]*off,p[2]+n[2]*off]; let (x,y,d)=((dot(q,l1)-lo[0])*ms+1.,(dot(q,l2)-lo[1])*ms+1.,dot(q,l)); let mut s=0.;
        for j in -1..=1 { for i in -1..=1 { let (a,b)=((x+i as f32*0.9) as i32,(y+j as f32*0.9) as i32); if a<0||b<0||a>=mw||b>=mh||sm[(b*mw+a) as usize]<=d+0.12*kk { s+=1.; } } } s/9. };
    let (amb, key, fl2) = (0.30f32, 1.0f32, 0.26f32);
    let pal = |rp: usize, t: f32| -> [f32;3] { let t=t.clamp(0.,5.); let i=(t.floor() as usize).min(4); let f=t-i as f32; [0,1,2].map(|c| pf[rp*18+i*3+c]*(1.-f)+pf[rp*18+(i+1)*3+c]*f) };
    // G-buffer in bands, one thread each
    let nt = 8usize; let bh = (h as usize+nt-1)/nt;
    let mut bufs: Vec<Buf> = (0..nt).map(|t| { let y0=(t*bh) as i32; let hh=((h-y0).min(bh as i32)).max(0); let n=(w*hh) as usize; Buf { w, h: hh, y0, z: vec![-1e9;n], c: vec![[0.;3];n], n: vec![[0.;3];n], m: vec![0;n] } }).collect();
    std::thread::scope(|s| for bf in bufs.iter_mut() { let (faces,decs,pal)=(&faces,&decs,&pal); s.spawn(move || { let (y0,y1)=(bf.y0,bf.y0+bf.h);
        for f in faces { if dot(f.n,VIEW)<=0.01 { continue; } let p: Vec<[f32;2]>=f.w.iter().map(|q| scr(*q)).collect(); if p.iter().all(|q| q[1]<y0 as f32-1.) || p.iter().all(|q| q[1]>y1 as f32+1.) { continue; }
            let d: Vec<f32>=f.w.iter().map(|q| dep(*q)).collect(); let pl=plane(&p,&d); let nl=dot(f.n,l).max(0.); let nf=dot(f.n,fill).max(0.); let t=0.75+3.0*nl+0.9*nf+f.dt as f32*0.8; let c=pal(f.rp,t); let ce=pal(f.rp,t+1.0); let cd=pal(f.rp,t-0.9);
            let tm=(if f.flags&1!=0 {5} else {1})|(if f.flags&4!=0 {8} else {0});
            spans(&p,bf.w,y0,y1,|y,x0,x1| for x in x0..x1 { let q=(pl[0]*(x as f64+0.5)+pl[1]*(y as f64+0.5)+pl[2]) as f32; let i=((y-y0)*bf.w+x) as usize; if q>bf.z[i] { bf.z[i]=q; bf.c[i]=c; bf.n[i]=f.n; bf.m[i]=tm; } });
            if f.flags&2==0 { continue; }
            let cen=[p.iter().map(|q| q[0]).sum::<f32>()/p.len() as f32,p.iter().map(|q| q[1]).sum::<f32>()/p.len() as f32];
            for i in 0..p.len() { let j=(i+1)%p.len(); let e=[p[j][0]-p[i][0],p[j][1]-p[i][1]]; let ln=(e[0]*e[0]+e[1]*e[1]).sqrt(); if ln<3. { continue; } let mut nn=[e[1]/ln,-e[0]/ln]; if nn[0]*((p[i][0]+p[j][0])*0.5-cen[0])+nn[1]*((p[i][1]+p[j][1])*0.5-cen[1])<0. { nn=[-nn[0],-nn[1]]; }
                let q=nn[0]*-0.68-nn[1]*0.73; let (cc,al)=if q>0.4 {(ce,0.7)} else if q < -0.5 {(cd,0.6)} else {continue}; let n=ln.ceil() as i32;
                for s in 0..=n { let f=s as f32/n as f32; let x=(p[i][0]+e[0]*f-nn[0]*0.5).floor() as i32; let y=(p[i][1]+e[1]*f-nn[1]*0.5).floor() as i32; if x<0||x>=bf.w||y<y0||y>=y1 { continue; } let ix=((y-y0)*bf.w+x) as usize; let dd=d[i]+(d[j]-d[i])*f; if dd>=bf.z[ix]-0.10*kk { for c in 0..3 { bf.c[ix][c]=bf.c[ix][c]*(1.-al)+cc[c]*al; } } } } }
        for d in decs { if d.k==4 || d.c[3]<0.98 && d.k!=0 { continue; } if d.n!=[0.;3] && dot(d.n,VIEW)<=0.01 { continue; } let p: Vec<[f32;2]>=d.p.iter().map(|q| scr(*q)).collect(); if p.iter().all(|q| q[1]<y0 as f32-1.) || p.iter().all(|q| q[1]>y1 as f32+1.) { continue; }
            let z: Vec<f32>=d.p.iter().map(|q| dep(*q)+0.10*kk).collect(); let c=[d.c[0],d.c[1],d.c[2]]; let em=(d.c[3]>0.98&&d.c[3]<0.99)||(c[0]>0.7&&c[0]>c[1]*2.2); let mk=if em {2} else if d.team {5} else {1};
            if d.k==0 { let n=((p[1][0]-p[0][0]).abs().max((p[1][1]-p[0][1]).abs())).ceil().max(1.) as i32; let al=d.c[3]*0.75; for s in 0..=n { let f=s as f32/n as f32; let x=(p[0][0]+(p[1][0]-p[0][0])*f).floor() as i32; let y=(p[0][1]+(p[1][1]-p[0][1])*f).floor() as i32; if x<0||x>=bf.w||y<y0||y>=y1 { continue; } let i=((y-y0)*bf.w+x) as usize; if z[0]+(z[1]-z[0])*f>=bf.z[i] { for q in 0..3 { bf.c[i][q]=bf.c[i][q]*(1.-al)+c[q]*al; } } } continue; }
            if d.k==1 { let (x,y)=(p[0][0] as i32,p[0][1] as i32); if x>=0&&x<bf.w&&y>=y0&&y<y1 { let i=((y-y0)*bf.w+x) as usize; if z[0]>=bf.z[i] { bf.c[i]=c; bf.m[i]=mk; } } continue; }
            let pl=plane(&p,&z); spans(&p,bf.w,y0,y1,|y,x0,x1| for x in x0..x1 { let q=(pl[0]*(x as f64+0.5)+pl[1]*(y as f64+0.5)+pl[2]) as f32; let i=((y-y0)*bf.w+x) as usize; if q>=bf.z[i] { bf.z[i]=q-0.09*kk; bf.c[i]=c; bf.m[i]=if mk==2 {2} else {mk|(bf.m[i]&8)}; if d.n!=[0.;3] { bf.n[i]=d.n; } } }); }
    }); });
    let _ = decs.first().map(|d| d.part);
    let (mut z, mut c, mut n, mut m) = (vec![],vec![],vec![],vec![]); for b in bufs { z.extend(b.z); c.extend(b.c); n.extend(b.n); m.extend(b.m); }
    let world = |x: f32, y: f32, d: f32| -> V3 { let a=(x-o[0])/8.; let u=(y-o[1]+19.6*d)/16.0024; let zz=(d-0.6124*u)*2.; [(u+a)*0.5,(u-a)*0.5,zz] };
    // shading at the fine size, corner shading at the final size
    let mut out = vec![[0f32;4]; (ow*oh) as usize]; let mut glow = vec![[0f32;3]; (ow*oh) as usize]; let rows = (oh as usize+nt*4-1)/(nt*4);
    { let (z,c,n,m,vis,world)=(&z,&c,&n,&m,&vis,&world); let work: Vec<_> = out.chunks_mut(rows*ow as usize).zip(glow.chunks_mut(rows*ow as usize)).enumerate().collect(); let q = std::sync::Mutex::new(work);
    std::thread::scope(|s| for _ in 0..nt { s.spawn(|| loop { let Some((bi,(oc,gc))) = q.lock().unwrap().pop() else { break };
        for (j,px) in oc.iter_mut().enumerate() { let (ox,oy)=((j%ow as usize) as i32,(bi*rows+j/ow as usize) as i32); let mut ao=-1f32; let (mut sum,mut cnt,mut gl)=([0f32;3],0f32,[0f32;3]);
            for sy in 0..ss { for sx in 0..ss { let (x,y)=(ox*ss+sx,oy*ss+sy); let i=(y*w+x) as usize; let mm=m[i]; if mm==0 { continue; } cnt+=1.; if mm==2 { for q in 0..3 { sum[q]+=c[i][q]; gl[q]+=c[i][q]; } continue; }
                let p=world(x as f32+0.5,y as f32+0.5,z[i]);
                if ao<0. { let mut oc=0f32; let mut tw=0f32; let rot=((ox*7+oy*13)%16) as f32/16.*0.7854; for (ri,rm) in [1.5f32,4.,9.,18.].iter().enumerate() { for t in 0..8 { let an=rot+t as f32*0.7854+ri as f32*0.39; let rp=rm*kk*9.8; let (xx,yy)=((x as f32+an.cos()*rp) as i32,(y as f32+an.sin()*rp) as i32); tw+=1.; if xx<0||yy<0||xx>=w||yy>=h { continue; } let k=(yy*w+xx) as usize; if m[k]==0 { continue; } let qv=world(xx as f32+0.5,yy as f32+0.5,z[k]); let dv=[qv[0]-p[0],qv[1]-p[1],qv[2]-p[2]]; let ln=dot(dv,dv).sqrt().max(1e-6); let co=dot(dv,n[i])/ln; if co>0.12 { oc+=(co-0.12)*1.3*(1.-(ln/(rm*kk*3.2)).min(1.)); } } } ao=(1.-1.7*oc/tw).clamp(0.22,1.); }
                let nl=dot(n[i],l).max(0.); let nf=dot(n[i],fill).max(0.); let full=amb+key*nl+fl2*nf; let vs=if nl>0. {vis(p,n[i])} else {1.}; let f=if mm&8!=0 {(amb+0.10+key*nl*(0.50+0.30*vs)+fl2*nf)*(0.30+0.70*ao)/full} else {(amb*ao+key*nl*vs*(0.45+0.55*ao)+fl2*nf*ao)/full};
                let tm=mm&4!=0; let e=if tm { let g=(c[i][0]+c[i][1]+c[i][2])/3.; [g*0.42,g*0.78,g*1.28] } else { c[i] }; for q in 0..3 { sum[q]+=e[q]*f*1.06; } } }
            let t=(ss*ss) as f32; if cnt>0. { *px=[sum[0]/cnt,sum[1]/cnt,sum[2]/cnt,cnt/t]; gc[j]=[gl[0]/t,gl[1]/t,gl[2]/t]; } }
    }); }); }
    // flames: soft additive light at the final size
    for d in &decs { if d.k==0 || d.c[3]>=0.98 { continue; } if d.n!=[0.;3] && dot(d.n,VIEW)<=0.01 { continue; } let p: Vec<[f32;2]>=d.p.iter().map(|q| { let s=scr(*q); [s[0]/ss as f32,s[1]/ss as f32] }).collect(); let dz: Vec<f32>=d.p.iter().map(|q| dep(*q)).collect(); let pl=plane(&p,&dz); let bright=d.c[0]+d.c[1]+d.c[2]>0.9;
        let cx=p.iter().map(|q| q[0]).sum::<f32>()/p.len() as f32; let cy=p.iter().map(|q| q[1]).sum::<f32>()/p.len() as f32; let rr=p.iter().map(|q| (q[0]-cx).hypot(q[1]-cy)).fold(0.,f32::max).max(0.5);
        spans(&p,ow,0,oh,|y,x0,x1| for x in x0..x1 { let q=(pl[0]*(x as f64+0.5)+pl[1]*(y as f64+0.5)+pl[2]) as f32; let k=((y*ss+ss/2)*w+x*ss+ss/2) as usize; if q<z[k]-0.1*kk { continue; } let i=(y*ow+x) as usize; let mut al=d.c[3]; if d.k==4 { al*=1.6*(1.-((x as f32+0.5-cx).hypot(y as f32+0.5-cy)/rr).powi(2)).max(0.); }
            if bright { for q in 0..3 { glow[i][q]+=d.c[q]*al*0.9; } } else { for q in 0..3 { out[i][q]=out[i][q]*(1.-al)+d.c[q]*al; } } }); }
    let save = |path: &str, d: Vec<u8>| { let mut e=png::Encoder::new(BufWriter::new(fs::File::create(path).unwrap()),ow as u32,oh as u32); e.set_color(png::ColorType::Rgba); e.set_depth(png::BitDepth::Eight); e.set_compression(png::Compression::Fast); e.write_header().unwrap().write_image_data(&d).unwrap(); };
    let u8c = |v: f32| (v*255.).clamp(0.,255.) as u8;
    save(&a[2], out.iter().flat_map(|p| [u8c(p[0]),u8c(p[1]),u8c(p[2]),u8c(p[3])]).collect()); save(&a[3], glow.iter().flat_map(|p| [u8c(p[0]),u8c(p[1]),u8c(p[2]),255]).collect());
    println!("OK {}x{} faces {} shadow map {}x{}", ow, oh, faces.len(), mw, mh);
}

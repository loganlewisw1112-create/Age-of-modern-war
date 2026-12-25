// Film renderer for the war frigate: same look as fast/ (the still renderer), but the ship is read once and only the moving pieces are placed anew for every frame.
// film <stem> <sky.png> <outdir> <W> <H> <ss> <threads> [every] [from] [to]
// <stem>.pal  18 numbers a palette. <stem>.mesh  meshes, number 0 is what never moves. <stem>.frm  light, shadow window, then camera, placed pieces, puffs and lamps of every frame. film.gd writes them.
use std::{fs, io::BufWriter, thread};
type V3 = [f32; 3];
fn dot(a: V3, b: V3) -> f32 { a[0]*b[0]+a[1]*b[1]+a[2]*b[2] }
fn add(a: V3, b: V3) -> V3 { [a[0]+b[0],a[1]+b[1],a[2]+b[2]] }
fn sub(a: V3, b: V3) -> V3 { [a[0]-b[0],a[1]-b[1],a[2]-b[2]] }
fn mul(a: V3, k: f32) -> V3 { [a[0]*k,a[1]*k,a[2]*k] }
fn norm(a: V3) -> V3 { let l = dot(a,a).sqrt().max(1e-9); mul(a,1./l) }
fn cross(a: V3, b: V3) -> V3 { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
struct Rd<'a> { b: &'a [f32], i: usize }
impl<'a> Rd<'a> { fn f(&mut self) -> f32 { self.i += 1; self.b[self.i-1] } fn v(&mut self) -> V3 { [self.f(), self.f(), self.f()] } }
#[derive(Clone)] struct Face { flags: u32, rp: u32, dt: f32, n: V3, a: u32, m: u32 }
#[derive(Clone)] struct Dec { k: u32, team: bool, c: [f32;4], n: V3, a: u32, m: u32, r: f32 }
#[derive(Default)] struct Mesh { f: Vec<Face>, d: Vec<Dec>, p: Vec<V3> }
struct Cam { r: V3, u: V3, v: V3, at: V3, d: f32, s: f32, ox: f32, oy: f32 }
impl Cam {
    fn eye(&self, p: V3) -> V3 { if self.d>0. { sub(add(self.at,mul(self.v,self.d)),p) } else { self.v } }
    fn pr(&self, p: V3) -> [f32;3] { let q=sub(p,self.at); let s=dot(q,self.v); let f=if self.d>0. {1./(1.-s/self.d)} else {1.}; [self.ox+self.s*f*dot(q,self.r), self.oy-self.s*f*dot(q,self.u), s*f] }
    fn back(&self, x: f32, y: f32, z: f32) -> V3 { let f=self.fz(z); let k=1./(self.s*f); add(self.at,add(mul(self.r,(x-self.ox)*k),add(mul(self.u,(self.oy-y)*k),mul(self.v,z/f)))) }
    fn fz(&self, z: f32) -> f32 { if self.d>0. {1.+z/self.d} else {1.} }
}
fn spans(p: &[[f32;3]], w: i32, y0: i32, y1: i32, mut f: impl FnMut(i32,i32,i32)) {
    let (mut lo, mut hi) = (f32::INFINITY, f32::NEG_INFINITY); for q in p { lo = lo.min(q[1]); hi = hi.max(q[1]); }
    let mut xs = [0f32;16];
    for y in (lo.floor().max(-1e6) as i32).max(y0)..=(hi.ceil().min(1e6) as i32).min(y1-1) { let sy = y as f32 + 0.5; let mut c=0;
        for i in 0..p.len() { let (a,b) = (p[i], p[(i+1)%p.len()]); if c<16 && ((a[1]<=sy && b[1]>sy) || (b[1]<=sy && a[1]>sy)) { xs[c]=a[0]+(sy-a[1])/(b[1]-a[1])*(b[0]-a[0]); c+=1; } }
        xs[..c].sort_by(|a,b| a.total_cmp(b)); let mut k = 0;
        while k+1 < c { let a = ((xs[k]-0.5).ceil().max(-1e6) as i32).max(0); let b = ((xs[k+1]-0.5).ceil().min(1e6) as i32).min(w); if a<b { f(y,a,b); } k += 2; } }
}
fn plane(p: &[[f32;3]]) -> [f64;3] {
    let c = |a:[f32;3],b:[f32;3],o:[f32;3]| ((a[0]-o[0]) as f64*(b[1]-o[1]) as f64-(a[1]-o[1]) as f64*(b[0]-o[0]) as f64);
    let (mut best, mut bi) = (0f64, 0); for i in 1..p.len()-1 { let a = c(p[i],p[i+1],p[0]).abs(); if a>best { best=a; bi=i; } }
    if bi==0 || best<0.02 { return [0.,0.,p.iter().map(|q| q[2] as f64).sum::<f64>()/p.len() as f64]; }
    let (ax,ay,bx,by) = ((p[bi][0]-p[0][0]) as f64,(p[bi][1]-p[0][1]) as f64,(p[bi+1][0]-p[0][0]) as f64,(p[bi+1][1]-p[0][1]) as f64);
    let (d1,d2) = ((p[bi][2]-p[0][2]) as f64,(p[bi+1][2]-p[0][2]) as f64); let det = ax*by-ay*bx; let a = (d1*by-d2*ay)/det; let b = (ax*d2-bx*d1)/det;
    [a,b,p[0][2] as f64-a*p[0][0] as f64-b*p[0][1] as f64]
}
fn at(pl: &[f64;3], x: i32, y: i32) -> f32 { (pl[0]*(x as f64+0.5)+pl[1]*(y as f64+0.5)+pl[2]) as f32 }
// one thing ready to be painted: screen points with depth, tones, normal
struct Pf { a: u32, m: u32, c: [f32;3], ce: [f32;3], cd: [f32;3], n: V3, mk: u8, edge: bool, y0: f32, y1: f32 }
struct Pd { a: u32, m: u32, k: u32, c: [f32;4], n: V3, mk: u8, y0: f32, y1: f32 }
#[derive(Default)] struct Out { f: Vec<Pf>, d: Vec<Pd>, s: Vec<Pd>, p: Vec<[f32;3]> }
struct Tri { a: u32, m: u32, lit: bool, y0: f32, y1: f32 }
#[derive(Default)] struct Sh { t: Vec<Tri>, p: Vec<[f32;3]> }
struct Buf { z: Vec<f32>, c: Vec<[f32;3]>, n: Vec<V3>, m: Vec<u8> }
type X = [f32;12];      // rows of the turn, then the shift
fn xp(x: &X, p: V3) -> V3 { [x[0]*p[0]+x[1]*p[1]+x[2]*p[2]+x[9], x[3]*p[0]+x[4]*p[1]+x[5]*p[2]+x[10], x[6]*p[0]+x[7]*p[1]+x[8]*p[2]+x[11]] }
fn xn(x: &X, p: V3) -> V3 { if p==[0.;3] { return p; } [x[0]*p[0]+x[1]*p[1]+x[2]*p[2], x[3]*p[0]+x[4]*p[1]+x[5]*p[2], x[6]*p[0]+x[7]*p[1]+x[8]*p[2]] }
const ID: X = [1.,0.,0.,0.,1.,0.,0.,0.,1.,0.,0.,0.];
fn clip(cam: &Cam, w: &mut Vec<V3>) {      // cut off what is beside or behind the eye
    if cam.d<=0. { return; } let m=cam.d*0.985; let s=|p: V3| dot(sub(p,cam.at),cam.v)-m; if w.iter().all(|p| s(*p)<=0.) { return; }
    let mut o=vec![]; for i in 0..w.len() { let (p,q)=(w[i],w[(i+1)%w.len()]); let (a,b)=(s(p),s(q)); if a<=0. { o.push(p); } if (a<0.)!=(b<0.) && a!=0. && b!=0. { o.push(add(p,mul(sub(q,p),a/(a-b)))); } } *w=o;
}
fn blur(src: &[f32], w: usize, h: usize, sig: f32) -> Vec<f32> {      // three box passes = a soft bell, on three colours
    let r=((sig*sig*4.+1.).sqrt()*0.5).round().max(1.) as i32; let mut a=src.to_vec(); let mut b=vec![0f32;a.len()]; let k=1./(2*r+1) as f32;
    for _ in 0..3 { for y in 0..h { for c in 0..3 { let g=|x: i32| a[(y*w+x.clamp(0,w as i32-1) as usize)*3+c]; let mut s: f32=(-r..=r).map(g).sum(); for x in 0..w as i32 { b[(y*w+x as usize)*3+c]=s*k; s+=g(x+r+1)-g(x-r); } } }
        let mut col: Vec<f32>=vec![0.;w*3]; for i in -r..=r { let y=i.clamp(0,h as i32-1) as usize; for x in 0..w*3 { col[x]+=b[y*w*3+x]; } }
        for y in 0..h as i32 { let (p,q)=((y+r+1).min(h as i32-1) as usize,(y-r).max(0) as usize); for x in 0..w*3 { a[y as usize*w*3+x]=col[x]*k; col[x]+=b[p*w*3+x]-b[q*w*3+x]; } } }
    a
}
fn h2(x: i32, y: i32, s: i32) -> f32 { let mut n=(x.wrapping_mul(374761393)).wrapping_add(y.wrapping_mul(668265263)).wrapping_add(s.wrapping_mul(1274126177)); n=(n^((n as u32>>13) as i32)).wrapping_mul(1274126177); ((n^((n as u32>>16) as i32)) as u32 & 0xffff) as f32/65535. }
fn vn(x: f32, y: f32, s: i32) -> f32 { let (i,j)=(x.floor(),y.floor()); let (a,b)=(x-i,y-j); let (i,j)=(i as i32,j as i32); let (a,b)=(a*a*(3.-2.*a),b*b*(3.-2.*b)); (h2(i,j,s)*(1.-a)+h2(i+1,j,s)*a)*(1.-b)+(h2(i,j+1,s)*(1.-a)+h2(i+1,j+1,s)*a)*b }
fn soil(x: f32, y: f32, px: f32) -> f32 {      // dry ground: big patches, wind ripples, grit; anything finer than a pixel is left out
    let mut o=0.; for (i,(l,a)) in [(260f32,0.10f32),(70.,0.09),(19.,0.08),(5.3,0.07),(1.5,0.06),(0.42,0.055),(0.13,0.04)].iter().enumerate() { let k=((l/px-1.5)/3.).clamp(0.,1.); if k>0. { let (c,s)=((i as f32*0.9).cos(),(i as f32*0.9).sin()); o+=(vn((x*c+y*s)/l,(y*c-x*s)/l,i as i32)-0.5)*2.*a*k; } }
    let k=((1.1/px-1.5)/3.).clamp(0.,1.); if k>0. { let w=vn(x/31.,y/31.,40); let q=(x*0.42+y*0.9)/1.1*6.283+vn(x/7.,y/7.,41)*9.; o+=q.sin()*0.030*k*((w-0.45)*4.).clamp(0.,1.); } 1.+o }
const HAZE: V3 = [0.745,0.665,0.555];
fn main() {
    let a: Vec<String> = std::env::args().collect(); let g = |i: usize, d: usize| a.get(i).map(|s| s.parse::<usize>().unwrap()).unwrap_or(d);
    let rdf = |e: &str| -> Vec<f32> { fs::read(format!("{}.{}",a[1],e)).unwrap().chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect() };
    let (ow,oh,ss,nt,every,from,to) = (g(4,1600),g(5,900),g(6,2),g(7,8),g(8,1),g(9,0),g(10,1<<30)); let (w,h)=((ow*ss) as i32,(oh*ss) as i32);
    let pf=rdf("pal"); let mb=rdf("mesh"); let fb=rdf("frm");
    let pal = |rp: u32, t: f32| -> [f32;3] { let rp=rp as usize; let t=t.clamp(0.,5.); let i=(t.floor() as usize).min(4); let f=t-i as f32; [0,1,2].map(|c| pf[rp*18+i*3+c]*(1.-f)+pf[rp*18+(i+1)*3+c]*f) };
    let mut r=Rd{b:&mb,i:0}; let nm=r.f() as usize; let mut ms: Vec<Mesh>=vec![];
    for _ in 0..nm { let mut m=Mesh::default(); let hi=r.f() as usize; let lo=r.f() as usize; let nf=hi*65536+lo; let hi=r.f() as usize; let lo=r.f() as usize; let nd=hi*65536+lo;
        for _ in 0..nf { let flags=r.f() as u32; let rp=r.f() as u32; let dt=r.f(); let n=r.v(); let k=r.f() as u32; let s=m.p.len() as u32; for _ in 0..k { let q=r.v(); m.p.push(q); } m.f.push(Face{flags,rp,dt,n,a:s,m:k}); }
        for _ in 0..nd { let k=r.f() as u32; let team=r.f()>0.5; let c=[r.f(),r.f(),r.f(),r.f()]; let n=r.v(); let rr=r.f(); let q=r.f() as u32; let s=m.p.len() as u32; for _ in 0..q { let v=r.v(); m.p.push(v); } m.d.push(Dec{k,team,c,n,a:s,m:q,r:rr}); }
        ms.push(m); }
    let sky={ let d=png::Decoder::new(std::io::BufReader::new(fs::File::open(&a[2]).unwrap())); let mut rd=d.read_info().unwrap(); let mut b=vec![0u8;rd.output_buffer_size().unwrap()]; let i=rd.next_frame(&mut b).unwrap(); (i.width as usize,i.height as usize,b) };
    let mut r=Rd{b:&fb,i:0}; let nfr=r.f() as usize; let l=norm(r.v()); let fill=norm(r.v()); let sc=r.v(); let sr=r.f(); let sn=r.f() as i32; let (amb,key,fl2)=(r.f(),1.0f32,r.f());
    let l1=norm(cross(l,[0.13,0.,1.])); let l2=cross(l,l1); let mss=sn as f32/(2.*sr); let so=[dot(sc,l1)-sr,dot(sc,l2)-sr];
    let shp=|p: V3| [(dot(p,l1)-so[0])*mss,(dot(p,l2)-so[1])*mss,dot(p,l)];
    let shgeo=|list: &[(usize,X)]| -> Vec<Sh> { let mut jobs=vec![]; for (m,x) in list { let n=ms[*m].f.len(); let st=(n/ nt+1).max(4000); let mut i=0; while i<n { jobs.push((*m,*x,i,(i+st).min(n))); i+=st; } } let jobs=std::sync::Mutex::new(jobs); let out=std::sync::Mutex::new(vec![]);
        thread::scope(|s| for _ in 0..nt { s.spawn(|| loop { let Some((m,x,i0,i1))=jobs.lock().unwrap().pop() else {break}; let me=&ms[m]; let mut o=Sh::default();
            for f in &me.f[i0..i1] { if f.flags&8!=0 { continue; } let n=xn(&x,f.n); let q=dot(n,l); if n==[0.;3] { continue; } let s=o.p.len(); let lit=q>0.; let (mut lo,mut hi)=([1e9f32;2],[-1e9f32;2]);
                for v in &me.p[f.a as usize..(f.a+f.m) as usize] { let mut t=shp(xp(&x,*v)); if lit { t[2]-=0.05; } for i in 0..2 { lo[i]=lo[i].min(t[i]); hi[i]=hi[i].max(t[i]); } o.p.push(t); }
                if hi[0]<0.||hi[1]<0.||lo[0]>sn as f32||lo[1]>sn as f32||f.m<3 { o.p.truncate(s); continue; } o.t.push(Tri{a:s as u32,m:f.m,lit,y0:lo[1],y1:hi[1]}); }
            out.lock().unwrap().push(o); }); }); out.into_inner().unwrap() };
    let shras=|sm: &mut Vec<f32>, g: &Vec<Sh>| { let bh=(sn as usize+nt*2-1)/(nt*2); let q=std::sync::Mutex::new(sm.chunks_mut(bh*sn as usize).enumerate().collect::<Vec<_>>());
        thread::scope(|s| for _ in 0..nt { s.spawn(|| loop { let Some((b,c))=q.lock().unwrap().pop() else {break}; let y0=(b*bh) as i32; let y1=y0+(c.len()/sn as usize) as i32;
            for o in g { for t in &o.t { if t.y1<y0 as f32||t.y0>y1 as f32 { continue; } let p=&o.p[t.a as usize..(t.a+t.m) as usize]; let pl=plane(p); spans(p,sn,y0,y1,|y,x0,x1| for x in x0..x1 { let d=at(&pl,x,y); let i=((y-y0)*sn+x) as usize; if d>c[i] { c[i]=d; } }); } } }); }); };
    let mut sm0=vec![f32::NEG_INFINITY;(sn*sn) as usize]; let t0=std::time::Instant::now(); shras(&mut sm0,&shgeo(&[(0,ID)])); let mut sm=sm0.clone(); eprintln!("static shadow {:.1}s faces {}",t0.elapsed().as_secs_f32(),ms[0].f.len());
    let mut done=0;
    for fr in 0..nfr { let (az,el,ro)=(r.f().to_radians(),r.f().to_radians(),r.f().to_radians()); let d=r.f(); let ca=r.v(); let k=r.f(); let (ox,oy)=(r.f(),r.f()); let (sx,sy,sg)=(r.f(),r.f(),r.f()); let (gx,gy,fog)=(r.f(),r.f(),r.f());
        let ni=r.f() as usize; let inst: Vec<(usize,X)>=(0..ni).map(|_| { let m=r.f() as usize; let mut x=[0f32;12]; for q in x.iter_mut() { *q=r.f(); } (m,x) }).collect();
        let np=r.f() as usize; let puffs: Vec<[f32;8]>=(0..np).map(|_| { let mut x=[0f32;8]; for q in x.iter_mut() { *q=r.f(); } x }).collect();
        let nl=r.f() as usize; let lamps: Vec<[f32;7]>=(0..nl).map(|_| { let mut x=[0f32;7]; for q in x.iter_mut() { *q=r.f(); } x }).collect();
        if fr%every!=0 || fr<from || fr>=to { continue; } let tf=std::time::Instant::now();
        let v=[el.cos()*az.cos(),el.cos()*az.sin(),el.sin()]; let u=norm(sub([0.,0.,1.],mul(v,v[2]))); let c0=cross(u,v); let u=add(mul(u,ro.cos()),mul(c0,ro.sin())); let rt=cross(v,u);      // the game counts its ground the other way round (y grows to starboard), so right is v x u
        let cam=Cam{r:rt,u,v,at:ca,d,s:11.3137*k*(ow*ss) as f32/1600.,ox:(ow as f32*(0.5+ox))*ss as f32,oy:(oh as f32*(0.5+oy))*ss as f32};
        sm.copy_from_slice(&sm0); shras(&mut sm,&shgeo(&inst));
        // place, turn and cull everything
        let mut jobs=vec![]; for (m,x) in std::iter::once((0usize,ID)).chain(inst.iter().cloned()) { let n=ms[m].f.len(); let mut i=0; while i<n { jobs.push((m,x,i,(i+6000).min(n),false)); i+=6000; } let n=ms[m].d.len(); let mut i=0; while i<n { jobs.push((m,x,i,(i+6000).min(n),true)); i+=6000; } }
        let jq=std::sync::Mutex::new(jobs); let out=std::sync::Mutex::new(vec![]);
        thread::scope(|s| for _ in 0..nt { s.spawn(|| { let mut o=Out::default(); let mut wv: Vec<V3>=vec![]; loop { let Some((mi,x,i0,i1,de))=jq.lock().unwrap().pop() else {break}; let me=&ms[mi];
            let mut place=|o: &mut Out, a: u32, m: u32, up: f32| -> Option<(u32,u32,f32,f32)> { wv.clear(); for p in &me.p[a as usize..(a+m) as usize] { wv.push(xp(&x,*p)); } let line=m<3; if line { if cam.d>0. && wv.iter().any(|p| dot(sub(*p,cam.at),cam.v)>cam.d*0.98) { return None; } } else { clip(&cam,&mut wv); if wv.len()<3 { return None; } }
                let s=o.p.len(); let (mut lo,mut hi)=([1e9f32;2],[-1e9f32;2]); for p in &wv { let mut q=cam.pr(*p); if up>0. { let f=cam.fz(q[2]); q[2]+=up*f*f; } for i in 0..2 { lo[i]=lo[i].min(q[i]); hi[i]=hi[i].max(q[i]); } o.p.push(q); }
                if hi[0]<0.||hi[1]<0.||lo[0]>w as f32||lo[1]>h as f32 { o.p.truncate(s); return None; } Some((s as u32,wv.len() as u32,lo[1],hi[1])) };
            if !de { for f in &me.f[i0..i1] { let n=xn(&x,f.n); let p0=xp(&x,me.p[f.a as usize]); if f.m<3 { continue; } let e=cam.eye(p0); if dot(n,e)<=0.004*dot(e,e).sqrt() { continue; } let Some((a,m,y0,y1))=place(&mut o,f.a,f.m,0.) else {continue};
                let t=0.75+3.0*dot(n,l).max(0.)+0.9*dot(n,fill).max(0.)+f.dt*0.8; o.f.push(Pf{a,m,c:pal(f.rp,t),ce:pal(f.rp,t+1.),cd:pal(f.rp,t-0.9),n,mk:(if f.flags&1!=0 {5} else {1})|(if f.flags&4!=0 {8} else {0})|(if f.flags&16!=0 {16} else {0}),edge:f.flags&2!=0,y0,y1}); } }
            else { for f in &me.d[i0..i1] { let n=xn(&x,f.n); if n!=[0.;3] { let e=cam.eye(xp(&x,me.p[f.a as usize])); if dot(n,e)<=0.004*dot(e,e).sqrt() { continue; } }
                if f.k==3 { let p=xp(&x,me.p[f.a as usize]); if cam.d>0. && dot(sub(p,cam.at),cam.v)>cam.d*0.97 { continue; } let q=cam.pr(p); let s=o.p.len() as u32; o.p.push(q); o.s.push(Pd{a:s,m:1,k:4,c:f.c,n:[f.r*cam.s*cam.fz(q[2]),0.,0.],mk:0,y0:0.,y1:0.}); continue; }
                let soft=f.c[3]<0.98 && f.k!=0; let Some((a,m,y0,y1))=place(&mut o,f.a,f.m,if soft {0.} else {0.10}) else {continue}; let c=f.c; let em=(c[3]>0.98&&c[3]<0.99)||(c[0]>0.7&&c[0]>c[1]*2.2);
                let q=Pd{a,m,k:f.k,c,n,mk:if em {2} else if f.team {5} else {1},y0,y1}; if soft { if m>=3 { o.s.push(q); } } else { o.d.push(q); } } } }
            out.lock().unwrap().push(o); }); }); let outs=out.into_inner().unwrap(); let t1=tf.elapsed().as_secs_f32();
        // paint in bands
        let nb=nt*3; let bh=(h as usize+nb-1)/nb; let q=std::sync::Mutex::new((0..nb).collect::<Vec<_>>()); let res=std::sync::Mutex::new(vec![]);
        thread::scope(|s| for _ in 0..nt { s.spawn(|| loop { let Some(b)=q.lock().unwrap().pop() else {break}; let y0=(b*bh) as i32; let y1=((b+1)*bh).min(h as usize) as i32; let n=((y1-y0).max(0)*w) as usize; let mut bf=Buf{z:vec![-1e9;n],c:vec![[0.;3];n],n:vec![[0.;3];n],m:vec![0;n]};
            for o in &outs { for f in &o.f { if f.y1<y0 as f32-1.||f.y0>y1 as f32+1. { continue; } let p=&o.p[f.a as usize..(f.a+f.m) as usize]; let pl=plane(p); spans(p,w,y0,y1,|y,x0,x1| for x in x0..x1 { let d=at(&pl,x,y); let i=((y-y0)*w+x) as usize; if d>bf.z[i] { bf.z[i]=d; bf.c[i]=f.c; bf.n[i]=f.n; bf.m[i]=f.mk; } }); } }
            for o in &outs { for f in &o.f { if !f.edge||f.y1<y0 as f32-1.||f.y0>y1 as f32+1. { continue; } let p=&o.p[f.a as usize..(f.a+f.m) as usize]; let cen=[p.iter().map(|q| q[0]).sum::<f32>()/p.len() as f32,p.iter().map(|q| q[1]).sum::<f32>()/p.len() as f32];
                for i in 0..p.len() { let (pa,pb)=(p[i],p[(i+1)%p.len()]); let e=[pb[0]-pa[0],pb[1]-pa[1]]; let ln=(e[0]*e[0]+e[1]*e[1]).sqrt(); if ln<3.||ln>2e4 { continue; } let mut nn=[e[1]/ln,-e[0]/ln]; if nn[0]*((pa[0]+pb[0])*0.5-cen[0])+nn[1]*((pa[1]+pb[1])*0.5-cen[1])<0. { nn=[-nn[0],-nn[1]]; }
                    let q=nn[0]*-0.68-nn[1]*0.73; let (cc,al)=if q>0.4 {(f.ce,0.7)} else if q < -0.5 {(f.cd,0.6)} else {continue}; let al=al*((ln-3.)/9.).min(1.); let n=ln.ceil() as i32;
                    for s in 0..=n { let t=s as f32/n as f32; let x=(pa[0]+e[0]*t-nn[0]*0.5).floor() as i32; let y=(pa[1]+e[1]*t-nn[1]*0.5).floor() as i32; if x<0||x>=w||y<y0||y>=y1 { continue; } let ix=((y-y0)*w+x) as usize; let d=pa[2]+(pb[2]-pa[2])*t; let fz=cam.fz(d); if d>=bf.z[ix]-0.10*fz*fz { for c in 0..3 { bf.c[ix][c]=bf.c[ix][c]*(1.-al)+cc[c]*al; } } } } } }
            for o in &outs { for d in &o.d { if d.y1<y0 as f32-1.||d.y0>y1 as f32+1. { continue; } let p=&o.p[d.a as usize..(d.a+d.m) as usize]; let c=[d.c[0],d.c[1],d.c[2]];
                if d.k==0 { let n=((p[1][0]-p[0][0]).abs().max((p[1][1]-p[0][1]).abs())).ceil().clamp(1.,2e4) as i32; let al=d.c[3]*0.75; for s in 0..=n { let f=s as f32/n as f32; let x=(p[0][0]+(p[1][0]-p[0][0])*f).floor() as i32; let y=(p[0][1]+(p[1][1]-p[0][1])*f).floor() as i32; if x<0||x>=w||y<y0||y>=y1 { continue; } let i=((y-y0)*w+x) as usize; if p[0][2]+(p[1][2]-p[0][2])*f>=bf.z[i] { for q in 0..3 { bf.c[i][q]=bf.c[i][q]*(1.-al)+c[q]*al; } } } continue; }
                if d.k==1 { let (x,y)=(p[0][0] as i32,p[0][1] as i32); if x>=0&&x<w&&y>=y0&&y<y1 { let i=((y-y0)*w+x) as usize; if p[0][2]>=bf.z[i] { bf.c[i]=c; bf.m[i]=d.mk; } } continue; }
                let pl=plane(p); spans(p,w,y0,y1,|y,x0,x1| for x in x0..x1 { let q=at(&pl,x,y); let i=((y-y0)*w+x) as usize; if q>=bf.z[i] { let f=cam.fz(q); bf.z[i]=q-0.09*f*f; bf.c[i]=c; bf.m[i]=if d.mk==2 {2} else {d.mk|(bf.m[i]&8)}; if d.n!=[0.;3] { bf.n[i]=d.n; } } }); } }
            res.lock().unwrap().push((b,bf)); }); });
        let mut bs=res.into_inner().unwrap(); bs.sort_by_key(|b| b.0); let t2=tf.elapsed().as_secs_f32();
        let px=|x: i32,y: i32| -> (&Buf,usize) { let b=y as usize/bh; (&bs[b].1,(y as usize-b*bh)*w as usize+x as usize) };
        let vis=|p: V3,n: V3| -> f32 { let off=0.14+1.1/mss; let q=shp(add(p,mul(n,off))); let mut s=0.; for j in -1..=1 { for i in -1..=1 { let (a,b)=((q[0]+i as f32*0.9) as i32,(q[1]+j as f32*0.9) as i32); if a<0||b<0||a>=sn||b>=sn||sm[(b*sn+a) as usize]<=q[2]+0.06 { s+=1.; } } } s/9. };
        let mut im=vec![0f32;ow*oh*3]; let mut gl=vec![0f32;ow*oh*3]; let rows=8usize;
        { let q=std::sync::Mutex::new(im.chunks_mut(rows*ow*3).zip(gl.chunks_mut(rows*ow*3)).enumerate().collect::<Vec<_>>()); let (cam,lamps,sky)=(&cam,&lamps,&sky);
        thread::scope(|s| for _ in 0..nt { s.spawn(|| loop { let Some((bi,(oc,gc)))=q.lock().unwrap().pop() else {break};
            for j in 0..oc.len()/3 { let (ox,oy)=((j%ow) as i32,(bi*rows+j/ow) as i32); let mut ao=-1f32; let (mut sum,mut cnt,mut g3)=([0f32;3],0f32,[0f32;3]); let ssi=ss as i32;
                for yy in 0..ssi { for xx in 0..ssi { let (x,y)=(ox*ssi+xx,oy*ssi+yy); let (bf,i)=px(x,y); let mm=bf.m[i]; if mm==0 { continue; } cnt+=1.; let c=bf.c[i]; if mm==2 { for q in 0..3 { sum[q]+=c[q]; g3[q]+=c[q]; } continue; }
                    let n=bf.n[i]; let p=cam.back(x as f32+0.5,y as f32+0.5,bf.z[i]);
                    if ao<0. { let sc=0.866*cam.s*cam.fz(bf.z[i]); let (mut oc,mut tw)=(0f32,0f32); let rot=((ox*7+oy*13)%16) as f32/16.*0.7854; for (ri,rm) in [1.5f32,4.,9.,18.].iter().enumerate() { if ri>1 && rm*sc>700.*ss as f32 { continue; } for t in 0..8 { let an=rot+t as f32*0.7854+ri as f32*0.39; let rp=(rm*sc).max(1.5); let (x2,y2)=((x as f32+an.cos()*rp) as i32,(y as f32+an.sin()*rp) as i32); tw+=1.; if x2<0||y2<0||x2>=w||y2>=h { continue; } let (b2,k)=px(x2,y2); if b2.m[k]==0 { continue; } let dv=sub(cam.back(x2 as f32+0.5,y2 as f32+0.5,b2.z[k]),p); let ln=dot(dv,dv).sqrt().max(1e-6); let co=dot(dv,n)/ln; if co>0.12 { oc+=(co-0.12)*1.3*(1.-(ln/(rm*3.2)).min(1.)); } } } ao=(1.-1.7*oc/tw.max(1.)).clamp(0.22,1.); }
                    let nl=dot(n,l).max(0.); let nf=dot(n,fill).max(0.); let full=amb+key*nl+fl2*nf; let vs=if nl>0. {vis(p,n)} else {1.}; let mut f=[(amb*ao+key*nl*vs*(0.45+0.55*ao)+fl2*nf*ao)/full;3]; if mm&8!=0 { f=[(amb+0.10+key*nl*(0.50+0.30*vs)+fl2*nf)*(0.30+0.70*ao)/full;3]; }
                    for q in lamps { let dv=sub([q[0],q[1],q[2]],p); let d2=dot(dv,dv); let r2=q[3]*q[3]; if d2>r2*16. { continue; } let d1=d2.sqrt().max(0.05); let e=(dot(dv,n)/d1*0.85+0.15).max(0.)*(1.-(d2/(r2*16.)).min(1.)).powi(2)/(1.+d2/r2)*(0.4+0.6*ao); for c in 0..3 { f[c]+=q[4+c]*e; } }
                    let ds=if fog>0.||mm&16!=0 { let e=cam.eye(p); dot(e,e).sqrt() } else {0.};
                    let e=if mm&4!=0 { let g=(c[0]+c[1]+c[2])/3.; [g*0.42,g*0.78,g*1.28] } else if mm&16!=0 { let gr=(dot(cam.eye(p),n)/ds.max(0.01)).abs().max(0.03); let k=soil(p[0]-gx,p[1]-gy,ds/(cam.s*cam.d)*ss as f32/gr.sqrt()); [c[0]*k,c[1]*(k*0.97+0.03),c[2]*(k*0.92+0.08)] } else { c };
                    let hz=if fog>0. { 1.-(-ds*fog).exp() } else {0.}; for q in 0..3 { sum[q]+=e[q]*f[q]*1.06*(1.-hz)+HAZE[q]*hz; } } }
                let t=(ssi*ssi) as f32; let al=cnt/t; let mut bg=[0f32;3];
                if al<1. { let z=ow as f32/1600.; let (fx,fy)=((ox as f32+sx*z+(sky.0-ow) as f32*0.5).rem_euclid(sky.0 as f32-0.01),(oy as f32+sy*z+(sky.1-oh) as f32*0.5).rem_euclid(sky.1 as f32-0.01)); let (ix,iy)=(fx as usize,fy as usize); let (tx,ty)=(fx-ix as f32,fy-iy as f32); let gp=|x: usize,y: usize,c: usize| sky.2[(y%sky.1*sky.0+x%sky.0)*3+c] as f32/255.; for c in 0..3 { bg[c]=sg*((gp(ix,iy,c)*(1.-tx)+gp(ix+1,iy,c)*tx)*(1.-ty)+(gp(ix,iy+1,c)*(1.-tx)+gp(ix+1,iy+1,c)*tx)*ty); } }
                for c in 0..3 { oc[j*3+c]=sum[c]/t+bg[c]*(1.-al); gc[j*3+c]=g3[c]/t; } }
        }); }); } let t3=tf.elapsed().as_secs_f32();
        // soft light and smoke, at the final size
        let ssf=ss as f32; let mut soft: Vec<([f32;3],f32,[f32;4])>=puffs.iter().filter_map(|q| { let p=[q[0],q[1],q[2]]; if cam.d>0. && dot(sub(p,cam.at),cam.v)>cam.d*0.96 { return None; } let s=cam.pr(p); Some((s,q[3]*cam.s*cam.fz(s[2]),[q[4],q[5],q[6],q[7]])) }).collect();
        for o in &outs { for d in &o.s { if d.k==4 { soft.push((o.p[d.a as usize],d.n[0],d.c)); continue; } let p: Vec<[f32;3]>=o.p[d.a as usize..(d.a+d.m) as usize].iter().map(|q| [q[0]/ssf,q[1]/ssf,q[2]]).collect(); let pl=plane(&p); let bright=d.c[0]+d.c[1]+d.c[2]>0.9;
            spans(&p,ow as i32,0,oh as i32,|y,x0,x1| for x in x0..x1 { let z=at(&pl,x,y); let (bf,k)=px(x*ss as i32+ss as i32/2,y*ss as i32+ss as i32/2); let fz=cam.fz(z); if z<bf.z[k]-0.1*fz*fz { continue; } let i=(y as usize*ow+x as usize)*3; for q in 0..3 { if bright { gl[i+q]+=d.c[q]*d.c[3]*0.9; } else { im[i+q]=im[i+q]*(1.-d.c[3])+d.c[q]*d.c[3]; } } }); } }
        soft.sort_by(|a,b| a.0[2].total_cmp(&b.0[2])); let lsc=[dot(l,rt),-dot(l,u),dot(l,v)]; let _=c0;
        { let bh2=24usize; let q=std::sync::Mutex::new(im.chunks_mut(bh2*ow*3).zip(gl.chunks_mut(bh2*ow*3)).enumerate().collect::<Vec<_>>()); let (soft,cam)=(&soft,&cam);
        thread::scope(|sc| for _ in 0..nt { sc.spawn(|| loop { let Some((bi,(im,gl)))=q.lock().unwrap().pop() else {break}; let ya=(bi*bh2) as i32; let yb=ya+(im.len()/3/ow) as i32;
        for (s,rad0,c0) in soft { let dust=*rad0<0.; let rad=rad0.abs(); let seed=if dust {c0[3].floor()} else {0.}; let c=[c0[0],c0[1],c0[2],c0[3]-seed]; let (cx,cy,rr)=(s[0]/ssf,s[1]/ssf,(rad/ssf).max(0.6)); if cx+rr<0.||cy+rr<ya as f32||cx-rr>ow as f32||cy-rr>yb as f32 { continue; } let f=cam.fz(s[2]); let rz=rad/(cam.s*f)*f*f; let bright=!dust&&c[0]+c[1]+c[2]>0.9;
            let near=if dust { let ds=cam.d*(1.-s[2]/(f*cam.d)); let r=rad/(cam.s*f); ((ds/r-0.25)/1.2).clamp(0.,1.) } else {1.}; let hz=if dust&&fog>0. { 1.-(-(cam.d*(1.-s[2]/(f*cam.d))).max(0.)*fog).exp() } else {0.};
            for y in ((cy-rr) as i32).max(ya)..=((cy+rr) as i32).min(yb-1) { for x in ((cx-rr) as i32).max(0)..=((cx+rr) as i32).min(ow as i32-1) { let (dx,dy)=((x as f32+0.5-cx)/rr,(y as f32+0.5-cy)/rr); let e=1.-dx*dx-dy*dy; if e<=0. { continue; }
                let (bf,k)=px(x*ss as i32+ss as i32/2,y*ss as i32+ss as i32/2); let fade=((s[2]-bf.z[k])/rz+0.6).clamp(0.,1.); if fade<=0. { continue; } let i=((y-ya) as usize*ow+x as usize)*3;
                if dust { let sd=seed as i32; let nz=vn(dx*1.7+9.,dy*1.7+9.,sd)*0.55+vn(dx*3.9+9.,dy*3.9+9.,sd+7)*0.30+vn(dx*8.3+9.,dy*8.3+9.,sd+13)*0.15; let al=(c[3]*1.6*e*(0.25+1.5*(nz-0.22).max(0.)*1.35)*fade*near).clamp(0.,1.); let li=(0.80+0.30*(dx*lsc[0]+dy*lsc[1])+0.12*e*lsc[2]+(nz-0.5)*0.30).clamp(0.45,1.25); for q in 0..3 { im[i+q]=im[i+q]*(1.-al)+(c[q]*li*(1.-hz)+HAZE[q]*hz)*al; } continue; }
                let al=(c[3]*1.6*e*e.sqrt()*fade).min(1.); for q in 0..3 { if bright { gl[i+q]+=c[q]*al*0.9; } else { im[i+q]=im[i+q]*(1.-al)+c[q]*al; } } } } }
        }); }); }
        for q in gl.iter_mut() { *q=q.min(1.); }
        let sg=|a: f32,b: f32| 1.-(1.-a.min(1.))*(1.-b.clamp(0.,1.)); for i in 0..im.len() { im[i]=sg(im[i],gl[i]); }
        let (qw,qh)=((ow+3)/4,(oh+3)/4); let mut sm4=vec![0f32;qw*qh*3]; for y in 0..qh { for x in 0..qw { for c in 0..3 { let mut s=0.; for j in 0..4 { for i in 0..4 { s+=gl[((y*4+j).min(oh-1)*ow+(x*4+i).min(ow-1))*3+c]; } } sm4[(y*qw+x)*3+c]=s/16.; } } }
        let k=ow as f32/2400.; let (b1,b2,b3)=thread::scope(|s| { let a=s.spawn(|| blur(&gl,ow,oh,2.2*k)); let b=s.spawn(|| blur(&sm4,qw,qh,9.*k/4.)); let c=s.spawn(|| blur(&sm4,qw,qh,30.*k/4.)); (a.join().unwrap(),b.join().unwrap(),c.join().unwrap()) });
        let up=|b: &Vec<f32>,x: usize,y: usize,c: usize| { let (fx,fy)=(((x as f32-1.5)/4.).clamp(0.,qw as f32-1.001),((y as f32-1.5)/4.).clamp(0.,qh as f32-1.001)); let (i,j)=(fx as usize,fy as usize); let (tx,ty)=(fx-i as f32,fy-j as f32); let g=|x: usize,y: usize| b[(y.min(qh-1)*qw+x.min(qw-1))*3+c]; (g(i,j)*(1.-tx)+g(i+1,j)*tx)*(1.-ty)+(g(i,j+1)*(1.-tx)+g(i+1,j+1)*tx)*ty };
        let mut by=vec![0u8;ow*oh*3]; for y in 0..oh { for x in 0..ow { let i=(y*ow+x)*3; let dz=((x*3+y*5)%8) as f32/8.-0.44; for c in 0..3 { let v=sg(sg(sg(im[i+c],b1[i+c]*0.55),up(&b2,x,y,c)*0.8),up(&b3,x,y,c)*0.544); by[i+c]=(v*255.+0.5+dz*0.9).clamp(0.,255.) as u8; } } }
        let mut e=png::Encoder::new(BufWriter::new(fs::File::create(format!("{}/{:04}.png",a[3],fr/every)).unwrap()),ow as u32,oh as u32); e.set_color(png::ColorType::Rgb); e.set_depth(png::BitDepth::Eight); e.set_compression(png::Compression::Fast); e.write_header().unwrap().write_image_data(&by).unwrap();
        if done==0 { eprintln!("frame {} place {:.2} paint {:.2} light {:.2} all {:.2}s pieces {} puffs {}",fr,t1,t2,t3,tf.elapsed().as_secs_f32(),inst.len(),np); } done+=1;
    }
    println!("OK {} frames {:.1}s",done,t0.elapsed().as_secs_f32());
}

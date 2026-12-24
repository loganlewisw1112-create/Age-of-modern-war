// Studio still renderer: path tracing (soft shadows, bounced light, reflections) over the approved Blackline faces.
// ray <folder> <scene.txt> <out stem>      scene.txt: see layout.py. Writes <stem>.f32 (rgb light + glow rgb) and <stem>.id (unit in each pixel)
use std::{fs, sync::atomic::{AtomicUsize, Ordering::Relaxed}, thread};
type V3 = [f32; 3];
fn dot(a: V3, b: V3) -> f32 { a[0]*b[0]+a[1]*b[1]+a[2]*b[2] }
fn add(a: V3, b: V3) -> V3 { [a[0]+b[0],a[1]+b[1],a[2]+b[2]] }
fn sub(a: V3, b: V3) -> V3 { [a[0]-b[0],a[1]-b[1],a[2]-b[2]] }
fn mul(a: V3, k: f32) -> V3 { [a[0]*k,a[1]*k,a[2]*k] }
fn had(a: V3, b: V3) -> V3 { [a[0]*b[0],a[1]*b[1],a[2]*b[2]] }
fn len(a: V3) -> f32 { dot(a,a).sqrt() }
fn norm(a: V3) -> V3 { mul(a,1./len(a).max(1e-12)) }
fn cross(a: V3, b: V3) -> V3 { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
fn lin(c: V3) -> V3 { c.map(|v| if v<=0.04045 {v.max(0.)/12.92} else {((v+0.055)/1.055).powf(2.4)}) }
static BAD: AtomicUsize=AtomicUsize::new(0);
struct Rng(u64);
impl Rng { fn f(&mut self) -> f32 { self.0^=self.0<<13; self.0^=self.0>>7; self.0^=self.0<<17; ((self.0.wrapping_mul(0x2545F4914F6CDD1D)>>40) as f32)/16777216. } }
#[derive(Clone,Copy)] struct Tri { a: V3, e1: V3, e2: V3, id: u32 }
#[derive(Clone,Copy)] struct Node { lo: V3, hi: V3, a: u32, n: u32 }     // n>0 leaf: first tri, count. n==0: left child a, right a+1
struct Bvh { n: Vec<Node>, t: Vec<Tri> }
fn build(t: Vec<Tri>) -> Bvh {
    let bb: Vec<(V3,V3,V3)> = t.iter().map(|t| { let (b,c)=(add(t.a,t.e1),add(t.a,t.e2)); let lo=[0,1,2].map(|i| t.a[i].min(b[i]).min(c[i])); let hi=[0,1,2].map(|i| t.a[i].max(b[i]).max(c[i])); (lo,hi,mul(add(lo,hi),0.5)) }).collect();
    let mut ix: Vec<u32>=(0..t.len() as u32).collect(); let mut n=vec![Node{lo:[0.;3],hi:[0.;3],a:0,n:0}]; let mut st=vec![(0usize,0usize,t.len())];
    let ar=|lo: V3,hi: V3| { let d=sub(hi,lo); if d[0]<0. {0.} else {d[0]*d[1]+d[1]*d[2]+d[2]*d[0]} };
    while let Some((k,s,e))=st.pop() { let (mut lo,mut hi,mut cl,mut ch)=([1e30f32;3],[-1e30f32;3],[1e30f32;3],[-1e30f32;3]);
        for &i in &ix[s..e] { let b=&bb[i as usize]; for q in 0..3 { lo[q]=lo[q].min(b.0[q]); hi[q]=hi[q].max(b.1[q]); cl[q]=cl[q].min(b.2[q]); ch[q]=ch[q].max(b.2[q]); } }
        n[k].lo=lo; n[k].hi=hi; if e-s<=3 { n[k].a=s as u32; n[k].n=(e-s) as u32; continue; }
        let mut best=(1e30f32,0usize,0usize); const NB: usize=16;
        for q in 0..3 { let w=ch[q]-cl[q]; if w<1e-7 { continue; } let mut bn=[([1e30f32;3],[-1e30f32;3],0usize);NB];
            for &i in &ix[s..e] { let b=&bb[i as usize]; let j=(((b.2[q]-cl[q])/w*NB as f32) as usize).min(NB-1); for r in 0..3 { bn[j].0[r]=bn[j].0[r].min(b.0[r]); bn[j].1[r]=bn[j].1[r].max(b.1[r]); } bn[j].2+=1; }
            let mut ra=[0f32;NB]; let (mut l2,mut h2,mut c)=([1e30f32;3],[-1e30f32;3],0); for j in (1..NB).rev() { for r in 0..3 { l2[r]=l2[r].min(bn[j].0[r]); h2[r]=h2[r].max(bn[j].1[r]); } c+=bn[j].2; ra[j]=ar(l2,h2)*c as f32; }
            let (mut l2,mut h2,mut c)=([1e30f32;3],[-1e30f32;3],0); for j in 0..NB-1 { for r in 0..3 { l2[r]=l2[r].min(bn[j].0[r]); h2[r]=h2[r].max(bn[j].1[r]); } c+=bn[j].2; let v=ar(l2,h2)*c as f32+ra[j+1]; if c>0 && c<e-s && v<best.0 { best=(v,q,j); } } }
        let m=if best.0<1e30 { let (q,j)=(best.1,best.2); let w=ch[q]-cl[q]; let mut m=s; for i in s..e { if (((bb[ix[i] as usize].2[q]-cl[q])/w*NB as f32) as usize).min(NB-1)<=j { ix.swap(i,m); m+=1; } } m } else { (s+e)/2 };
        let c=n.len(); n[k].a=c as u32; n[k].n=0; n.push(n[0]); n.push(n[0]); st.push((c,s,m)); st.push((c+1,m,e)); }
    Bvh { t: ix.iter().map(|i| t[*i as usize]).collect(), n }
}
#[inline(always)] fn slab(n: &Node, o: V3, i: V3, tm: f32) -> f32 { let (mut a,mut b)=(0f32,tm); for q in 0..3 { let x=(n.lo[q]-o[q])*i[q]; let y=(n.hi[q]-o[q])*i[q]; a=a.max(x.min(y)); b=b.min(x.max(y)); } if a<=b*1.0000005 {a} else {f32::INFINITY} }
#[inline(always)] fn hit(t: &Tri, o: V3, d: V3) -> Option<f32> { let p=cross(d,t.e2); let det=dot(t.e1,p); if det.abs()<1e-14 { return None; } let k=1./det; let s=sub(o,t.a); let u=dot(s,p)*k; if !(-1e-6..=1.000001).contains(&u) { return None; } let q=cross(s,t.e1); let v=dot(d,q)*k; if v< -1e-6 || u+v>1.000001 { return None; } Some(dot(t.e2,q)*k) }
impl Bvh { #[inline(always)] fn walk(&self, o: V3, d: V3, mut tm: f32, mut f: impl FnMut(f32,u32,&mut f32) -> bool) { if self.t.is_empty() { return; } let i=[1./d[0],1./d[1],1./d[2]]; let mut st=[0u32;64]; let mut sp=0; let mut k=0usize; if slab(&self.n[0],o,i,tm)==f32::INFINITY { return; }
    loop { let n=&self.n[k]; if n.n>0 { for t in &self.t[n.a as usize..(n.a+n.n) as usize] { if let Some(x)=hit(t,o,d) { if x>1e-4 && x<tm && f(x,t.id,&mut tm) { return; } } } }
        else { let (a,b)=(n.a as usize,n.a as usize+1); let (x,y)=(slab(&self.n[a],o,i,tm),slab(&self.n[b],o,i,tm)); let (c,e,x,y)=if x<=y {(a,b,x,y)} else {(b,a,y,x)}; if y<f32::INFINITY { st[sp]=e as u32; sp+=1; } if x<f32::INFINITY { k=c; continue; } }
        if sp==0 { return; } sp-=1; k=st[sp] as usize; } } }
struct Face { flags: u32, unit: u32, al: V3, hi: V3, n: V3, a: u32, m: u32, em: f32, w: f32 }
struct Mark { c: V3, al: f32, n: V3, em: bool }
struct Light { p: V3, u: V3, v: V3, n: V3, e: V3, ar: f32 }
struct Cyc { wx: f32, r: f32, floor: V3, wall: V3 }
#[derive(Clone,Copy)] struct Srf { p: V3, ng: V3, n: V3, al: V3, f0: f32, rg: f32, em: V3, unit: u32 }
impl Cyc { fn hit(&self, o: V3, d: V3, tm: f32) -> Option<(f32,V3)> { let mut b: Option<(f32,V3)>=None; let mut put=|t: f32,n: V3| if t>1e-3 && t<tm && b.map_or(true,|q| t<q.0) { b=Some((t,n)); };
    if d[2]<0. { let t=-o[2]/d[2]; if o[0]+d[0]*t<=self.wx-self.r { put(t,[0.,0.,1.]); } } if d[0]>0. { let t=(self.wx-o[0])/d[0]; if o[2]+d[2]*t>=self.r { put(t,[-1.,0.,0.]); } }
    let (cx,cz)=(self.wx-self.r,self.r); let (x,z)=(o[0]-cx,o[2]-cz); let a=d[0]*d[0]+d[2]*d[2]; let h=x*d[0]+z*d[2]; let c=x*x+z*z-self.r*self.r; let q=h*h-a*c; if q>0. && a>1e-12 { let t=(-h+q.sqrt())/a; let (px,pz)=(x+d[0]*t,z+d[2]*t); if px>0. && pz<0. { put(t,[-px/self.r,0.,-pz/self.r]); } } b } }
fn basis(n: V3) -> (V3,V3) { let a=if n[2].abs()<0.9 {[0.,0.,1.]} else {[1.,0.,0.]}; let t=norm(cross(a,n)); (t,cross(n,t)) }
fn ggx_d(nh: f32, a2: f32) -> f32 { let q=nh*nh*(a2-1.)+1.; a2/(3.14159*q*q) }
fn g1(nx: f32, a2: f32) -> f32 { 2.*nx/(nx+(a2+(1.-a2)*nx*nx).sqrt()) }
fn main() {
    let a: Vec<String>=std::env::args().collect(); let raw=fs::read(format!("{}/units.mesh",a[1])).unwrap(); let u=|i: usize| u32::from_le_bytes(raw[i..i+4].try_into().unwrap()) as usize;
    let pf: Vec<f32>=fs::read(format!("{}/units.pal",a[1])).unwrap().chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect();
    let pal=|rp: usize,t: f32| -> V3 { let t=t.clamp(0.,5.); let i=(t as usize).min(4); let f=t-i as f32; [0,1,2].map(|c| pf[rp*18+i*3+c]*(1.-f)+pf[rp*18+(i+1)*3+c]*f) };
    // scene file: "key numbers..." lines
    let sc=fs::read_to_string(&a[2]).unwrap(); let mut cam=vec![]; let mut cyc=Cyc{wx:20.,r:3.,floor:[0.4;3],wall:[0.4;3]}; let mut lights=vec![]; let mut put=vec![]; let (mut spp,mut nt,mut env)=(16usize,8usize,vec![0.5f32,0.5,0.5]); let mut tone=3.0f32; let mut ped=vec![];
    for l in sc.lines() { let q: Vec<&str>=l.split_whitespace().collect(); if q.is_empty() { continue; } let v: Vec<f32>=q[1..].iter().map(|s| s.parse().unwrap()).collect();
        match q[0] { "cam" => cam=v, "cyc" => cyc=Cyc{wx:v[0],r:v[1],floor:[v[2],v[3],v[4]],wall:[v[5],v[6],v[7]]}, "spp" => spp=v[0] as usize, "threads" => nt=v[0] as usize, "env" => env=v, "tone" => tone=v[0], "put" => put.push(v), "ped" => ped.push(v),
            "light" => { let (u,w)=([v[3],v[4],v[5]],[v[6],v[7],v[8]]); let c=cross(u,w); let ar=len(c); let at=[v[12],v[13],v[14]]; let mut n=norm(c); if dot(n,sub(at,[v[0],v[1],v[2]]))<0. { n=mul(n,-1.); } lights.push(Light{p:[v[0],v[1],v[2]],u,v:w,n,e:[v[9],v[10],v[11]],ar}); } _ => panic!("{}",l) } }
    // cam: eye xyz, focal in pixels, W, H, horizon row (view is level, the frame is shifted), yaw
    let eye=[cam[0],cam[1],cam[2]]; let (fo,w,h,hy)=(cam[3],cam[4] as usize,cam[5] as usize,cam[6]); let cx=cam[8]; let ya=cam[7].to_radians(); let fw=[ya.cos(),ya.sin(),0.]; let rt=[-ya.sin(),ya.cos(),0.];
    // meshes
    let mut faces: Vec<Face>=vec![]; let mut marks: Vec<Mark>=vec![]; let mut pts: Vec<V3>=vec![]; let (mut ts,mut td)=(vec![],vec![]); let mut puffs=0; let mut off=4;
    let tris=|p: &[V3], n: V3, id: u32, out: &mut Vec<Tri>| { let (t,b)=basis(if n==[0.;3] {norm(cross(sub(p[1],p[0]),sub(p[2],p[0])))} else {n}); let q: Vec<[f32;2]>=p.iter().map(|v| [dot(*v,t),dot(*v,b)]).collect(); let cr=|a: [f32;2],b: [f32;2],c: [f32;2]| (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
        let mut ix: Vec<usize>=(0..p.len()).collect(); let ar: f32=(0..p.len()).map(|i| { let (a,b)=(q[i],q[(i+1)%p.len()]); a[0]*b[1]-a[1]*b[0] }).sum(); let s=if ar<0. {-1.} else {1.};
        while ix.len()>3 { let m=ix.len(); let mut cut=None; for i in 0..m { let (a,b,c)=(ix[(i+m-1)%m],ix[i],ix[(i+1)%m]); if cr(q[a],q[b],q[c])*s<=0. { continue; } if ix.iter().all(|&k| k==a||k==b||k==c||!(cr(q[a],q[b],q[k])*s>1e-9&&cr(q[b],q[c],q[k])*s>1e-9&&cr(q[c],q[a],q[k])*s>1e-9)) { cut=Some(i); break; } } let i=cut.unwrap_or(1); let (a,b,c)=(ix[(i+m-1)%m],ix[i],ix[(i+1)%m]); out.push(Tri{a:p[a],e1:sub(p[b],p[a]),e2:sub(p[c],p[a]),id}); ix.remove(i); }
        out.push(Tri{a:p[ix[0]],e1:sub(p[ix[1]],p[ix[0]]),e2:sub(p[ix[2]],p[ix[0]]),id}); };
    let red=|c: V3| c[0]>0.7 && c[0]>c[1]*2.2;
    for un in 0..u(0) { let (nf,nd,nb)=(u(off),u(off+4),u(off+8)); off+=12; let b: Vec<f32>=raw[off..off+nb*4].chunks_exact(4).map(|c| f32::from_le_bytes(c.try_into().unwrap())).collect(); off+=nb*4;
        for pl in put.iter().filter(|p| p[0] as usize==un) { let (s,c)=pl[4].to_radians().sin_cos(); let rot=|p: V3| [p[0]*c-p[1]*s,p[0]*s+p[1]*c,p[2]]; let xf=|p: V3| add(rot(p),[pl[1],pl[2],pl[3]]); let mut i=0; let mut f=||{i+=1;b[i-1]};
            for _ in 0..nf { let flags=f() as u32; let rp=f() as usize; let dt=f(); let n=rot([f(),f(),f()]); let m=f() as usize; let p: Vec<V3>=(0..m).map(|_| xf([f(),f(),f()])).collect(); if m<3 { continue; } let mut c=pal(rp,tone+dt*0.7); let mut hc=pal(rp,tone+dt*0.7+1.3); if flags&1!=0 { for c in [&mut c,&mut hc] { let g=(c[0]+c[1]+c[2])/3.; *c=[g*0.42,g*0.78,(g*1.28).min(1.)]; } }
                let mut ar=[0f32;3]; for i in 1..m-1 { ar=add(ar,cross(sub(p[i],p[0]),sub(p[i+1],p[0]))); } let ar=len(ar)*0.5; if ar<1e-9 { continue; } let em=if red(pal(rp,3.)) {1.} else {0.};
                let id=faces.len() as u32; faces.push(Face{flags,unit:un as u32+1,al:lin(c),hi:lin(hc),n:norm(n),a:pts.len() as u32,m:m as u32,em,w:0.10*ar.sqrt()}); pts.extend(&p); tris(&p,n,id,&mut ts); }
            for _ in 0..nd { let k=f() as u32; let team=f()>0.5; let mut c=[f(),f(),f()]; let al=f(); let n0=[f(),f(),f()]; let _r=f(); let m=f() as usize; let mut p: Vec<V3>=(0..m).map(|_| xf([f(),f(),f()])).collect(); if k==3 { puffs+=1; continue; } let mut n=if n0==[0.;3] {n0} else {norm(rot(n0))}; if team { let g=(c[0]+c[1]+c[2])/3.; c=[g*0.42,g*0.78,g*1.28]; }
                let to=sub(eye,p[0]); let px=len(to)/fo; let mut al=al; let em=red(c)||(al>0.98&&al<0.99)||(un==13&&c[0]>0.7&&c[0]>c[2]*1.8); if n==[0.;3] && k<2 { n=norm(to); p=p.iter().map(|q| add(*q,mul(n,0.004))).collect(); }
                if k==0 { let hw=(px*0.45).clamp(0.0022,0.007); al*=0.75; let s=cross(norm(sub(p[1],p[0])),n); if len(s)<1e-4 { continue; } let s=mul(norm(s),hw); p=vec![add(p[0],s),add(p[1],s),sub(p[1],s),sub(p[0],s)]; }
                if k==1 { let hw=(px*0.55).clamp(0.003,0.009); let (t,b)=basis(n); p=[(1.,1.),(-1.,1.),(-1.,-1.),(1.,-1.)].iter().map(|(x,y)| add(p[0],add(mul(t,x*hw),mul(b,y*hw)))).collect(); }
                if p.len()<3 { continue; } let id=marks.len() as u32; marks.push(Mark{c:lin(c.map(|v| v.min(1.))),al:if al>0.975 {1.} else {al},n,em}); tris(&p,n,id,&mut td); } } }
    for p in &ped { let (c,r0,r1,hh)=([p[0],p[1]],p[2],p[3],p[4]); let k=96; let pt=|i: usize,r: f32,z: f32| { let t=i as f32/k as f32*6.2831853; [c[0]+r*t.cos(),c[1]+r*t.sin(),z] };      // round stand with a hole: inner radius, outer radius, height
        for i in 0..k { for (q,n) in [([pt(i,r1,0.),pt(i+1,r1,0.),pt(i+1,r1,hh),pt(i,r1,hh)],1.),([pt(i,r0,0.),pt(i+1,r0,0.),pt(i+1,r0,hh),pt(i,r0,hh)],-1.),([pt(i,r0,hh),pt(i+1,r0,hh),pt(i+1,r1,hh),pt(i,r1,hh)],0.)] { let t=(i as f32+0.5)/k as f32*6.2831853; let n=if n==0. {[0.,0.,1.]} else {[t.cos()*n,t.sin()*n,0.]}; let id=faces.len() as u32; faces.push(Face{flags:0,unit:0,al:cyc.floor,hi:cyc.floor,n,a:pts.len() as u32,m:4,em:0.,w:0.}); pts.extend(&q); tris(&q,n,id,&mut ts); } } }
    let t0=std::time::Instant::now(); let (sb,mb)=(build(ts),build(td)); eprintln!("faces {} marks {} triangles {}+{} puffs left out {} tree {:.1}s",faces.len(),marks.len(),sb.t.len(),mb.t.len(),puffs,t0.elapsed().as_secs_f32());
    let envf=|d: V3| -> V3 { let k=0.55+0.45*d[2].max(-0.2); [env[0]*k,env[1]*k,env[2]*k] };
    let occl=|o: V3,d: V3,tm: f32| -> bool { let mut b=cyc.hit(o,d,tm).is_some(); if !b { sb.walk(o,d,tm,|_,_,_| {b=true;true}); } b };
    let faces=&faces; let marks=&marks; let pts=&pts; let (sb,mb,cyc,lights)=(&sb,&mb,&cyc,&lights);
    let surf=|o: V3,d: V3,cam_ray: bool| -> Option<(f32,Srf)> { let c=cyc.hit(o,d,1e9); let mut tm=c.map_or(1e9,|c| c.0); let mut id=u32::MAX; sb.walk(o,d,tm,|x,i,t| { let f=&faces[i as usize]; if !cam_ray || dot(f.n,d)<0. { *t=x; tm=x; id=i; } false });
        let (mut s,cs)=if id==u32::MAX { let (t,n)=c?; let p=add(o,mul(d,t)); let k=((p[2]/ (cyc.r*1.0)).clamp(0.,1.)).powi(1); let al=[0,1,2].map(|i| cyc.floor[i]*(1.-k)+cyc.wall[i]*k); (Srf{p,ng:n,n,al,f0:0.035,rg:0.42+0.4*k,em:[0.;3],unit:0},1.0) }
        else { let f=&faces[id as usize]; let p=add(o,mul(d,tm)); let ng=if dot(f.n,d)<0. {f.n} else {mul(f.n,-1.)}; let mut s=Srf{p,ng,n:ng,al:f.al,f0:0.05,rg:0.40,em:mul(f.al,f.em*2.0),unit:f.unit}; let mx=f.al[0].max(f.al[1]).max(f.al[2]); if mx>0.22 && f.em==0. { s.f0=0.16; s.rg=0.34; } if f.flags&4!=0 { s.rg=0.09; s.f0=0.07; s.al=mul(s.al,0.5); }
            if cam_ray && f.flags&2!=0 && f.w>0. { let px=tm/fo; let wd=(px*0.9).max(0.006).min(f.w); let v=&pts[f.a as usize..(f.a+f.m) as usize]; let (mut b,mut bd)=(wd,[0.;3]); let c=mul(v.iter().fold([0.;3],|a,q| add(a,*q)),1./f.m as f32); for i in 0..v.len() { let (q,r)=(v[i],v[(i+1)%v.len()]); let e=sub(r,q); let l=len(e); if l<1e-5 { continue; } let e=mul(e,1./l); let x=sub(p,q); let k=dot(x,e).clamp(0.,l); let y=sub(x,mul(e,k)); let g=len(y); if g<b { b=g; let mut o=cross(e,f.n); if dot(o,sub(q,c))<0. { o=mul(o,-1.); } bd=o; } }
                if b<wd { s.n=norm(add(ng,mul(bd,0.75))); if dot(s.n,d)>-0.02 { s.n=ng; } s.al=f.hi; s.f0=0.14; s.rg=0.36; } }
            (s,-dot(d,ng)) };
        if cam_ray { let lim=tm+0.003/cs.max(0.15); let mut hs: Vec<(f32,u32)>=vec![]; mb.walk(o,d,lim,|x,i,_| { let m=&marks[i as usize]; if (m.n==[0.;3]||dot(m.n,d)<0.) && !hs.iter().any(|q| q.1==i) { hs.push((x,i)); } false });
            if !hs.is_empty() { let eps=0.0024/cs.max(0.15); let first=hs.iter().filter(|q| marks[q.1 as usize].al>=1.).map(|q| q.0).fold(f32::INFINITY,f32::min); let top=hs.iter().filter(|q| marks[q.1 as usize].al>=1. && q.0<=first+eps).max_by_key(|q| q.1).copied(); let tt=top.map_or(f32::INFINITY,|t| t.0);
                if let Some(t)=top { let m=&marks[t.1 as usize]; s.al=m.c; s.n=s.ng; s.f0=0.05; s.rg=0.45; s.em=if m.em {mul(m.c,2.3)} else {[0.;3]}; if m.em { s.al=mul(m.c,0.3); } }
                hs.sort_by_key(|q| q.1); for q in &hs { let m=&marks[q.1 as usize]; if m.al<1. && q.0<=tt+eps && top.map_or(true,|t| q.0<tt-eps*0.1||q.1>t.1) { if m.em { s.em=add(s.em,mul(m.c,m.al*0.7)); } else { s.al=add(mul(s.al,1.-m.al),mul(m.c,m.al)); } } } } }
        Some((tm,s)) };
    // f times cosine, and the chance of choosing that direction
    let bsdf=|s: &Srf,v: V3,l: V3| -> (V3,f32) { let nl=dot(s.n,l); let nv=dot(s.n,v).max(0.02); if nl<=0.||dot(s.ng,l)<=0. { return ([0.;3],0.); } let hv=norm(add(v,l)); let nh=dot(s.n,hv).max(0.); let vh=dot(v,hv).max(1e-4); let a=s.rg*s.rg; let a2=a*a; let fr=s.f0+(1.-s.f0)*(1.-vh).powi(5)*(1.-s.rg*0.6); let sp=ggx_d(nh,a2)*g1(nl,a2)*g1(nv,a2)*fr/(4.*nl*nv); let k=(1.-fr)/3.14159; (add(mul(s.al,k*nl),[sp*nl;3]),0.5*nl/3.14159+0.5*ggx_d(nh,a2)*nh/(4.*vh)) };
    let total: f32=lights.iter().map(|l| l.ar*(l.e[0]+l.e[1]+l.e[2])).sum(); let pick=|l: &Light| l.ar*(l.e[0]+l.e[1]+l.e[2])/total;
    let row=AtomicUsize::new(0); let out=std::sync::Mutex::new((vec![0f32;w*h*6],vec![0u8;w*h],vec![0f32;w*h*7])); let sq=(spp as f32).sqrt().round() as usize; let spp=sq*sq;
    thread::scope(|sx| for _ in 0..nt { sx.spawn(|| loop { let y=row.fetch_add(1,Relaxed); if y>=h { break; } let mut ln=vec![0f32;w*6]; let mut ids=vec![0u8;w]; let mut gd=vec![0f32;w*7]; let mut rg=Rng((y as u64+1).wrapping_mul(0x9E3779B97F4A7C15)|1); for _ in 0..8 { rg.f(); }
        for x in 0..w { let (mut sum,mut glow)=([0f32;3],[0f32;3]); let mut g=[0f32;7]; let mut cnt=[0u16;32];
            for i in 0..spp { let (jx,jy)=(((i%sq) as f32+rg.f())/sq as f32,((i/sq) as f32+rg.f())/sq as f32); let mut d=norm(add(fw,add(mul(rt,(x as f32+jx-cx)/fo),[0.,0.,(hy-(y as f32+jy))/fo]))); let mut o=eye; let mut th=[1f32;3]; let mut pdf=0f32; let mut c=[0f32;3];
                for b in 0..4 { let hs=surf(o,d,b==0); let tm=hs.as_ref().map_or(1e9,|h| h.0);
                    if b>0 { let mut le=[0.;3]; let mut lt=tm; let mut lp=0.; for l in lights { let dn=dot(d,l.n); if dn>=0. { continue; } let t=dot(sub(l.p,o),l.n)/dn; if t<=0.||t>=lt { continue; } let q=sub(add(o,mul(d,t)),l.p); if dot(q,l.u).abs()<=dot(l.u,l.u) && dot(q,l.v).abs()<=dot(l.v,l.v) { lt=t; le=l.e; lp=pick(l)/(l.ar*4.)*t*t/(-dn); } } if lp>0. { let wt=pdf*pdf/(pdf*pdf+lp*lp); c=add(c,mul(had(th,le),wt)); break; } }
                    let Some((_,s))=hs else { c=add(c,had(th,envf(d))); break; };
                    if b==0 { cnt[s.unit as usize]+=1; for q in 0..3 { g[q]+=s.al[q]; g[3+q]+=s.n[q]; glow[q]+=s.em[q]; } g[6]+=tm; }
                    if b==0 { c=add(c,s.em); }
                    let v=mul(d,-1.); let p=add(s.p,mul(s.ng,0.0025));
                    // straight from a lamp
                    let mut r=rg.f(); let mut li=0; while li+1<lights.len() && r>pick(&lights[li]) { r-=pick(&lights[li]); li+=1; } let l=&lights[li]; let q=add(l.p,add(mul(l.u,rg.f()*2.-1.),mul(l.v,rg.f()*2.-1.))); let dv=sub(q,p); let d2=dot(dv,dv); let dl=mul(dv,1./d2.sqrt()); let cl=-dot(dl,l.n);
                    if cl>0. { let (f,bp)=bsdf(&s,v,dl); if f[0]+f[1]+f[2]>0. && !occl(p,dl,d2.sqrt()*0.999) { let lp=pick(l)/(l.ar*4.)*d2/cl; let wt=lp*lp/(lp*lp+bp*bp); c=add(c,mul(had(th,had(f,l.e)),wt/lp)); } }
                    if b==3 { break; }
                    let (t,bt)=basis(s.n); let (r1,r2)=(rg.f(),rg.f()*6.2831853); let nd=if rg.f()<0.5 { let sr=r1.sqrt(); add(add(mul(t,sr*r2.cos()),mul(bt,sr*r2.sin())),mul(s.n,(1.-r1).sqrt())) } else { let a=s.rg*s.rg; let ct=((1.-r1)/(1.+(a*a-1.)*r1)).sqrt(); let st=(1.-ct*ct).max(0.).sqrt(); let hv=add(add(mul(t,st*r2.cos()),mul(bt,st*r2.sin())),mul(s.n,ct)); sub(mul(hv,2.*dot(v,hv)),v) }; let nd=norm(nd);
                    let (f,bp)=bsdf(&s,v,nd); if bp<=1e-6 { break; } th=had(th,mul(f,1./bp)); let m=th[0].max(th[1]).max(th[2]); if m<=0. { break; } if b>0 { let k=m.min(0.95); if rg.f()>k { break; } th=mul(th,1./k); } o=p; d=nd; pdf=bp; }
                if !(c[0]+c[1]+c[2]).is_finite() { BAD.fetch_add(1,Relaxed); continue; } let m=c[0].max(c[1]).max(c[2]); if m>6. { c=mul(c,6./m); } sum=add(sum,c); }
            let k=1./spp as f32; for q in 0..3 { ln[x*6+q]=sum[q]*k; ln[x*6+3+q]=glow[q]*k; } for q in 0..7 { gd[x*7+q]=g[q]*k; } ids[x]=(0..32).max_by_key(|i| cnt[*i]).unwrap() as u8; }
        let mut o=out.lock().unwrap(); o.0[y*w*6..(y+1)*w*6].copy_from_slice(&ln); o.1[y*w..(y+1)*w].copy_from_slice(&ids); o.2[y*w*7..(y+1)*w*7].copy_from_slice(&gd); drop(o); if y%(h/10).max(1)==0 { eprintln!("row {} of {} {:.0}s",y,h,t0.elapsed().as_secs_f32()); } }); });
    let o=out.into_inner().unwrap(); let by=|v: &Vec<f32>| v.iter().flat_map(|f| f.to_le_bytes()).collect::<Vec<u8>>(); fs::write(format!("{}.f32",a[3]),by(&o.0)).unwrap(); fs::write(format!("{}.gd",a[3]),by(&o.2)).unwrap(); fs::write(format!("{}.id",a[3]),&o.1).unwrap(); println!("OK {}x{} spp {} bad {} {:.0}s",w,h,spp,BAD.load(Relaxed),t0.elapsed().as_secs_f32());
}

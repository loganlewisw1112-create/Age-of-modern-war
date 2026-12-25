# py -3.13 -I tag_check.py <land|drop> prep   once, then   tag_check.py <land|drop> <part> <parts>   like film_check.py, for stories whose pieces carry a tag. Wheels and feet may stand on things: anything lower than 45 cm on a vehicle or robot is left out.
import sys,os,time,multiprocessing as mp,numpy as np,collections
st=sys.argv[1]; PREP=sys.argv[2]=='prep'; part,parts=(0,1) if PREP else map(int,sys.argv[2:4]); O=os.path.dirname(os.path.abspath(__file__))+f'/out/film/{st}_chk'; C=.20; rng=np.random.default_rng(1)
B=dict(land=((35,165),40,(-49,-17)),drop=((-40,140),45,(-75,-17)))[st]
f=np.fromfile(O+'.frm',np.float32); tags=[l.split('|') for l in open(O+'.tags').read().split('\n')]
def pts(tri,sp=.15):
    a,b,c=tri[:,0],tri[:,1],tri[:,2]; ar=np.linalg.norm(np.cross(b-a,c-a),axis=1)/2; n=np.minimum(np.ceil(ar/(sp*sp)*1.6).astype(int)+1,60000); i=np.repeat(np.arange(len(tri)),n); u=rng.random((len(i),2)).astype(np.float32); s=u.sum(1)>1; u[s]=1-u[s]; return a[i]+(b-a)[i]*u[:,:1]+(c-a)[i]*u[:,1:]
def key(p): q=np.floor(p/C).astype(np.int64)+4000; return np.unique(q[:,0]*(1<<28)+q[:,1]*(1<<14)+q[:,2])
def inside(p): return p[(p[:,0]>B[0][0])&(p[:,0]<B[0][1])&(np.abs(p[:,1])<B[1])&(p[:,2]>B[2][0])&(p[:,2]<B[2][1])]
def piece(z):
    k,i,nf=z; m=np.memmap(O+'.mesh',np.float32,'r'); m=m[i:i+nf*200].tolist() if 0 else m; T=[]
    for _ in range(nf):
        c=int(m[i+6]); w=np.array(m[i+7:i+7+3*c]).reshape(-1,3); i+=7+3*c
        if k==0 and (w[:,0].max()<B[0][0] or w[:,0].min()>B[0][1] or np.abs(w[:,1]).min()>B[1] or w[:,2].min()>B[2][1]): continue
        t=np.empty((c-2,3,3),np.float32); t[:,0]=w[0]; t[:,1]=w[1:-1]; t[:,2]=w[2:]; T.append(t)
    if not T: return np.zeros((0,3),np.float32)
    p=pts(np.concatenate(T))
    if k==0: p=inside(p)
    return ((np.unique(np.floor(p/(.05 if k==0 else .10)).astype(np.int32),axis=0)+.5)*(.05 if k==0 else .10)).astype(np.float32)
def prep():
    m=np.fromfile(O+'.mesh',np.float32).tolist(); i=1; Z=[]
    for k in range(int(m[0])):
        nf=int(m[i])*65536+int(m[i+1]); nd=int(m[i+2])*65536+int(m[i+3]); i+=4; Z.append((k,i,nf))
        for _ in range(nf): i+=7+3*int(m[i+6])
        for _ in range(nd): i+=11+3*int(m[i+10])
    with mp.Pool(5) as q: R=q.map(piece,Z,chunksize=4)
    np.savez(O+'_pts.npz',p=np.concatenate(R),n=[len(r) for r in R]); print('PREP',len(R),'pieces',sum(map(len,R)),'points')
def main():
    d=np.load(O+'_pts.npz'); P=np.split(d['p'],np.cumsum(d['n'])[:-1]); S=key(P[0])
    n=int(f[0]); j=14; hit=collections.defaultdict(list); done=0
    for fr in range(n):
        j+=16; c=int(f[j]); I=f[j+1:j+1+13*c].reshape(-1,13); j+=1+13*c; j+=1+8*int(f[j]); j+=1+7*int(f[j]); assert len(tags[fr])==c or c==0
        if fr%parts!=part: continue
        done+=1; G={}
        for r,g in zip(I,tags[fr]):
            if g in('ground','marks'): continue
            p=P[int(r[0])]
            if st=='land' and g.split()[0] in('mbt','ifv','mastodon','nightline','robot'): p=p[p[:,2]>.45]
            p=inside(p@r[1:10].reshape(3,3).T.astype(np.float32)+r[10:13])
            if len(p): G.setdefault(g,[]).append(p)
        G={g:key(np.concatenate(v)) for g,v in G.items()}; L=sorted(G); NM=['frigate']+L; A=[S]+[G[g] for g in L]
        allk=np.concatenate(A); own=np.repeat(np.arange(len(A)),[len(a) for a in A]); o=np.argsort(allk,kind='stable'); allk=allk[o]; own=own[o]; cnt=collections.Counter()
        for d in (1,2):
            e=allk[d:]==allk[:-d]; cnt.update(zip(own[:-d][e].tolist(),own[d:][e].tolist()))
        for (a,b),v in cnt.items():
            k=np.intersect1d(A[a],A[b]); q=(np.stack([k>>28,(k>>14)&16383,k&16383],1)-4000+.5)*C; hit[(NM[a],NM[b])].append((fr,v,*q.min(0),*q.max(0)))
    for (a,b),v in sorted(hit.items()): w=max(v,key=lambda z:z[1]); print(f'{a} | {b} | frames {v[0][0]}-{v[-1][0]} n {len(v)} | most {w[1]} at frame {w[0]}: x {w[2]:.1f}..{w[5]:.1f} y {w[3]:.1f}..{w[6]:.1f} z {w[4]:.1f}..{w[7]:.1f}')
    print('CHECKED',done,'moments')
if __name__=='__main__': prep() if PREP else main()

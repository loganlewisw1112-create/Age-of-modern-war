# py -3.13 -I fit_check.py <stem> [stem ...]: which rooms of the assembled ship run into each other. Shapes come from fit_dump.gd.
# Each surface is sampled into 10 cm cells. For every pair the shared cells are listed with their extent: a thin sheet is a shared wall or floor, a thick one is a clash.
import sys,os,numpy as np
C=.10; G={}
def cells(T):
    out=[]
    u=T[:,1]-T[:,0]; w=T[:,2]-T[:,0]
    n=np.ceil(np.maximum(np.maximum(np.linalg.norm(u,axis=1),np.linalg.norm(w,axis=1)),np.linalg.norm(u-w,axis=1))/(C*.9)).astype(int); n=np.maximum(n,1)
    for k in np.unique(n):
        I=np.flatnonzero(n==k); a,b=np.meshgrid(np.arange(k+1),np.arange(k+1)); m=a+b<=k; a=a[m]/k; b=b[m]/k
        step=max(1,int(1e6//len(a)))
        for s in range(0,len(I),step):
            J=I[s:s+step]; p=T[J,0][:,None]+u[J][:,None]*a[None,:,None]+w[J][:,None]*b[None,:,None]
            q=np.floor(p.reshape(-1,3)/C).astype(np.int64)+8192
            out.append(np.unique((q[:,0]<<28)|(q[:,1]<<14)|q[:,2]))
    return np.unique(np.concatenate(out))
def un(c): return np.stack([(c>>28)&16383,(c>>14)&16383,c&16383],1)*C-819.2
for stem in sys.argv[1:]:
    if os.path.exists(stem+'.npz'):
        Z=np.load(stem+'.npz')
        for nm in Z.files: G[nm]=np.union1d(G[nm],Z[nm]) if nm in G else Z[nm]
        continue
    L={}
    A=np.fromfile(stem+'.bin',dtype=np.float32).reshape(-1,3,3); o=0; t=stem.replace('\\','/').split('/')[-1]
    for l in open(stem+'.txt'):
        nm,c=l.strip().split('|'); c=int(c); nm='hull' if t.endswith('_s') and nm!='frame' else nm
        x=cells(A[o:o+c].astype(np.float64)); o+=c; L[nm]=np.union1d(L[nm],x) if nm in L else x
    np.savez(stem+'.npz',**L); print('cells of',t,flush=True)
    for nm in L: G[nm]=np.union1d(G[nm],L[nm]) if nm in G else L[nm]
ks=list(G); print(len(ks),'groups',sum(len(v) for v in G.values()),'cells')
for i in range(len(ks)):
    for j in range(i+1,len(ks)):
        h=np.intersect1d(G[ks[i]],G[ks[j]],assume_unique=True)
        if len(h):
            p=un(h); lo=p.min(0); hi=p.max(0)+C; d=hi-lo
            # how much of the contact lies off the one or two busiest flat sheets
            best=min((len(h)-np.sort(np.unique(np.round(p[:,a]/C),return_counts=True)[1])[-3:].sum(),'x v z'.split()[a]) for a in range(3))
            print(f'{ks[i]} x {ks[j]}: {len(h)} cells, x {lo[0]:.1f}..{hi[0]:.1f} v {-hi[1]:.1f}..{-lo[1]:.1f} z {lo[2]:.1f}..{hi[2]:.1f}; off the flat sheet across {best[1]}: {best[0]}',flush=True)

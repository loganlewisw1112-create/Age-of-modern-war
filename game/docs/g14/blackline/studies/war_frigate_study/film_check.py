# py -3.13 -I film_check.py <story> <part> <parts>   does anything that moves touch what it should not? Reads out/film/<story>_chk.*; surface points every ~15 cm in cells of 20 cm.
import sys,os,numpy as np,collections
st,part,parts=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); O=os.path.dirname(os.path.abspath(__file__))+f'/out/film/{st}_chk'; C=.20; rng=np.random.default_rng(1)
m=np.fromfile(O+'.mesh',np.float32); f=np.fromfile(O+'.frm',np.float32); names=open(O+'.names').read().splitlines()
def pts(tri,sp=.15):
    a,b,c=tri[:,0],tri[:,1],tri[:,2]; ar=np.linalg.norm(np.cross(b-a,c-a),axis=1)/2; n=np.minimum(np.ceil(ar/(sp*sp)*1.6).astype(int)+1,60000); i=np.repeat(np.arange(len(tri)),n); u=rng.random((len(i),2)).astype(np.float32); s=u.sum(1)>1; u[s]=1-u[s]; return a[i]+(b-a)[i]*u[:,:1]+(c-a)[i]*u[:,1:]
def key(p): q=np.floor(p/C).astype(np.int64)+4000; return q[:,0]*(1<<28)+q[:,1]*(1<<14)+q[:,2]
i=1; P=[]
for k in range(int(m[0])):
    nf=int(m[i])*65536+int(m[i+1]); nd=int(m[i+2])*65536+int(m[i+3]); i+=4; T=[]
    for _ in range(nf):
        c=int(m[i+6]); w=m[i+7:i+7+3*c].reshape(-1,3); i+=7+3*c
        if k==0 and (w[:,0].max()<-160 or w[:,0].min()>125 or np.abs(w[:,1]).min()>50 or w[:,2].max()<14): continue
        T+=[(w[0],w[j],w[j+1]) for j in range(1,c-1)]
    for _ in range(nd): i+=11+3*int(m[i+10])
    p=pts(np.array(T,np.float32)); 
    if k==0: p=p[(p[:,2]>14)&(p[:,2]<95)&(np.abs(p[:,1])<50)&(p[:,0]>-160)&(p[:,0]<125)]; S=np.unique(key(p))
    q=np.unique(np.floor(p/.10).astype(np.int32),axis=0); P.append((q+.5).astype(np.float32)*.10)
n=int(f[0]); j=14; hit=collections.defaultdict(list)
for fr in range(n):
    j+=13; c=int(f[j]); I=f[j+1:j+1+13*c].reshape(-1,13); j+=1+13*c; j+=1+8*int(f[j]); j+=1+7*int(f[j])
    if fr%parts!=part: continue
    G={}; cr=-1
    for r in I:
        nm=names[int(r[0])]
        if nm.startswith('fix'): cr+=1
        g='door '+nm.split()[0]+nm.split()[1] if nm.startswith('leaf') else 'floor' if nm.split()[0] in('tray',) or nm.startswith(('arm','chain')) else 'Anvil' if nm.startswith('anvil') else 'ship%02d'%cr
        if g[:4]=='ship' and nm.startswith('leg'): g+=' leg'
        p=P[int(r[0])]@r[1:10].reshape(3,3).T.astype(np.float32)+r[10:13]
        if p[:,0].max()<-165 or p[:,0].min()>130 or p[:,2].min()>95: continue
        G.setdefault(g,[]).append(key(p))
    G={g:np.unique(np.concatenate(v)) for g,v in G.items()}; L=sorted(G)
    allk=np.concatenate([S]+[G[g] for g in L]); own=np.concatenate([np.zeros(len(S),int)]+[np.full(len(G[g]),a+1) for a,g in enumerate(L)]); o=np.argsort(allk,kind='stable'); allk=allk[o]; own=own[o]; NM=['frigate']+L
    for d in (1,2):
        e=allk[d:]==allk[:-d]; x=own[:-d][e]; y=own[d:][e]
        for (a,b),v in zip(*[z.tolist() for z in np.unique(np.stack([np.minimum(x,y),np.maximum(x,y)],1),axis=0,return_counts=True)]) if len(x) else []:
            A,B=NM[a],NM[b]
            if A[:6]==B[:6] and A[:4]=='ship' or a==b: continue
            hit[(A,B)].append((fr,v))
            if A=='frigate' and B[:4]=='ship' and 'leg' not in B:
                k=np.intersect1d(S,G[B]); q=(np.stack([k>>28,(k>>14)&16383,k&16383],1)-4000+.5)*C; print('AT',B,'t',fr/4,'cells',v,'x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f'%(*np.percentile(q[:,0],[0,100]),*np.percentile(q[:,1],[0,100]),*np.percentile(q[:,2],[0,100])))
for (A,B),v in sorted(hit.items()): print(f'{A} | {B} | frames {v[0][0]}-{v[-1][0]} ({len(v)}) | most cells {max(z[1] for z in v)}')
print('CHECKED',len(range(part,n,parts)),'moments')

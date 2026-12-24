"""the islands' loose props: each one a node of its own, standing at 0,0 and facing +z, so assets/isles.json can lay out any shore.
python3 isles.py hi|lo   (same SALT_MODELS and SALT_OUT as place.py)"""
import numpy as np, sys, os
from PIL import Image
from place import Kit,GLB,ry,A,near,tang,O
STEP=14.
NEW=dict(isle_a='wheel tally stocks shed board penny steps boulders ridge',isle_b='lens linepole cloths kiln bells marker namestone upturned',isle_c='loft rack mud boards stair whiterail rib flagpole berth')
class Out:
    def __init__(s): s.G=GLB(); s.t={}
    def add(s,name,k,ids=None,about=(0,0,0),turn=0.):
        f=k.M['F'] if ids is None else k.M['F'][np.isin(k.fc,ids)]; us,inv=np.unique(f,return_inverse=True); f=inv.reshape(-1,3); R=ry(turn); V=(k.M['V'][us]-A(about))@R.T; N=k.N[us]@R.T; T=np.concatenate([k.T[us][:,:3]@R.T,k.T[us][:,3:]],1); G=s.G
        at=dict(POSITION=G.acc(V.astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(N.astype('<f4'),5126,'VEC3',34962),TANGENT=G.acc(T.astype('<f4'),5126,'VEC4',34962),TEXCOORD_0=G.acc(k.M['U'][us].astype('<f4'),5126,'VEC2',34962))
        G.j['meshes'].append(dict(name=name,primitives=[dict(attributes=at,indices=G.acc(f[:,::-1].astype('<u4').reshape(-1),5125,'SCALAR',34963))])); G.j['nodes'].append(dict(name=name,mesh=len(G.j['meshes'])-1)); G.j['scenes'][0]['nodes'].append(len(G.j['nodes'])-1); s.t[name]=len(f)
    def floor(s,name,k,mid,size,xs,zs,edge):
        """one floor out of a sheet turned over and over, so every join runs on. cut to the shore's edge, and off centre so it never looks like a folded blot"""
        M=k.M; Vs,Ns,Ts,Us,Fs=[],[],[],[],[]; n=0
        for i,x in enumerate(xs):
            for j,z in enumerate(zs):
                m=A([-1 if i%2 else 1,1,-1 if j%2 else 1]); V=(M['V']-A(mid))*m+A([x,0,z]); F=M['F'] if m.prod()>0 else M['F'][:,::-1]; c=V[F].mean(1); F=F[(np.abs(c[:,0])<edge[0])&(c[:,2]>edge[1])&(c[:,2]<edge[2])]
                Vs.append(V); Ns.append(k.N*m); Ts.append(np.concatenate([k.T[:,:3]*m,k.T[:,3:]*m.prod()],1)); Us.append(M['U']); Fs.append(F+n); n+=len(V)
        B=Kit.__new__(Kit); B.M=dict(V=np.concatenate(Vs),F=np.concatenate(Fs),U=np.concatenate(Us)); B.N=np.concatenate(Ns); B.T=np.concatenate(Ts); B.M['F']=np.ascontiguousarray(B.M['F']); B.fc=np.zeros(len(B.M['F']),int); s.add(name,B,[0])
    def save(s,p): del s.G.j['skins']; s.G.save(p); print(os.path.basename(p),sum(s.t.values()),s.t)
def bits(t):
    """what the harbour already has, taken apart"""
    B=Out(); h,q,c,g=(Kit(t,n) for n in('harb','quayp','cliffs','quay6')); h1=h.where(near(-2.2,.7,-4.9,-2.2)); h2=[i for i in h.where(near(-5.4,-2.3,-4.9,-2.3)) if i not in h1]; h3=h.where(near(-9.3,-6.2,-4.9,-1.0))
    B.add('house1__harb',h,h1,(-3.55,0,-.75),-np.pi/2); B.add('house2__harb',h,h2,(-3.75,0,-3.75),-np.pi/2); B.add('house3__harb',h,h3,(-3.0,0,-7.6),-.35)
    barrels=[i for i in q.where(near(.5,1.7,-2.8,-1.8)) if q.ext[i][1]>.6]; crates=[i for i in q.where(near(-2.7,-2.2,-2.4,-1.8)) if q.ext[i][1]>.45 and q.cen[i][1]>.2]; fish=[i for i in range(q.n) if q.cen[i][0]<-2.6 and .3<q.cen[i][2]<.6]; boat=[i for i in range(q.n) if q.cen[i][0]>4.6]
    coil=[i for i in range(q.n) if abs(q.cen[i][0]-2.05)<.1 and abs(q.cen[i][2]-.34)<.15 and q.ext[i][1]<.45]; drift=[i for i in range(q.n) if -.06<q.cen[i][1]<0 and q.ext[i][0]>.7 and abs(q.cen[i][0])<2.7]
    B.add('barrels__quayp',q,barrels,(-2.3,0,1.1)); B.add('crates__quayp',q,crates,(-2.1,0,-2.4)); B.add('fish__quayp',q,fish,(-3.55,0,.42)); B.add('boat__quayp',q,boat,(5,-1.05,-3.4))
    for i,d in enumerate(drift[:2]): B.add('drift%d__quayp'%i,q,[d],q.cen[d]*A([1,0,1]))
    B.add('cliffs__cliffs',c)
    return B
SZ=dict(hi=1024,lo=512)
if __name__=='__main__':
    t=sys.argv[1]; out=os.path.join(os.environ.get('SALT_OUT','/tmp/salt'),t); os.makedirs(out,exist_ok=True); B=bits(t); K={}
    for kit in list(NEW)+['ground']:
        M=Kit.__new__(Kit); from bins import load,comps; M.name=kit; M.M=load(f'{t}_p11_{kit}'); M.N,M.T=tang.tangents(M.M); K[kit]=M; F=M.M['F']; cell=np.rint(M.M['V'][F].mean(1)[:,0]/STEP).astype(int)
        if kit=='ground': M.fc=np.zeros(len(F),int); B.floor('ground__ground',M,(-1.7,0,-2.6),None,(-11.2,-1.8,7.6),(-5.9,6.9),(9.3,-12.6,13.2)); continue
        E=Out(); M.fc=cell
        for i,n in enumerate(NEW[kit].split()): E.add(f'{n}__{kit}',M,[i],(STEP*i,0,0))
        E.save(f'{out}/{kit}.glb')
    B.save(out+'/isle_bits.glb')
    for kit,M in K.items():
        s=SZ[t]; M.M['N2'],M.M['T']=M.N,M.T; Image.open(O+f'{t}_p11_{kit}_col.png').convert('RGB').resize((s,s),Image.LANCZOS).save(f'{out}/{kit}_col.png'); tang.nao(M.M,f'{t}_p11_{kit}',s//2).save(f'{out}/{kit}_nao.png')

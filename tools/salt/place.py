"""lay the finished pieces out as the game's own places: same sizes, same walking room. python3 place.py hi|lo"""
import numpy as np, sys, os
from PIL import Image
from bins import load,comps,O
import tang
from rig import GLB
A=lambda v: np.asarray(v,float)
def ry(t): c,s=np.cos(t),np.sin(t); return A([[c,0,s],[0,1,0],[-s,0,c]])
class Kit:
    def __init__(s,tier,name):
        s.name=name; s.M=load(f'{tier}_p6_{name}'); s.c,_=comps(s.M); s.N,s.T=tang.tangents(s.M); s.fc=s.c[s.M['F'][:,0]]; s.n=s.c.max()+1; s.cen=A([s.M['V'][s.c==i].mean(0) for i in range(s.n)]); s.ext=A([np.ptp(s.M['V'][s.c==i],axis=0) for i in range(s.n)])
    def where(s,f): return [i for i in range(s.n) if f(s.cen[i],s.ext[i])]
class Place:
    def __init__(s): s.p={}
    def put(s,k,ids=None,at=(0,0,0),turn=0.,size=1.,about=None):
        """copy some pieces of a kit: turn and size about a point, then move"""
        f=k.M['F'] if ids is None else k.M['F'][np.isin(k.fc,ids)]; us,inv=np.unique(f,return_inverse=True); f=inv.reshape(-1,3); V=k.M['V'][us].astype(float); z=A(size)*np.ones(3); o=A([0,0,0]) if about is None else A(about); R=ry(turn)
        V=((V-o)*z)@R.T+o+A(at); fl=np.prod(np.sign(z)); f=f if fl>0 else f[:,::-1]; N=k.N[us]/z; N/=np.linalg.norm(N,axis=1,keepdims=True); T=k.T[us].copy(); t=T[:,:3]*z; t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-9); L=s.p.setdefault(k.name,[]); L.append((V,N@R.T,np.concatenate([t@R.T,T[:,3:]*fl],1),k.M['U'][us],f))
    def save(s,path):
        G=GLB(); tot=0
        for nm,L in s.p.items():
            n=np.cumsum([0]+[len(x[0]) for x in L]); V,N,T,U=(np.concatenate([x[i] for x in L]).astype('<f4') for i in range(4)); F=np.concatenate([x[4]+o for x,o in zip(L,n)])[:,::-1]; tot+=len(F)
            at=dict(POSITION=G.acc(V,5126,'VEC3',34962,True),NORMAL=G.acc(N,5126,'VEC3',34962),TANGENT=G.acc(T,5126,'VEC4',34962),TEXCOORD_0=G.acc(U,5126,'VEC2',34962)); G.j['meshes'].append(dict(name=nm,primitives=[dict(attributes=at,indices=G.acc(F.astype('<u4').reshape(-1),5125,'SCALAR',34963))])); G.j['nodes'].append(dict(name=nm,mesh=len(G.j['meshes'])-1)); G.j['scenes'][0]['nodes'].append(len(G.j['nodes'])-1)
        del G.j['skins']; G.save(path); print(os.path.basename(path),'tris',tot,{k:sum(len(x[4]) for x in v) for k,v in s.p.items()})
def near(z0,z1,x0=-99,x1=99): return lambda c,e: z0<=c[2]<=z1 and x0<=c[0]<=x1
def quay_floor(P,K,xs,zs,seed=0):
    q=K['quay6']; mid=(-1.7,0,-2.6)      # a sheet is 9.4 x 12.8
    for i,x in enumerate(xs):
        for j,z in enumerate(zs): P.put(q,None,(x+1.7,0,z+2.6),0,(-1 if i%2 else 1,1,-1 if (j+seed)%2 else 1),mid)      # mirrored, so the planks and the snow run on
def port(K,lo):
    P=Place(); h,q=K['harb'],K['quayp']; quay_floor(P,K,(-9.4,0,9.4),(-2.9,9.9))
    h1=h.where(near(-2.2,.7,-4.9,-2.2)); h2=h.where(near(-5.4,-2.3,-4.9,-2.3)); h2=[i for i in h2 if i not in h1]; h3=h.where(near(-9.3,-6.2,-4.9,-1.0)); gate=h.where(lambda c,e: -5.5<c[2]<-4.5 and c[0]>-2.4)
    gate=[i for i in gate if not i in h2]
    P.put(h,h1,(-6.0,0,-1.4)); P.put(h,h2,(-6.0,0,6.6)); P.put(h,h3,(-5.6,0,-.2))
    P.put(h,h2,(13.3,0,.3),np.pi,1.,(-3.75,0,-3.75)); P.put(h,h1,(13.1,0,3.0),np.pi,1.,(-3.55,0,-.75)); P.put(h,h3,(12.0,0,-.9),-.9,1.,(-3.0,0,-7.6)); P.put(h,h1,(-6.0,0,10.2),0.,1.); P.put(h,h2,(13.3,0,12.2),np.pi,1.,(-3.75,0,-3.75))
    P.put(h,gate,(.1,0,-1.5),0,(1.45,1.32,1.32),(-.1,0,-5.1))
    posts=[i for i in range(q.n) if q.cen[i][0]>2.5 and q.cen[i][0]<3.1 and q.ext[i][0]<.6 and q.cen[i][1]<1.3 and not(q.ext[i][1]>.15 and q.ext[i][1]<.45 and q.cen[i][1]<.1 and q.ext[i][0]>.45)]
    line=[i for i in posts if q.ext[i][0]<.5]; c=(2.72,0,-1.5)
    for x in(-6.9,6.9): P.put(q,line,(x-2.72,0,-7.4),np.pi/2,1.05,c)
    barrels=q.where(near(.5,1.7,-2.8,-1.8)); barrels=[i for i in barrels if q.ext[i][1]>.6]; crates=[i for i in q.where(near(-2.7,-2.2,-2.4,-1.8)) if q.ext[i][1]>.45 and q.cen[i][1]>.2]
    fish=[i for i in range(q.n) if q.cen[i][0]<-2.7 and .3<q.cen[i][2]<.6]; drift=[i for i in range(q.n) if q.cen[i][1]<0 and q.cen[i][1]>-.06 and q.ext[i][0]>.7 and abs(q.cen[i][0])<2.7]
    coil=[i for i in range(q.n) if abs(q.cen[i][0]-2.05)<.1 and abs(q.cen[i][2]-.34)<.15 and q.ext[i][1]<.45]; boat=[i for i in range(q.n) if q.cen[i][0]>4.6]
    P.put(q,fish,(-6.0,0,-1.4)); P.put(q,barrels,(-5.45,0,-1.7)); P.put(q,barrels,(9.9,0,-2.0),2.4,1.,(-2.3,0,1.1)); P.put(q,crates,(-5.4,0,3.4)); P.put(q,crates,(9.7,0,1.4),1.2,1.1,(-2.1,0,-2.4)); P.put(q,barrels,(-5.3,0,7.4),.9,1.,(-2.3,0,1.1)); P.put(q,crates,(9.8,0,8.6),.4,1.,(-2.1,0,-2.4))
    P.put(q,coil,(3.6,0,-6.4)); P.put(q,coil,(-6.6,0,-7.6)); P.put(q,boat,(-9.2,0,-9.2),.9,1.,(5,0,-3.4)); P.put(q,boat,(3.4,0,-10.8),-.55,1.15,(5,0,-3.4))
    for d,(x,z,t) in zip((drift*3)[:9],((-7.6,-6.2,0),(7.7,-6.6,1),(-7.9,1.6,2),(7.6,2.6,.5),(-7.7,9.6,1.4),(7.7,7.6,2.2),(-4.6,-8.4,.3),(4.9,-8.5,1.9),(7.9,-1.2,.9))): P.put(q,[d],(x-q.cen[d][0],0,z-q.cen[d][2]),t,1.,q.cen[d]*A([1,0,1]))
    P.put(K['cliffs'],None,(0,0,-14)); return P
def rail_run(P,r,seg,x,z0,z1,n,side):
    c=r.cen[seg]*A([1,0,1]); L=(z1-z0)/n
    for i in range(n): P.put(r,[seg],(side*x-c[0],0,z0+L*(i+.5)-c[2]),0 if side*c[0]>0 else np.pi,(1.15,1.02,L/1.90),c)
def ship(K,lo):
    P=Place(); d,r,p,q=K['deck6'],K['rails6'],K['props6'],K['quayp']; W=4.55
    # planks: the carved sheet is cut to a small hull, so its full-width middle is laid again and again, then the bow
    V=d.M['V']; zs=np.unique(np.round(V[:,2],3)); hw=A([np.abs(V[np.abs(V[:,2]-z)<.02][:,0]).max() for z in zs]); keep=V.copy(); cen=V[d.M['F']].mean(1)[:,2]; cut=-1.4
    V[:,0]=V[:,0]/np.interp(V[:,2],zs,hw)*W; fc=d.fc.copy(); d.fc=np.where(cen>cut,0,9); lo=V[np.unique(d.M['F'][d.fc==0])][:,2]; a0,a1=lo.min(),lo.max(); L=(10.95+5.0)/3; k=L/(a1-a0)
    for i in range(3): P.put(d,[0],(0,0,10.95-L*(i+.5)-(a0+a1)/2),0,(1,1,k if i%2 else -k),(0,0,(a0+a1)/2))
    V[:]=keep; cb=.35; d.fc=np.where(cen<cb,1,9); P.put(d,[1],(0,-.012,-4.76),0,(2.02,1,1.65),(0,0,-.15)); d.fc=fc
    s=[r.where(lambda c,e,m=m: e[1]>.8 and e[1]<1.3 and c[0]*m>0) for m in(-1,1)]; s=[sorted(x,key=lambda i:-r.cen[i][2]) for x in s]
    for m,side in((0,-1),(1,1)):
        rail_run(P,r,s[m][0],W,-5.1,10.85,6,side)
        # the bow closes in, one carved panel after another
        for j,i in enumerate(s[m][2:]): P.put(r,[i],(0,.02*j,-4.76),0,(2.02,1.05,1.65),(0,0,-.15))
        rib=sorted(r.where(lambda c,e,k=side: 2.2<e[1]<2.6 and c[0]*k>0),key=lambda i:-r.cen[i][2])[0]; c=r.cen[rib]*A([1,0,1])
        for j in range(8): P.put(r,[rib],(side*(W+.17)-c[0],0,9.4-2.32*j-c[2]),0,(1.15,1.12+.05*j,1.15),c)
        rope=[i for i in range(q.n) if 2.6<q.cen[i][0]<2.8 and q.ext[i][0]<.1][0]; c=q.cen[rope]
        for j in range(7): P.put(q,[rope],(side*(W+.30)-c[0],1.0,9.4-2.32*(j+.5)-c[2]),0,(1,1,2.32/q.ext[rope][2]),c)
    st=s[1][0]; c=r.cen[st]*A([1,0,1])
    for x in(-3.35,-1.12,1.12,3.35): P.put(r,[st],(x-c[0],0,10.95-c[2]),-np.pi/2,(1.15,1.02,1.18),c)
    P.put(r,r.where(lambda c,e: abs(c[0])<.05 and (c[1]>1.2)),(0,.1,-7.6),0,1.35,(0,.95,-4.6))
    mast=p.where(lambda c,e: (abs(c[0]+1.5)<.14 and abs(c[2]+2.27)<.1) or (e[0]>3 and c[1]>3) or (abs(e[1]-.89)<.05 and c[1]>2) or (e[0]<.06 and e[1]<.4 and c[1]>2.2))
    P.put(p,mast,(.35,0,-6.2),0,1.32,(-1.5,0,-2.27))
    for i in p.where(lambda c,e: e[1]>3.9 and e[2]>1.5 and e[1]<6): P.put(p,[i],(.35,0,-6.2),0,(1.9,1.32,1.5),(-1.5,0,-2.27))
    gr=p.where(lambda c,e: c[1]<.6 and c[0]>1.2 and abs(c[2]+.35)<.12); gl=p.where(lambda c,e: c[1]<.6 and c[0]<-1.0 and abs(c[2]-.15)<.12)
    for z in(5.6,.9,-3.6): P.put(p,gr,(2.2,0,z+.35),0,1.2,(1.72,0,-.35)); P.put(p,gl,(-2.02,0,z-.15+.5),0,1.2,(-1.9,0,.15))
    tubs=[i for i in p.where(near(-2.8,-1.7,.8,1.8)) if p.ext[i][1]>.5 and p.cen[i][1]<.5]; box=p.where(lambda c,e: abs(c[0]+1.43)<.05 and c[1]<.35 and c[1]>.2); coil=p.where(lambda c,e: abs(c[0]+.95)<.06 and c[1]<.2)
    P.put(p,tubs,(2.3,0,-4.4)); P.put(p,box,(-2.2,0,-4.6),.5,1.1,p.cen[box[0]]*A([1,0,1])); P.put(p,coil,(-2.0,0,-5.6)); P.put(p,tubs,(-4.9,0,10.6),1.5,1.,(1.2,0,-2.2)); P.put(p,box,(5.1,0,9.6),1.1,1.,p.cen[box[0]]*A([1,0,1]))
    P.put(K['wave6'],None,(-3,0,-9.5),0,(1.35,1.25,1.2),(0,-2.2,-8)); return P
def pier(K,lo):
    P=Place(); h,q,p,r=K['harb'],K['quayp'],K['props6'],K['rails6']; quay_floor(P,K,(-9.4,0,9.4),(-2.6,10.2),0)
    gate=h.where(lambda c,e: -5.5<c[2]<-4.5 and c[0]>-2.4 and not(e[0]>2.3 and c[1]<3 and c[0]<-2.4)); gate=[i for i in gate if not(h.cen[i][0]<-1.9 and h.cen[i][1]>1)]
    P.put(h,gate,(.1,0,-2.9),0,(1.7,1.35,1.35),(-.1,0,-5.1)); ban=[i for i in gate if abs(h.cen[i][0]+1.6)<.1 and 1.5<h.cen[i][1]<2.3 and h.ext[i][1]<2.2]
    P.put(h,ban,(1.6+3.55,.35,-3.1),.35,1.25,h.cen[ban[0]]*A([1,0,1]))
    line=[i for i in range(q.n) if 2.5<q.cen[i][0]<3.1 and q.ext[i][0]<.5 and q.cen[i][1]<1.3 and q.cen[i][1]>.05]; c=(2.72,0,-1.5)
    for x in(-5.1,5.1):
        for z in(-4.6,2.0): P.put(q,line,(x-2.72,0,z+1.5),0,(1.1,1.1,1.17),c)
    for x in(-6.8,6.8): P.put(q,line,(x-2.72,0,-7.4),np.pi/2,1.05,c)
    gr=p.where(lambda c,e: c[1]<.6 and c[0]>1.2 and abs(c[2]+.35)<.12); gl=p.where(lambda c,e: c[1]<.6 and c[0]<-1.0 and abs(c[2]-.15)<.12); tubs=[i for i in p.where(near(-2.8,-1.7,.8,1.8)) if p.ext[i][1]>.5 and p.cen[i][1]<.5]; box=p.where(lambda c,e: abs(c[0]+1.43)<.05 and c[1]<.35 and c[1]>.2)
    for x in(-6.3,6.3): P.put(p,gr if x>0 else gl,(x-(1.72 if x>0 else -1.9),0,-4.2),0,1.2,(1.72,0,-.35) if x>0 else (-1.9,0,.15))
    P.put(p,tubs,(4.9,0,2.6)); P.put(p,box,(-4.6,0,-1.2),.4,1.2,p.cen[box[0]]*A([1,0,1])); P.put(p,tubs,(-7.3,0,4.4),1.,1.,(1.2,0,-2.2))
    P.put(K['wave6'],None,(2,0,-7.5),0,(1.35,1.3,1.2),(0,-2.2,-8)); return P
SZ=dict(hi=dict(quay6=2048,deck6=2048,harb=2048,rails6=2048,props6=1024,quayp=1024,wave6=1024,cliffs=512),lo=dict(quay6=1024,deck6=1024,harb=1024,rails6=1024,props6=1024,quayp=1024,wave6=512,cliffs=512))
if __name__=='__main__':
    t=sys.argv[1]; out=os.path.join(os.environ.get('SALT_OUT','/tmp/salt'),t); K={n:Kit(t,n) for n in('quay6','deck6','harb','rails6','props6','quayp','wave6','cliffs')}
    if not os.environ.get('NOTEX'):
        for n,k in K.items():
            s=SZ[t][n]; k.M['N2'],k.M['T']=k.N,k.T; im=Image.open(O+f'{t}_p6_{n}_col.png'); a=np.asarray(im.convert('RGBA'))[...,3]; g=n=='harb'; print(n,im.mode,im.size,'alpha',a.min(),a.max(),round(float((a>8).mean()),4)); c=im.convert('RGBA'); rgb=c.convert('RGB').resize((s,s),Image.LANCZOS)
            if g: rgb.putalpha(Image.fromarray(255-np.asarray(c)[...,3]).resize((s,s),Image.LANCZOS))      # lit windows sit just under full alpha
            rgb.save(f'{out}/{n}_col.png'); tang.nao(k.M,f'{t}_p6_{n}',min(512 if t=='lo' else 1024,s)).save(f'{out}/{n}_nao.png')
    port(K,t=='lo').save(out+'/port.glb'); ship(K,t=='lo').save(out+'/ship.glb'); pier(K,t=='lo').save(out+'/pier.glb')
    for n in('sea6a','sea6b','dome'):
        M=load(t+'_'+n); G=GLB(); at=dict(POSITION=G.acc(M['V'].astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(M['N'].astype('<f4'),5126,'VEC3',34962),COLOR_0=G.acc(M['C'].astype('<f4'),5126,'VEC4',34962)); nm=dict(sea6a='sea_storm',sea6b='sea_calm',dome='sky')[n]
        G.j['meshes'].append(dict(name=nm,primitives=[dict(attributes=at,indices=G.acc(M['F'][:,::-1].astype('<u4').reshape(-1),5125,'SCALAR',34963))])); G.j['nodes'].append(dict(name=nm,mesh=0)); G.j['scenes'][0]['nodes'].append(0); del G.j['skins']; G.save(f'{out}/{nm}.glb')
    for n,src,kind in[(x,'p9','hull') for x in('cutter','ketch','packet','navy')]+[(x,'p10','beast') for x in('ravel','drake','coil','lantern')]:      # ships, each a single piece, and the paint of what swims under them (its body is beasts.py's)
        M=load(f'{t}_{src}_{n}'); N,T=tang.tangents(M); M['N2'],M['T']=N,T; G=GLB(); at=dict(POSITION=G.acc(M['V'].astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(N,5126,'VEC3',34962),TANGENT=G.acc(T,5126,'VEC4',34962),TEXCOORD_0=G.acc(M['U'].astype('<f4'),5126,'VEC2',34962))
        G.j['meshes'].append(dict(name=n,primitives=[dict(attributes=at,indices=G.acc(M['F'][:,::-1].astype('<u4').reshape(-1),5125,'SCALAR',34963))])); G.j['nodes'].append(dict(name=n,mesh=0)); G.j['scenes'][0]['nodes'].append(0); del G.j['skins']; kind=='beast' or G.save(f'{out}/{kind}_{n}.glb')
        r=512 if t=='lo' or kind=='beast' else 1024; Image.open(O+f'{t}_{src}_{n}_col.png').convert('RGB').resize((r,r),Image.LANCZOS).save(f'{out}/{n}_{kind}_col.png'); tang.nao(M,f'{t}_{src}_{n}',512).save(f'{out}/{n}_{kind}_nao.png'); print(n,len(M['F']))

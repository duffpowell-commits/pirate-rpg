"""what swims under the salt, with bones: a chain down each body, a jaw, fins, plates and trailing roots.
scripts/salt/beast.gd moves them. python3 beasts.py hi|lo   (same SALT_MODELS and SALT_OUT as rooms.py)"""
import numpy as np, sys, os
from PIL import Image
from bins import load,comps,O
from rig import GLB
import tang
A=lambda v: np.asarray(v,float); sst=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); g3=lambda P: A(P)@A([[1,0,0],[0,0,-1],[0,1,0]])      # sculpt z up -> game y up
def curve(P,k=400):
    """a natural cubic through the points, sampled. the same curve the sculpt was wound round"""
    P=A(P); n=len(P); h=1/(n-1); M=np.eye(n)*4; M[0,0]=M[-1,-1]=1
    for i in range(1,n-1): M[i,i-1]=M[i,i+1]=1
    r=np.zeros_like(P); r[1:-1]=6*(P[2:]-2*P[1:-1]+P[:-2])/h**2; m=np.linalg.solve(M,r); t=np.linspace(0,1,k); i=np.minimum((t/h).astype(int),n-2); a=(t-i*h)[:,None]; b=h-a
    return t,(m[i]*b**3+m[i+1]*a**3)/(6*h)+(P[i]/h-m[i]*h/6)*b+(P[i+1]/h-m[i+1]*h/6)*a
class Rig:
    def __init__(s): s.n=[]; s.p=[]; s.o=[]; s.w={}
    def bone(s,n,at,parent=None): s.n.append(n); s.p.append(parent); s.o.append(A(at)); return n
    def chain(s,pre,C,k,parent=None,link=False):
        """k bones spread down a curve. link: each hangs off the one before"""
        t,P=C; T=np.linspace(0,1,k); last=parent
        for i,x in enumerate(T): n=s.bone(f'{pre}{i}',[np.interp(x,t,P[:,j]) for j in range(3)],last); last=n if link else parent
        return T
def along(V,C):
    t,P=C; d=((V[:,None,:]-P[None,::4,:])**2).sum(2); return t[::4][d.argmin(1)]
def spread(W,ix,m,pre,T,u):
    """soft weights between the two nearest bones of a chain"""
    k=len(T); x=np.clip(u,0,1)*(k-1); i=np.minimum(x.astype(int),k-2); f=sst(0,1,x-i); r=np.where(m)[0]; b=A([ix[f'{pre}{j}'] for j in range(k)]).astype(int); W[r,b[i]]+=1-f; W[r,b[i+1]]+=f
def ravel(V,c,cen):
    R=Rig(); C=curve(g3([(.25,4.4,-.9),(.45,3.6,.10),(.1,2.8,.62),(-.45,1.9,-.25),(-.30,1.1,-.45),(.30,.3,.50),(.45,-.5,.95),(.12,-1.3,.60),(0,-2.0,.62)])); T=R.chain('b',C,11); hd=R.bone('head',[0,.70,2.10]); R.bone('jaw',[0,.55,2.28],'head'); R.bone('mane0',[0,1.15,2.05],'head'); R.bone('mane1',[0,1.45,1.55],'mane0'); R.bone('mane2',[0,1.50,1.10],'mane1')
    ix={n:i for i,n in enumerate(R.n)}; W=np.zeros((len(V),len(ix)),'f4')
    for i in range(c.max()+1):
        m=c==i
        if i in(5,6,7): spread(W,ix,m,'b',T,along(V[m],C))
        elif i==1 or (8<=i<52 and up_(V[m])): W[m,ix['jaw']]=1
        elif i>=52: x=np.clip((2.10-V[m][:,2])/1.25,0,1); a,b,d=sst(.0,.35,x),sst(.30,.65,x),sst(.6,.95,x); r=np.where(m)[0]; W[r,ix['head']]=1-a; W[r,ix['mane0']]=a*(1-b); W[r,ix['mane1']]=b*(1-d); W[r,ix['mane2']]=d
        else: W[m,ix['head']]=1
    return R,W
def up_(P):
    """does this tooth point up? its narrow end is the tip"""
    y=P[:,1]; lo,hi=P[y<np.percentile(y,25)],P[y>np.percentile(y,75)]; return np.ptp(hi[:,[0,2]],axis=0).sum()<np.ptp(lo[:,[0,2]],axis=0).sum()
def drake(V,c,cen):
    R=Rig(); C=curve(g3([(.55,3.5,-.35),(.36,2.35,.05),(.15,1.4,.28),(.05,.4,.38),(0,-.6,.42),(0,-1.4,.45),(0,-2.2,.46)])); T=R.chain('b',C,9); R.bone('head',[0,.48,2.35]); 
    for s,k in((-1,'l'),(1,'r')): R.bone('fin_%s0'%k,[s*.75,.10,1.0]); R.bone('fin_%s1'%k,[s*1.30,.14,.80],'fin_%s0'%k); R.bone('fin_%s2'%k,[s*1.85,-.08,.35],'fin_%s1'%k)
    pl=[i for i in range(4,31)]
    for i in pl: b=V[c==i]; R.bone('pl%d'%i,b[b[:,1]<np.percentile(b[:,1],20)].mean(0),'b%d'%round(float(along(cen[i][None],C)[0])*8))
    ix={n:i for i,n in enumerate(R.n)}; W=np.zeros((len(V),len(ix)),'f4')
    for i in range(c.max()+1):
        m=c==i; r=np.where(m)[0]
        if i==3: u=along(V[m],C); h=sst(2.05,2.45,V[m][:,2]); w=np.zeros((len(V),len(ix)),'f4'); spread(w,ix,m,'b',T,u); W[m]=w[m]*(1-h)[:,None]; W[r,ix['head']]+=h
        elif i in pl: W[m,ix['pl%d'%i]]=1
        elif i in(32,34):
            k='l' if cen[i][0]<0 else 'r'; x=np.clip((np.abs(V[m][:,0])-.75)/1.5,0,1); a,b=sst(.10,.45,x),sst(.50,.85,x); W[r,ix['fin_%s0'%k]]=1-a; W[r,ix['fin_%s1'%k]]=a*(1-b); W[r,ix['fin_%s2'%k]]=b
        else: W[m,ix['head']]=1
    return R,W
def coil(V,c,cen):
    n=64; t=np.linspace(0,1,n); a=2*np.pi*(t*.93-.10); r=2.0+.10*np.sin(a*3); z=.34+.34*np.sin(a*1.7+.4)+1.05*sst(.86,1.,t); k=sst(.90,1.,t); C=curve(g3(np.stack([np.sin(a)*r*(1-.42*k),np.cos(a)*r*(1-.10*k)-.55*k,z],1)),640); R=Rig(); T=R.chain('b',C,16); R.bone('head',C[1][-1]); ix={q:i for i,q in enumerate(R.n)}; W=np.zeros((len(V),len(ix)),'f4')
    for i in range(c.max()+1):
        m=c==i
        if i==3: spread(W,ix,m,'b',T,along(V[m],C))
        elif i<3 or np.linalg.norm(cen[i]-cen[0])<.75: W[m,ix['head']]=1      # skull, eyes, teeth
        else: spread(W,ix,m,'b',T,np.full(m.sum(),along(cen[i][None],C)[0]))    # a fin turns with its bit of back
    return R,W
def lantern(V,c,cen):
    R=Rig(); R.bone('basket',[0,1.10,0]); R.bone('mouth',[0,.72,.90],'basket'); roots=[i for i in range(66,c.max()+1)]; P={}
    for i in roots:
        d=A([cen[i][0],0,cen[i][2]]); d/=np.linalg.norm(d); x=V[c==i]; s=x@d; P[i]=(d,s.min(),np.ptp(s))
        q=x[np.abs(s-s.min())<.30].mean(0)
        for j,f in enumerate((.02,.28,.55,.82)): o=x[np.abs(s-s.min()-f*np.ptp(s))<.16*np.ptp(s)].mean(0); R.bone('r%d_%d'%(i,j),o,'basket' if j==0 else 'r%d_%d'%(i,j-1))
    ix={q:i for i,q in enumerate(R.n)}; W=np.zeros((len(V),len(ix)),'f4')
    for i in range(c.max()+1):
        m=c==i; r=np.where(m)[0]
        if i in roots:
            d,a,L=P[i]; x=np.clip((V[m]@d-a)/L,0,1); e=[1-sst(.10,.30,x),sst(.10,.30,x)*(1-sst(.38,.58,x)),sst(.38,.58,x)*(1-sst(.65,.85,x)),sst(.65,.85,x)]
            for j in range(4): W[r,ix['r%d_%d'%(i,j)]]=e[j]
        elif i==59: W[m,ix['mouth']]=1
        else: W[m,ix['basket']]=1
    return R,W
BEASTS=dict(ravel=ravel,drake=drake,coil=coil,lantern=lantern)
if __name__=='__main__':
    t=sys.argv[1]; out=os.path.join(os.environ.get('SALT_OUT','/tmp/salt'),t); os.makedirs(out,exist_ok=True)
    for n,f in BEASTS.items():
        src=f'{t}_p10_{n}'; M=load(src); c,_=comps(M); V=M['V']; cen={i:V[c==i].mean(0) for i in range(c.max()+1)}; R,W=f(V.astype(float),c,cen); s=W.sum(1); assert (np.abs(s-1)<.01).all(),(n,s.min(),s.max())
        N,T=tang.tangents(M); M['N2'],M['T']=N,T; G=GLB(); ix={q:i for i,q in enumerate(R.n)}
        for q,p,o in zip(R.n,R.p,R.o):
            kid=[ix[k] for k,pp in zip(R.n,R.p) if pp==q]; d=dict(name=q,translation=[float(x) for x in o-(R.o[ix[p]] if p else 0)]); 
            if kid: d['children']=kid
            G.j['nodes'].append(d)
        ibm=np.tile(np.eye(4),(len(ix),1,1)); ibm[:,3,:3]=-A(R.o); G.j['skins'].append(dict(joints=list(range(len(ix))),inverseBindMatrices=G.acc(ibm.astype('<f4').reshape(-1,16),5126,'MAT4')))
        o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); w/=w.sum(1,keepdims=True); top=[ix[q] for q,p in zip(R.n,R.p) if p is None]
        at=dict(POSITION=G.acc(V.astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(N,5126,'VEC3',34962),TANGENT=G.acc(T,5126,'VEC4',34962),TEXCOORD_0=G.acc(M['U'].astype('<f4'),5126,'VEC2',34962),JOINTS_0=G.acc(o.astype('<u2'),5123,'VEC4',34962),WEIGHTS_0=G.acc(w.astype('<f4'),5126,'VEC4',34962))
        G.j['nodes'].append(dict(name='Armature',children=top)); G.j['meshes'].append(dict(name=n,primitives=[dict(attributes=at,indices=G.acc(M['F'][:,::-1].astype('<u4').reshape(-1),5125,'SCALAR',34963))])); G.j['nodes'].append(dict(name=n,mesh=0,skin=0)); G.j['scenes'][0]['nodes']=[len(ix),len(ix)+1]
        G.save(f'{out}/beast_{n}.glb'); print(n,t,'tris',len(M['F']),'bones',len(ix))

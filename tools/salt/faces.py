"""faces that move, on the heads as they were carved. nothing is baked again: the same skin is cut along the lips, given
a mouth behind them, and pushed into six shapes the game mixes (scripts/salt/figure.gd).
faces.json holds where each head's lips and lids run, in head units: x to its left, y back, z up, skull about 1 across."""
import numpy as np, json, os
import tang
A=lambda v: np.asarray(v,float); sst=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); nz=lambda v: v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
C=A([[1,0,0],[0,0,1],[0,-1,0]]); FACES=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'faces.json')))
SHAPES=('jaw','smile','grit','up','down','worry','blink'); HINGE=A([0,.06,-.20]); OPEN=.30
class Frame:
    def __init__(s,k): d=FACES[k]; s.__dict__.update(d); s.c=A(d['c']); s.R=A(d['R']); s.lip=A(d['lip']); s.lid=[[A(e) for e in side] for side in d['lid']]; s.x0,s.x1=s.mx
    def q(s,g): return ((g@C-s.c)@s.R)/s.S
    def d(s,v): return ((v*s.S)@s.R.T)@C.T      # a push in head units -> game metres
    def line(s,x): return np.interp(x,s.lip[:,0],s.lip[:,1])
def cut(M,c,f):
    """split the skin along the closed lips, so the lower one can leave the upper"""
    V,F=M['V'],M['F']; Q=f.q(V); h=Q[:,2]-f.line(Q[:,0]); pad=.012; front=(c==0)&(Q[:,1]<-.45); add=dict(V=[],N=[],U=[],side=[]); nv=len(V); made={}; side=np.zeros(nv,int); side[front]=np.where(h[front]>=0,1,-1)
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k in made: return made[k]
        t=h[a]/(h[a]-h[b]); q=Q[a]*(1-t)+Q[b]*t
        if not (f.x0+pad<q[0]<f.x1-pad): made[k]=None; return None
        o=nv+len(add['V']); 
        for sd in(1,-1):
            add['V'].append(V[a]*(1-t)+V[b]*t); add['N'].append(nz(M['N'][a]*(1-t)+M['N'][b]*t)); add['U'].append(M['U'][a]*(1-t)+M['U'][b]*t); add['side'].append(sd)
        made[k]=(o,o+1); return made[k]
    out=[]
    for t in F:
        if not front[t].all() or (h[t]>=0).all() or (h[t]<0).all(): out.append(t); continue
        P=[]                       # walk round it, dropping the new points in
        for i in range(3):
            a,b=t[i],t[(i+1)%3]; P.append((a,None))
            if (h[a]>=0)!=(h[b]>=0):
                m=mid(a,b)
                if m: P.append((None,m))
        if len(P)==3: out.append(t); continue
        if len(P)==4:              # the lips end inside this one: it stays whole, joined at the corner
            i=[p[1] is not None for p in P].index(True); P=P[i:]+P[:i]; m=P[0][1]; r=[p[0] for p in P[1:]]; g=lambda v: m[0] if h[v]>=0 else m[1]
            for a,b in((r[0],r[1]),(r[1],r[2])): s_=h[a]+h[b]>=0; out.append([m[0] if s_ else m[1],a,b])
            continue
        for up in(1,0):
            R=[(p[0] if p[0] is not None else p[1][0 if up else 1]) for p in P if p[1] is not None or (h[p[0]]>=0)==bool(up)]
            for i in range(1,len(R)-1): out.append([R[0],R[i],R[i+1]])
    n=len(add['V']); M['V']=np.concatenate([V,A(add['V']).reshape(-1,3).astype('f4')]); M['N']=np.concatenate([M['N'],A(add['N']).reshape(-1,3).astype('f4')]); M['U']=np.concatenate([M['U'],A(add['U']).reshape(-1,2).astype('f4')]); M['F']=np.array(out,M['F'].dtype)
    return np.concatenate([c,np.zeros(n,c.dtype)]),np.concatenate([side,A(add['side']).astype(int)]),n
def swatches(M):
    """two empty corners of the head's own picture, one to paint tooth white and one mouth dark. -> uv of each"""
    r=256; free=tang.raster(M,r)[0]<0; k=3; pad=np.pad(free,k); ok=np.ones((r,r),bool)
    for i in range(2*k+1):
        for j in range(2*k+1): ok&=pad[i:i+r,j:j+r]
    ok[:k+1]=ok[-k-1:]=False; ok[:,:k+1]=ok[:,-k-1:]=False; y,x=np.nonzero(ok); assert len(y),'no room in this picture'
    far=(np.abs(y-y[0])>2*k)|(np.abs(x-x[0])>2*k); i=np.nonzero(far)[0]; assert len(i),'room for one only'; return [((x[j]+.5)/r,(y[j]+.5)/r) for j in(0,i[0])]
def dab(im,uv,c):
    s=im.size[0]; k=max(2,round(s/256*2.6)); x,y=int(uv[0]*s),int(uv[1]*s); im.paste(tuple(c),(x-k,y-k,x+k+1,y+k+1))
TOOTH,DARK=(232,220,198),(44,15,18)
def mouth(M,c,side,f,white,dark):
    """what is behind the lips: a dark bag from one lip to the other, and a row of teeth. shut away until the jaw drops"""
    Q=f.q(M['V']); xs=np.linspace(f.x0+.004,f.x1-.004,19); skin=np.where((c==0)&(Q[:,1]<-.45))[0]
    lipy=lambda x: Q[skin][np.argsort(np.abs(Q[skin][:,0]-x)+3*np.abs(Q[skin][:,2]-f.line(x)))[:4]][:,1].min(); y=A([lipy(x) for x in xs]); y=np.convolve(np.pad(y,2,'edge'),np.ones(5)/5,'valid'); z=f.line(xs); e=np.clip(np.minimum(xs-xs[0],xs[-1]-xs)/.10,0,1)**.6
    V,U,F,S,K=[],[],[],[],[]
    def sheet(rows,uv,sides,kind,span=1.):
        o=len(V); n=len(xs)
        for (Y,Z),sd in zip(rows,sides):
            for i in range(n): V.append(((xs[i]-xs.mean())*span+xs.mean(),Y[i],Z[i])); U.append(uv); S.append(sd); K.append(kind)
        for r in range(len(rows)-1):
            for i in range(n-1): a=o+r*n+i; F.extend([(a,a+n,a+1),(a+1,a+n,a+n+1)])
    sheet([(y+.010,z+.002),(y+.050+.05*e,z+.030*e),(y+.10+.24*e,z+.004),(y+.050+.05*e,z-.030*e),(y+.010,z-.002)],dark,[2,2,3,4,4],0)
    t=np.clip(np.minimum(xs-xs[0],xs[-1]-xs)/.05,0,1); sheet([(y+.040,z+.030),(y+.034,z-.004),(y+.034,z-.004-.050*t*(1+.10*np.cos(np.arange(len(xs))*np.pi)))],white,[2,2,2],1,.80)
    V=A(V); F=np.array(F); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V)
    for i in range(3): np.add.at(N,F[:,i],fn)
    N=nz(N)
    for k in(0,1):
        m=A(K)==k
        if N[m][:,1].mean()>0: N[m]*=-1; g=m[F[:,0]]; F[g]=F[g][:,::-1]
    G=(V*f.S)@f.R.T+f.c; o=len(M['V']); M['V']=np.concatenate([M['V'],(G@C.T).astype('f4')]); M['N']=np.concatenate([M['N'],((N@f.R.T)@C.T).astype('f4')]); M['U']=np.concatenate([M['U'],A(U).astype('f4')])
    return F+o,np.array(S),len(V)
def push(Q,side,kind,f):
    """how far each point goes for each shape, in head units. side: 1 upper lip, -1 lower, 2.. the parts of the mouth. kind: face eye brow hair"""
    n=len(Q); x,y,z=Q.T; D={k:np.zeros((n,3)) for k in SHAPES}; face=kind=='face'; brow=kind=='brow'; hair=kind=='hair'; xm=(f.x0+f.x1)/2; hw=(f.x1-f.x0)/2; h=z-f.line(x); out=np.maximum(np.abs(x-xm)-hw,0); skin=face|hair
    # the jaw: everything under the lips turns about the hinge by the ear; past the corners the cheek stretches between
    wide=.004+out*1.25; w=sst(wide,-wide,h); w=np.where(side==1,0.,np.where(side==-1,1.,w)); w=np.where(out>0,sst(wide,-wide,h),w); w=np.select([side==2,side==3,side==4],[0.,.45,1.],w); w=w*sst(.30,-.22,y+.25*np.clip(z+.55,0,1)); a=OPEN*w; r=Q-HINGE; co,si=np.cos(a)-1,np.sin(a); D['jaw'][:,2]=r[:,2]*co+r[:,1]*si
    D['jaw'][:,1]=r[:,1]*co-r[:,2]*si; near=np.exp(-((np.abs(x-xm)-hw)/.10)**2-(h/.16)**2)*(y<-.35); D['jaw'][:,0]-=np.sign(x-xm)*.040*near; D['jaw'][:,2]+=.020*np.exp(-((x-xm)/.16)**2-((h-.03)/.05)**2)*(side!=-1)*(side!=4)*(h>-.01)*(y<-.45)
    cx=np.minimum(np.abs(x-f.x0),np.abs(x-f.x1)); s_=np.sign(x-xm); cn=np.exp(-(cx/.135)**2-(h/.150)**2)*(y<-.25); ck=np.exp(-((np.abs(x)-.40)/.15)**2-((z+.36)/.13)**2)*(y<-.20)
    D['smile']+=np.stack([s_*(.055*cn+.012*ck),.045*cn-.030*ck,.085*cn+.040*ck],1); D['smile'][:,2]-=.012*np.exp(-((x-xm)/.12)**2-(h/.07)**2)*(y<-.4)
    D['grit']+=np.stack([s_*.060*cn,.030*cn,-.060*cn],1); lip_=np.exp(-((np.abs(x-xm))/(hw*.80))**4)*(y<-.45); D['grit'][:,2]+=.052*lip_*np.exp(-(h/.055)**2)*np.where(np.isin(side,(1,)),1.,0.)*(h>=-.01)-.055*lip_*np.exp(-(h/.060)**2)*np.isin(side,(-1,4))+.030*np.exp(-((np.abs(x)-f.nw*1.4)/.07)**2-((z-f.nz)/.08)**2)*(y<-.7)*(side!=-1)
    top=max(e[0][:,1].max() for e in f.lid); bw=sst(top+.015,top+.085,z)*np.exp(-((np.clip(z-.18,0,1))/.17)**2)*(y<-.20)*sst(.80,.55,np.abs(x))
    inner=np.exp(-((np.abs(x)-.10)/.13)**2); outer=np.exp(-((np.abs(x)-.42)/.16)**2); m_=np.sign(x)
    D['up'][:,2]+=.085*bw*(.55+.45*np.exp(-((np.abs(x)-.30)/.2)**2)); D['down'][:,2]+=(-.075*inner-.018*np.exp(-((np.abs(x)-.27)/.12)**2)+.022*outer)*bw; D['down'][:,0]-=m_*.026*inner*bw; D['down'][:,1]-=.012*inner*bw; D['worry'][:,2]+=(.080*inner-.036*outer)*bw; D['worry'][:,0]-=m_*.014*inner*bw
    for k in D: D[k]*=(skin|brow)[:,None]
    for k in('up','down','worry'): D[k]*=(face|brow)[:,None]
    # the lids meet a third of the way up from the lower one, and ride over the ball as they go
    bx=f.ex-f.ballx; yb=f.bally+f.ballr; r_=f.ballr+.016
    for i,sg in enumerate((-1,1)):
        U,L=f.lid[i]; X=x*sg; m=face&(X>U[0,0]-.03)&(X<U[-1,0]+.03)&(y<-.30)&(np.abs(z-f.ez)<.32); u=np.interp(X,U[:,0],U[:,1]); l=np.interp(X,L[:,0],L[:,1]); u,l=np.maximum(u,l),np.minimum(u,l); meet=l+.30*(u-l); mid=(u+l)/2; gap=u-l
        up=m&(z>=mid); lo=m&(z<mid); dz=np.zeros(n); dz[up]=(-(u-meet)*sst(.15,.02,z-u))[up]; dz[lo]=((meet-l)*sst(.10,.01,l-z))[lo]; nzv=z+dz; b=r_**2-(X-bx)**2-(nzv-f.ez)**2; yf=yb-np.sqrt(np.maximum(b,0)); need=m&(b>0)&(np.abs(dz)>1e-4)&(y<yb-.6*f.ballr); dy=np.where(need,np.minimum(0,yf-y),0)*np.clip(np.abs(dz)/np.maximum(gap*.35,1e-3),0,1); D['blink'][:,2]+=dz; D['blink'][:,1]+=dy
    return D
def normals(V,F,weld):
    fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros((weld.max()+1,3))
    for i in range(3): np.add.at(N,weld[F[:,i]],fn)
    return nz(N)[weld]
def live(H,c,k):
    """-> parts of the head that move (vertex flags), and the pushes on them in game metres with the turned normals"""
    f=Frame(k); sw=swatches(H); c,side,_=cut(H,c,f); F2,S2,nb=mouth(H,c,side,f,*sw); o=H['F']; n0=len(H['V'])-nb
    e=np.cross(H['V'][o[:,1]]-H['V'][o[:,0]],H['V'][o[:,2]]-H['V'][o[:,0]]); out=np.sign(np.median((e*H['N'][o[:,0]]).sum(1))); a=np.cross(H['V'][F2[:,1]]-H['V'][F2[:,0]],H['V'][F2[:,2]]-H['V'][F2[:,0]]); bad=(a*H['N'][F2[:,0]]).sum(1)*out<0; F2[bad]=F2[bad][:,::-1]; H['F']=np.concatenate([o,F2.astype(o.dtype)])
    c=np.concatenate([c,np.full(nb,c.max()+1)]); side=np.concatenate([side,S2]); Q=f.q(H['V'].astype(float)); kind=np.full(len(Q),'none',dtype='<U4'); kind[c==0]='face'; kind[n0:]='face'
    for i in range(1,c.max()):
        m=c==i; q=Q[m].mean(0); e_=np.ptp(Q[m],axis=0)
        if q[1]<-.60 and .03<q[2]<.30 and e_[2]<.22 and e_[0]<.62 and abs(q[0])<.50: kind[m]='brow'
        elif q[1]<-.35 and q[2]<-.42 and not (abs(abs(q[0])-f.ex)<.1 and abs(q[2]-f.ez)<.1): kind[m]='hair'
    D=push(Q,side,kind,f); P=np.round(H['V']*20000).astype(np.int64); key=np.column_stack([P,np.where(np.isin(side,(1,-1))&(c==0),side,0)*(np.abs(Q[:,2]-f.line(Q[:,0]))<1e-3),c]); _,weld=np.unique(key,axis=0,return_inverse=True); weld=weld.ravel(); n=normals(H['V'].astype(float),H['F'],weld); T={}
    for s in SHAPES:
        d=f.d(D[s]); d*=sst(.00006,.00022,np.linalg.norm(d,axis=1))[:,None]; v=H['V']+d;      # nothing under a fifth of a millimetre
        n2=normals(v,H['F'],weld); mv=np.linalg.norm(d,axis=1)>1e-6; near=np.zeros(len(v),bool); near[H['F'][mv[H['F']].any(1)].ravel()]=True; dn=np.where(near[:,None],n2-n,0)*out; T[s]=(d.astype('f4'),(nz(H['N']+dn)-H['N']).astype('f4'))
    mov=np.zeros(len(Q),bool)
    for s in SHAPES: mov|=np.linalg.norm(T[s][0],axis=1)>1e-6
    tri=mov[H['F']].any(1); tri[-len(F2):]=True; return tri,T,sw

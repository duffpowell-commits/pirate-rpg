"""what lives under the salt: Brine Ravel, the Chalkback Drake, the Hingewake Coil, the Wicker Beacon.  python3 p10.py <who> <res>
they swim toward -y, about as big as the plain shapes they replace. waterline is z=0"""
from p6 import *
from p7 import leafP
PALE=('d9d2c2','8f98a0'); WET=('5f7280','2f3d4c'); GUM='7c3a3c'
def frames(C,t):
    T=nz(C.derivative()(t)); up=np.tile(A([0,0,1.]),(len(T),1)); sd=nz(np.cross(T,up)); return T,sd,np.cross(sd,T)
def braid(name,pts,rad,col,strands=3,turns=5,seg=9,sub=30,fat=.62,seed=0,extra=None):
    """rope the size of a tree: strands wound round a path"""
    C=CubicSpline(np.linspace(0,1,len(pts)),A(pts,float),bc_type='natural'); R=pc(np.linspace(0,1,len(rad)),rad); t=np.linspace(0,1,sub); T,sd,u=frames(C,t); P=[]
    for k in range(strands):
        a=2*np.pi*(k/strands+turns*t); r=R(t); c=C(t)+(sd*np.cos(a)[:,None]+u*np.sin(a)[:,None])*(r*.50)[:,None]
        P.append(tubeP('%s%d'%(name,k),[tuple(q) for q in c],list(r*fat),paint(*col,.8,extra=lambda c,cl,k=k: (lambda v: mix(mix(v if extra is None else extra(c,v),H(col[1])*.62,sst(.30,.12,(c.S[:,0]*7+c.S[:,1]*46)%1)*.55),H(ETCH),sst(.62,.74,fbm(c.P,2.2,3,seed+k))*.30))(cl)),seg,1,disp=lambda a,t: -.020*np.exp(-(((a*7+t*46)%1-.5)/.16)**2)))
    return P
def eye(name,c,r,col='f0b24a',look=(0,-1,0)):
    c=A(c,float); L=u_(look); return Part(name,lambda p: ell(p,c,(r,r,r)),c-r*1.2,c+r*1.2,r*.16,paint(col,'8a4a1c',nz_=.03,extra=lambda k,cl: (lambda d: mix(mix(cl,H('fbe9b8'),sst(.55,.30,d)*.6),H('16101a'),((np.abs((k.P-c)@A([1,0,0]))<r*.20)&(d<.80))*1.))(np.linalg.norm(nz(k.P-c)-L,axis=1))),130)
def ravel():
    """a long pale thing under the wake, like wet rope with teeth"""
    st6(0.); P=[]; P+=braid('bd',[(.25,4.4,-.9),(.45,3.6,.10),(.1,2.8,.62),(-.45,1.9,-.25),(-.30,1.1,-.45),(.30,.3,.50),(.45,-.5,.95),(.12,-1.3,.60),(0,-2.0,.62)],[.10,.26,.40,.46,.50,.56,.58,.52,.40],PALE,turns=4.2,sub=54)
    h=A([0,-2.55,.78]); R=rx(-.10); q_=lambda p: (p-h)@R
    def head(p):
        q=q_(p); s=ell(q,(0,.16,.08),(.50,.62,.36)); s=su(s,ell(q,(0,-.50,.05),(.34,.62,.20)),.16); s=su(s,ell(np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],1),(.30,.02,.28),(.17,.22,.13)),.08); return ss(s,ell(q,(0,-.62,-.20),(.30,.80,.17)),.05)
    def jaw(p): q=q_(p); s=ell(q,(0,-.30,-.40),(.31,.76,.15)); s=su(s,ell(q,(0,.26,-.18),(.36,.34,.26)),.12); return ss(s,ell(q,(0,-.45,-.24),(.23,.66,.13)),.04)
    skin=lambda c,cl: (lambda q: mix(mix(mix(cl,H(WET[0]),sst(.10,.42,q[:,2]+.25*(fbm(c.P,3,3,2)-.5))*.75),H(ETCH),(np.abs(np.sin(q[:,1]*22+3*fbm(c.P,2,2,4)))<.12)*(q[:,2]>.05)*.55),H(GUM),sst(.10,.02,np.abs(q[:,2]+.17))*(q[:,1]<.1)*(np.abs(q[:,0])<.30)*.85))(q_(c.P))
    P.append(Part('hd',head,h-A([.75,1.5,.6]),h+A([.75,1.0,.7]),.022,paint(*PALE,.7,extra=skin),2200,disp=lambda p: -.012*sst(.5,.8,fbm(p,6,3,1)))); P.append(Part('jw',jaw,h-A([.6,1.3,.8]),h+A([.6,.8,.3]),.022,paint(*PALE,.7,extra=lambda c,cl: (lambda q: mix(cl,H(GUM),sst(-.34,-.28,q[:,2])*(q[:,1]<.1)*.9))(q_(c.P))),1100)); P.append(Part('thr',lambda p: ell(q_(p),(0,-.05,-.20),(.27,.36,.14)),h-.6,h+.6,.03,paint('2a1420','160a14'),160))
    rg=np.random.default_rng(2)
    for m in(-1,1):
        for i in range(11): y=-1.02+.115*i; w=.30*np.sqrt(max(.03,1-((y+.30)/.82)**2)); l=(.27 if i in(1,2,5) else .17)*rg.uniform(.85,1.15); a=h+R@A([m*w*.92,y,-.07]); P.append(tubeP('tu%d%d'%(m>0,i),[a,a+R@A([m*.02,-.03,-l*.6]),a+R@A([-m*.02,.03,-l])],[.030,.020,.002],paint('efe7d4','b7a78c'),6,1)); b=h+R@A([m*w*.80,y+.05,-.33]); P.append(tubeP('tl%d%d'%(m>0,i),[b,b+R@A([m*.03,-.02,l*.55]),b+R@A([m*.0,.03,l*.9])],[.026,.018,.002],paint('efe7d4','b7a78c'),6,1))
        P.append(eye('ey%d'%(m>0),h+R@A([m*.34,-.10,.30]),.115,look=(m*.65,-.70,.30)))
    for i in range(16):      # where the rope frays: a mane of loose ends
        a=-1.45+2.9*(i/15); L=rg.uniform(.8,1.5); o=h+A([.42*np.sin(a),.45+.10*rg.random(),.22+.24*np.cos(a)]); d=A([np.sin(a)*.75,.9,np.cos(a)*.45]); P.append(tubeP('mn%d'%i,[o,o+d*L*.35+A([0,0,.12]),o+d*L*.72+A([rg.uniform(-.1,.1),0,-.02]),o+d*L+A([rg.uniform(-.15,.15),0,-.30])],[.062,.050,.034,.005],paint(*(PALE if i%3 else ('a9b0ac','6c7a84')),extra=lambda c,cl: cl*(.78+.36*(np.sin(c.S[:,1]*60+c.S[:,0]*6.28)>0))[:,None]),6,3))
    return P
def drake():
    """a ridge-backed swimmer: chalky plates, so close shots skip off"""
    st6(0.); P=[]; sp=CubicSpline([0,.35,.7,1.],[(.55,3.5,-.35),(.15,1.4,.28),(0,-.6,.42),(0,-2.2,.46)]); W=pc([0,.12,.4,.7,.9,1.],[.05,.26,.92,1.10,.80,.52]); Ht=pc([0,.12,.4,.7,.9,1.],[.05,.22,.62,.70,.50,.36])
    def bodyf(s,t): c=sp(t); a=2*np.pi*s; w,hh=W(t),Ht(t); x=np.sin(a); z=np.cos(a); return np.stack([c[:,0]+x*w*(1-.12*z),c[:,1],c[:,2]+np.where(z>0,z*hh,z*hh*.8)],1)
    b=SP('bdy',bodyf,40,54,paint(*WET,.75,extra=lambda c,cl: (lambda a,g: mix(mix(cl*(.75+.45*g)[:,None],H('b9b6a6'),sst(.15,-.55,np.cos(a))*.85),H('24303c'),sst(.10,.03,np.minimum((c.S[:,0]*26+np.floor(c.S[:,1]*30)*.5)%1,(c.S[:,1]*30)%1))*(np.cos(a)>-.2)*.7))(2*np.pi*c.S[:,0],fbm(c.P,2.5,3,3))),closed=True,disp=lambda s,t: .020*np.sin((s*26+np.floor(t*30)*.5)%1*np.pi)*np.sin((t*30)%1*np.pi)); q,N=b.PN(A([0.]),A([.6]),1.); b.flip=-1 if N[0,2]<0 else 1; P.append(b)
    rg=np.random.default_rng(4); chalk=lambda c,cl: mix(mix(cl,H('8c8a86'),sst(.55,.70,fbm(c.P*A([1,1,.3]),5,3,7))*.6),H(ETCH),(np.abs(((c.S[:,1]*5)%1)-.5)<.05)*.45)
    for i,t in enumerate(np.linspace(.10,.93,13)):
        c=sp(t); w,hh=float(W(t)),float(Ht(t)); s=.42+.72*np.sin(np.pi*min(1,t*.95+.06)); P.append(leafP('rd%d'%i,[(c[0],c[1]-.08,c[2]+hh*.80),(c[0]+.03*(-1)**i,c[1]+.02,c[2]+hh+s*.50),(c[0]+.05*(-1)**i,c[1]+.22,c[2]+hh+s*.98)],.21+.17*s,paint('e2dccb','a59c8c',extra=chalk),up=(.86,.50*(-1)**i,0),nt=5,ns=3,cup=0.,prof=((0,1.),(.35,1.05),(.75,.62),(1,.06)),thick=.05))
        if i%2==0:
            for m in(-1,1): P.append(leafP('rs%d%d'%(i,m>0),[(c[0]+m*w*.52,c[1]-.06,c[2]+hh*.62),(c[0]+m*(w*.62+.10*s),c[1]+.05,c[2]+hh*.80+s*.30),(c[0]+m*(w*.66+.20*s),c[1]+.20,c[2]+hh*.80+s*.55)],.15+.12*s,paint('d8d2c0','9a9184',extra=chalk),up=(m*1.,0,-.4),nt=4,ns=2,cup=0.,prof=((0,1.),(.4,1.),(1,.08)),thick=.045))
    h=A([0,-2.75,.50]); f=lambda p: (lambda q: ss(su(su(ell(q,(0,.15,.02),(.56,.66,.40)),ell(q,(0,-.50,-.06),(.34,.52,.24)),.16),ell(np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],1),(.30,-.02,.26),(.20,.30,.12)),.08),ell(q,(0,-.78,-.20),(.60,.55,.035)),.03))(p-h); P.append(Part('hd',f,h-A([.9,1.3,.6]),h+A([.9,1.0,.7]),.026,paint(*WET,.75,extra=lambda c,cl: (lambda q: mix(mix(cl,H('cfcabb'),sst(.10,.28,q[:,2])*.8),H('1c1420'),sst(.06,.02,np.abs(q[:,2]+.20))*(q[:,1]<-.35)*.9))(c.P-h)),1700))
    for m in(-1,1): P.append(eye('ey%d'%(m>0),h+A([m*.42,-.22,.14]),.10,look=(m*.8,-.55,.2))); P.append(tubeP('hn%d'%(m>0),[h+A([m*.30,.10,.30]),h+A([m*.48,.38,.58]),h+A([m*.52,.75,.70])],[.10,.075,.006],bone_(),8,4)); P.append(leafP('fl%d'%(m>0),[(m*.75,-1.0,.10),(m*1.35,-.80,.16),(m*1.95,-.30,-.12),(m*2.15,.10,-.35)],.40,cloth(*WET),up=(0,0,1),nt=8,ns=4,cup=.2,prof=((0,.7),(.4,1.),(1,.2)),thick=.05))
    P.append(tubeP('bk',[h+A([0,-.86,.10]),h+A([0,-1.08,.02]),h+A([0,-1.14,-.20])],[.15,.11,.01],bone_(),8,3)); return P
def bone_(n=22,w=.10): return paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.sin(c.S[:,1]*n))<w)*.75))
def coil_():
    """a long eel. one side of it has turned to bone"""
    st6(0.); n=64; t=np.linspace(0,1,n); a=2*np.pi*(t*.93-.10); r=2.0+.10*np.sin(a*3); z=.34+.34*np.sin(a*1.7+.4)+1.05*sst(.86,1.,t); k=sst(.90,1.,t); pts=np.stack([np.sin(a)*r*(1-.42*k),np.cos(a)*r*(1-.10*k)-.55*k,z],1); rad=np.interp(t,[0,.12,.55,.9,1.],[.05,.32,.58,.52,.40]); C=CubicSpline(t,pts,bc_type='natural')
    def f(s,u): c=C(u); T,sd,up=frames(C,u); th=2*np.pi*s; R=np.interp(u,t,rad); return c+(sd*np.cos(th)[:,None]*1.0+up*np.sin(th)[:,None]*1.08)*R[:,None]
    out=lambda c: sst(.05,.35,np.cos(2*np.pi*(c.S[:,0]-.0)))
    b=SP('eel',f,26,150,paint('5b6f58','2b3a36',.6,extra=lambda c,cl: (lambda o,g: mix(mix(cl*(.7+.5*g)[:,None],H('a7a866'),sst(.55,.75,fbm(c.P,3.2,3,5))*(1-o)*.5),mix(np.tile(H(BONE[0]),(c.n,1)),H(ETCH),(np.minimum((c.S[:,1]*34)%1,1-(c.S[:,1]*34)%1)<.07)*.8),o))(out(c),fbm(c.P,5,3,2))),closed=True,disp=lambda s,u: .045*sst(.05,.35,np.cos(2*np.pi*s))*np.sin(((u*34)%1)*np.pi)**.6,dens=1.); q,N=b.PN(A([.25]),A([.4]),1.); b.flip=-1 if N[0,2]<0 else 1; P=[b]
    e=pts[-1]; d=A([-.10,-1,-.05]); d=u_(d); h=e+d*.35; R=aim(h,h+d,(0,0,1)); W=lambda x,y,zz: h+R@A([x,y,zz]); Q=lambda p: (p-h)@R
    P.append(Part('hd',lambda p: (lambda q: ss(su(ell(q,(0,0,-.05),(.44,.38,.62)),ell(q,(0,-.02,.50),(.27,.20,.50)),.14),ell(q,(0,-.13,.66),(.40,.045,.55)),.03))(Q(p)),h-1.2,h+1.2,.026,paint('5b6f58','2b3a36',.6,extra=lambda c,cl: (lambda q: mix(mix(cl,H(BONE[0]),sst(.02,.12,q[:,0]+.06*np.sin(q[:,2]*14))*.95),H('1c1018'),sst(.07,.03,np.abs(q[:,1]+.13))*(q[:,2]>.10)*.9))(Q(c.P))),1700))
    for m in(-1,1):
        P.append(eye('ey%d'%(m>0),W(m*.27,.20,.20),.095,'d6e27a' if m<0 else 'f0b24a',look=R@u_(A([m*.7,.35,.6]))))
        for i in range(6): zz=.36+.12*i; w=.25*np.sqrt(max(.04,1-((zz-.45)/.60)**2)); P.append(tubeP('th%d%d'%(m>0,i),[W(m*w,-.10,zz),W(m*w*1.02,-.24-.03*(i%2),zz+.03),W(m*w*.95,-.31-.05*(i%2),zz-.01)],[.024,.015,.002],paint('efe7d4','b7a78c'),6,1))
    for i in range(12): u=.12+.76*i/11; c=C(u); T,sd,up=frames(C,A([u])); q=c+up[0]*np.interp(u,t,rad)*.98; P.append(leafP('fn%d'%i,[q-T[0]*.12,q+up[0]*.26-T[0]*.10,q+up[0]*.40-T[0]*.34],.17,cloth('7d8a5a','4a5a44'),up=sd[0],nt=4,ns=2,cup=0.,prof=((0,1.),(.5,.8),(1,.1)),thick=.025))
    return P
coil=coil_
def lantern():
    """the Wicker Beacon: a floating wicker head that lures ships. its light is seen through the weave"""
    st6(0.); P=[]; c=A([0,0,1.10]); rr=A([1.06,1.02,1.22]); wk=lambda s=0: paint(*HEMP,.95,extra=lambda k,cl: cl*(.70+.45*(np.sin(k.S[:,1]*150+k.S[:,0]*6.28+s)>0))[:,None]); hole=lambda a,zz: ((((np.abs(a)-.46)/.27)**2+((zz-.26)/.20)**2)<1)|((((a)/.52)**2+((zz+.34)/.15)**2)<1)
    pt=lambda a,zz,k=1.: c+A([np.sin(a)*np.sqrt(max(0.,1-zz*zz))*rr[0]*k,-np.cos(a)*np.sqrt(max(0.,1-zz*zz))*rr[1]*k,zz*rr[2]*k])
    for i in range(24):      # uprights, broken where the face is
        a=-np.pi+2*np.pi*(i+.5)/24; run=[]; j=0
        for zz in list(np.linspace(-.93,.97,26))+[None]:
            if zz is not None and not hole(a,zz): run.append(tuple(pt(a+.02*np.sin(zz*9+i),zz,1.+.018*(-1)**(int((zz+1)*7)+i))))
            else:
                if len(run)>2: P.append(tubeP('up%d_%d'%(i,j),run,[.036]*len(run),wk(i),5,1)); j+=1
                run=[]
    for i,zz in enumerate(np.linspace(-.80,.90,15)):      # weavers, over and under
        run=[]; j=0; A_=np.linspace(-np.pi,np.pi,61)
        for a in list(A_)+[None]:
            if a is not None and not hole(a,zz): run.append(tuple(pt(a,zz,1.+.030*np.sin(a*12+i*np.pi))))
            else:
                if len(run)>2: P.append(tubeP('wv%d_%d'%(i,j),run,[.040]*len(run),wk(i*2),5,1)); j+=1
                run=[]
    for m in(-1,1): P.append(tubeP('br%d'%(m>0),[tuple(pt(m*.46+.29*np.sin(b),.26+.22*np.cos(b),1.03)) for b in np.linspace(0,2*np.pi,15)],[.055]*15,wk(3),6,1))
    P.append(tubeP('mo',[tuple(pt(.55*np.sin(b),-.34+.17*np.cos(b)*(1+.25*np.cos(3*b)),1.03)) for b in np.linspace(0,2*np.pi,21)],[.055]*21,wk(5),6,1))
    P.append(Part('glw',lambda p: ell(p,c+A([0,.02,-.05]),(.80,.78,.95)),c-1.1,c+1.1,.05,paint('ffd98a','f0a040',nz_=.02,ao=.0,extra=lambda k,cl: mix(cl,H('fff3cf'),sst(.35,.75,fbm(k.P,2.2,3,3))*.9)),420))
    for i in range(6): a=2*np.pi*i/6+.3; q=c+A([np.sin(a)*.22,-np.cos(a)*.22,1.18]); P.append(tubeP('tp%d'%i,[q,q+A([np.sin(a)*.10,-np.cos(a)*.10,.32]),q+A([np.sin(a)*.42,-np.cos(a)*.42,.52+.1*(i%2)])],[.045,.036,.006],wk(i),5,3))
    rg=np.random.default_rng(6)
    for i in range(11):      # roots trailing in the water
        a=2*np.pi*i/11+.15; L=rg.uniform(1.0,1.5); o=c+A([np.sin(a)*.72,-np.cos(a)*.72,-.86]); d=A([np.sin(a),-np.cos(a),0]); sd=A([np.cos(a),np.sin(a),0])*rg.uniform(-.4,.4); P.append(braid('rt%d'%i,[tuple(o),tuple(o+d*L*.45+A([0,0,.10])),tuple(o+d*L*.85+sd*.5+A([0,0,-.12])),tuple(o+d*L*1.25+sd+A([0,0,-.62]))],[.13,.12,.09,.03],(HEMP[1],'3e3228'),2,2.0,6,10)[0])
    return P
if __name__=='__main__':
    import mk; w=sys.argv[1]; r=int(sys.argv[2]); bake2('p10_'+w,globals()[w](),r,ao=.14,rays=40)

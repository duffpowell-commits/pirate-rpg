"""places for the mix: a deck in the storm, and a harbour"""
from p6 import *
import p3
HW=p3.HW; TB=('7d6352','6c5548','8a7060','5e4a42')
def bone_rib(name,pts,rad,seg=10,rings=(.50,.58),z=.54): return tubeP(name,pts,rad,paint(*BONE,extra=lambda c,cl: mix(mix(cl,H(ETCH),((np.min([np.abs(c.S[:,1]-r) for r in rings],0)<.006)|(np.abs(c.S[:,1]-z-.018*np.sin(c.S[:,0]*2*np.pi*6))<.005))*.85),H('8a7a68'),sst(.12,.0,c.S[:,1])*.6)),seg,5)
def deck6(): st6(.0); return [planks('dk',-2.6,2.6,-3.6,5.2,.27,TB,seed=7,gap=.055,ns=24,nt=30,nail='241c20',relief=.014,hw=HW,wear=lambda c,cl: mix(mix(cl,H('4a5a6a'),sst(.56,.66,fbm(c.P,1.5,3,4))*.45),H('dfe7ec'),sst(.50,.66,.62*fbm(c.P,1.7,3,9)+.38*fbm(c.P,7,2,3)+.20*sst(.75,1.,np.abs(c.P[:,0])/HW(c.P[:,1])))*.9))]
def rails6():
    st6(.85); P=[]; ys=[-3.4,-1.5,.2,1.8,3.2,4.4,5.15]
    for s in(-1,1):
        for i in range(6): a,b=(s*HW(ys[i]),ys[i]),(s*HW(ys[i+1]),ys[i+1]); P.append(railP(a[0],a[1],b[0],b[1],.86+.05*i,OAK,(('5c4840','4a3a36')[i%2],),name='rl%d%d'%(s>0,i),n=2,top=BONE[0],cap=.095,wob=.012,seed=i,w=.06))
        st6(0.)
        for i,y in enumerate((-2.9,-1.7,-.5,.7,1.9,3.0)): x=HW(y)+.06; P.append(bone_rib('rb%d%d'%(s>0,i),[(s*(x+.04),y,-.35),(s*(x+.18),y,.35),(s*(x+.24),y+.02,1.05),(s*(x+.10),y+.05,1.66),(s*(x-.22),y+.10,2.02)],[.105,.118,.098,.064,.003]))
        P.append(ropeP('rr%d'%(s>0),[(s*(HW(y)+.29),y,1.36-.07*(k%2)) for k,y in enumerate((-2.9,-2.3,-1.7,-1.1,-.5,.1,.7,1.3,1.9,2.45,3.0))],.022,HEMP,7,5)); st6(.85)
    P+=spar('spr',(0,4.6,.95),(0,10.5,3.9),.17,.07,paint(*OAK,st=(1,.2,1)),((.12,.1),(.35,.08),(.6,.08)),paint(*BONE),12); return P
def props6():
    st6(.0); P=[]; P+=spar('mast',(-1.45,2.3,0),(-1.62,2.2,7.),.20,.13,paint(*OAK,st=(1,1,.14)),((.055,.12),(.20,.07),(.33,.07)),paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.sin(c.P[:,2]*60))<.10)*.8)),14); P.append(tubeP('gaff',[(-1.58,2.15,4.35),(.2,2.4,5.4),(2.2,2.7,6.2)],[.08,.07,.055],paint(*OAK),10,4))
    # tusks lashed to the mast
    for s in(-1,1): P.append(bone_rib('trp%d'%(s>0),[(-1.47+s*.06,2.08,2.05),(-1.47+s*.42,1.95,2.12),(-1.47+s*.72,1.88,2.42),(-1.47+s*.80,1.90,2.86)],[.075,.080,.055,.010],9,(.30,.40),.35))
    for i in range(3): P.append(ropeP('tl%d'%i,[(-1.47+np.sin(a)*.235,2.29-np.cos(a)*.235,2.0+.045*i+.02*np.sin(a*2)) for a in np.linspace(0,2*np.pi,11)],.022,HEMP,7,2))
    P.append(sailP('sail',[(-1.50,2.15,4.30),(2.1,2.7,6.15),(-1.42,2.1,2.35),(1.95,2.4,2.55)],RUST,billow=(.45,-.70,.0),n=8,seed=2,ns=40,nt=26,sag=.35,patch=[(.76,.74,.055,.075,OLD[0]),(.22,.42,.05,.08,'7c4a3c')],extra=lambda k,cl: mix(mix(cl,H(BONE[0]),((np.abs(k.S[:,1]-.86-.022*np.sin(k.S[:,0]*42))<.011)|(np.abs(k.S[:,1]-.915)<.005))*.9),H('5a2620'),sst(.52,.68,fbm(k.P*A([1,1,.4]),1.5,3,2))*.45)))
    for i,(a,b) in enumerate((((-1.55,2.2,5.2),(-2.35,-.6,.95)),((-1.55,2.2,5.2),(-2.2,.6,.98)),((-1.55,2.2,5.2),(0,5.0,1.2)),((2.1,2.7,6.1),(2.2,.6,1.0)))): P.append(ropeP('rg%d'%i,[a,(A(a)+A(b))/2+A([.15,0,.04]),b],.022,HEMP,7,8))
    rg=np.random.default_rng(3)
    for i in range(16): t=i/15; q=A([-1.45,2.08,2.33])*(1-t)+A([1.95,2.38,2.53])*t+A([.2*np.sin(np.pi*t),-.12*np.sin(np.pi*t),.30*np.sin(np.pi*t)-.0]); l=rg.uniform(.08,.30); P.append(Part('ic%d'%i,lambda p,q=q,l=l: cone(p,q,q-A([0,0,l]),.026,.002),q-A([.04,.04,l+.02]),q+.04,.010,paint('cfe0e6','8fb0c0'),40,dens=.7))
    st6(.9); P+=cannon((1.72,.35,0),-np.pi/2,1.0,iron=IRN,wd=OAK,band=BRS[0]); P+=cannon((-1.90,-.15,0),np.pi/2,1.0,iron=IRN,wd=OAK,band=BRS[0],name='cn2')
    P.append(tub((1.42,1.95,.40),.80,.29,OAK,'6a6455',name='b1',hw=.030)); P.append(tub((1.02,2.60,.33),.66,.25,('7d6352','55433c'),'6a6455',name='b2',yaw=.6)); fx=lambda q,cl: mix(cl,H('2a1c20'),(foxmark(q[:,0]/.17,q[:,2]/.17)<0)*(q[:,1]<-.1)*.95); P.append(crateP((-1.42,1.25,.27),.26,.35,('8a6a54','5e463c'),brass=BRS[0],mark=fx)); st6(.3); P.append(coil('co',(-.95,1.75,0),.20,.030,5,HEMP)); return P
def wave6():
    """the storm wave, cut like a plank: grooves, a lip of carved foam"""
    st6(0.); prof=A([(7.5,-2.2),(6.2,-.8),(5.4,1.2),(4.9,3.2),(3.9,5.0),(2.2,5.9),(.7,5.5),(.15,4.5),(.55,3.8)]); C=CubicSpline(np.linspace(0,1,len(prof)),prof); hgt=lambda s: (.30+.74*np.exp(-((s-.455)/.20)**2)+.05*np.sin(s*17))*sst(0,.16,s)*sst(1.,.84,s); X0,X1=-24.,12.
    flw=lambda s,t: t*7+.60*np.sin(s*20)+.28*np.sin(s*47+2*t)
    def f(s,t): q=C(t); h=hgt(s); x=X0+(X1-X0)*s; z=-2.2+(q[:,1]+2.2)*h; y=8.6+(q[:,0]-1.)*(.55+.45*h); lob=.26*(.5+.5*np.sin(s*np.pi*14+.4))*sst(.72,1.,t); return np.stack([x+.9*np.sin(t*3)*h,y-lob*.6+.25*np.sin(s*20)*t,z-lob*.55],1)
    def col(c,cl):
        s,t=c.S[:,0],c.S[:,1]; g=flw(s,t); st=g%1; w=.10*(fbm(c.P,1.6,3,5)-.5); a=sst(.05,.40,st+w)*sst(1.02,.62,st+w); cl=mix(np.tile(H('1c2742'),(c.n,1)),H('48678a'),a); cl=mix(cl,H('a9c4cb'),sst(.80,.93,st+w)*sst(1.03,.97,st+w)*.9); cl=mix(cl,H('6d92a4'),sst(.30,.36,st+w)*sst(.46,.40,st+w)*.75); cl=cl*(.82+.36*fbm(c.P*A([.35,1,1]),3.2,3,7))[:,None]; e=.885-.05*np.abs(np.sin(s*np.pi*30+3*w))-.045*np.abs(np.sin(s*np.pi*11+1)); fo=sst(e-.006,e+.006,t); cl=mix(cl,H('ece4d2'),fo); cl=mix(cl,H('9fb0bc'),fo*sst(.50,.42,fbm(c.P*A([.5,1,1]),2.6,3,4))*.6); return mix(cl,H('a9bcc4'),sst(e-.075,e-.01,t)*(1-fo)*.45)
    P=[SP('wave',f,150,60,paint('46607c',None,extra=col,nz_=.05),thick=.10,disp=lambda s,t: .10*np.abs((flw(s,t)%1)-.5)*(t<.86),dens=1.)]; P[0].keep=1.6; rg=np.random.default_rng(3)
    fc=lambda c,cl: dict(c=mix(np.tile(H('ece4d2'),(c.n,1)),H('9fb0bc'),sst(.15,-.45,c.N[:,2])*.75),r=np.full(c.n,.95),e=np.full(c.n,.05))
    NF,KF=(0,1.) if os.environ.get('LODTAG')=='lo' else (300,1.)
    if not NF:      # the light one: one lumpy rope of foam along the lip instead of 300 lumps
        ss_=np.linspace(.05,.95,60); tr=np.linspace(0,1,240); s2=.05+.9*tr; rad=(.13+.17*np.abs(np.sin(s2*105+1.6*np.sin(s2*23)))**.7+.05*np.sin(s2*61))*(.30+.62*hgt(s2)); T=tubeP('foam',list(f(ss_,np.full(60,.985))+A([0,-.03,-.02])),list(rad),paint(BONE[0],'a9a49c',nz_=.05,ao=.1,extra=lambda c,cl: dict(c=mix(np.tile(H('ece4d2'),(c.n,1)),H('9fb0bc'),sst(.15,-.45,c.N[:,2])*.75),r=np.full(c.n,.95),e=np.full(c.n,.05))),7,5); T.keep=dict(lo=20); P.append(T)
    for i in range(NF): s=.05+.90*(i+rg.uniform(0,1))/max(NF,1); t=rg.uniform(.965,1.); w=f(A([s]),A([t]))[0]; k=(.30+.62*hgt(s)); r=rg.choice([.17,.23,.30],p=[.35,.40,.25])*k*KF; P.append(ballP('fo%d'%i,w+A([0,-.06*k,rg.uniform(-.08,.03)*k]),(r*1.15,r,r*.95),paint(BONE[0],'a9a49c',nz_=.05,ao=.1,extra=fc),44,res=max(.030,r*.22))); P[-1].keep=dict(lo=16,hi=6)
    for i in range(60): s=rg.random(); q=f(A([s]),A([1.]))[0]; P.append(ballP('sp%d'%i,q+A([rg.uniform(-1,1),-rg.uniform(.2,2.4),rg.uniform(-2.2,1.1)]),rg.uniform(.02,.075),paint(BONE[0],'a9a49c',nz_=.05,ao=.1,extra=fc),30,res=.026))
    return P
# ---------------------------------------------------------------- the harbour
def quay6():
    st6(0.); sn=lambda c: sst(.50,.64,.60*fbm(c.P,1.2,3,9)+.40*fbm(c.P,5,2,3)+.16*sst(1.7,3.0,np.abs(c.P[:,0]+.2))-.03); return [planks('dk',-6.4,3.0,-3.8,9.0,.34,TB,seed=5,gap=.055,ns=26,nt=36,nail='241c20',relief=.016,wear=lambda c,cl: mix(mix(cl,H('5a6872'),sst(.56,.68,fbm(c.P,1.8,3,4))*.40),H('e2e9ee'),sn(c)*.95))]
def house(name,x,y,w,d,h,yaw,wl,seed=0,door=True,rr=.75):
    """steep timber house, bone at the gable. w along the quay (local x), front faces local -y"""
    P=[]; R=rz(yaw); c=A([x,y,0.]); W=lambda v: c+R@A(v,float); loc=lambda p: (p-c)@R; tp=h+w*rr
    def body(q): g=np.maximum(np.abs(q[:,0])-w,np.abs(q[:,1])-d); r=(q[:,2]-h)-(w-np.abs(q[:,0]))*rr; f=(q[:,0]/.27)%1; return np.maximum(np.maximum(g+.016*sst(.10,.03,np.minimum(f,1-f)),r*.75),-q[:,2]-.02)
    wn=[(-.52*w,h*.52),(.52*w,h*.52),(0,h+w*rr*.32)] if door else [(0,h*.52),(0,h+w*rr*.32)]
    def ex(k,cl):
        q=loc(k.P); f=np.floor(q[:,0]/.27+seed*3); cl=cl*(.80+.36*((np.sin(f*12.9)*437.5)%1))[:,None]; b=q[:,1]<-d+.05
        for (a,z) in wn: u,v=q[:,0]-a,q[:,2]-z; cl=mix(cl,H('f0b264'),((np.abs(u)<.17)&(np.abs(v)<.22)&b)*1.); cl=mix(cl,H('3a2a2a'),((np.abs(u)<.17)&(np.abs(v)<.22)&b&((np.abs(u)<.014)|(np.abs(v)<.014)))*1.)
        e=np.zeros(k.n); 
        for (a,z) in wn: e=np.maximum(e,((np.abs(q[:,0]-a)<.17)&(np.abs(q[:,2]-z)<.22)&b&(np.abs(q[:,0]-a)>.014)&(np.abs(q[:,2]-z)>.014))*.34)
        if door: u=q[:,0]; cl=mix(cl,H(RUST[0])*(.8+.4*((np.sin(np.floor(u/.11)*7.7)*43.7)%1))[:,None],((np.abs(u)<.27)&(q[:,2]<1.28)&b)*1.)
        return dict(c=cl,e=e,r=np.full(k.n,.95))
    P.append(pt(name,body,c,(w+.05,d+.05,-.03,tp+.05),.030,paint(*wl,st=(1,1,.12),seed=seed,extra=ex),2600,yaw)); st6(.95)
    for s in(-1,1):       # shingle courses
        n=6; ln_=np.hypot(w+.18,(w+.18)*rr)
        for i in range(n):
            t=(i+.5)/n; m=A([s*(w+.20)*(1-t),0,h-.13+(w+.20)*rr*t+.07]); T=R@ry(s*np.arctan(rr)); cc=W(m); hx=ln_/n*.62
            P.append(Part('%ss%d%d'%(name,s>0,i),lambda p,cc=cc,T=T,hx=hx,i=i: (lambda q: box(q-np.stack([0*q[:,0],0*q[:,0],.028*np.sin(np.floor(q[:,1]/.21)*5.1+i)],1),(0,0,0),(hx,d+.16,.030),.014))((p-cc)@(T@ry(s*-.10))),cc-A([hx+.2,d+.35,hx+.2])-abs(yaw)*.5,cc+A([hx+.2,d+.35,hx+.2])+abs(yaw)*.5,.022,paint('5f4c46','43363a',st=(.2,1,1),seed=i,extra=lambda k,cl,cc=cc,T=T: (lambda q: cl*(1-.45*sst(.05,.015,np.minimum((q[:,1]/.21)%1,1-(q[:,1]/.21)%1)))[:,None])((k.P-cc)@T)),240,dens=.8))
        st6(.3); g0,g1=W([s*(w+.24),-d-.12,h-.20]),W([-s*.30,-d-.12,tp+.42]); P.append(bone_rib('%sg%d'%(name,s>0),[g0,g0+(g1-g0)*.35+R@A([s*.05,0,.02]),g0+(g1-g0)*.70,g1+R@A([-s*.03,0,.05])],[.060,.070,.056,.012],8,(.40,.46,.72),.43)); st6(.95)
    st6(.4)
    for (a,z) in wn: P.append(Part('%sf%d%d'%(name,int(a*50)+90,int(z*10)),lambda p,a=a,z=z: (lambda q: np.maximum(np.maximum(np.maximum(np.abs(q[:,0]-a)-.225,np.abs(q[:,2]-z)-.275),-np.maximum(np.abs(q[:,0]-a)-.17,np.abs(q[:,2]-z)-.22)),np.abs(q[:,1]+d)-.05))(loc(p)),W([a,-d,z])-.36,W([a,-d,z])+.36,.013,paint(*OLD),260))
    if door: P.append(Part(name+'dr',lambda p: (lambda q: np.maximum(np.maximum(np.maximum(np.abs(q[:,0])-.36,q[:,2]-1.38),-np.maximum(np.abs(q[:,0])-.27,q[:,2]-1.28)),np.abs(q[:,1]+d)-.07))(loc(p)),W([0,-d,.7])-.95,W([0,-d,.7])+.95,.018,paint(*OAK),300)); P.append(pt(name+'st',lambda q: box(q,(0,0,.06),(.45,.24,.07),.03),W([0,-d-.20,0]),(.5,.3,-.01,.15),.016,paint(*OLD),160,yaw))
    st6(0.); return P
def harb():
    P=[]; P+=house('h1',-3.55,.75,1.05,1.0,1.75,np.pi/2,('7a5e4e','4e3c38'),1); P+=house('h2',-3.75,3.75,1.25,1.1,2.1,np.pi/2,('5e6670','3e4452'),2); P+=house('h3',-3.0,7.6,1.3,1.0,1.9,.35,('84584a','553a38'),3,door=False); st6(.6)
    # the harbour gate: two ribs meeting over the quay
    for s in(-1,1): P.append(bone_rib('gt%d'%(s>0),[(-.10+s*2.05,5.1,-.1),(-.10+s*2.25,5.1,1.3),(-.10+s*1.95,5.1,2.7),(-.10+s*1.05,5.1,3.75),(-.10-s*.12,5.1,4.25)],[.20,.22,.185,.13,.05],14,(.30,.33,.58,.61),.315)); P.append(pt('gb%d'%(s>0),lambda q: np.maximum(ln(q[:,:2])-.36+.05*fbm(q,5,2,4),np.abs(q[:,2]-.22)-.24)*.8,(-.10+s*2.05,5.1,0),(.42,.42,-.03,.50),.028,paint('6a6e78','464a58'),380))
    st6(0.)
    for i in range(4): P.append(ropeP('gl%d'%i,[(-.10+np.sin(a)*.20,5.1-np.cos(a)*.17,3.98+.05*i-.22*np.sin(a)*0) for a in np.linspace(0,2*np.pi,11)],.028,HEMP,7,2))
    for i in range(5): x=-1.35+.62*i; z=3.42-.20*abs(i-2)*0-.10*(i%2); P.append(ropeP('hr%d'%i,[(x,5.1,3.62+.38*np.cos((x+.1)*.95)),(x,5.08,z-.30)],.010,HEMP,5,2)); P.append(bone_rib('hb%d'%i,[(x,5.08,z-.28),(x+.03,5.05,z-.52),(x+.10,5.02,z-.80-.12*(i%2))],[.036,.044,.006],7,(.3,.5),.4))
    P.append(leafP('bnr',[(-1.78,4.86,2.95),(-1.70,4.74,2.35),(-1.52,4.64,1.72),(-1.38,4.60,1.20)],.26,cloth(*RUST,extra=lambda c,cl: mix(cl,H(BONE[0]),((np.abs(c.S[:,1]-.80-.02*np.sin(c.S[:,0]*22))<.012)|(np.abs(c.S[:,1]-.88)<.006))*1.)),up=(0,-1,0),nt=16,ns=8,cup=.12,prof=((0,.9),(.8,1),(1,.92)),thick=.014)); return P
def quayp():
    st6(.8); P=[]
    for i,(y,h) in enumerate(((-1.3,.98),(1.45,1.06),(4.3,1.02))):
        c=A([2.72,y,0.]); P.append(pt('ps%d'%i,lambda q,i=i,h=h: np.maximum(ln(q[:,:2])-.165*(1+.08*np.sin(np.arctan2(q[:,1],q[:,0])*3+i))-.02*fbm(q*A([1,1,.2])+i,9,2,i)+.014*sst(.46,.5,np.abs(((np.arctan2(q[:,1],q[:,0])/(2*np.pi)*7)%1)-.5)),np.abs(q[:,2]-h/2+.4)-h/2-.4)*.8,c,(.24,.24,-1.6,h+.02),.013,paint(*OAK,st=(1,1,.12),seed=i),900)); st6(.5); P.append(pt('pc%d'%i,lambda q,h=h: np.maximum(ln(q[:,:2])-.205+.03*sst(h-.05,h+.05,q[:,2]),np.abs(q[:,2]-h+.03)-.065)*.8,c,(.24,.24,h-.13,h+.06),.010,paint(*BONE,extra=lambda k,cl,h=h,c=c: mix(cl,H(ETCH),((np.abs(k.P[:,2]-h+.07)<.007)|(np.abs(k.P[:,2]-h-.0)<.007)|(np.abs(k.P[:,2]-h+.035-.012*np.sin(np.arctan2(k.P[:,1]-c[1],k.P[:,0]-c[0])*8))<.006))*.85)),420)); st6(.8)
        for j in range(3): P.append(ropeP('pr%d%d'%(i,j),[c+A([np.sin(a)*.195,np.cos(a)*.195,h*.52+.055*j+.04*np.sin(a+j)]) for a in np.linspace(0,2*np.pi,13)],.026,HEMP,7,2))
    st6(.3)
    for i in range(2): a,b=(A([2.72,-1.3,.60]),A([2.72,1.45,.66])) if i==0 else (A([2.72,1.45,.66]),A([2.72,4.3,.62])); P.append(ropeP('sw%d'%i,[a,(a+b)/2-A([0,0,.24]),b],.030,HEMP,8,8))
    st6(.95); P.append(tub((-2.15,-.75,.44),.88,.32,OAK,'6a6455',name='b1',hw=.032)); P.append(tub((-2.42,-1.45,.40),.80,.29,('7d6352','55433c'),'6a6455',name='b2',yaw=.4)); fx=lambda q,cl: mix(cl,H('2a1c20'),(foxmark(q[:,0]/.17,q[:,2]/.17)<0)*(q[:,1]<-.1)*.95); P.append(crateP((-2.05,2.40,.30),.29,-.25,('8a6a54','5e463c'),brass=BRS[0],mark=fx,name='c1')); P.append(crateP((-2.15,2.42,.82),.22,.20,('7a5e4e','55423a'),brass=BRS[0],name='c2')); st6(.3); P.append(coil('co',(2.05,-.35,0),.25,.034,5,HEMP))
    # the day's catch, drying on the wall
    st6(.5); P.append(beam('fb',(-4.45,-.42,1.50),(-2.62,-.42,1.46),.035,.035,paint(*OLD,st=(.12,1,1)),3,120)); st6(0.)
    for i in range(6):
        x=-4.25+.29*i; z=1.44-.03*(i%2); L_=.40+.07*((i*2)%3); c=A([x,-.44,z-.10-L_/2]); P.append(ropeP('fr%d'%i,[(x,-.43,z+.02),(x,-.44,z-.12)],.007,HEMP,5,2)); P.append(Part('fs%d'%i,lambda p,c=c,L_=L_: (lambda q: np.minimum(ell(q,(0,0,0),(.070,.036,L_*.46)),np.maximum(poly2(q[:,0],q[:,2],[(0,-L_*.38),(.085,-L_*.62),(0,-L_*.55),(-.085,-L_*.62)]),np.abs(q[:,1])-.010)))(p-c),c-A([.12,.07,L_*.70]),c+A([.12,.07,L_*.55]),.009,paint('9aa8ae','5d707e',extra=lambda k,cl,c=c,L_=L_: (lambda q: mix(mix(cl,H('3f5468'),(q[:,0]>.018+.01*np.sin(q[:,2]*60))*.8),H('151018'),(np.hypot(q[:,0]-.012,q[:,2]-L_*.33)<.012)*1.))(k.P-c)),260))
    # a boat tied up, sail furled
    st6(.7); bx,by,bz=5.0,3.4,-1.05
    P.append(Part('bt',lambda p: (lambda q: np.maximum(np.maximum(ell(q,(0,0,.45),(.78,2.5,.95)),q[:,2]-.42-.14*q[:,1]**2*.35),-np.maximum(ell(q,(0,0,.50),(.68,2.35,.86)),-q[:,2]-.05))+.012*sst(.1,.03,np.minimum((q[:,2]/.17)%1,1-(q[:,2]/.17)%1)))(p-A([bx,by,bz])),A([bx-.9,by-2.6,bz-.6]),A([bx+.9,by+2.6,bz+1.3]),.035,paint(*OAK,st=(1,.15,1),extra=lambda k,cl: mix(cl,H(RUST[0]),(np.abs(k.P[:,2]-bz-.30-.05*(k.P[:,1]-by)**2)<.09)*.9)),2600,dens=.8)); P.append(tubeP('bm',[(bx,by+.2,bz),(bx,by+.15,bz+4.3)],[.09,.05],paint(*OAK),9,3)); P.append(tubeP('by',[(bx-.2,by-1.5,bz+1.75),(bx+.1,by+1.9,bz+2.35)],[.05,.05],paint(*OAK),7,2)); P.append(tubeP('bf',[A([bx-.2,by-1.4,bz+1.92])*(1-t)+A([bx+.1,by+1.8,bz+2.52])*t+A([.02*np.sin(t*20),0,.04*np.sin(t*17)]) for t in np.linspace(0,1,10)],[.08,.17,.14,.18,.15,.18,.09],paint(*RUST),9,2)); P.append(bone_rib('bp',[(bx,by-2.35,bz+.7),(bx,by-2.75,bz+1.25),(bx,by-2.62,bz+1.80),(bx,by-2.25,bz+1.92)],[.10,.10,.075,.03],9,(.4,.5),.45))
    # fish rack and drifts
    for s in(-1,1): P.append(beam('fk%d'%(s>0),(-2.35+.0*s,4.6+s*.62*0+(.7 if s>0 else -.3),0),(-2.35,4.6+(.7 if s>0 else -.3),1.5),.045,.045,paint(*OAK),3,90)) if False else None
    for i,(x,y,r,h) in enumerate(((-2.55,-2.6,.75,.30),(-2.55,1.95,.55,.24),(-2.35,5.6,.8,.36),(1.95,5.3,.7,.30),(2.35,-2.6,.55,.18),(2.45,3.0,.42,.16))): P.append(rock('dr%d'%i,(x,y,-.02),(r,r*.85,h),'e4eaee',seed=i,tris=420))
    st6(0.); return P
def cliffs():
    st6(0.); P=[]
    for i,(x,y,w,h,s) in enumerate(((-17,36,9.,11.,1),(-4,46,8.,8.,2),(9,38,7.,10.,3),(21,34,9.,13.,4),(33,40,10.,9,5),(-31,40,9,9,6))):
        c=A([x,y,-1.8]); s_=A([w,w*.6,h]); P.append(Part('cl%d'%i,lambda p,c=c,s_=s_,s=s: (lambda q: (np.max([np.abs(q[:,0])*.9+np.maximum(q[:,2],0)*.42,np.abs(q[:,1])*.9+np.maximum(q[:,2],0)*.42,q[:,2]+.30*q[:,0]*np.sin(s*2.)],0)-.66+.40*(wor(q*A([1,1,.35]),2.4,s)[0]-.5))*s_.min()*.55)((p-c)/s_),c-A([w*1.1,w*.75,.3]),c+A([w*1.1,w*.75,h*1.1]),h*.045,paint('7f90a4','56657e',st=(1,1,.2),extra=lambda k,cl: mix(mix(cl,H('dfe8ee'),sst(.25,.55,k.N[:,2]+.4*(fbm(k.P,.6,3,2)-.5))),H('4a5a74'),(np.abs(np.sin(k.P[:,2]*2.2+.8*np.sin(k.P[:,0]*.5)))<.10)*(k.N[:,2]<.4)*.45)),900,dens=.10,de=.02,cve=.2))
    return P

"""4 Silk port: round soft shapes, patterned cloth, bright morning. Captain = Silver tongue."""
from salt import *
style('silk',dark='4a1f3c',sh='4a1f3c')
SAF=('e0982e','b56a22'); TUR=('2a9c9a','1c6c74'); MAG=('a83468','6e2150'); PLA=('f4e6d2','dcc3a8'); CREAM=('f6ead0','dcc6a0'); PLUM=('5a2f6a','3c2050'); LEA=('8a5236','5e3426'); BRS=('b08a48','7a5c34'); COR=('e0664c','a83f3c')
SKIN=dict(skin='8f5a3e',skin2='66402c',blush='9c4634',lip='7c3836',lipd='241014')
def bloom(u,v,n=6):
    """printed flower on a repeating square. returns (petal, ring, dot) masks"""
    U=(u%1)-.5; V=(v%1)-.5; r=np.hypot(U,V); a=np.arctan2(V,U); return r<.30*(.62+.38*np.abs(np.cos(a*n/2))),np.abs(r-.40)<.030,r<.085
def printed(c,cl,nu,nv,c1,c2,c3,off=True):
    u,v=c.S[:,0]*nu,c.S[:,1]*nv; u=u+.5*(np.floor(v)%2) if off else u; p,r,d=bloom(u,v); cl=mix(cl,H(c1),p*.95); cl=mix(cl,H(c2),r*(~p)*.75); return mix(cl,H(c3),d*1.)
def hero():
    J=rig(leg=(.275,.260),ank=.085,hipw=.100,tor=.400,sh=.180,arm=(.225,.205),neck=.050,lean=(.05,.03),RA=((-.86,-.22,-.30),(-.40,-.52,.74)),LA=((.88,-.20,-.30),(.62,-.42,.52)),RL=((-.16,.02,-1),(-.04,.08,-1)),LL=((.34,-.20,-1),(.14,.18,-1)),shz=.01,RH=(-.3,-.45,.85),LH=(.75,-.45,.35)); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk(SKIN['skin'],SKIN['skin2'])
    G=[(-.36,-.640),(-.24,-.690),(-.06,-.708),(.12,-.700),(.30,-.650),(.42,-.560)]; GL=[(.30,-.790),(.14,-.905),(-.04,-.930),(-.20,-.860),(-.30,-.745)]
    def grin(s,c,q,col):
        fr=(q[:,1]<-.35); d=poly2(q[:,0],q[:,2],G+GL); mid=np.interp(q[:,0],[-.34,-.05,.40],[-.715,-.795,-.62]); inn=d<-.012; col=mix(col,H('3a1016'),sst(.016,.004,d)*fr); th=inn&(q[:,2]>mid-.045); col=mix(col,H('fbf4e4'),(th&(d<-.022))*fr*1.); col=mix(col,H('c9b49c'),(th&(np.abs(((q[:,0]+.03)/.105)%1-.5)>.465)&(d<-.03))*fr*.8); col=mix(col,H('b84a50'),(inn&(q[:,2]<=mid-.075))*fr*1.); ch=np.exp(-(((np.abs(q[:,0])-.47)/.16)**2+((q[:,2]+.36)/.13)**2)); col=mix(col,H('b0573c'),ch*fr*.45)
        for sg,x0 in((-1,-.40),(1,.47)): e=seg2(q[:,0],q[:,2],[(x0,-.60 if sg<0 else -.52),(x0+sg*.05,-.70 if sg<0 else -.62)]); col=mix(col,H('40201a'),sst(.014,.006,e)*fr*.8)
        gt=np.maximum(np.abs(q[:,0]+.02)-.13*np.clip(1.9+q[:,2],.3,1),np.abs(q[:,2]+1.02)-.10); return mix(col,H('1c1016'),sst(.02,-.02,gt+.02*np.sin(q[:,0]*60))*fr*.9)
    hc=J['head']+A([.0,-.030,.155]); f=Face(hc,.165,rz(.10)@ry(.09)@rx(-.05),jaw=.60,jawz=-.55,cheek=.80,chin=(0,-.68,-.86),chinr=(.20,.16,.14),nl=.15,nw=.110,nz=-.36,nup=.0,ex=.36,ez=-.02,ew=.42,hu=(.150,.165),hl=(.050,.045),tilt=(.02,.02),browlift=(.05,.10),browa=(-.02,.04),look=(-.02,.0),ir=.150,pup=.070,iris='b8742c',iris2='4a2210',mx=(-.10,.12),mz=(-.80,-.80,-.80,-.80,-.80),lu=.002,ll=.002,brow='1c1016',browp=[(.10,.19),(.30,.29),(.52,.28),(.70,.18)],lashw=.028,wing=.05,muz=.05,extra=grin,**SKIN)
    f.lip=SKIN['skin']; f.lipd=SKIN['skin']; P+=[f.part(),f.balls(),f.brows(w=(.040,.056,.040,.006))]
    # a cloud of curls
    O=A([0,.24,.40])
    def curls(p): q=f.q(p); v=q-O; d=ell(v,(0,0,0),(1.62,1.45,1.38)); a,b,i=wor(q,3.7,3); a2,_b,_i=wor(q,8.5,6); d=d+.27*(a-.45)+.07*(a2-.4); d=np.maximum(d,-ell(q,(0,-1.05,-.38),(.88,1.05,1.02))); return d*f.S*.62
    def cc_(c,cl): q=f.q(c.P); a,b,i=wor(q,3.7,3); a2,_b,i2=wor(q,8.5,6); cl=mix(H('1c101e')*np.ones((c.n,1)),H('4a2a34'),sst(.55,.15,a)*.8); cl=mix(cl,H('2a1822'),(np.abs(np.sin(a2*20+i2*6))<.35)*.8); return mix(cl,H('7a4a4a'),sst(.45,.10,a2)*sst(.42,.12,a)*sst(.0,.8,c.N[:,2]-c.N[:,1]*.4)*.55)
    P.append(Part('hair',curls,f.w((-2.0,-1.8,-1.4)),f.w((2.0,2.2,2.3)) if False else f.c+f.S*2.35,.0062,paint('2a1824',None,.95,extra=cc_,ao=.8),6500,dens=1.0)) if False else P.append(Part('hair',curls,f.c-f.S*2.1,f.c+f.S*2.3,.0060,paint('2a1824',None,.95,extra=cc_,ao=.8),6500,dens=1.0))
    ht,W=tricorn(f,TUR,trim=CREAM[0],R=1.75,up=.75,c=(.42,.10,1.72),tilt=(-.06,-.30),crown=(.62,.66,.55),k3=1.); P+=ht; P+=feather('plm',[W((.55,.1,.2)),W((1.0,.30,.95)),W((1.5,.70,1.25)),W((2.1,1.0,1.0))],.075,('f6ead0','e0664c','e0982e'),n=22,seed=2); P+=hoop(f,-1,z=-.42,x=.96,r=.12,th=.026,col=paint(*BRS))
    bod=F.torso((.160,.138),(.176,.166),(.160,.148),sl=.058,zc=.62,zw=.32); F.neck(.055,sk.p,.02)
    F.add('shirt',lambda p: np.maximum(bod(p)-.008,(p-n)[:,2]+.0),pl-A([.25,.25,.12]),n+A([.26,.23,.03]),.0046,paint(*CREAM),1500)
    F.add('wc',lambda p: (lambda k: np.maximum(np.maximum(np.abs(bod(p)-.016)-.006,k[:,2]-.29),np.where(k[:,1]<0,(k[:,2]-.20-1.1*np.abs(bod.x(k)))*.6,-1)))(p-pl),pl-A([.25,.25,.10]),pl+A([.25,.25,.32]),.0044,paint(*MAG,extra=lambda c,cl: (lambda k: mix(mix(cl,H('d8709a'),(np.abs(np.sin(k[:,0]*85))<.22)*1.),H(BRS[0]),(np.abs(bod.x(k))<.010)*(np.abs((k[:,2]/.050)%1-.5)<.19)*(k[:,1]<0)*1.))(c.P-pl)),1700)
    fl=lambda c,cl: (lambda k: (lambda a: (lambda pr: mix(mix(cl,H(CREAM[0]),pr[0]*.95),H(COR[0]),pr[2]*1.))(bloom(a*7+.5*(np.floor(k[:,2]/.075)%2),k[:,2]/.075)))(np.arctan2(k[:,0],-k[:,1])/np.pi))(c.P-pl)
    coat(F,J,bod,SAF,trim=TUR[0],op=(.085,.050),o=.034,th=.008); F.P[-1].col=(lambda g: g)(paint(*SAF,.95,extra=lambda c,cl: (lambda k,e: mix(fl(c,cl),H(TUR[0]),(np.where(k[:,1]<0,np.abs(bod.x(k))-(.085+.050*sst(.12,.36,k[:,2])),1)<.030)*1.))(c.P-pl,0))); P+=F.P; F.P=[]
    P.append(tails(J,SAF,L=.40,op=.62,trim=TUR[0],tw=.055,lin=TUR[0],n=8,amp=.026,seed=4,sway=(.10,.05),prof=((0,.205),(.2,.235),(.6,.31),(1,.38)),extra=lambda c,cl: printed(c,cl,17,5,CREAM[0],MAG[0],COR[0]),lift=lambda a: .07*np.exp(-((a-1.6)/.8)**2),thick=.009,z=.035)); P+=sash(J,bod,PLUM,z=.055,w=.050,o=.036,stripes='d8a04a',ends=(.085,.30,1.)); P+=F.P; F.P=[]
    def puff(k): h,kn,an=J['hip'+k],J['kn'+k],J['an'+k]; return armP('leg'+k,[h+A([0,0,.02]),h+(kn-h)*.45,kn,kn+(an-kn)*.30,kn+(an-kn)*.52],[.100,.128,.122,.098,.055],cloth(*TUR,seed=2,extra=lambda c,cl: mix(cl,H(CREAM[0]),(np.abs(((c.S[:,0]*9)%1)-.5)<.12)*1.)),wr=((.80,3,.010,.07),),seg=30,nt=28,seed=3,up=(0,-1,0),flute=lambda th,t: .008*np.cos(th*9)*np.sin(np.pi*np.clip(t,0,1)))
    for k,yw in(('R',-.35),('L',.60)): P.append(puff(k)); F.boot(k,yw,paint(*LEA),paint('3c2028'),1.42,.62,.074,.052,.150,fold=(paint(*COR),.088),straps=(.24,),strapc=paint(*BRS),frill=.014)
    for k,sd in(('R',5),('L',8)):
        P.append(arm_(J,k,SAF,rs=(.066,.066,.060,.056),upto=.50,seed=sd,wr=((.45,4,.008,.10),),extra=lambda c,cl: printed(c,cl,4,7,CREAM[0],MAG[0],COR[0]))); P.append(cuff_(J,k,TUR,r=.066,h=.080,flare=.034,at_=.54,trim=CREAM[0],th=.010)); u=u_(J['wr'+k]-J['el'+k])
        for i in range(2): P.append(ruffP('lace%s%d'%(k,i),J['el'+k]+(J['wr'+k]-J['el'+k])*(.80+.10*i),aim((0,0,0),u),.034,.074-.012*i,10,.013,cloth(*CREAM,seed=i),droop=-.016,k=6,nt=3))
        F.fore(k,sk.p,(.042,.030))
    for i,(r,z) in enumerate(((.105,.012),(.085,.040))): P.append(ruffP('crv%d'%i,n+A([0,-.018,z]),aim((0,0,0),u_((0,-.18,1))),.045,r,10,.015,cloth(*CREAM,seed=i),droop=.020,k=6,nt=3))
    F.open('L',(-.2,.55,.8),sk,None,r=.0140,L=1.22,curl=(.10,.18,.14),spread=.20,thumb=(1.05,.2)); ax=u_((-.95,.0,.12)); gc,ax=F.grip('R',ax,sk,None,r=.0140,L=1.15,hr=.017,dist=.074); P+=F.P; F.P=[]
    # the articles: a very long contract
    a0=gc-ax*.13; a1=gc+ax*.15; mid=(a0+a1)/2; P.append(tubeP('rol',[a0,a1],[.022,.022],paint(*CREAM),12,3)); P+=[ballP('rk%d'%i,q,.024,paint(*MAG),160) for i,q in enumerate((a0-ax*.012,a1+ax*.012))]
    pw=(a1-a0)*.84; o=a0+(a1-a0)*.08
    def pf(s,t): z=-t*1.02; y=-.022-.05*np.sin(t*4.2)-.10*sst(.80,1.,t)*np.sin((t-.8)*14); zz=np.where(t>.88,-.897-.03*np.sin((t-.88)*22),z); x=.035*np.sin(t*5); return o+s[:,None]*pw+np.stack([x,y,zz],1)
    def pc_(c,cl):
        s,t=c.S[:,0],c.S[:,1]; ln_=(t*30)%1; w=np.sin(np.floor(t*30)*37.)*.5+.5; tx=(np.abs(ln_-.5)<.15)&(s>.12)&(s<.60+.28*w)&(t>.08)&(t<.62)&(np.sin(s*70+np.floor(t*30)*9)>-.6); cl=mix(cl,H('4a3040'),tx*.85); cl=mix(cl,H(COR[1]),(np.hypot((s-.72)*.28,(t-.72)*1.02)<.036)*1.); cl=mix(cl,H(COR[0]),(np.hypot((s-.72)*.28,(t-.72)*1.02)<.026)*1.); from p1 import foxmark; return mix(cl,H('6e2130'),(foxmark((s-.72)*.28/.022,-(t-.72)*1.02/.022)<0)*1.)
    sp=SP('art',pf,8,46,cloth(*CREAM,extra=pc_),thick=.004,dens=1.6); q,N=sp.PN(A([.5]),A([.4]),1.); sp.flip=-1 if N[0]@A([0,-1.,0])<0 else 1; P.append(sp); return P
def foe():
    """an octopus who will sell you anything, including your own hat"""
    P=[]; BC=('8a3f7c','5a2660'); SU=('f0a878','c8705c'); sp_=lambda k,cl: mix(mix(cl,H('c45a88'),sst(.55,.68,fbm(k.P,7,3,3))*.8),H('4a2060'),sst(.60,.72,fbm(k.P,16,2,9))*.6)
    c=A([.0,.0,1.12]); R=rx(-.16)@rz(-.10); Q=lambda p: (p-c)@R; W=lambda v: c+R@A(v,float)
    def head(p): q=Q(p); m=np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],1); d=ell(q,(0,.02,.0),(.215,.195,.19)); d=su(d,ell(q,(.03,.20,.30),(.27,.29,.33)),.14); d=su(d,ell(m,(.125,-.115,.07),(.085,.085,.095)),.05); d=su(d,cone(q,(0,.02,-.05),(0,.03,-.34),.17,.15),.10); d=su(d,cone(q,(.16,-.05,-.14),(.24,-.16,-.13),.045,.036),.03); return d-.006*fbm(p,12,3,2)
    P.append(Part('head',head,c-A([.42,.42,.52]),c+A([.46,.66,.80]),.0070,paint(*BC,extra=sp_),3600,dens=1.2))
    for s in(-1,1):
        e=W((s*.130,-.165,.082)); g=u_(R@A([-.16+s*.10,-1,-.05])); X_=u_(np.cross(g,(0,0,1.))); Z_=np.cross(X_,g)
        def ey(k,e=e,g=g,X_=X_,Z_=Z_): d=nz(k.P-e); x,z,f_=d@X_,d@Z_,d@g; r=np.hypot(x,z); cl=mix(np.tile(H('f8ecc8'),(k.n,1)),H('e0a03a'),sst(.74,.70,r)*(f_>0)); cl=mix(cl,H('a8622a'),(np.abs(r-.70)<.045)*(f_>0)*1.); pu=np.maximum(np.abs(x)-.40+.25*np.abs(z)*0,np.abs(z-.05*np.sin(x*6))-.13); cl=mix(cl,H('180a1c'),sst(.03,-.02,pu)*(f_>0)); hl=np.hypot(x+.26,z-.30)<.12; return dict(c=mix(cl,[1,1,1],hl*1.),e=.22,r=.4)
        P.append(ballP('eye%d'%(s>0),e,.074,ey,600)); P.append(Part('lid%d'%(s>0),lambda p,e=e,s=s: np.maximum(np.abs(ell(p,e,(.083,.083,.083)))-.007,-((p-e)@R)@u_((s*(.30 if s<0 else -.05),-.42,1.))+(.030 if s<0 else .042)),e-.10,e+.10,.0034,paint('6e2f6c','4a2058'),460))
    # moustache of little tentacles, waistcoat, cravat
    for s in(-1,1): 
        for j,(L,z) in enumerate(((.24,.0),(.16,-.03))): a=W((s*.02,-.200,-.055+z)); P.append(tubeP('mst%d%d'%(s>0,j),[a,a+A([s*L*.40,-.035,-.025]),a+A([s*L*.85,-.01,.010]),a+A([s*L,.0,.07]),a+A([s*L*.86,-.005,.095])],[.024,.024,.018,.011,.004],paint(*BC,extra=sp_),9,5))
    vb=A([0,.03,.72]); P.append(Part('vest',lambda p: (lambda q: np.maximum(np.maximum(su(ell(q,(0,0,.0),(.225,.205,.22)),ell(q,(0,0,.16),(.20,.18,.14)),.08),q[:,2]-.17),-q[:,2]-.15))(p-vb),vb-A([.26,.25,.18]),vb+A([.26,.25,.20]),.006,paint(*TUR,extra=lambda k,cl: (lambda q: (lambda a: (lambda pr: mix(mix(mix(cl,H(SAF[0]),pr[0]*1.),H(MAG[0]),pr[2]*1.),H(BRS[0]),(np.abs(q[:,0])<.014)*(np.abs((q[:,2]/.07)%1-.5)<.2)*(q[:,1]<0)*1.))(bloom(a*6+.5*(np.floor(q[:,2]/.095)%2),q[:,2]/.095)))(np.arctan2(q[:,0],-q[:,1])/np.pi*1.5))(k.P-vb)),1600))
    for i,(r,z) in enumerate(((.165,.170),(.140,.205))): P.append(ruffP('crv%d'%i,vb+A([0,-.03,z]),np.eye(3),.09,r,12,.018,cloth(*CREAM,seed=i),droop=.030,k=6,nt=3))
    # three hats, one on top of the other
    class HF: pass
    hf=HF(); hf.S=.17; hf.R=R; hf.c=W((.05,.22,.60)); hf.w=lambda v: hf.c+R@(A(v,float)*hf.S)
    for i,(cx,cz,rr,cl_,tl) in enumerate(((.0,-.05,1.55,COR,(-.10,.12)),(.10,.55,1.35,SAF,(.05,-.16)),(-.05,1.05,1.15,PLUM,(-.05,.20)))): ht,_w=tricorn(hf,cl_,trim=CREAM[0],R=rr,up=.62,c=(cx,.0,cz),tilt=tl,crown=(.70,.74,.50),name='h%d'%i,seed=i); P+=ht
    def arm(i,pts,r0,seg=12):
        def ac(k,cl): a=k.S[:,0]; cl=sp_(k,cl); un=np.abs(((a-.0)%1)-.0); un=np.minimum(un,1-un); cl=mix(cl,H(SU[0]),(un<.20)*1.); L=ln(np.diff(A(pts,float),axis=0)).sum(); N_=max(6,int(L/.042)); w=(k.S[:,1]*N_)%1-.5; d=np.hypot((un-.09)*3.6,w*.9); cl=mix(cl,H('f8d8b0'),(d<.30)*1.); return mix(cl,H(SU[1]),(np.abs(d-.27)<.055)*1.)
        return tubeP('arm%d'%i,pts,[r0,r0*.93,r0*.74,r0*.50,r0*.28,r0*.10],paint(*BC,extra=ac),seg,7,dens=1.1)
    b=A([0,.03,.62]); T=[ # four to stand on
      [(-.12,-.06,.62),(-.26,-.22,.34),(-.38,-.40,.08),(-.62,-.46,.05),(-.74,-.30,.06),(-.64,-.22,.09)],[(.12,-.06,.62),(.24,-.24,.32),(.34,-.44,.08),(.58,-.56,.05),(.76,-.44,.06),(.72,-.30,.10)],[(-.12,.12,.62),(-.32,.22,.34),(-.48,.34,.08),(-.74,.32,.05),(-.90,.16,.07)],[(.12,.12,.62),(.32,.24,.34),(.50,.36,.08),(.76,.36,.05),(.94,.24,.07)],
      # four to trade with
      [(-.16,.0,.78),(-.42,-.06,.82),(-.60,-.18,1.02),(-.62,-.24,1.26),(-.50,-.28,1.38)],[(.16,.0,.78),(.44,-.06,.76),(.66,-.16,.92),(.74,-.22,1.18),(.62,-.28,1.32)],[(-.15,-.06,.72),(-.34,-.26,.66),(-.50,-.42,.72),(-.52,-.50,.86),(-.44,-.52,.92)],[(.15,-.06,.72),(.32,-.28,.64),(.44,-.46,.70),(.42,-.54,.84),(.32,-.56,.88)]]
    for i,t in enumerate(T): P.append(arm(i,t,.092 if i<4 else .072))
    # a fan of cards, a fish, a teacup, a purse
    a=A([-.50,-.30,1.40])
    for i in range(5): t=.55-.26*i; Rk=rz(-.1)@ry(-t); cc=a+Rk@A([0,-.004*i,.085]); P.append(Part('cd%d'%i,lambda p,cc=cc,Rk=Rk: box((p-cc)@Rk,(0,0,0),(.048,.0028,.075),.0025),cc-.10,cc+.10,.0028,paint('f6ead0','e6d2b0',extra=lambda k,cl,cc=cc,Rk=Rk,i=i: (lambda q: mix(mix(cl,H((COR,PLUM)[i%2][0]),(np.abs(q[:,0])+np.abs(q[:,2])<.022)*1.),H(TUR[0]),(np.maximum(np.abs(q[:,0])/.048,np.abs(q[:,2])/.075)>.90)*.0))((k.P-cc)@Rk)),90,dens=1.3))
    a=A([.60,-.30,1.36]); fd=u_((-.75,-.2,.45)); Rf=aim((0,0,0),fd,(0,1,0)); P.append(Part('fish',lambda p,a=a: (lambda q: np.minimum(ell(q,(0,0,.02),(.050,.026,.125)),np.maximum(poly2(q[:,0],q[:,2],[(0,-.09),(.065,-.20),(0,-.165),(-.065,-.20)]),np.abs(q[:,1])-.008)))((p-a)@Rf),a-.24,a+.24,.0042,paint('d8e4e0','8ab4b8',extra=lambda k,cl,a=a: (lambda q: mix(mix(cl,H('4a8a9a'),(q[:,0]<-.008)*(np.sin(q[:,2]*150)>-.4)*1.),H('241020'),(np.hypot(q[:,0]+.006,q[:,2]-.105)<.010)*1.))((k.P-a)@Rf)),600))
    a=A([-.44,-.52,.95]); P.append(Part('cup',lambda p,a=a: (lambda q: np.maximum(np.maximum(ln(q[:,:2])-np.interp(q[:,2],[0,.02,.075],[.026,.044,.058]),np.abs(q[:,2]-.038)-.038),-np.maximum(ln(q[:,:2])-np.interp(q[:,2],[0,.02,.075],[.018,.036,.050]),.060-q[:,2])))(p-a)*.8,a-A([.08,.08,.02]),a+A([.08,.08,.10]),.0032,paint(*CREAM,extra=lambda k,cl,a=a: mix(cl,H(TUR[0]),(np.abs((k.P-a)[:,2]-.058)<.007)*1.)),420)); P.append(Part('sau',lambda p,a=a: (lambda q: np.maximum(np.abs(q[:,2]+.004-.12*ln(q[:,:2])**1)-.004,ln(q[:,:2])-.085))(p-a),a-.10,a+.10,.0032,paint(*CREAM),200))
    a=A([.32,-.56,.80]); P.append(Part('bag',lambda p: (lambda q: su(ell(q,(0,0,-.03),(.066,.060,.066)),su(cone(q,(0,0,.02),(0,0,.055),.022,.018),ell(q,(0,0,.075),(.040,.036,.018)),.01),.02))(p-a)+.004*np.sin(np.arctan2((p-a)[:,0],(p-a)[:,1])*9),a-.11,a+.11,.0036,paint(*SAF),420)); return P
def deck():
    def tc(c):
        x,y=c.P[:,0],c.P[:,1]; g=.62; u,v=x/g,y/g; U,V=(u%1)-.5,(v%1)-.5; k=(np.floor(u)+np.floor(v))%2; r=np.hypot(U,V); a=np.arctan2(V,U); n=fbm(c.P,2.2,3,3); base=mix(np.tile(H('ead6bc'),(c.n,1)),H('dcbf9e'),n); star=r<.36*(.55+.45*np.abs(np.cos(a*2))); dm=np.abs(U)+np.abs(V); cl=mix(base,H('c86a4c'),(star&(k==0))*.90); cl=mix(cl,H('2f8f92'),((r<.13)&(k==0))*.95); cl=mix(cl,H('3a8f94'),((np.abs(dm-.42)<.045)&(k==1))*.85); cl=mix(cl,H('d99a4a'),((dm<.20)&(k==1))*.9); e=np.minimum(.5-np.abs(U),.5-np.abs(V)); cl=cl*(1-.45*sst(.018,.008,e))[:,None]; w=sst(.55,.75,fbm(c.P,5,4,8)); cl=mix(cl,H('d9c2a4'),w*.55); return dict(c=cl*(.93+.10*n)[:,None],r=.95)
    return [sheetP('fl',lambda s,t: np.stack([-3.0+6.*s,-3.8+7.8*t,0*s],1),20,24,tc,disp=lambda s,t: -.004*sst(.03,.01,np.minimum(.5-np.abs(((-3+6*s)/.62)%1-.5),.5-np.abs(((-3.8+7.8*t)/.62)%1-.5))))]
def rails():
    P=[]
    # whitewashed wall with a blue door in an arch
    def wl(q): x=q[:,1]; z=q[:,2]; d=np.maximum(np.maximum(np.abs(q[:,0])-.16,np.abs(x)-2.55),np.abs(z-1.65)-1.65); arch=np.minimum(np.maximum(np.abs(x-.35)-.52,z-1.30),np.hypot(x-.35,z-1.30)-.52); d=ss(d,arch,.03); w=np.minimum(np.maximum(np.abs(x+1.45)-.26,z-2.18),np.hypot(x+1.45,z-2.18)-.26); d=ss(d,np.maximum(w,1.62-z),.03); return d+.03*(fbm(q,1.6,3,2)-.5)
    def wc(c,cl): x,z=c.P[:,1]-.9,c.P[:,2]; a=np.minimum(np.maximum(np.abs(x-.35)-.52,z-1.30),np.where(z>1.30,np.hypot(x-.35,z-1.30)-.52,9)); a=np.where(z<1.30,np.abs(x-.35)-.52,np.hypot(x-.35,z-1.30)-.52); cl=mix(cl,H('2f8f92'),(np.abs(a-.09)<.055)*1.); cl=mix(cl,H('f0c060'),(np.abs(a-.09)<.022)*(np.sin(np.arctan2(z-1.3,x-.35)*18+z*20*(z<1.3))>0)*1.); cl=mix(cl,H('c8745a'),sst(.42,.36,z+.10*fbm(c.P,3,3,5))*.85); return mix(cl,H('c9a688'),sst(.62,.72,fbm(c.P,2.4,4,9))*.5)
    P.append(pt('wall',wl,(-2.95,.9,0),(.22,2.6,-.02,3.32),.026,paint(*PLA,.95,extra=wc),4200)); 
    P.append(pt('door',lambda q: np.maximum(np.where(q[:,2]<1.30,np.abs(q[:,1])-.50,np.hypot(q[:,1],q[:,2]-1.30)-.50),np.abs(q[:,0])-.03+.008*sst(.42,.49,np.abs((q[:,1]/.20)%1-.5)))*.8,(-2.92,1.25,0),(.05,.52,-.01,1.82),.013,paint(*TUR,extra=lambda c,cl: mix(cl,H(BRS[0]),(np.hypot((c.P[:,1]-1.25+.25),(c.P[:,2]-.95))<.05)*1.)),900))
    for i,z in enumerate((.10,.02)): pass
    P.append(pt('step',lambda q: np.minimum(box(q,(0,0,.06),(.42,.78,.06),.02),box(q,(-.12,0,.18),(.26,.70,.06),.02)),(-2.55,1.25,0),(.45,.80,-.01,.26),.014,paint(*PLA),400))
    # flat roof edge with tiles
    for i in range(13): P.append(Part('rt%d'%i,lambda p,y=-1.62+.42*i: np.maximum(cyl(p,(-3.15,y,3.36),(-2.62,y,3.20),.13,.02),-cyl(p,(-3.2,y,3.30),(-2.5,y,3.14),.09,.01)),A([-3.2,-1.78+.42*i,3.0]),A([-2.45,-1.46+.42*i,3.55]),.016,paint('cf6f4c','a04a3a',seed=i),110))
    # stall: posts, striped awning, counter
    for i,(x,y) in enumerate(((1.75,.55),(1.75,3.05),(2.95,.55),(2.95,3.05))): P.append(tubeP('sp%d'%i,[(x,y,0),(x,y,2.35 if x<2 else 2.80)],[.045,.045],paint(*COR,extra=lambda c,cl: mix(cl,H(CREAM[0]),(np.sin(c.S[:,0]*2*np.pi+c.S[:,1]*34)>0)*1.)),10,3))
    aw=SP('awn',lambda s,t: np.stack([3.10-1.75*t-.10*sst(.8,1.,t)*0,.30+3.0*s,2.92-.62*t-.10*np.sin(np.pi*t)+.035*np.sin(s*np.pi*8)*np.sin(np.pi*t)-.0*s],1),40,14,cloth(*COR,extra=lambda c,cl: mix(cl,H(CREAM[0]),(np.sin(c.S[:,0]*np.pi*9)>0)*1.)),thick=.02); q,N=aw.PN(A([.5]),A([.5]),1.); aw.flip=-1 if N[0,2]<0 else 1; P.append(aw)
    vl=SP('val',lambda s,t: np.stack([1.35-.02*np.sin(s*60),.30+3.0*s,2.30-t*(.20+.075*np.abs(np.sin(s*np.pi*9)))],1),108,4,cloth(*COR,extra=lambda c,cl: mix(mix(cl,H(CREAM[0]),(np.sin(c.S[:,0]*np.pi*9)>0)*1.),H(TUR[0]),(c.S[:,1]>.84)*1.)),thick=.012); q,N=vl.PN(A([.5]),A([.5]),1.); vl.flip=-1 if N[0,0]>0 else 1; P.append(vl)
    P.append(pt('cnt',lambda q: np.min([box(q,(0,0,.78),(.48,1.18,.035),.012),box(q,(-.40,0,.39),(.03,1.12,.39),.01)],0),(2.32,1.80,0),(.52,1.22,-.01,.84),.016,paint(*LEA,st=(1,.15,1)),500)); ck=lambda c,cl: printed(c,cl,9,3,CREAM[0],SAF[0],MAG[0])
    cl_=SP('ccl',lambda s,t: np.stack([1.84-.05*t-.018*np.sin(s*46)*t,.62+2.36*s,.83-.66*t],1),60,10,cloth(*PLUM,extra=ck),thick=.012); q,N=cl_.PN(A([.5]),A([.5]),1.); cl_.flip=-1 if N[0,0]>0 else 1; P.append(cl_); return P
def props():
    P=[]
    for i,(x,y,cl) in enumerate(((2.12,.95,('e0a02c','b06c1c')),(2.12,1.48,('b8382c','7c2026')),(2.14,2.02,('7c9a3a','4c6a2c')),(2.12,2.56,('c86a2a','8a3f1e')))): P.append(tub((x,y,.93),.18,.20,('c49a5c','946a3c'),'946a3c',name='bk%d'%i,bulge=1.0,n=22,tris=420,hw=.012)); P.append(Part('sc%d'%i,lambda p,x=x,y=y: np.maximum(cone(p,(x,y,.98),(x,y,1.22),.165,.012),.98-p[:,2])+.006*fbm(p,30,2,2),A([x-.2,y-.2,.96]),A([x+.2,y+.2,1.26]),.008,paint(*cl),420))
    for i,(x,y,c1,c2,w) in enumerate(((1.45,.62,MAG,'e8b0b8',.20),(1.45,1.12,TUR,'f0c060',.17),(1.45,2.70,SAF,'a83468',.20))): 
        s_=SP('hc%d'%i,lambda s,t,x=x,y=y,w=w: np.stack([x-.03*np.sin(s*13+i)*t,y+(s-.5)*2*w*(1-.12*np.sin(np.pi*t)),2.22-.86*t],1),16,12,cloth(*c1,seed=i,extra=lambda c,cl,c2=c2: printed(c,cl,3,6,c2,CREAM[0],COR[0])),thick=.008); q,N=s_.PN(A([.5]),A([.5]),1.); s_.flip=-1 if N[0,0]>0 else 1; P.append(s_)
    # jars and sacks by the door, a potted tree
    for i,(x,y,r,h,cl) in enumerate(((-2.15,-.25,.20,.62,TUR),(-2.30,-.78,.26,.80,('c8744c','964a38')),(-1.95,-.62,.14,.38,SAF))): P.append(Part('jar%d'%i,lambda p,x=x,y=y,r=r,h=h: (lambda q: np.maximum((ln(q[:,:2])-np.interp(q[:,2]/h,[0,.10,.45,.75,.88,1.],[r*.55,r*.70,r,r*.72,r*.45,r*.58]))*.7,np.maximum(-q[:,2],q[:,2]-h)))(p-A([x,y,0])),A([x-r*1.1,y-r*1.1,-.01]),A([x+r*1.1,y+r*1.1,h+.02]),.010,paint(*cl,extra=lambda c,k,h=h: mix(k,H(CREAM[0]),((np.abs(c.P[:,2]/h-.52)<.05)|(np.abs(c.P[:,2]/h-.66)<.015))*(1-.6*(np.abs(np.sin(np.arctan2(c.P[:,0]-x,c.P[:,1]-y)*6))<.3))*1.)),700))
    P.append(tub((-2.25,2.75,.26),.52,.27,('c8744c','964a38'),'964a38',name='pot',bulge=1.02,n=30,tris=500,hw=.02)); P.append(tubeP('trk',[(-2.25,2.75,.45),(-2.20,2.72,1.0),(-2.28,2.75,1.35)],[.04,.032,.028],paint(*LEA),8,4)); P.append(Part('tre',lambda p: (lambda q: (ell(q,(0,0,0),(.46,.46,.44))+.16*(wor(q,6.,2)[0]-.45))*.6)(p-A([-2.28,2.75,1.62])),A([-2.86,2.15,1.05]),A([-1.70,3.35,2.2]),.016,paint('5f8f46','33603c',extra=lambda c,cl: mix(cl,H('f0a02c'),((wor(c.P,5.2,7)[0]<.17))*1.)),2200))
    for i in range(15): t=(i+.5)/15; a=A([-2.7,2.9,3.05])*(1-t)+A([1.6,3.3,2.5])*t-A([0,0,.55*np.sin(np.pi*t)]); P.append(leafP('fl%d'%i,[a,a+A([.0,-.03,-.13]),a+A([.02,-.05,-.27])],.11,cloth(*(MAG,SAF,TUR,COR,CREAM)[i%5]),up=(0,-1,0),nt=4,ns=2,cup=.1,prof=((0,1),(.7,.95),(1,.5)),thick=.008,dens=.7))
    P.append(ropeP('fr',[A([-2.7,2.9,3.08])*(1-t)+A([1.6,3.3,2.53])*t-A([0,0,.55*np.sin(np.pi*t)]) for t in np.linspace(0,1,9)],.012,('c9a878','8a6a4a'),6,4)); P.append(ropeP('co',[(1.05,3.35,.03)]*0+[A([1.0+.20*np.cos(a),3.35+.2*np.sin(a),.03+.012*a/2]) for a in np.linspace(0,18,50)],.028,('c9a878','8a6a4a'),6,2)); 
    for i,x in enumerate((-1.3,.2,1.3)): P.append(pt('bol%d'%i,lambda q: np.minimum(cyl(q,(0,0,0),(0,0,.42),.11,.02),ell(q,(0,0,.44),(.16,.16,.08))),(x,3.85,0),(.18,.18,-.01,.54),.012,paint(*PLUM),320)); return P
def town():
    """across the water: houses stacked up a hill"""
    rg=np.random.default_rng(6); P=[]; cs=[('f0d8bc','d8b498'),('e8a880','c07c5c'),('f4e8d4','dcc8ac'),('d88a78','a85c58'),('8cc0bc','5c9498'),('f0c484','cc9450')]
    for i in range(34):
        x=-15+30*rg.random(); hl=2.8*np.exp(-((x+5)/7.)**2)+1.2*np.exp(-((x-9)/4.)**2); y=26+rg.uniform(0,7); z=-3.6+hl*np.clip((y-25)/6,0,1.25)*1.0; w,d,h=rg.uniform(.8,1.5),1.2,rg.uniform(3.2,4.4); c=A([x,y,z+h/2]); k=cs[i%6]
        def cc(q_,cl,c=c,w=w,h=h): q=q_.P-c; u=(q[:,0]/.62)%1-.5; v=((q[:,2]+h/2)/.75)%1-.5; win=(np.abs(u)<.17)&(np.abs(v)<.24)&(q[:,1]<-.9)&(q[:,2]>-h*.15)&(np.abs(q[:,0])<w-.2); return mix(mix(cl,H('4a6a8a'),win*.9),H('c8684c'),(q[:,2]>h/2-.10)*1.)
        P.append(Part('hs%d'%i,lambda p,c=c,w=w,d=d,h=h: box(p,c,(w,d,h/2),.04),c-A([w,d,h/2])-.1,c+A([w,d,h/2])+.1,.14,paint(*k,extra=cc),60,dens=.35))
    P.append(Part('hill',lambda p: np.maximum((p[:,2]+1.6-(3.4*np.exp(-((p[:,0]+5)/7.5)**2)+1.6*np.exp(-((p[:,0]-9)/4.5)**2))*np.clip((p[:,1]-25)/6,0,1.25))*.7,-p[:,2]-1.7),A([-20,24.5,-1.8]),A([20,36,4]),.35,paint('8fa86a','5f8458'),1600,dens=.2)); 
    for i,(x,y,s,cl) in enumerate(((3.2,13.5,1.5,COR),(-1.2,17.,1.2,SAF),(8.5,16.,1.6,TUR))):
        P.append(Part('bt%d'%i,lambda p,x=x,y=y,s=s: (lambda q: np.maximum(np.maximum(ell(q,(0,0,.35),(1.7,.62,.72)),q[:,2]-.10-.10*q[:,0]**2*.5),-np.maximum(ell(q,(0,0,.38),(1.55,.5,.62)),-q[:,2]-.1)))((p-A([x,y,-1.15]))/s)*s*.7,A([x-2.2*s,y-1.1*s,-1.15-.6*s]),A([x+2.2*s,y+1.1*s,-1.15+.7*s]),.05,paint(*LEA,extra=lambda c,k,cl=cl: mix(k,H(cl[0]),(np.abs(c.P[:,2]+1.0)<.10)*1.)),500,dens=.5)); P.append(tubeP('bm%d'%i,[(x,y,-1.2),(x,y,-1.15+2.9*s)],[.06,.04],paint(*LEA),7,2,dens=.6)); P.append(sailP('bs%d'%i,[(x-.05*s,y,-1.1+2.85*s),(x+.05*s,y,-1.1+2.85*s),(x-1.25*s,y,-1.1+.55*s),(x+1.0*s,y,-1.1+.45*s)],cl,billow=(.25*s,-.35*s,0),stripes=CREAM[0],n=7,ns=16,nt=12,thick=.02,dens=.6))
    return P
def sea(): grid_sea('sea4',amp=.10,seed=5,lam=2.6,level=-1.25)
SKY=dict(top='#2f86c0',midc='#7cc8dc',hor='#f6e0c0',mh=.26,sund=[.8,.5,-.4],suns=2.,glowc='#ffd8a0',glow=.25,gp=3.,cl='#fff2dc',cs='#dcc6c4',camt=.60,csoft=.10,cscale=[2.4,7.],ctop=.7,seed=8.3)
SEA=dict(deep='#1f8f9c',midc='#38b0b0',lite='#7ad0c4',foam='#fff4dc',hz='#bfe6dc',hz0=18.,hz1=80.,hard=.55,foamt=.86,glint=.5,sunc='#ffe8b0',sund=[.8,.45,-.4])
LOOK=dict(sky='#a8d0e0',ground='#e0a078',hemi=.50,rim=.45,rimc='#fff0d8',rimd=[.6,.6,-.2],emit=1.1); LOOKSET=dict(rim=.12)
SCN=dict(set=('rails','props','town'),lights=[dict(t='dir',pos=[3.4,-3.6,5.0],to=[0,0,0],c='#ffe6c4',e=.84,s=True,bias=.03,nbias=1.4,blur=2.,sop=.85),dict(t='omni',pos=[-.9,-2.7,1.7],c='#ffdcb8',e=.55,r=5,a=.6)],hh=1.62,fh=1.95,facez=1.22,facefov=19,ppos=[-.10,-4.30,1.86],pto=[-.05,1.2,.95],hero=dict(pos=(-.70,-1.30,0),rot=166),foe=dict(pos=(.42,1.10,0),rot=-12),hdx=.05,shot=dict(hero=dict(fov=33)))
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); g=globals()[w](); bake2('p4_'+w,g,r,ao=.22 if w in('hero','foe') else .5,floor=0. if w not in('deck','town') else None,rays=40)

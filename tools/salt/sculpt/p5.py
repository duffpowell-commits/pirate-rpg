"""5 Whalebone: everything looks chiselled. Big flat planes, bone white and pale pink light, etched blue lines. Captain = Rigger."""
from salt import *
style('facet',dark='2f3f6e',sh='2f3f6e')
BONE=('ece4d6','cfc4b6'); ICE=('b8d4de','8fb2c6'); ETCH='2f4a86'; TEAL=('2f6f7c','1f4c5a'); COR=('d9604c','a2433e'); AUB=('b4502e','6f2a24'); FUR=('f2ece2','c8bfc0'); LEA=('7a4e3c','4e3230'); STL=('8f9fae','63748a'); NAVY=('34487c','232f58'); SNOW=('f4f4f6','d4dcec')
SKIN=dict(skin='efc3a6',skin2='d29a84',blush='e88a74',lip='b85a50',lipd='44202a')
def etch(c,cl,rows=((.90,.012,0,0),(.84,.006,0,0),(.72,.010,26,.020),(.62,.006,26,.020)),col=ETCH):
    """fine cut lines run round a garment: (t, half width, waves, wave height)"""
    s,t=c.S[:,0],c.S[:,1]
    for z,w,n,h in rows: y=t-z-(h*np.abs(((s*n)%1)-.5)*4-h if n else 0); cl=mix(cl,H(col),sst(w+.004,w-.002,np.abs(y))*.9)
    return cl
def tuft(name,c,ax,R,n,L,w,cols=FUR,seed=0,lean=.35,flat=1.,span=(0,2*np.pi)):
    """fur trim as a ring of cut chips"""
    rg=np.random.default_rng(seed); T=aim((0,0,0),ax,(0,-1,.01)); P=[]
    for i in range(n):
        a=span[0]+(span[1]-span[0])*(i+.5)/n; 
        for j in range(2): d=T@A([np.cos(a+.1*j),np.sin(a+.1*j)*flat,0]); o=A(c,float)+T@A([np.cos(a+.1*j)*R,np.sin(a+.1*j)*R*flat,0]); q=u_(d+T[:,2]*(lean if j else -lean)*rg.uniform(.7,1.4)+rg.normal(size=3)*.10); l=L*rg.uniform(.8,1.25); P.append(Part('%s%d_%d'%(name,i,j),lambda p,o=o,q=q,l=l: np.maximum(cone(p,o,o+q*l,w,w*.12),-9),o-l-w,o+l+w,w*.34,paint(*cols,seed=i),44,dens=.8))
    return P
def hero():
    J=rig(leg=(.345,.335),ank=.085,hipw=.090,tor=.375,sh=.145,arm=(.225,.210),neck=.062,lean=(.08,.16),RA=((-.80,-.36,-.40),(-.10,-.90,.36)),LA=((.84,.20,-.38),(.36,-.20,.86)),RL=((-.28,-.55,-1),(-.10,.42,-1)),LL=((.50,-.10,-1),(.20,.40,-1)),shz=.012); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk(SKIN['skin'],SKIN['skin2'])
    hc=J['head']+A([.005,-.045,.140]); f=Face(hc,.150,rz(-.20)@ry(.08)@rx(.0),jaw=.52,jawz=-.60,cheek=.74,chin=(0,-.70,-.93),chinr=(.17,.14,.13),nl=.13,nw=.066,nz=-.36,nup=.07,ex=.36,ez=-.08,ew=.43,hu=(.150,.130),hl=(.070,.060),tilt=(.03,.03),browlift=(.05,-.02),browa=(.0,.08),look=(-.03,.02),ir=.150,pup=.066,iris='5aa7a4',iris2='1f4c5e',mx=(-.22,.18),mz=(-.60,-.655,-.665,-.655,-.64),lu=.045,ll=.06,brow='8a3a24',browp=[(.10,.17),(.30,.26),(.52,.26),(.70,.16)],lashw=.030,wing=.05,freckle=.75,shade=.4,extra=lambda s,c,q,col: mix(col,H('e0806c'),np.exp(-((q[:,0]/.10)**2+((q[:,2]+.36)/.08)**2))*(q[:,1]<-.88)*.35),**SKIN)
    P+=[f.part(tris=3400),f.balls(),f.brows(w=(.034,.050,.036,.006))]
    # wild hair pushed out of a fur hood, one thick braid
    L=[]; rg=np.random.default_rng(2)
    for (a,b,c_,d,w) in (((-.10,-.62,1.10),(-.42,-1.00,1.02),(-.72,-1.02,.62),(-.98,-.96,.40),.24),((.05,-.66,1.08),(-.12,-1.12,.92),(-.36,-1.22,.52),(-.52,-1.24,.36),.19),((.12,-.62,1.10),(.36,-1.04,1.0),(.66,-1.06,.66),(.92,-1.04,.50),.24),((.10,-.55,1.14),(.62,-.86,1.10),(1.00,-.82,.70),(1.28,-.84,.62),.24),((-.12,-.52,1.16),(-.66,-.82,1.14),(-1.02,-.76,.66),(-1.26,-.80,.44),.24),((-.80,-.52,.45),(-1.02,-.72,.0),(-1.12,-.86,-.44),(-1.34,-.98,-.62),.22),((.82,-.52,.45),(1.02,-.70,.0),(1.06,-.80,-.38),(1.26,-.90,-.62),.20),((.02,-.56,1.16),(.02,-.98,1.22),(.14,-1.22,1.10),(.34,-1.36,1.12),.17)): L.append(([a,b,c_,d],w))
    P.append(cap(f,AUB[0],AUB[1],lim=lambda q: q[:,2]+.10-1.02*np.clip(-q[:,1]-.05,0,1),r=(.99,1.07,1.0),tris=1600)); P+=hairbunch(f,L,AUB[0],AUB[1],'e08a54',ridge=.20,flat=.55,sub=4,seg=6)
    B=[(.62,-.55,-.62),(.86,-.98,-1.20),(.78,-1.16,-1.85),(.98,-1.12,-2.45),(1.20,-1.02,-2.95)]; C=CubicSpline(np.linspace(0,1,5),A(B),bc_type='natural')
    for i in range(11):
        t=i/10.; q=C(t); tn=u_(C.derivative()(t)); sd=u_(np.cross(tn,(0,-1,0)))*(1 if i%2 else -1); r=.25*(1-.45*t); a,b=f.w(q-tn*.17+sd*.10*(1-t*.4)),f.w(q+tn*.17-sd*.06); P.append(Part('br%d'%i,lambda p,a=a,b=b,r=r: fcone(p,a,b,r*f.S*.95,r*f.S*.65),np.minimum(a,b)-.06,np.maximum(a,b)+.06,.0045,hairp(AUB[0] if i%2 else 'c4603a',None,seed=i),130,dens=.9))
    e=f.w(C(1.03)); P.append(Part('brt',lambda p: cyl(p,e+A([-.012,0,.02]),e+A([.004,0,-.018]),.022,.003),e-.05,e+.05,.0035,paint(*TEAL),80)); P.append(Part('bre',lambda p: cone(p,e,e+A([.03,.0,-.085]),.022,.004),e-.12,e+.10,.0045,hairp('e08a54'),80))
    HC=A([0,.22,.28]); hood=lambda q: ell(q-HC,(0,0,0),(1.26,1.28,1.24)); fr_=lambda q: q[:,1]+.22+.22*q[:,2]
    P.append(Part('hood',lambda p: (lambda q: np.maximum(np.maximum(hood(q),-ell(q-HC,(0,0,0),(1.13,1.16,1.12))),-(fr_(q)))*f.S*.8)(f.q(p)),f.c-f.S*1.75,f.c+f.S*1.85,.0056,paint(*BONE,extra=lambda c,cl: (lambda q: mix(cl,H(ETCH),sst(.030,.018,np.min([np.abs(fr_(q)-z-(.05*np.abs(((np.arctan2(q[:,0],q[:,2]-.2)*5)%1)-.5)*4 if k else 0)) for z,k in((.34,0),(.44,1),(.62,1),(.74,0))],0))*.9))(f.q(c.P))),1900))
    P.append(Part('hdt',lambda p: chain(f.q(p),[(0,.95,.95),(.10,1.55,.72),(.24,1.95,.10),(.34,2.02,-.42)],[.62,.36,.20,.10],.12)*f.S*.85,f.w((0,0,0))-f.S*2.4,f.w((0,0,0))+f.S*2.6,.0066,paint(*BONE,extra=lambda c,cl: (lambda q: mix(cl,H(ETCH),(np.min([np.abs(q[:,2]-z) for z in(.10,.22)],0)<.028)*.9))(f.q(c.P))),900)); P+=tuft('ht',f.w((.36,2.03,-.50)),f.R@A([.1,.1,-1.]),.030,7,.060,.026,seed=2,lean=1.1)
    ax=f.R@u_((0,-1.,-.22)); P+=tuft('hf',f.w((0,-.22,.22)),ax,1.17*f.S,26,.075,.034,seed=3,lean=.55,flat=1.0)
    bod=F.torso((.130,.104),(.112,.098),(.118,.104),sl=.050,zc=.66); F.add('coat',lambda p: np.maximum(bod(p)-.022,(p-n)[:,2]-.03),pl-A([.24,.22,.10]),n+A([.24,.2,.06]),.0052,paint(*BONE,extra=lambda c,cl: (lambda k: mix(mix(cl,H(ETCH),(np.abs(bod.x(k))<.006)*(k[:,1]<0)*1.),H(TEAL[0]),(k[:,2]>.30)*1.))(c.P-pl)),2400); F.neck(.05,paint(*COR),.02); P+=F.P; F.P=[]
    P.append(tails(J,BONE,L=.27,op=.05,name='skt',n=7,amp=.018,seed=3,sway=(.03,.05),back=.02,prof=((0,.135),(.4,.175),(1,.235)),extra=lambda c,cl: etch(c,cl),ns=40,nt=8,thick=.012,z=.02)); sh_=pl+A([.03,.05,-.255]); P+=tuft('sf',sh_,(0,0,1),.225,22,.060,.032,seed=5,lean=.3,flat=.90)
    # climbing harness, toggles, scarf, rope over the shoulder
    F.belt('belt',.02,.0,.024,paint(*LEA),.042,.010,bod); bq=F.front(0,.02,o=.052); F.buck('bk',bq,np.eye(3),paint(*STL),.032,.030,.008); P+=F.P; F.P=[]; P.append(beltP('hs1',J,bod,((0,0,.17),(.66,0,.75)),.017,paint(*LEA),.034,.008)); P.append(beltP('hs2',J,bod,((0,0,.17),(-.66,0,.75)),.017,paint(*LEA),.036,.008))
    for i,z in enumerate((.075,.255)): q=F.front(0,z,o=.030); P.append(Part('tog%d'%i,lambda p,q=q: fcone(p,q+A([-.032,-.012,0]),q+A([.032,-.012,0]),.011,.011),q-.06,q+.06,.0032,paint(*BONE),80)); 
    for i in range(3): P.append(ropeP('rp%d'%i,[J['neck']*.25+J['shL']*.75+A([.0,.0,.055])+A([np.sin(a)*(.12+.012*i)-.02*i,-np.cos(a)*(.155+.010*i),(-.17-.02*i)*(1-np.cos(a*1.)*0)+.17*np.cos(a)*0-.0]) for a in np.linspace(0,2*np.pi,13)] if False else [n+A([.115+.012*i,-.03,.055]),n+A([.02+.02*i,-.165-.008*i,-.09]),pl+A([-.155-.010*i,-.115,.10-.02*i]),pl+A([-.185-.010*i,.02,.06-.02*i]),pl+A([-.13,.145+.008*i,.12-.02*i]),n+A([.03,.150+.006*i,-.06]),n+A([.115+.012*i,-.03,.055])],.015,('d9a05a','96653c'),7,4))
    P.append(ringP('scf',n+A([.0,-.010,.028]),u_((0,-.18,1)),.082,.075,.024,cloth(*COR,extra=lambda c,cl: mix(cl,H(BONE[0]),(np.abs(c.S[:,1]-.5)<.10)*1.)),flare=.022,seg=16)); 
    for i,(dx,l) in enumerate(((.0,.34),(.05,.26))): P.append(leafP('sce%d'%i,[n+A([-.05,.08,.03]),n+A([-.16-dx,.20,.05]),n+A([-.30-dx,.30,.0+.05*i]),n+A([-.40-dx-l*.3,.38,.06-.07*i])],.042,cloth(*COR,extra=lambda c,cl: mix(cl,H(BONE[0]),((c.S[:,1]>.80)&(np.sin(c.S[:,1]*110)>0))*1.)),up=(0,-.3,1),nt=9,ns=3,cup=.2,prof=((0,.7),(.5,1),(1,1.)),thick=.010))
    P+=legs_(J,TEAL,rs=(.088,.090,.076,.070,.060),wr=())
    for k,yw in(('R',-.25),('L',.62)): F.boot(k,yw,paint(*LEA),paint('3a2c34'),1.34,.80,.076,.052,.150,straps=(.18,.42),strapc=paint(*BONE)); u=u_(J['kn'+k]-J['an'+k]); P+=tuft('bf'+k,J['an'+k]+(J['kn'+k]-J['an'+k])*.80,u,.078,13,.050,.026,seed=7,lean=.35)
    for k,sd in(('R',5),('L',8)): P.append(arm_(J,k,BONE,rs=(.064,.060,.056,.054),upto=.78,seed=sd,wr=(),extra=lambda c,cl: etch(c,cl,((.80,.012,0,0),(.70,.012,8,.035),(.56,.012,8,.035),(.46,.010,0,0))))); u=u_(J['wr'+k]-J['el'+k]); P+=tuft('cf'+k,J['el'+k]+(J['wr'+k]-J['el'+k])*.80,u,.054,11,.042,.022,seed=sd,lean=.35); F.fore(k,sk.p,(.036,.027))
    gx=u_((-.06,-.42,.92)); gc,gx=F.grip('R',gx,sk,LEA[0],cut=.055,r=.0140,L=1.12,hr=.0150,dist=.072); g2=u_((.10,-.1,1.)); F.grip('L',g2,sk,LEA[0],cut=.055,r=.0140,L=1.12,hr=.0150,dist=.072); P+=F.P; F.P=[]
    # boarding hook carved from bone
    R=aim(gc,gc+gx,(1,0,0)); W=lambda x,y,z: gc+R@A([x,y,z]); P.append(tubeP('hft',[W(0,0,-.26),W(0,0,.10),W(0,0,.50)],[.018,.0155,.017],paint(*LEA),7,3)); P.append(tubeP('hkb',[W(0,.03,.50),W(0,-.02,.56),W(0,-.13,.60),W(0,-.24,.53),W(0,-.27,.40)],[.030,.040,.034,.022,.003],paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.sin(c.S[:,1]*26))<.10)*1.)),7,4)); P.append(tubeP('hsp',[W(0,0,.52),W(0,.10,.57),W(0,.15,.60)],[.026,.020,.003],paint(*BONE),6,3))
    for z in(.45,.40,-.20): P.append(ringP('hr%d'%int(z*100),W(0,0,z),gx,.0185,.022,.008,paint(*COR),seg=8))
    # the line in the other hand
    h=J['wrL']+J['hdL']*.080; P.append(ropeP('ln',[h-g2*.55+A([.08,.10,.0]),h-g2*.25+A([.02,.02,0]),h,h+g2*.30,h+g2*1.6+A([.05,.10,0])],.014,('d9a05a','96653c'),7,6)); return P
def foe():
    """a navy lieutenant, frozen solid mid-salute, still giving orders"""
    J=rig(leg=(.36,.36),ank=.085,hipw=.13,tor=.52,sh=.20,arm=(.27,.25),neck=.08,RA=((-.92,-.10,.10),(.62,-.30,.72)),LA=((.8,0,-.6),(.3,-.3,-.8)),RL=((-.10,-.10,-1),(-.05,.05,-1)),LL=((.24,-.10,-1),(.10,.10,-1)),shz=.0,RH=(.55,-.25,.55)); F=Fig(J); n,pl=F.n,F.pl; P=[]; SKN=dict(skin='b9c2d6',skin2='8492b8',blush='8f7fb0',lip='6a6494',lipd='262a52'); sk=Sk('b9c2d6','8492b8')
    ic=pl+A([.0,.02,.24]); 
    def ice(p): q=p-ic; d=np.max([np.abs(q[:,0]+.03*q[:,2])-.36+.10*np.abs(q[:,2])**2*2,np.abs(q[:,1])-.27+.05*q[:,2],np.abs(q[:,2])-.44,(np.abs(q[:,0])*.72+np.abs(q[:,2])*.70)-.52,(np.abs(q[:,0])*.70+np.abs(q[:,1])*.72)-.40,(np.abs(q[:,1])*.72+np.abs(q[:,2])*.70)-.46],0); a,b,_=wor(p,5.5,4); return d*.8+.030*(a-.4)
    def ict(c,cl):
        q=c.P-ic; x,z=q[:,0],q[:,2]; fr=(c.N[:,1]<.35); body=np.maximum(np.abs(x)-np.interp(z,[-.44,-.15,.05,.25,.42],[.20,.17,.155,.20,.17]),-9); m=sst(.05,-.06,body)*fr*.86; k=np.tile(H(NAVY[0]),(c.n,1)); k=mix(k,H('dfe6f0'),(np.abs(x)<.055+.05*np.clip(z,0,1))*1.); k=mix(k,H('d8b070'),((np.abs(np.abs(x)-.085)<.013)&(np.abs((z/.095)%1-.5)<.16))*1.); k=mix(k,H('d9604c'),(np.abs(x+z*.62)<.030)*(z>-.10)*.9); k=mix(k,H('6b4a44'),(np.abs(z+.20)<.028)*1.); cl=mix(cl,k*.62+H(ICE[0])*.38,m); a,b,_=wor(c.P,5.5,4); cr_=sst(.05,.015,b-a); cl=mix(cl,H('f2fafc'),cr_*.75); return mix(cl,H('f6f7fa'),sst(.30,.60,c.N[:,2])*.9)
    P.append(Part('ice',ice,ic-A([.44,.36,.50]),ic+A([.44,.36,.50]),.0095,paint(*ICE,extra=ict,ao=.35),1500,dens=1.0))
    for i,(x,y,z,l,r) in enumerate(((-.27,-.18,-.20,.17,.034),(-.17,-.24,-.33,.15,.030),(.05,-.24,-.40,.20,.036),(.20,-.20,-.33,.24,.040),(.30,-.08,-.18,.16,.034),(-.05,-.25,-.40,.11,.026),(.13,-.23,-.38,.10,.024),(-.33,-.02,-.10,.14,.03))): P.append(Part('ici%d'%i,lambda p,o=ic+A([x,y,z]),l=l,r=r: cone(p,o,o-A([0,0,l]),r,r*.10),ic+A([x,y,z-l])-.05,ic+A([x,y,z])+.05,.006,paint(*ICE),50))
    hc=n+A([-.0,-.050,.225]); f=Face(hc,.158,rz(-.12)@ry(-.06)@rx(-.10),jaw=.58,jawz=-.62,cheek=.68,chin=(0,-.74,-1.02),chinr=(.20,.15,.15),nl=.32,nw=.090,nz=-.44,nup=.04,ex=.34,ez=-.06,ew=.40,hu=(.105,.105),hl=(.055,.055),tilt=(.06,.06),browlift=(-.03,.05),browa=(.22,.18),look=(.0,-.02),ir=.115,pup=.045,iris='d8ecf4',iris2='4a7ac0',mx=(-.17,.17),mz=(-.76,-.735,-.73,-.735,-.76),lu=.03,ll=.05,brow='f2f6fa',lashw=.026,wing=.03,**SKN)
    P+=[f.part(tris=3000),f.balls(glow=.25),f.brows(w=(.050,.070,.050,.010),h=.075)]
    for s in(-1,1):       # frozen moustache and sideburns
        P.append(Part('mu%d'%(s>0),lambda p,s=s: chain(f.q(p),[(s*.02,-1.02,-.56),(s*.26,-1.04,-.60),(s*.48,-.96,-.56)],[.085,.100,.060],.05)*f.S,f.c-f.S*1.5,f.c+f.S*1.5,.0046,paint(*SNOW),200)); 
        for j,(x,l) in enumerate(((.12,.30),(.28,.42),(.44,.34))): o=f.w((s*x,-1.0,-.62)); P.append(Part('mi%d%d'%(s>0,j),lambda p,o=o,l=l: cone(p,o,o-A([0,0,l*f.S]),.012,.0015),o-.08,o+.03,.0035,paint(*ICE),40)); P.append(Part('sb%d%d'%(s>0,j),lambda p,s=s,j=j: ell(f.q(p),(s*(.80-.05*j),-.28-.12*j,-.18-.24*j),(.17,.20,.20))*f.S,f.c-f.S*1.5,f.c+f.S*1.5,.005,paint(*SNOW),110))
    # two-cornered hat with a drift on it, and a bird
    O=f.w((0,.12,.62)); hf=lambda p: (lambda q: np.maximum(np.maximum(poly2(q[:,0],q[:,2],[(-1.75,.02),(-1.55,-.10),(1.55,-.10),(1.75,.02),(1.35,.42),(.62,.98),(0,1.12),(-.62,.98),(-1.35,.42)]),np.abs(q[:,1])-.42+.22*np.abs(q[:,0])/1.7+.16*q[:,2]),-9)*f.S*.8)((p-O)@f.R/f.S)
    P.append(Part('hat',hf,O-f.S*2.,O+f.S*2.,.0062,paint(*NAVY,extra=lambda c,cl: (lambda q: mix(mix(cl,H('d8c08a'),sst(.10,.085,-poly2(q[:,0],q[:,2],[(-1.75,.02),(-1.55,-.10),(1.55,-.10),(1.75,.02),(1.35,.42),(.62,.98),(0,1.12),(-.62,.98),(-1.35,.42)]))*(q[:,1]<0)*1.),H(COR[0]),(np.hypot(q[:,0]-.62,q[:,2]-.42)<.17)*(q[:,1]<0)*1.))((c.P-O)@f.R/f.S)),900)); P.append(Part('dri',lambda p: (lambda q: chain(q,[(-1.25,0,.55),(-.55,0,1.08),(.1,0,1.22),(.70,0,1.02),(1.15,0,.62)],[.10,.24,.27,.23,.10],.15)*f.S*.8)((p-O)@f.R/f.S),O-f.S*1.7,O+f.S*1.8,.0070,paint(*SNOW),420))
    b=O+f.R@(A([.10,-.02,1.62])*f.S); P.append(Part('bird',lambda p: (lambda q: su(ell(q,(0,0,0),(.066,.074,.066)),ell(q,(-.01,-.018,.070),(.046,.048,.044)),.03))(p-b),b-.12,b+.14,.0048,paint('f2efe8','cfd0da',extra=lambda c,cl: (lambda q: mix(cl,H('2b3358'),((q[:,1]>-.030)&(q[:,2]>-.03)|(q[:,2]>.098))*1.))(c.P-b)),420)); P.append(Part('beak',lambda p: fcone(p,b+A([-.014,-.058,.070]),b+A([-.030,-.118,.060]),.024,.004,(.6,1,1)),b-.14,b+.10,.0034,paint('e8803c','c85a34'),60)); P.append(Part('bey',lambda p: np.minimum(ell(p,b+A([-.048,-.040,.082]),(.007,.008,.009)),ell(p,b+A([.026,-.052,.082]),(.007,.008,.009))),b-.08,b+.12,.0020,lambda c: dict(c=np.tile(H('141428'),(c.n,1)),r=.5),60))
    # the saluting arm
    k='R'; P.append(arm_(J,k,NAVY,rs=(.070,.062,.056,.052),upto=.74,seed=9,wr=())); P.append(cuff_(J,k,COR,r=.062,h=.085,flare=.024,at_=.70,trim='d8c08a',th=.012,seg=12)); F.fore(k,sk.p,(.040,.030)); F.open(k,(-.2,-.1,1.),sk,None,r=.0135,L=1.22,curl=(.02,.04,.03),spread=.03,thumb=(.35,.1)); P+=F.P; F.P=[]
    for i,t in enumerate((.35,.6,.85)): o=J['shR']+(J['elR']-J['shR'])*t-A([0,0,.055]); P.append(Part('ai%d'%i,lambda p,o=o: cone(p,o,o-A([0,0,.10-.02*i]),.018,.002),o-.12,o+.03,.0045,paint(*ICE),40))
    P+=legs_(J,('e2e6ee','b8c2d6'),rs=(.084,.086,.074,.066,.054),wr=())
    for k,yw in(('R',-.35),('L',.45)): F.boot(k,yw,paint(*NAVY),paint('1c2444'),1.25,.86,.076,.050,.155,fold=(paint(*COR),.084))
    P+=F.P; F.P=[]; g=ic+A([.30,-.10,-.10]); d=u_((.52,-.30,-.80)); P.append(tubeP('scb',[g-d*.10,g+d*.55],[.022,.014],paint(*STL),6,2)); P.append(tubeP('sch',[g-d*.10,g-d*.26],[.016,.018],paint('d8c08a'),7,2)); P.append(ringP('scg',g-d*.11,d,.050,.012,.008,paint('d8c08a'),seg=10)); return P
def snow(c,cl,x0,seed=2): 
    n_=fbm(c.P,1.1,3,seed)*.7+fbm(c.P,4.,2,seed+1)*.3; e=np.minimum(x0-np.abs(c.P[:,0]),2.); k=sst(.0,.05,n_-.44-.13*e+.0); return mix(cl,H(SNOW[0]),k*1.)
def deck(): return [planks('dk',-2.7,2.7,-3.6,5.2,.30,('d8c4b4','cbb5a8','e2d0c0','bfa8a0'),seed=9,gap=.045,ns=14,nt=20,nail='6a5a6e',relief=.012,wear=lambda c,cl: snow(c,cl,2.7))]
def rails():
    P=[]
    for s in(-1,1):       # bulwark of ribs
        for i in range(8): y=-3.1+1.08*i; P.append(tubeP('rb%d%d'%(s>0,i),[(s*2.80,y,-.30),(s*2.90,y,.35),(s*2.96,y,1.05),(s*2.78,y,1.72),(s*2.42,y,2.10)],[.115,.125,.105,.075,.022],paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),((np.abs(c.S[:,1]-.52)<.008)|(np.abs(c.S[:,1]-.60)<.008)|((np.abs(c.S[:,1]-.56-.022*(np.abs(((c.S[:,0]*6)%1)-.5)*4-1))<.006)))*.9)),7,5))
        P.append(railP(s*2.62,-3.6,s*2.62,5.0,.86,('b49a90','8a7078'),(TEAL[0],),name='rl%d'%(s>0),n=9,top='c9b4a8',cap=.10)); 
        for j in range(2): P.append(ropeP('rr%d%d'%(s>0,j),[(s*(2.94-.09*j),-3.6+1.08*k,1.18+.34*j-.06*(k%2)) for k in range(9)],.022,('d9a05a','96653c'),6,3))
        for i in range(6): y=-2.6+1.5*i+.3*s; P.append(rock('dr%d%d'%(s>0,i),(s*2.42,y,.0),(.32+.1*(i%2),.52,.20+.06*(i%3)),SNOW[0],seed=i,tris=420)); P.append(rock('ds%d%d'%(s>0,i),(s*2.63,y+.4,.90),(.13,.42,.055),SNOW[0],seed=i+9,tris=300))
    P.append(railP(-2.6,5.0,2.6,5.0,.95,('b49a90','8a7078'),(TEAL[0],),name='rf',n=5,top='c9b4a8',cap=.10)); return P
def props():
    P=[]; P+=spar('mast',(-1.45,2.7,0),(-1.45,2.7,6.4),.21,.15,paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.min([np.abs(c.P[:,2]-z-(.030*(np.abs(((c.S[:,0]*7)%1)-.5)*4-1) if w else 0)) for z,w in((.62,0),(.72,1),(.82,1),(.92,0),(1.9,0),(2.0,1),(2.1,0),(2.75,1))],0)<.010)*.9)),((.03,.14),),paint(*TEAL),9)
    P+=spar('yard',(-4.4,2.55,3.45),(1.7,2.55,3.45),.085,.085,paint('b49a90','8a7078'),((.05,.10),(.95,.10)),paint(*TEAL),7)
    # furled sail lashed to the yard, icicles under it
    P.append(tubeP('furl',[(-4.1+5.5*t,2.50+.02*np.sin(t*20),3.30+.045*np.sin(t*23)) for t in np.linspace(0,1,14)],[.12,.20,.17,.21,.18,.22,.17,.12],paint(*COR,extra=lambda c,cl: mix(cl,H(BONE[0]),(np.sin(c.S[:,1]*46)>.3)*1.)),9,2)); 
    for i in range(7): x=-3.8+.82*i; P.append(ringP('lsh%d'%i,(x,2.52,3.34),(1,0,0),.225,.045,.014,paint('d9a05a','96653c'),seg=9))
    rg=np.random.default_rng(3)
    for i in range(26): x=-4.0+5.4*i/25+rg.uniform(-.06,.06); l=rg.uniform(.12,.46); P.append(Part('ic%d'%i,lambda p,x=x,l=l: cone(p,(x,2.48,3.14),(x,2.48,3.14-l),.034,.003),A([x-.05,2.42,3.10-l]),A([x+.05,2.55,3.19]),.011,paint(*ICE),32,dens=.7))
    P.append(tub((1.98,1.35,.40),.80,.29,('b49a90','8a7078'),STL[0],name='b1',tris=700)); P.append(rock('b1s',(1.98,1.35,.82),(.27,.27,.09),SNOW[0],3,300)); P.append(tub((1.75,2.05,.33),.66,.25,('b49a90','8a7078'),STL[0],name='b2',yaw=.6,tris=600)); P.append(rock('b2s',(1.75,2.05,.68),(.23,.23,.08),SNOW[0],5,300)); 
    from p1 import foxmark; fx=lambda q,cl: mix(cl,H(ETCH),(foxmark(q[:,0]/.17,q[:,2]/.17)<0)*(q[:,1]<-.1)*.95); P.append(crateP((-1.95,1.35,.31),.30,.25,('c2aca0','96808a'),mark=fx)); P.append(rock('cs',(-1.95,1.35,.63),(.30,.30,.09),SNOW[0],7,340)); P.append(coil('co',(-1.60,.45,0),.22,.034,5,('d9a05a','96653c'))); P.append(ropeP('st',[(-1.45,2.6,5.),(.8,3.9,2.9),(2.55,4.9,1.1)],.024,('d9a05a','96653c'),6,6)); P.append(ropeP('st2',[(-1.45,2.6,5.),(-2.2,.8,3.2),(-2.6,-1.2,1.0)],.024,('d9a05a','96653c'),6,6)); return P
def bergs():
    P=[]
    for i,(x,y,w,h,s) in enumerate(((-11,26,5.,6.,1),(-20,34,7.,8.,2),(10,30,6.5,9.,3),(19,26,4.,4.2,4),(1.5,44,8.,5.,5),(28,38,7,10,6))): c=A([x,y,-1.6]); s_=A([w,w*.6,h]); P.append(Part('bg%d'%i,lambda p,c=c,s_=s_,s=s: (lambda q: (np.max([np.abs(q[:,0])*.86+np.abs(q[:,2])*.50,np.abs(q[:,1])*.86+np.abs(q[:,2])*.50,np.abs(q[:,0]+q[:,1])*.62+q[:,2]*.42,q[:,2]+.35*q[:,0]*np.sin(s)],0)-.62+.32*(wor(q,2.1,s)[0]-.5))*s_.min()*.6)((p-c)/s_),c-A([w*1.1,w*.75,.3]),c+A([w*1.1,w*.75,h*1.05]),h*.055,paint('e8eef6','b8cce0',extra=lambda k,cl: mix(cl,H('8fb8d4'),sst(.6,.0,k.P[:,2]+1.5)*.8)),260,dens=.10))
    rg=np.random.default_rng(4)
    for i in range(26): a=rg.uniform(-1.1,1.1); r=rg.uniform(6,30); x,y=np.sin(a)*r,np.cos(a)*r; x+=np.sign(x)*3.2; w=rg.uniform(.5,1.6)*(1+r/20); c=A([x,y,-1.42]); P.append(Part('fl%d'%i,lambda p,c=c,w=w,i=i: (lambda q: np.maximum(np.hypot(q[:,0],q[:,1]*1.3)-w*(.75+.35*np.sin(np.arctan2(q[:,0],q[:,1])*3+i)*.5),np.abs(q[:,2])-.13)*.7)(p-c),c-A([w*1.1,w*1.1,.2]),c+A([w*1.1,w*1.1,.2]),w*.075,paint(*SNOW),60,dens=.12))
    return P
def sea(): grid_sea('sea5',amp=.14,seed=15,lam=3.4,level=-1.55,n=150)
SKY=dict(top='#7f9fd0',midc='#c9bcdc',hor='#ffd3bf',mh=.24,sund=[-.55,.14,-1.],sunc='#fff4dc',suns=.9984,sune=.0002,glowc='#ffb0a0',glow=.30,gp=7.,cl='#fbe6e4',cs='#b9b4dc',camt=.55,csoft=.05,cscale=[1.3,11.],ctop=.7,seed=6.6)
SEA=dict(deep='#4a6f9c',midc='#7398bc',lite='#a9bdd6',foam='#f6e4e0',hz='#ecc4c4',hz0=16.,hz1=85.,hard=.8,foamt=.90,glint=.5,sunc='#ffd8c0',sund=[-.55,.16,-1.])
LOOK=dict(sky='#a9b8ec',ground='#c9a0a8',hemi=.58,rim=.55,rimc='#ffc8b0',rimd=[-.7,.4,-.5],emit=1.); LOOKSET=dict(rim=.2)
SCN=dict(set=('rails','props','bergs'),lights=[dict(t='dir',pos=[-4.4,-3.4,3.4],to=[0,.3,.5],c='#ffe0cc',e=.90,s=True,bias=.03,nbias=1.6,blur=2.5,sop=.62),dict(t='omni',pos=[.3,-2.6,1.7],c='#ffe6dc',e=.42,r=5,a=.6)],hh=1.66,fh=1.95,facez=1.27,facefov=18,ppos=[.10,-4.35,1.90],pto=[.05,1.2,1.0],hero=dict(pos=(-.50,-1.30,0),rot=165),foe=dict(pos=(.50,1.15,0),rot=-10))
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); g=globals()[w](); bake2('p5_'+w,g,r,ao=.20 if w in('hero','foe') else .5,floor=0. if w not in('deck','bergs') else None,rays=40)

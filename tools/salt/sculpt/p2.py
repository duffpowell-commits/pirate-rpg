"""2 Old timber: matches the approved sign. Chunky, hand-planed, brushy; dusk amber against navy. Captain = Gunner."""
from salt import *
style('wood',dark='131b33',sh='131b33')
OAK=('8a5a38','5e3a26'); BRS=('9a7a42','5f5a3a'); IRN=('4c5058','2b2f3c'); LEA=('6e4328','452a1e'); RUST=('9c4630','6a2c26'); MOSS=('5c7058','374a42'); WOOL=('c2ab86','8e785c'); HEMP=('b08f5e','6f5636'); SLATE=('3f5566','2a3a4c')
SKIN=dict(skin='c4805a',skin2='8e4c38',blush='b0442e',lip='8c4236',lipd='32141a')
def beard2(f):
    L=[]; rg=np.random.default_rng(5)
    for x in np.linspace(-.60,.60,7): e=1-abs(x)/.75; L.append(([(x,-.60+.35*abs(x),-.52-.05*e),(x*1.20,-.86+.35*abs(x),-.92),(x*1.28+.04*np.sin(x*9),-.86+.2*abs(x),-1.42-.42*e),(x*1.00+.05*np.sin(x*7),-.72,-1.86-.70*e)],.25))
    for sg in(-1,1):
        L.append(([(sg*.78,-.12,-.05),(sg*.90,-.18,-.50),(sg*.98,-.30,-1.00),(sg*1.12,-.36,-1.42)],.23)); L.append(([(sg*.05,-1.00,-.56),(sg*.30,-1.10,-.62),(sg*.62,-1.02,-.72),(sg*.95,-.88,-.58),(sg*1.12,-.84,-.36)],.165))
        L.append(([(sg*.80,.30,-.10),(sg*.96,.36,-.50),(sg*.98,.34,-.92)],.24))
        for x in(.18,.52): L.append(([(sg*x,1.06-.25*x,.10),(sg*x*1.15,1.12-.2*x,-.42),(sg*x*1.25,1.16,-.98-.2*(x<.3))],.26))
    return hairbunch(f,L,'a8a096','5a5048','d8cfbc',prefix='bd',ridge=.20,flat=.52,sub=5,seg=8)
def hero():
    J=rig(leg=(.250,.235),ank=.090,hipw=.115,tor=.43,sh=.235,arm=(.235,.215),neck=.045,lean=(-.02,-.02),RA=((-.55,-.40,-.50),(.02,-.55,.88)),LA=((.72,.0,-.62),(-.42,-.66,-.30)),RL=((-.22,-.06,-1),(-.05,.06,-1)),LL=((.26,-.08,-1),(.08,.08,-1)),shz=.0,LH=(-.75,-.55,-.2)); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk(SKIN['skin'],SKIN['skin2'])
    hc=J['head']+A([.0,-.055,.135]); f=Face(hc,.160,rz(.12)@ry(.07)@rx(.03),jaw=.64,jawz=-.56,cheek=.76,chin=(0,-.70,-.86),chinr=(.24,.18,.15),nl=.20,nw=.135,nz=-.36,nup=-.01,ex=.36,ez=-.03,ew=.36,hu=(.095,.080),hl=(.055,.050),tilt=(-.03,-.03),browlift=(.02,-.05),browa=(-.10,-.02),look=(-.03,.0),ir=.110,pup=.050,iris='6f8f98',iris2='2c4450',mx=(-.18,.18),mz=(-.655,-.66,-.66,-.65,-.63),lu=.03,ll=.06,brow='d2c8b4',browp=[(.06,.13),(.28,.23),(.54,.22),(.80,.10)],lashw=.018,wing=.0,muz=.03,**SKIN,
      extra=lambda s,c,q,col: mix(mix(col,H('8a3a2c'),np.exp(-((q[:,0]/.15)**2+((q[:,2]+.36)/.13)**2))*(q[:,1]<-.8)*.55),H('4a3a38'),sst(.56,.66,fbm(q,9,3,4))*np.exp(-(((q[:,0]-.52)/.22)**2+((q[:,2]+.22)/.2)**2))*.55*(q[:,1]<-.2)))
    P+=[f.part(),f.balls(),f.brows(w=(.060,.090,.080,.012),h=.085)]; P+=beard2(f)
    # rope bindings round the beard tail
    for z,r in((-1.72,.36),(-2.10,.27)): 
        c=f.w((.0,-.76,z)); 
        for i in range(3): P.append(ropeP('bw%d%d'%(int(-z*10),i),[c+f.R@A([np.sin(a)*r,-np.cos(a)*r*.62,.075*i])*f.S for a in np.linspace(0,2*np.pi,13)],.0085,HEMP,6,2))
    # knitted cap, rolled brim
    kn=lambda c,cl: cl*(.80+.30*(np.sin(np.arctan2(f.q(c.P)[:,0],-f.q(c.P)[:,1])*38)>-.1))[:,None]
    P.append(Part('kcap',lambda p: (lambda q: np.maximum(su(ell(q,(0,.12,.42),(1.06,1.13,.88)),ell(q,(.30,.55,1.12),(.48,.50,.36)),.35),-(q[:,2]-.30+.18*q[:,1])))(f.q(p))*f.S*.85,f.c-f.S*1.6,f.c+f.S*2.,.0036,paint(*MOSS,extra=kn),1300)); P.append(Part('kbrm',lambda p: (lambda q: (np.sqrt(np.maximum(np.hypot(q[:,0]/1.06,(q[:,1]-.10)/1.13)-1.0,-9)**2*1.2+((q[:,2]-.34+.18*q[:,1])/1.15)**2)-.155))(f.q(p))*f.S*.8,f.c-f.S*1.7,f.c+f.S*1.7,.0036,paint('74866a','46584a',extra=kn),900)); P+=hoop(f,-1,z=-.42,x=.98,r=.12,th=.030,col=paint(*BRS))
    # barrel body, striped shirt, leather apron
    bod=F.torso((.205,.165),(.205,.190),(.180,.165),sl=.072,zc=.62,zw=.30); F.neck(.070,sk.p,.02)
    F.add('shirt',lambda p: np.maximum(bod(p)-.010,(p-n)[:,2]+.0),pl-A([.27,.27,.12]),n+A([.32,.27,.03]),.0048,paint(*WOOL,.9,extra=lambda c,cl: mix(cl,H(RUST[0]),(np.sin((c.P-pl)[:,2]*115)>.25)*.95)),1900)
    def ap(p): k=p-pl; x=np.abs(bod.x(k)); return np.maximum(np.maximum(np.abs(bod(p)-.026)-.008,k[:,2]-.31),np.where(k[:,1]<.02,(x-np.interp(k[:,2],[-.1,.12,.22,.31],[.215,.215,.12,.105]))*.8,9))
    F.add('apron',ap,pl-A([.28,.30,.02]),pl+A([.28,.05,.34]),.0044,paint(*LEA,extra=lambda c,cl: (lambda k: mix(mix(cl,H(HEMP[0]),(np.abs(np.abs(k[:,2]-.292))<.006)*(np.sin(k[:,0]*260)>0)*1.),H('241a1e'),sst(.55,.68,fbm(c.P,7,3,8))*.6))(c.P-pl)),1700); P+=F.P; F.P=[]
    P.append(skirtP('apsk',pl+A([0,0,.012]),-1.35,1.35,[(0,.222),(.4,.250),(1,.285)],.30,cloth(*LEA,seed=4,extra=lambda c,cl: mix(cl,H('241a1e'),sst(.55,.66,fbm(c.P,7,3,8))*.6)),n=5,amp=.016,seed=3,thick=.012,ns=44,nt=12,sq=1.10))
    F.belt('belt',.035,.0,.034,paint('4a2c20','2f1c1a'),.046,.012,bod); bq=F.front(0,.035,o=.060); F.buck('bk',bq,np.eye(3),paint(*BRS),.052,.044,.010); P.append(beltP('bando',J,bod,((0,0,.20),(-.62,0,.78)),.030,paint('4a2c20','2f1c1a'),.043,.009))
    for i in range(5):       # powder horns on the strap: small wooden cartridges
        x=-.135+.068*i; z=.20+x*.79; q=F.front(x,z,o=.052); P.append(Part('cart%d'%i,lambda p,q=q: cyl(p,q+A([0,-.014,-.036]),q+A([0,-.014,.030]),.019,.006),q-.06,q+.06,.003,paint(*OAK),160)); P.append(ballP('crt%d'%i,q+A([0,-.014,.036]),(.016,.016,.012),paint(*BRS),90))
    P+=F.P; F.P=[]; P+=legs_(J,SLATE,rs=(.110,.114,.098,.090,.078),wr=((.62,4,.012,.075),(.12,2,.008,.06)))
    for k,yw in(('R',-.38),('L',.42)): F.boot(k,yw,paint(*LEA),paint('2a1c1c'),1.55,.92,.098,.060,.150,fold=(paint('8a5a38','5e3a26'),.112),straps=(.30,),strapc=paint('3a2420'),buck=paint(*BRS),frill=.006)
    for k,sd in(('R',5),('L',8)):
        P.append(armP('slv'+k,[J['sh'+k]-A([(-1 if k=='R' else 1)*.03,0,0]),J['sh'+k]+(J['el'+k]-J['sh'+k])*.4,J['el'+k]-(J['el'+k]-J['sh'+k])*.10],[.072,.086,.078],cloth(*WOOL,seed=sd,extra=lambda c,cl: mix(cl,H(RUST[0]),(np.sin(c.S[:,1]*24)>.25)*.95)),wr=((.5,3,.008,.18),),seg=20,nt=18,seed=sd,up=(0,-1,0))); F.roll(k,paint(*WOOL),r=.066,t=.024); F.fore(k,paint(SKIN['skin'],SKIN['skin2'],extra=lambda c,cl,k=k: mix(cl,H('33465a'),(np.abs(np.sin((c.P-J['el'+k])@u_(J['wr'+k]-J['el'+k])*62))<.20)*(k=='L')*.8)),(.062,.044)); F.cuff(k,paint(*LEA),.70,1.0,(.054,.050),lip=.006,disp=None)
    # hand mortar on the shoulder
    gx=u_((-.12,.52,.62)); gc,gx=F.grip('R',gx,sk,None,r=.0185,L=1.42,hr=.022,dist=.080); fistP(F,'L',sk.p,(.1,-.9,.3),1.42,.0185); P+=F.P; F.P=[]
    R=aim(gc,gc+gx,(1,0,0)); W=lambda x,y,z: gc+R@A([x,y,z]); P.append(tubeP('stock',[W(0,.02,-.20),W(0,0,-.10),W(0,0,.02),W(0,-.01,.16)],[.040,.026,.026,.050],paint(*OAK,st=(.3,.3,.3)),12,4))
    P.append(tubeP('bore',[W(0,-.01,.12+.42*t) for t in np.linspace(0,1,9)],np.interp(np.linspace(0,1,17),[0,.06,.10,.5,.80,.90,.97,1.],[.062,.075,.062,.058,.074,.098,.104,.094]),paint(*IRN,extra=lambda c,cl: mix(cl,H(BRS[0]),(np.min([np.abs(c.S[:,1]-t) for t in(.08,.52,.95)],0)<.022)*1.)),16,3)); P.append(Part('mouth',lambda p: cyl(p,W(0,-.01,.535),W(0,-.01,.546),.074,.004),W(0,0,.54)-.10,W(0,0,.54)+.10,.004,paint('0c0c14'),90)); P+=[tubeP('lckk',[W(.03,.03,.10),W(.055,.07,.13),W(.045,.10,.10)],[.012,.010,.007],paint(*BRS),6,3)]
    return P
def foe():
    """a hermit crab that moved into a tavern barrel"""
    P=[]; SH_=('b4593a','7a3228'); TIP=('d9b48a','a5724a'); BLU=('3d6470','274550'); cr=paint(*SH_,extra=lambda c,cl: mix(mix(cl,H(TIP[0]),sst(.60,.72,fbm(c.P,22,3,2))*.55),H(BLU[0]),sst(.52,.64,fbm(c.P,4.5,2,7))*.6))
    # the house: barrel on its side, tipped up at the back
    C_=A([.04,.36,.84]); T=rx(np.pi/2-.30)@rz(0.); q_=lambda p: (p-C_)@T    # local z runs front(+?) to back
    P.append(tub(C_,1.02,.50,OAK,'6a5a3c',name='brl',bulge=1.16,tilt=T,n=17,tris=3200,hw=.036,lid=False,mark=lambda q,cl: mix(cl,np.tile(H('6b4630'),(len(q),1))*(.75+.5*((np.sin(np.floor(q[:,0]/.115)*12.9)*437.5)%1))[:,None]*(1-.6*sst(.44,.49,np.abs((q[:,0]/.115)%1-.5)))[:,None]*1.25,(np.abs(q[:,2])>.490)*(ln(q[:,:2])<.49)*1.))); fr=u_(T@A([0,0,1.])); s_=-1 if fr[1]>0 else 1; fr=fr*s_; fc=C_+fr*.51; U=u_(A([0,0,1.])-fr*fr[2]); X=np.cross(fr,U)*-1; X=X if X[0]>0 else -X
    E=lambda x,z,o=0.: fc+X*x+U*z+fr*o; Rm=np.stack([X,-fr,U],1)
    # upper window with shutters and a curtain, door below hidden by the crab
    loc=lambda p: (p-fc)@Rm
    P.append(Part('win',lambda p: (lambda q: np.min([np.maximum(np.maximum(np.abs(q[:,0])-.135,np.abs(q[:,2]-.20)-.115),-np.maximum(np.abs(q[:,0])-.105,np.abs(q[:,2]-.20)-.085))+0,box(q,(0,0,.20),(.010,.02,.09),.004),box(q,(0,0,.20),(.11,.02,.010),.004),box(q,(-.20,-.01,.20),(.060,.014,.112),.006,ry(.0)),box(q,(.20,-.01,.20),(.060,.014,.112),.006),box(q,(0,-.05,.075),(.17,.06,.016),.006)],0))(loc(p)) if False else (lambda q: np.maximum(np.min([np.maximum(np.maximum(np.abs(q[:,0])-.135,np.abs(q[:,2]-.20)-.115),-np.maximum(np.abs(q[:,0])-.105,np.abs(q[:,2]-.20)-.085)),np.maximum(np.abs(q[:,0])-.010,np.abs(q[:,2]-.20)-.09),np.maximum(np.abs(np.abs(q[:,0])-.20)-.058,np.abs(q[:,2]-.20)-.112),np.maximum(np.abs(q[:,0])-.18,np.abs(q[:,2]-.075)-.018)],0),np.abs(q[:,1])-np.where(q[:,2]<.095,.060,.026)))(loc(p)),*bbox(.03,E(-.27,.05,.07),E(.27,.33,-.04),E(-.27,.33),E(.27,.05)),.0055,paint(*BLU,extra=lambda c,cl: (lambda q: mix(cl,H(BRS[0]),(np.abs(q[:,0])<.14)*1.))(loc(c.P))),1100))
    P.append(Part('pane',lambda p: (lambda q: np.maximum(np.maximum(np.abs(q[:,0])-.108,np.abs(q[:,2]-.20)-.088),np.abs(q[:,1]+.004)-.006))(loc(p)),*bbox(.03,E(-.12,.10),E(.12,.30),E(-.12,.30),E(.12,.10)),.006,lambda c: (lambda q: dict(c=mix(np.tile(H('f2b45a'),(c.n,1)),H('a83a2c'),(np.abs(q[:,0])>.108*(.35+.65*sst(.12,.29,q[:,2])))*1.),e=.30*(np.abs(q[:,0])<.108*(.35+.65*sst(.12,.29,q[:,2]))),r=.9))(loc(c.P)),80))
    top=C_+A([.20,.02,.50]); P.append(tubeP('chim',[top-A([0,0,.10]),top+A([.02,0,.12]),top+A([.0,.02,.26])],[.050,.050,.056],paint(*IRN),10,3)); P.append(Part('chcap',lambda p: np.maximum(cone(p,top+A([0,.02,.265]),top+A([0,.02,.35]),.085,.02),-(p[:,2]-top[2]-.262)),top+A([-.1,-.1,.27]),top+A([.1,.12,.42]),.005,paint(*IRN),260))
    for i,(x,z,r) in enumerate(((.02,.46,.045),(.07,.56,.062),(.16,.68,.080))): P.append(ballP('smk%d'%i,top+A([x,.03,z]),r,paint('b9aa9c','8a8088'),160))
    sg=E(-.62,.16,.02); P.append(Part('sbar',lambda p: cone(p,E(-.36,.36,-.10),E(-.74,.40,.0),.016,.014),*bbox(.04,E(-.36,.36,-.10),E(-.74,.40)),.005,paint(*IRN),100)); sb=E(-.62,.20,0.)
    P.append(Part('sign',lambda p: (lambda q: np.maximum(box(q,(0,0,0),(.115,.018,.10),.02),-9+0*q[:,0]))((p-sb)@Rm),sb-.17,sb+.17,.005,paint('a87848','7a5232',extra=lambda c,cl: (lambda q: mix(cl,H('3a2420'),(np.minimum(np.maximum(np.maximum(np.abs(q[:,0]+.012)-.042,np.abs(q[:,2]+.004)-.048),-9),np.abs(np.hypot(q[:,0]-.036,q[:,2]+.0)-.026)-.008)<0)*1.))((c.P-sb)@Rm)),300)); P+=[ropeP('sr%d'%i,[sb+X*x+U*.09,sb+X*x+U*.19],.007,HEMP,6,2) for i,x in enumerate((-.08,.08))]
    # the crab
    b=A([0,-.36,.46]); P.append(Part('body',lambda p: su(su(ell(p,b,(.27,.24,.19)),ell(p,b+A([0,-.14,-.02]),(.20,.15,.13)),.08),ell(p,b+A([0,.18,.05]),(.22,.22,.18)),.1)-.010*fbm(p,16,3,3),b-A([.34,.36,.26]),b+A([.34,.46,.30]),.007,cr,1700))
    for s in(-1,1):          # eye stalks, heavy lids: unimpressed
        a=b+A([s*.085,-.17,.12]); e=b+A([s*.120,-.25,.36]); P.append(tubeP('stk%d'%(s>0),[a,(a+e)/2+A([s*.02,.02,0]),e],[.036,.027,.034],cr,10,3)); 
        def eye(c,e=e): d=nz(c.P-e); g=u_((-.05,-1,.02)); k=d@g; x=np.arccos(np.clip(k,-1,1)); hl=np.arccos(np.clip(d@u_((-.28,-.92,.30)),-1,1)); cl=mix(np.tile(H('f0dfae'),(c.n,1)),H('8a5a20'),sst(.62,.56,x)); cl=mix(cl,H('100c14'),sst(.36,.31,x)); return dict(c=mix(cl,[1,1,1],sst(.15,.11,hl)),e=.18,r=.4)
        P.append(ballP('eye%d'%(s>0),e+A([0,0,.035]),.066,eye,500)); ec=e+A([0,0,.035]); P.append(Part('lid%d'%(s>0),lambda p,ec=ec,s=s: np.maximum(np.abs(ell(p,ec,(.074,.074,.074)))-.006,-(p-ec)@u_((s*.22,-.30,1.))+.012),ec-.09,ec+.09,.003,paint('9a4630','6a2c26'),420))
    for i in range(4): a=b+A([-.10+.067*i,-.27,-.03]); P.append(tubeP('mou%d'%i,[a,a+A([(-1)**i*.02,-.06,-.06]),a+A([(-1)**i*.01,-.05,-.15])],[.024,.020,.007],paint(*TIP),8,3))
    for s in(-1,1): a=b+A([s*.06,-.24,.05]); P.append(tubeP('ant%d'%(s>0),[a,a+A([s*.16,-.12,.30]),a+A([s*.42,-.05,.42]),a+A([s*.66,.05,.34])],[.011,.008,.006,.002],paint(*RUST),6,5))
    def claw(s,big):
        sh=b+A([s*.22,-.12,-.04]); el=sh+A([s*.26,-.08,.10]) if big else sh+A([s*.20,-.14,-.02]); w=el+(A([s*.0,-.22,.10]) if big else A([-s*.02,-.20,.06])); k=1. if big else .60; d=u_((-s*.15,-.62,.72)) if big else u_((-s*.3,-.95,.12)); X_=u_(np.cross(d,(0,-1,.6)))*1.; Y_=np.cross(d,X_); Rr=np.stack([X_,Y_,d],1); L=lambda p: ((p-w)@Rr)/k
        def g(p): 
            q=L(p); q0=q[:,0]*s; palm=ell(q,(0,0,.13),(.135,.095,.165)); fin=chain(np.stack([q0,q[:,1],q[:,2]],1),[(-.075,0,.20),(-.125,0,.32),(-.070,0,.43),(.0,0,.47)],[.066,.056,.040,.014],.03); th=chain(np.stack([q0,q[:,1],q[:,2]],1),[(.085,0,.17),(.150,0,.27),(.120,0,.37),(.055,0,.43)],[.052,.044,.030,.011],.02); d_=su(palm,fin,.05); return su(d_,th,.02)*k*.85-.006*fbm(p,24,2,4)
        P.append(Part('claw%d'%(s>0),g,*[f_(w-.36*k*A([1,1,.6]) if f_ is A else w+.0) if False else v for f_,v in((A,w-A([.30,.34,.20])*k-.05),(A,w+A([.30,.28,.52])*k+.05))],.0065 if big else .005,paint(*SH_,extra=lambda c,cl: mix(mix(cl,H(TIP[0]),sst(.30,.40,L(c.P)[:,2])*.9),H(BLU[0]),sst(.55,.65,fbm(c.P,5,2,7))*.5)),2200 if big else 1200)); P.append(tubeP('ca%d'%(s>0),[sh,(sh+el)/2+A([0,0,.03]),el],[.060*k+.02,.062*k+.02,.066*k+.02],cr,12,3)); P.append(tubeP('cb%d'%(s>0),[el,(el+w)/2+A([s*.02,0,0]),w+d*.02],[.062*k+.02,.066*k+.02,.050*k+.01],cr,12,3)); return w,Rr,k
    claw(1,True); w,Rr,k=claw(-1,False)
    mg=w+Rr@A([0,0,.40])*k; P.append(tub(mg+A([-.0,-.05,.04]),.20,.080,('a87848','7a5232'),'6a5a3c',name='mug',bulge=1.0,n=9,tris=700,hw=.012)); P.append(Part('foam',lambda p: ell(p,mg+A([0,-.05,.135]),(.084,.084,.038))-.012*fbm(p,40,2,3),mg+A([-.11,-.16,.08]),mg+A([.11,.06,.20]),.004,paint('efe2c4','cbb890'),300)); P.append(tubeP('mugh',[mg+A([-.075,-.05,.10]),mg+A([-.145,-.05,.08]),mg+A([-.145,-.05,.0]),mg+A([-.075,-.05,-.02])],[.014]*4,paint(*BRS),8,3))
    for s in(-1,1):
        for i,(y,x1,x2,yy) in enumerate(((-.36,.42,.60,-.52),(-.22,.50,.74,-.20),(-.06,.44,.66,.16))): a=b+A([s*.20,y+.36,-.08]); kn=A([s*x1,y,.50-.05*i]); an=A([s*(x1+.13),(y+yy)/2,.26]); ft=A([s*x2,yy,.005]); P.append(tubeP('lg%d%d'%(s>0,i),[a,kn,an,ft],[.062,.058,.044,.010],cr,10,5))
    return P
BD=('9a6a44','8a5c3a','a5754c','7f5636')
def deck(): return [planks('dk',-2.7,2.7,-3.6,5.0,.34,BD,seed=5,gap=.06,ns=20,nt=30,cam=.0,relief=.016,wear=lambda c,cl: mix(mix(cl,H('6d7f72'),sst(.60,.70,fbm(c.P,2.2,3,4))*.45),np.minimum(cl*1.5+.05,1),sst(.62,.74,fbm(c.P*A([1,.2,1]),9,3,9))*.5))]
def post(c,h,r,seed=0,name='pst'):
    c=A(c,float); al=H('6f8f80'); P=[pt(name,lambda q: np.maximum(ln(q[:,:2])-r*(1+.10*np.sin(np.arctan2(q[:,1],q[:,0])*3+seed))-.02*fbm(q*A([1,1,.2])+seed,9,2,seed)+.015*sst(.46,.5,np.abs(((np.arctan2(q[:,1],q[:,0])/(2*np.pi)*7)%1)-.5)),np.abs(q[:,2]-h/2+.4)-h/2-.4)*.8,c,(r*1.3,r*1.3,-1.6,h+.02),max(.010,r*.07),paint(*OAK,st=(1,1,.12),seed=seed,extra=lambda k,cl: mix(cl,al,sst(.55,.66,fbm(k.P,5,3,seed+4))*.6)),1300)]; P.append(pt(name+'c',lambda q: np.maximum(ln(q[:,:2])-r*1.18,np.abs(q[:,2]-h+.045)-.055)*.8,c,(r*1.3,r*1.3,h-.12,h+.02),.008,paint(*BRS,extra=lambda k,cl: mix(cl,H('5f8a7c'),sst(.50,.62,fbm(k.P,12,3,seed+2))*.75)),420))
    for i in range(4): P.append(ropeP(name+'r%d'%i,[c+A([np.sin(a)*(r*1.16),np.cos(a)*(r*1.16),h*.50+.055*i+.05*np.sin(a+i)]) for a in np.linspace(0,2*np.pi,13)],.026,HEMP,8,2))
    return P
def rails():
    P=[]
    for i,(x,y,h,r) in enumerate(((2.45,-1.1,1.02,.17),(2.45,1.55,1.10,.18),(2.45,4.4,1.15,.18),(-.4,5.1,1.0,.16))): P+=post((x,y,0),h,r,i,'ps%d'%i)
    for i,(a,b) in enumerate((((2.45,-1.1,.62),(2.45,1.55,.68)),((2.45,1.55,.68),(2.45,4.4,.70)),((2.45,4.4,.70),(-.4,5.1,.60)))): m=(A(a)+A(b))/2-A([0,0,.24]); P.append(ropeP('sw%d'%i,[a,m,b],.030,HEMP,8,8))
    # chandler's shed wall on the left
    def wal(q): x=q[:,1]; g=np.abs((x/.30)%1-.5); return np.maximum(np.abs(q[:,0]+.02*np.sin(np.floor(x/.30)*7))-.05+.014*sst(.44,.5,g),np.maximum(np.abs(x)-1.75,np.abs(q[:,2]-1.35)-1.35))*.8
    P.append(pt('wall',wal,(-2.75,2.55,0),(.12,1.78,-.01,2.72),.022,paint('7c5a44','553b34',st=(1,1,.12),extra=lambda k,cl: mix(cl,H('6f8f80'),sst(.55,.7,fbm(k.P,3,3,4))*.40)),2600)); 
    for i,(y,z0,z1) in enumerate(((.86,0,2.85),(4.24,0,2.85))): P.append(beam('wp%d'%i,(-2.66,y,z0),(-2.66,y,z1),.10,.10,paint(*OAK,st=(1,1,.12)),i,260))
    P.append(beam('wt',(-2.62,.6,2.72),(-2.62,4.5,2.78),.11,.12,paint(*OAK,st=(1,.12,1)),4,300))
    # shingled awning
    for r in range(4): 
        for j in range(9): y=.62+j*.43+.2*(r%2); x=-2.72+.25*r; z=2.62-.13*r; P.append(Part('sh%d_%d'%(r,j),(lambda c,yw: lambda p: box((p-c)@ry(.50)@rz(yw),(0,0,0),(.19,.205,.020),.012))(A([x+.1,y,z]),.06*np.sin(j*5+r)),A([x-.14,y-.25,z-.16]),A([x+.34,y+.25,z+.14]),.013,paint(('8a5a44','6f4a3c','7c5648')[(j+r*2)%3],None,st=(.2,1,1),seed=j+r),90))
    P.append(beam('br1',(-2.62,.86,1.95),(-1.80,.86,2.22),.05,.05,paint(*OAK),7,120)); P.append(beam('br2',(-2.62,4.24,1.95),(-1.80,4.24,2.22),.05,.05,paint(*OAK),8,120)); return P
def props():
    from p1 import foxmark
    style('wood',dark='131b33',sh='131b33'); fx=lambda q,cl: mix(cl,H('2e1c1c'),(foxmark(q[:,0]/.17,q[:,2]/.17)<0)*(q[:,1]<-.1)*.95)
    P=[crateP((-2.02,.55,.32),.31,-.30,('9a6a44','6a4430'),brass=BRS[0],mark=fx,name='c1'),crateP((-2.12,1.30,.27),.26,.12,('8a5c3a','5e3c2a'),brass=BRS[0],name='c2'),tub((-2.05,2.15,.45),.90,.33,('9a6a44','6a4430'),'7a6a40',name='b1'),tub((-2.10,2.95,.42),.84,.30,('8a5c3a','5e3c2a'),'7a6a40',name='b2',yaw=.5),tub((1.75,3.95,.34),.66,.26,('9a6a44','6a4430'),'7a6a40',name='b3',yaw=.5,tilt=ry(np.pi/2))]
    P.append(coil('co1',(1.72,.35,0),.26,.036,5,HEMP)); P.append(coil('co2',(-1.45,3.55,0),.20,.030,4,HEMP))
    # block and tackle hung under the awning
    c=A([-1.86,1.5,1.62]); P.append(ropeP('tk',[c+A([0,0,.95]),c+A([0,0,.20])],.020,HEMP)); P.append(Part('blk',lambda p: np.maximum(ell(p,c,(.085,.12,.17)),-np.maximum(np.abs(p[:,0]-c[0])-.022,np.abs(p[:,2]-c[2])-.11)),c-.2,c+.2,.007,paint(*OAK),500)); P.append(tubeP('hok',[c-A([0,0,.15]),c-A([0,0,.24]),c-A([0,.07,.31]),c-A([0,.13,.24])],[.018,.020,.018,.007],paint(*IRN),8,4)); 
    # anchor leaning on the wall
    a0=A([-2.42,3.72,.08]); T=ry(.24); W=lambda y,z: a0+T@A([0,y,z]); P.append(tubeP('ank',[W(0,.02),W(0,1.30)],[.045,.035],paint(*IRN),10,4)); P.append(tubeP('anf',[W(-.46,.40),W(-.30,.12),W(0,.0),W(.30,.12),W(.46,.40)],[.018,.045,.055,.045,.018],paint(*IRN,extra=lambda c,cl: mix(cl,H('9c5a38'),sst(.5,.62,fbm(c.P,9,3,2))*.7)),10,4)); P.append(tubeP('ans',[W(-.34,1.12),W(.34,1.12)],[.032,.032],paint(*OAK),8,3)); P.append(tubeP('anr',[W(.09*np.sin(a),1.40-.09*np.cos(a)) for a in np.linspace(0,2*np.pi,11)],[.016]*3,paint(*IRN),6,2)); return P
def sea(): grid_sea('sea2',amp=.13,seed=8,lam=3.2,level=-1.15)
def far():
    ridge('far2a',[(-120,-2),(-90,9),(-60,13),(-40,7),(-22,3),(-10,-2)],y=95,rough=5,seed=3,base=-2); ridge('far2',[(8,-2),(20,4),(34,9),(52,15),(80,9),(110,5),(135,-2)],y=110,rough=6,seed=5,base=-2)
SKY=dict(top='#1c2c52',midc='#6d5a78',hor='#f0a35c',mh=.34,sund=[-.62,.10,-1.],sunc='#ffe2a0',suns=.9992,sune=.0002,glowc='#ff9a4a',glow=.55,gp=9.,cl='#e8906a',cs='#4a4668',camt=.50,csoft=.16,cscale=[1.6,9.],ctop=.75,seed=5.1)
SEA=dict(deep='#16264a',midc='#2a4868',lite='#6a6f7e',foam='#f0b070',hz='#d8905e',hz0=14.,hz1=85.,hard=.35,foamt=.93,glint=.5,sunc='#ffb060',sund=[-.62,.12,-1.])
LOOK=dict(sky='#5a6ea0',ground='#8a5238',hemi=.62,rim=.95,rimc='#ff9a4c',rimd=[-.7,.35,-.7],emit=1.6); LOOKSET=dict(rim=.35)
SCN=dict(set=('rails','props'),lights=[dict(t='dir',pos=[-4.6,-3.2,3.3],to=[0,.4,.6],c='#ffb878',e=1.18,s=True,bias=.03,nbias=1.4,blur=1.4),dict(t='omni',pos=[1.6,-3.4,2.4],c='#6f8cc8',e=.55,r=9,a=.7)],hh=1.52,fh=1.75,facez=1.20,facefov=18,hdx=-.02,
  far=[dict(mesh='far2a',id='bg',shader='flatc',notex=True,p=dict(a='#7a5668',b='#4a4468',y0=-2.,y1=12.),shadow=False),dict(mesh='far2',id='bg',shader='flatc',notex=True,p=dict(a='#8a5c62',b='#4c4668',y0=-2.,y1=14.),shadow=False)],ppos=[.10,-4.25,1.80],pto=[.05,1.2,.86],hero=dict(pos=(-.55,-1.35,0),rot=165),foe=dict(pos=(.55,1.5,0),rot=-14))
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); g=globals()[w](); bake2('p2_'+w,g,r,ao=.22 if w in('hero','foe') else .5,floor=0. if w!='deck' else None,rays=40)

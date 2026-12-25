"""1 Comic broadside: clean line, two flat tones, hard noon light, wedge shapes. Captain = Duelist."""
from salt import *
style('flat',dark='2a2a5e',sh='2a2a5e')
CORAL=('d8503f','b23a36'); NAVY=('27356b','1c2750'); CREAM=('f3e6c8','d9c49c'); TEAL=('2f8f8c','226e70'); LEA=('7a4327','59301d'); STEEL=('b9c6cc','8796a2'); BRS=('c39a4e','94713a')
SKIN=dict(skin='a9693f',skin2='7a4430',blush='b8492f',lip='a83a3a',lipd='3a1018')
def hair1(f):
    L=[]; rg=np.random.default_rng(3)
    # a crest swept up and back to her left, big wedges
    for x,w,h,b in ((-.55,.30,.95,.75),(-.25,.36,1.35,.95),(.10,.38,1.60,1.05),(.45,.36,1.50,1.10),(.72,.30,1.10,1.0)): L.append(([(x*.75-.15,-.72,.92),(x*.9,-.80,1.05+h*.32),(x+.35,-.35,1.15+h*.55),(x+.85,.30,1.10+h*.50),(x+1.35,.90,.85+h*.32)],w))
    for x,w,h in ((-.70,.30,.55),(-.40,.36,.95),(0,.40,1.15),(.40,.40,1.05),(.75,.34,.70)): L.append(([(x*.8,-.25,1.12),(x*.95+.1,.05,1.25+h*.35),(x+.45,.55,1.10+h*.42),(x+.95,1.10,.70+h*.30),(x+1.30,1.55,.25+h*.1)],w))
    for az in range(80,281,22): a=az+rg.uniform(-5,5); L.append(([shell(a,40,.0),shell(a,75,.12),shell(a,108,.22),shell(a+12,140,.10+.12*rg.random())],.30))
    for az,e in ((72,118),(-74,112)): L.append(([shell(az,48,.0),shell(az,80,.08),shell(az+4,e,.04)],.16))
    P=hairbunch(f,L,'d9dde6','6d7796','fbfbff',ridge=.22,flat=.46,sub=5,seg=8,streak=lambda i: '35304a' if i in(1,6) else None); P.append(Part('cap',lambda p: (lambda q: np.minimum(np.maximum(ell(q,(0,.14,.31),(1.0,1.08,1.02)),-(q[:,2]+.20-1.05*np.clip(-q[:,1]-.05,0,1))),np.maximum(ell(q,(0,.13,.31),(1.04,1.14,1.07)),np.abs(q[:,2]-.58-.10*q[:,1])-.15))*f.S*.9)(f.q(p)),f.c-f.S*1.5,f.c+f.S*1.7,.0028,paint('6d7796',None,.9,extra=lambda c,cl: (lambda q: mix(cl,mix(np.tile(H(TEAL[0]),(c.n,1)),H('f3e6c8'),(np.hypot((np.arctan2(q[:,0],-q[:,1])*5)%1-.5,((q[:,2]-.58-.10*q[:,1])*5.5)%1-.5)<.20)*1.),(np.abs(q[:,2]-.58-.10*q[:,1])<.17)*1.))(f.q(c.P))),1700))
    for i,(dx,l) in enumerate(((.0,1.0),(.10,.75))): P.append(leafP('kt%d'%i,[f.w((.92,.45,.42)),f.w((1.25+dx,.60,.25)),f.w((1.45+dx*2,.75,-.15-.3*l)),f.w((1.75+dx*2,.95,-.35-.45*l))],.20*f.S,cloth(*TEAL),up=(1,0,.5),nt=9,ns=4,cup=.3,prof=((0,.35),(.3,.8),(1,1.)),thick=.006))
    return P
def rig1(): return rig(leg=(.440,.425),ank=.080,hipw=.082,tor=.465,sh=.172,arm=(.265,.245),neck=.078,lean=(.06,-.02),RA=((-.72,-.20,-.66),(-.42,-.80,.16)),LA=((.86,.16,-.52),(-.72,-.34,-.50)),RL=((-.20,-.02,-1),(-.06,.08,-1)),LL=((.40,-.26,-1),(.16,.22,-1)),shz=.024,LH=(-.80,-.30,-.30))
def hero():
    J=rig1(); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk(SKIN['skin'],SKIN['skin2']); hc=J['head']+A([.004,-.030,.128]); f=Face(hc,.136,rz(-.20)@ry(-.10)@rx(.05),jaw=.52,jawz=-.58,cheek=.66,chin=(0,-.72,-.98),chinr=(.15,.14,.13),nl=.24,nw=.068,nz=-.42,nup=-.02,ex=.35,ez=-.08,ew=.44,hu=(.125,.145),hl=(.066,.066),tilt=(.075,.075),browlift=(-.05,.045),browa=(.10,.02),look=(-.05,.0),ir=.138,pup=.060,iris='e0a83a',iris2='7a4312',lu=.060,ll=.082,mx=(-.21,.26),mz=(-.70,-.705,-.69,-.655,-.585),brow='d9dde6',shade=0.,lashw=.040,wing=.12,**SKIN,
      extra=lambda s,c,q,col: mix(mix(col,H('7a4430'),(sst(.012,.004,seg2(np.abs(q[:,0]),q[:,2],[(.60,-.12),(.74,-.06)]))+sst(.012,.004,seg2(np.abs(q[:,0]),q[:,2],[(.60,-.18),(.75,-.19)]))+sst(.012,.004,seg2(np.abs(q[:,0]),q[:,2],[(.26,-.50),(.34,-.60),(.36,-.72)])))*(q[:,1]<-.2)*.75),H('e9b08c'),sst(.020,.010,seg2(q[:,0],q[:,2],[(.52,.16),(.44,-.02),(.50,-.38)]))*(q[:,1]<-.3)*.9))
    P+=[f.part(),f.balls(),f.brows(w=(.040,.056,.040,.004))]; P+=hair1(f); P+=hoop(f,-1,z=-.40,col=paint(*BRS),r=.13,th=.024); P+=hoop(f,1,z=-.40,col=paint(*BRS),r=.13,th=.024)
    bod=F.torso((.128,.094),(.088,.076),(.106,.092),bust=.048,sl=.040,zc=.70); F.neck(.043,sk.p,.03)
    F.add('shirt',lambda p: np.maximum(bod(p)-.008,(p-n)[:,2]+.030-.9*np.clip(.05-np.abs(bod.x(p-pl)),0,1)*0),pl-A([.2,.18,.12]),n+A([.2,.16,.03]),.0040,paint(*CREAM,.9,ao=.9),1500)
    # navy waistcoat with a deep V
    vv=lambda p: (lambda k: np.maximum(np.maximum(np.abs(bod(p)-.012)-.004,(p-n)[:,2]+.05),np.where(k[:,1]<0,(k[:,2]-.17-1.8*np.abs(bod.x(k)))*.5,-1)))(p-pl); F.add('vest',vv,pl-A([.2,.18,.10]),n+A([.2,.16,.03]),.0040,paint(*NAVY,.9,extra=lambda c,cl: (lambda k: mix(cl,H(BRS[0]),(np.abs(np.abs(bod.x(k))-.022)<.007)*(np.abs((k[:,2]/.042)%1-.5)<.17)*(k[:,1]<0)*(k[:,2]<.16)*1.))(c.P-pl)),1500)
    coat(F,J,bod,CORAL,trim=CREAM[0],op=(.070,.055),lapel=NAVY[0]); P+=F.P; F.P=[]
    P.append(tails(J,CORAL,L=.66,op=.55,trim=CREAM[0],tw=.05,lin=NAVY[0],n=6,amp=.034,seed=4,sway=(.16,.10),prof=((0,.130),(.18,.165),(.55,.27),(1,.40)),lift=lambda a: .20*np.exp(-((a-1.5)/.8)**2)))
    P+=sash(J,bod,TEAL,z=.045,w=.030,stripes='f3e6c8',ends=(-.085,.34,-1.)); F.belt('belt',-.018,.30,.018,paint(*LEA),.044,.007,bod); bq=F.front(.02,-.012,o=.050); F.buck('bk',bq,ry(-.30),paint(*BRS),.034,.030,.007)
    P+=F.P; F.P=[]; P+=legs_(J,CREAM,rs=(.070,.074,.062,.056,.044))
    for k,yw in(('R',-.35),('L',.62)): F.boot(k,yw,paint(*LEA,.95),paint('2b1c26'),1.20,.86,.070,.044,.160,fold=(paint('9a5a36','7a4327'),.078),straps=(.14,),strapc=paint('59301d'),buck=paint(*BRS),frill=.016)
    # big wedge shoulders and wide cuffs
    for k in 'RL':
        m=-1 if k=='R' else 1; P.append(arm_(J,k,CORAL,rs=(.058,.050,.046,.044),upto=.60,seed=5)); P.append(cuff_(J,k,NAVY,r=.056,h=.115,flare=.050,at_=.62,trim=CREAM[0])); P.append(ruffP('lace'+k,J['el'+k]+(J['wr'+k]-J['el'+k])*.90,aim((0,0,0),u_(J['wr'+k]-J['el'+k])),.026,.062,9,.013,cloth(*CREAM,seed=4),droop=-.016,k=6,nt=3)); F.fore(k,sk.p,(.034,.024))
        sh=J['sh'+k]; o=sh+A([-m*.02,0,.022]); 
        for j,(L,w,z) in enumerate(((.150,.070,.0),(.125,.060,.018))): P.append(leafP('ep%s%d'%(k,j),[o+A([-m*.045,0,.010+z]),o+A([m*L*.45,0,.040+z]),o+A([m*L,0,.030+z*1.6+.03])],w,cloth(*(CORAL if j==0 else NAVY),seed=j,extra=lambda c,cl: mix(cl,H(CREAM[0]),((np.abs(c.S[:,0]-.5)>.40)|(c.S[:,1]>.90))*1.)),up=(0,0,1),nt=8,ns=6,cup=.5,prof=((0,.8),(.5,1.05),(.85,.85),(1,.12)),thick=.007,dens=1.))
    gx=u_((-.34,-.80,.52)); gc,gx=F.grip('R',gx,sk,LEA[1],cut=.010,r=.0118,L=1.0,hr=.0125,dist=.068); fistP(F,'L',paint(*LEA),(.2,-.9,.3),1.05); P+=F.P; F.P=[]
    # rapier: straight blade, plain cup and a knuckle bow
    P.append(blade('blade',gc,gx,(0,-.4,-1),[(-.013,.05),(.013,.05),(.011,.60),(.0,.86),(-.011,.60)],paint(*STEEL),.0045)[0]); R=aim(gc,gc+gx,(0,-1,-.2)); W=lambda x,y,z: gc+R@A([x,y,z])
    P.append(Part('cup',lambda p: (lambda q: np.maximum(np.maximum(np.abs(ln(q-A([0,0,-.012]))-.066)-.004,-(q[:,2]-.018)),.0))((p-gc)@R) if False else (lambda q: np.maximum(np.abs(ln(q-A([0,0,.0]))-.062)-.0045,.022-q[:,2]))((p-gc)@R),gc-.09,gc+.09,.0026,paint(*BRS),700)); P.append(tubeP('bow',[W(.0,-.050,.040),W(.0,-.066,.0),W(0,-.050,-.050),W(0,-.004,-.062)],[.006]*4,paint(*BRS),6,4)); P.append(tubeP('gripp',[W(0,0,.05),W(0,0,-.055)],[.0115,.0115],paint(*NAVY),8,2)); P.append(Part('pom',lambda p: ell(p,W(0,0,-.064),(.018,.018,.018)),gc-.10,gc+.10,.003,paint(*BRS),160)); return P
# ------------------------------------------------ the marlin officer
def foe():
    """a harbour officer with a marlin's head. The bill is the sword."""
    J=rig(leg=(.40,.40),ank=.080,hipw=.088,tor=.50,sh=.190,arm=(.27,.26),neck=.10,lean=(-.03,.02),RA=((-.70,-.15,-.70),(.10,-.78,-.45)),LA=((.80,-.10,-.60),(.30,-.55,.72)),RL=((-.26,-.10,-1),(-.10,.12,-1)),LL=((.26,.05,-1),(.10,.10,-1)),shz=.01,LH=(.1,-.3,.95)); F=Fig(J); n,pl=F.n,F.pl; P=[]
    BL=('3d6fb0','28508c'); SV=('dfe9ec','b7cbd6'); sk=Sk('3d6fb0','28508c')
    c=J['head']+A([-.01,-.03,.15]); R=rz(-.62)@rx(-.02); S=.185; Q=lambda p: ((p-c)@R)/S; W=lambda v: c+R@(A(v,float)*S)
    def head(p):
        q=Q(p); m=np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],1); d=ell(q,(0,.10,.10),(.62,1.05,.92)); d=su(d,ell(q,(0,-.55,-.02),(.44,.70,.56)),.25); d=su(d,cone(q,(0,-.9,.05),(0,-3.30,.55),.24,.022),.14); d=su(d,ell(q,(0,-.75,-.42),(.30,.55,.15)),.12); d=np.maximum(d,-np.maximum(np.abs(q[:,2]+.27+.10*q[:,1]+.0*m[:,0])-.030,q[:,1]+.45)); d=ss(d,ell(m,(.52,-.45,.18),(.20,.26,.24)),.06); d=su(d,cone(q,(0,.18,-.40),(0,.12,-1.0),.36,.28),.20); d=np.minimum(d,np.maximum(ell(m,(.62,.30,-.18),(.12,.50,.62),rz(-.25)),0*d-9)); return d*S*.8
    def hc_(k,cl): q=Q(k.P); b=q[:,2]+.10-.10*q[:,1]; cl=mix(cl,H(SV[0]),sst(-.08,-.12,b)); cl=mix(cl,H('1c2f66'),sst(.50,.53,q[:,2]+.12*np.sin(q[:,1]*3))); cl=mix(cl,H('1c2f66'),(np.abs(np.abs(q[:,0])*0+((q[:,1]*3.2)%1)-.5)<.12)*(q[:,1]>.1)*(b>-.1)*.8); cl=mix(cl,H('c8d6dc'),sst(-1.15,-1.3,q[:,1])); return mix(cl,H('7a2440'),(np.abs(q[:,2]+.27+.10*q[:,1])<.034)*(q[:,1]<-.40)*1.)
    P.append(Part('head',head,c-S*3.5,c+S*2.2,.0040,paint(*BL,.9,extra=hc_),4200,dens=1.6))
    def ey(p): m=Q(p); m=np.stack([np.abs(m[:,0]),m[:,1],m[:,2]],1); return ell(m,(.47,-.50,.20),(.15,.25,.25))*S
    P.append(Part('eyes',ey,c-S,c+S,.003,lambda k: (lambda q: (lambda r: dict(c=mix(mix(np.tile(H('f7efc8'),(k.n,1)),H('0c0c18'),sst(.105,.095,r)),[1,1,1],sst(.035,.028,np.hypot(q[:,1]+.52,q[:,2]-.24))),r=.4,e=.25,x=1.))(np.hypot(q[:,1]+.52,q[:,2]-.18)*.82))(Q(k.P)),500,dens=2.))
    for sg in(-1,1): P.append(Part('lid%d'%(sg>0),lambda p,sg=sg: (lambda q: np.maximum(ell(q,(sg*.47,-.50,.20),(.18,.285,.285)),-(q[:,2]-.27+.35*(q[:,1]+.50)*-1)))(Q(p))*S,W((sg*.47,-.47,.18))-.05,W((sg*.47,-.47,.18))+.05,.0025,paint('1c2f66'),260))
    # sail fin crest
    ln2=[(.75,.55),(.30,1.0),(-.45,1.85),(-.05,2.05),(.62,1.95),(1.25,1.62),(1.75,1.05),(1.80,.40),(1.15,.1)]
    P.append(Part('fin',lambda p: (lambda q: np.maximum(poly2(q[:,1],q[:,2],ln2),np.abs(q[:,0]+.05*np.sin(q[:,1]*5))-.035))(Q(p))*S*.8,c-S*2.2,c+S*2.4,.0036,paint('2f57a0','1c2f66',.9,extra=lambda k,cl: (lambda q: mix(cl,H('d8503f'),(np.abs(((np.arctan2(q[:,2]-.2,q[:,1]-.9))*4)%1-.5)<.16)*1.))(Q(k.P))),900))
    bod=F.torso((.155,.112),(.128,.106),(.122,.104),sl=.055,zc=.66)
    F.add('wc',lambda p: np.maximum(bod(p)-.010,(p-n)[:,2]+.0),pl-A([.22,.20,.12]),n+A([.24,.2,.03]),.0045,paint(*SV,.9,extra=lambda c,cl: mix(cl,H(BRS[0]),(lambda k: (np.abs(bod.x(k))<.010)*(np.abs((k[:,2]/.055)%1-.5)<.17)*(k[:,1]<0)*1.)(c.P-pl))),1500); coat(F,J,bod,NAVY,trim=BRS[0],op=(.050,.045),lapel='d8503f',top=.02); P+=F.P; F.P=[]
    for i,(r,z) in enumerate(((.098,.030),(.088,.055))): P.append(ruffP('crv%d'%i,n+A([0,-.012,z]),aim((0,0,0),u_((0,-.12,1))),.040,r,11,.012,cloth(*CREAM,seed=i),droop=.018,k=6,nt=3))
    P.append(tails(J,NAVY,L=.52,op=.70,trim=BRS[0],tw=.05,lin='d8503f',n=6,amp=.026,seed=7,prof=((0,.150),(.2,.185),(.6,.25),(1,.31)))); F.belt('belt',.03,.0,.020,paint('f3e6c8'),.036,.006,bod); bq=F.front(0,.03,o=.042); F.buck('bk',bq,np.eye(3),paint(*BRS),.028,.026,.006); P+=F.P; F.P=[]
    P+=legs_(J,CREAM,rs=(.076,.080,.066,.058,.046))
    for k,yw in(('R',-.35),('L',.45)): F.boot(k,yw,paint('23254a'),paint('15142c'),1.08,.80,.070,.048,.165,fold=(paint('34386b'),.076)); m=-1 if k=='R' else 1; P.append(arm_(J,k,NAVY,rs=(.064,.056,.050,.046),upto=.68,seed=9)); P.append(cuff_(J,k,('d8503f','b23a36'),r=.056,h=.09,flare=.030,at_=.68,trim=BRS[0])); F.fore(k,sk.p,(.036,.026)); P.append(leafP('ep'+k,[J['sh'+k]+A([-m*.06,0,.055]),J['sh'+k]+A([m*.03,0,.068]),J['sh'+k]+A([m*.12,0,.050])],.055,cloth(*BRS,extra=lambda c,cl: mix(cl,H('94713a'),((c.S[:,1]>.6)&(np.sin(c.S[:,0]*60)>0))*1.)),up=(0,0,1),nt=6,ns=6,cup=.5,prof=((0,.7),(.6,1),(1,1.)),thick=.010))
    F.open('L',(.0,1.,.2),sk,None,r=.0145,L=1.25,curl=(.10,.14,.10),spread=.22,thumb=(1.0,.15)); F.grip('R',(.2,-.5,.85),sk,None,r=.0145,L=1.2,hr=.012,dist=.07); P+=F.P; F.P=[]
    gc=J['wrR']+J['hdR']*.078; rp=u_((.2,-.5,.85)); P.append(tubeP('roll',[gc-rp*.13,gc+rp*.14],[.021,.021],paint(*CREAM,.95,extra=lambda c,cl: mix(cl,H('d8503f'),(np.abs(c.S[:,1]-.5)<.045)*1.)),10,3)); return P
# ------------------------------------------------ the deck
WD=dict(col=('a8623a','8a4c2f'))
def deck(): return [planks('dk',-2.6,2.6,-3.4,4.6,.24,('d99a5e','cf8d52','e0a66c','c98549'),seed=2,gap=.05,ns=10,nt=14,nail='5a2f2a',relief=.010)]
def rails():
    P=[railP(-2.5,-3.2,-2.5,4.5,.92,WD['col'],('d8503f',),name='rl',n=7,top='7a3f2c',cap=.10),railP(2.5,-3.2,2.5,4.5,.92,WD['col'],('d8503f',),name='rr',n=7,top='7a3f2c',cap=.10),railP(-2.5,4.6,2.5,4.6,1.0,WD['col'],('f3e6c8',),name='rf',n=5,top='7a3f2c',cap=.10)]; return P
def props():
    P=[]; P+=spar('mast',(-1.35,2.9,0),(-1.35,2.9,6.2),.20,.13,paint('a8623a','8a4c2f',.95,st=(1,1,.2)),((.06,.10),(.20,.08),(.34,.08)),paint(*NAVY),14); P+=spar('yard',(-4.2,2.75,4.7),(1.6,2.75,4.7),.07,.07,paint('8a4c2f'),((.1,.1),(.9,.1)),paint(*NAVY),10)
    P.append(sailP('sail',[(-4.0,2.72,4.62),(1.45,2.72,4.62),(-4.2,2.5,2.35),(1.6,2.5,2.35)],CREAM,billow=(.1,-.75,.0),stripes='d8503f',n=9,seed=2,ns=40,nt=24,sag=.22))
    P+=cannon((2.02,1.55,0),-np.pi/2-0,1.05,iron=('4a5680','2a3158'),wd=('d8503f','b23a36'),band='c39a4e'); P+=cannon((-2.02,.70,0),np.pi/2,1.05,iron=('4a5680','2a3158'),wd=('d8503f','b23a36'),band='c39a4e',name='cn2')
    P.append(tub((1.95,3.55,.42),.84,.31,('c47a45','a8623a'),'4a5680',name='b1')); P.append(tub((1.35,3.95,.36),.72,.27,('c47a45','a8623a'),'4a5680',name='b2',yaw=.7)); P.append(coil('coil',(-1.75,2.05,0),.20,.030,5)); 
    fx=lambda q,cl: mix(cl,H('5a2f2a'),(foxmark(q[:,0]/.17,q[:,2]/.17)<0)*(q[:,1]<-.1)*1.); P.append(crateP((-1.95,3.75,.30),.28,.22,('d99a5e','b87842'),brass='c39a4e',mark=fx)); 
    P.append(ropeP('stay',[(-1.35,2.8,4.4),(.6,3.7,2.5),(2.45,4.5,1.05)],.022,col=('6e4a34','4b3026'))); P.append(ropeP('stay2',[(-1.35,2.8,5.4),(-2.1,.8,3.0),(-2.5,-1.4,.98)],.022,col=('6e4a34','4b3026')))
    for i in range(9): t=(i+.5)/9; a=A([-1.35,2.8,4.4])*(1-t)+A([2.45,4.5,1.05])*t+A([0,0,-.10*np.sin(np.pi*t)]); P.append(leafP('fl%d'%i,[a,a+A([.02,-.05,-.13]),a+A([.05,-.08,-.27])],.085,cloth(('f3e6c8','2f8f8c','27356b')[i%3],None),up=(0,-1,0),nt=4,ns=2,cup=.1,prof=((0,1),(.5,.62),(1,.04)),thick=.006,dens=.7))
    return P
def foxmark(x,z):
    """tiny three-eyed fox head, as a stamp. <0 inside"""
    X=np.abs(x); d=poly2(X,z,[(0,-.62),(.22,-.30),(.62,-.02),(.52,.22),(.62,.72),(.24,.36),(0,.32)]); 
    for a,b in((.24,.06),(0,.20)): d=np.maximum(d,-(np.hypot((X-a)/.10,(z-b)/.055)-1)*.055)
    return d
SKY=dict(top='#1f6fc4',midc='#4fb0e6',hor='#bfeaf2',mh=.30,sund=[.5,.75,.2],suns=2.,cl='#ffffff',cs='#a9d3ee',camt=.44,csoft=.012,cscale=[2.2,5.5],ctop=.85,seed=3.2,band=0.)
SEA=dict(deep='#1550a0',midc='#1f7fc0',lite='#37b3d2',foam='#ffffff',hz='#8fd4e6',hz0=26.,hz1=95.,hard=1.,foamt=.80,glint=0.)
def sea(): grid_sea('sea1',amp=.42,seed=4,lam=5.5,level=-1.9)
LOOK=dict(shade='#7d86cf',rim=.55,rimc='#ffe9b0',rimd=[.6,.5,.4],cut=-.06,emit=.3); LOOKSET=dict(rim=0.)
SCN=dict(lights=[dict(t='dir',pos=[-3.2,-3.0,5.2],to=[0,0,0],c='#fffaf0',e=1.,s=True,bias=.05,nbias=2.2,blur=.6)],hh=1.98,fh=2.0,facez=1.62)
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); g=globals()[w](); bake2('p1_'+w,g,r,ao=.20 if w in('hero','foe') else .45,floor=0. if w!='deck' else None,rays=40)

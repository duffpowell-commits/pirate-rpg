"""The lamplighter: one hero, twice (rags, then earned gear)."""
from mk import *
import sys
SH['sh']=H('2b1c38'); SH['top']=.12
SKIN=dict(skin='cf9670',skin2='9c5a48',blush='bb4a3a')
HB=('2e3532','12161a','5f7a68')
def hang(az,th,u_out,hd,crown=(0,.12,.30),r=(.93,1.01,.94),fall=1.5):
    """a point on the hair shell: az 0 = front, + = +x side; th degrees from the crown; past the widest point it falls straight down"""
    a=np.radians(az); t=np.radians(min(th,92)); x=np.sin(a)*np.sin(t); y=-np.cos(a)*np.sin(t); z=np.cos(t); ex=max(th-92,0)/60*fall; k=1+u_out; return A([crown[0]+x*r[0]*k,crown[1]+y*r[1]*k,crown[2]+z*r[2]*k-ex])
def headparts(test=False,c=(0,0,0),R=None,S=.132,look=(-.028,.0),rags=False):
    R=R if R is not None else rz(.0)@ry(.08)
    f=Face(c,S,R,look=look,hu=(.150,.168),hl=(.080,.080),tilt=(.050,.060),browlift=(-.035,.045),browa=(.02,.02),mz=(-.668,-.680,-.665,-.640,-.585),freckle=.55,**SKIN)
    P=[f.part(),f.balls(),f.brows()]; 
    P.append(Part('cap',lambda p: (lambda q: np.maximum(ell(q,(0,.14,.31),(.955,1.02,.965)),-np.minimum(1.*(q[:,2]+.30-1.05*np.clip(-q[:,1]-.05,0,1)+0*q[:,0]),9))*S*.9)(f.q(p)),f.c-S*1.5,f.c+S*1.5,.0030,hairp(HB[0],'14202a',gloss=.6,hi=.2),900,dens=.8))
    P+=hair(f); return P
def hair(f,seed=4):
    rg=np.random.default_rng(seed); P=[]; i=0
    def add(pts,w,flat=.34,base=HB[0],tipc=HB[2],seg=8,sub=5,hi=.42,streak=None,up=None):
        nonlocal i; W=[f.w(p) for p in pts]; m=A(pts[len(pts)//2]); n=nz(m-A([0,.12,.2])); u=f.R@np.cross(n,nz(A(pts[-1])-A(pts[0]))) ; P.append(lock('hair%d'%i,W,w*f.S,lockcol(base,HB[1],tipc,i,hi,streak),flat,up=tuple(f.R@n),seg=seg,sub=sub)); i+=1
    # back and sides, three layers, choppy at the jaw
    for th0,th1,n,o0,o1,w in ((70,146,22,.03,.10,.150),(48,136,20,.07,.17,.155),(24,118,16,.11,.22,.160)):
        for k in range(n):
            az=-180+360*(k+.5)/n+rg.uniform(-5,5)
            if abs(az)<(62 if th0>30 else 58): continue
            e=th1+rg.uniform(-10,10)-(10 if abs(az)<85 else 0); s=rg.uniform(-10,10)+(-8 if az>0 else 8)*0; T=[th0,th0+(e-th0)*.33,th0+(e-th0)*.68,e]; O=[o0-.05,o1*.8,o1,o1*.55+rg.uniform(-.02,.16)]
            add([hang(az+s*q,t,o,f) for q,t,o in zip((0,.35,.7,1.25),T,O)],w*rg.uniform(.85,1.12))
    # the parting sits over the left eye; everything in front sweeps from there
    pt=lambda x,y,z: (x,y,z)
    F=[ # big sweep to the viewer's left (x-)
      ([(.22,-.38,1.20),(-.12,-.80,1.16),(-.52,-.92,.74),(-.80,-.80,.22),(-.86,-.66,-.30)],.185),([(.20,-.46,1.15),(-.06,-.90,1.02),(-.38,-1.05,.62),(-.64,-.98,.18),(-.74,-.86,-.18)],.165),([(.22,-.30,1.24),(-.24,-.62,1.24),(-.70,-.70,.86),(-.95,-.56,.34),(-1.0,-.44,-.30)],.185),
      ([(.18,-.52,1.10),(.02,-.96,.92),(-.18,-1.10,.62),(-.40,-1.08,.34),(-.56,-1.00,.12)],.125),
      ([(.18,-.10,1.27),(-.34,-.34,1.28),(-.84,-.38,.92),(-1.06,-.26,.36),(-1.08,-.16,-.30)],.18),
      # shorter sweep to the other side
      ([(.24,-.42,1.18),(.50,-.80,1.04),(.76,-.80,.62),(.90,-.66,.12),(.86,-.56,-.36)],.165),([(.24,-.28,1.22),(.58,-.56,1.12),(.90,-.56,.72),(1.02,-.42,.20),(1.00,-.36,-.34)],.170),([(.24,-.08,1.26),(.64,-.26,1.18),(.98,-.24,.78),(1.08,-.14,.26),(1.06,-.10,-.26)],.170),([(.22,-.50,1.13),(.40,-.92,.94),(.58,-.98,.62),(.74,-.90,.30)],.100)]
    for p,w in F: add(p,w,.30,sub=6,seg=8)
    add([(.21,-.47,1.17),(-.02,-.94,1.05),(-.30,-1.10,.70),(-.55,-1.07,.30),(-.70,-.94,-.02),(-.72,-.86,-.24)],.070,.40,streak='d8d2c4',sub=6)
    # loose bits that break the outline
    for p,w in (([(.10,.20,1.28),(-.10,.06,1.50),(-.36,-.08,1.52),(-.50,-.10,1.40)],.075),([(.16,.28,1.26),(.34,.22,1.46),(.60,.20,1.44)],.065),([(-.05,.45,1.22),(-.30,.52,1.42),(-.58,.50,1.40)],.075),([(-.86,-.30,.10),(-1.10,-.36,-.20),(-1.26,-.30,-.42),(-1.40,-.32,-.44)],.075),([(.92,-.20,.0),(1.14,-.24,-.26),(1.30,-.18,-.46),(1.46,-.22,-.46)],.075),([(.12,-.55,1.10),(.16,-1.02,.92),(.10,-1.16,.66),(.02,-1.17,.50)],.050)): add(p,w,.36)
    return P

PLUM=('5b2a4e','35183a'); WINE=('7c2230','4a1424'); BONE=('d9cdb8','a2937f'); LEA='5b3c28'; REED=('8a8a48','4c5a34'); BRASS=lambda s=0: metal('a07c44','5e4528',.48,.6,.5,s); IRON=lambda s=0: metal('4b4e54','2c2e36',.52,.6,.5,s)
def tail_mark(c,col,w=.035,trim='a07c44'):        # trim line and a row of reed-heads along the hem
    s,t=c.S[:,0],c.S[:,1]; col=mix(col,H(trim),sst(.006,.002,np.abs(t-(1-w)))); return col
def lampstaff(gc,gx,up_len,dn_len,face=(0,-1,0),lit=True,scale=1.):
    """crooked pole, iron crook with a hook blade, hanging lantern"""
    gx=u_(gx); R=aim(gc,gc+gx,face); W=lambda x,z: gc+R@A([x,0,z]); sg=1; P=[]
    pts=[W(.004,-dn_len),W(-.006,-dn_len*.5),W(.006,0),W(-.008,up_len*.45),W(.004,up_len)]; P.append(tubeP('pole',pts,[.0165,.0150,.0140,.0140,.0155],wood('6a4a34',2,4),12,7))
    P.append(tubeP('crook',[W(.004,up_len-.10),W(.0,up_len+.02),W(-.030,up_len+.13),W(-.11,up_len+.185),W(-.19,up_len+.150),W(-.205,up_len+.085)],[.019,.017,.013,.011,.009,.006],IRON(1),10,5)); 
    bl=[(.012,up_len+.0),(.050,up_len+.035),(.105,up_len+.10),(.125,up_len+.19),(.105,up_len+.27),(.092,up_len+.19),(.060,up_len+.125),(.010,up_len+.09)]; f=lambda p: (lambda q: (lambda d2: np.maximum(d2,np.abs(q[:,1])-np.minimum(.006,.0010+.24*np.clip(-d2,0,.03))))(poly2(q[:,0],q[:,2],bl)))((p-gc)@R)*.8; lo,hi=bbox(.02,W(0,up_len-.01),W(.14,up_len+.29),W(0,up_len+.29),W(.14,up_len)); P.append(Part('hook',f,lo,hi,.0026,metal('9aa2a4','626a70',.36,.6,.35,3),700))
    for z,h in((up_len-.075,.020),(-.10,.012),(.10,.012)): P.append(ringP('pband',W(0,z),gx,.0175 if z<up_len*.5 else .0205,h,.006,BRASS(2),seg=12))
    lc=W(-.205,up_len+.085)-A([0,0,.115])*scale; P+=lantern(lc,1.0*scale,'lamp','4b4e54','ffb648' if lit else '3a3f3c'); P.append(tubeP('lhook',[W(-.205,up_len+.090),lc+A([0,0,.095])*scale],[.004,.004],IRON(3),6,2)); return P,lc
def boot2(P,k,J,yw,col,sole,ra,rc,cuffz=.60,size=1.,toe=.150,name='boot'):
    F=Fig(J); F.boot(k,yw,col,sole,size,cuffz,rc,ra,toe); P+=F.P; return F
def rigE():
    J=rig(leg=(.365,.355),ank=.080,hipw=.078,tor=.415,sh=.142,arm=(.235,.215),neck=.070,lean=(.045,-.01),RA=((-.80,-.30,-.62),(-.30,-.62,.70)),LA=((.72,-.10,-.75),(.10,-.72,.62)),RL=((-.16,.03,-1),(-.02,.10,-1)),LL=((.34,-.22,-1),(.10,.26,-1)),shz=.018,LH=(-.25,-.55,.75))
    return J
def hero():
    J=rigE(); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk(SKIN['skin'],SKIN['skin2']); hc=J['head']+A([.004,-.030,.140]); HR=rz(-.16)@ry(-.13)@rx(-.03); P+=headparts(c=hc,R=HR,look=(-.03,.0))
    bod=F.torso((.118,.090),(.092,.080),(.112,.094),bust=.046,sl=.036,zc=.68); F.neck(.043,sk.p,.05)
    # quilted wine waistcoat, laced
    def wc(c,col): k=c.P-pl; x=bod.x(k); z=k[:,2]; d=np.abs(((x+z)/.036)%1-.5),np.abs(((x-z)/.036)%1-.5); q=np.maximum(d[0],d[1]); col=mix(col,col*.55,sst(.44,.5,q)); lc=np.abs(x)<.013; return mix(col,H('d9cdb8'),lc*(np.abs((z/.024)%1-.5)<.17)*(c.N[:,1]<-.2)*.9)
    F.add('vest',lambda p: np.maximum(bod(p)-.010,(p-n)[:,2]+.012),pl-A([.2,.18,.12]),n+A([.2,.16,.03]),.0040,paint(*WINE,.72,extra=wc,ao=.9),1700,lambda p: -.0022*sst(.40,.5,np.maximum(np.abs(((bod.x(p-pl)+(p-pl)[:,2])/.036)%1-.5),np.abs(((bod.x(p-pl)-(p-pl)[:,2])/.036)%1-.5))))
    # coat: bodice shell + swinging tails
    fr=lambda z: .062+.050*sst(.12,.36,z)-.012*sst(.0,.1,z)
    def cb(p): k=p-pl; d=np.maximum(np.abs(bod(p)-.022)-.0055,np.maximum(-(k[:,2]+.010),(p-n)[:,2]+.004)); return np.maximum(d,np.where(k[:,1]<0,(fr(k[:,2])-np.abs(bod.x(k)))*.8,-1))
    def cbc(c,col): k=c.P-pl; e=np.where(k[:,1]<0,np.abs(np.abs(bod.x(k))-fr(k[:,2])-.012),1); return mix(col,H('a07c44'),sst(.0055,.0035,e)*.85)
    F.add('bodice',cb,pl-A([.22,.20,.03]),n+A([.22,.18,.03]),.0040,paint(*PLUM,.9,extra=cbc,ao=.9),2400)
    P+=F.P; F.P=[]
    wst=pl+A([bod_x(J,.03),0,.030]); dam=lambda c,col: mix(col,np.minimum(col*1.55+.03,1),(sst(.012,.004,np.abs(np.sin(c.S[:,0]*42)*.5+np.sin(c.S[:,1]*19+c.S[:,0]*21)*.5))*.0+sst(.80,.9,np.sin(c.S[:,0]*70)*np.sin(c.S[:,1]*34+np.sin(c.S[:,0]*35)*2)))*.35)
    lin=lambda c,col: (lambda m: mix(m,H(WINE[0])*.9,(c.S[:,2]<0)*1.))(tail_mark(c,dam(c,col)))
    prof=[(0,.128),(.18,.158),(.55,.232),(1,.300)]
    P.append(skirtP('tails',wst,.62,2*np.pi-.62,prof,lambda a: .50+.09*np.cos(a+np.pi)*-1*0+.11*(1-np.cos(a))/2,cloth(*PLUM,seed=3,extra=lin,wet=(.20,'5c6a3c')),n=7,amp=.030,seed=4,sway=(.10,.05),ns=84,nt=20,lift=lambda a: .10*np.exp(-((a-1.6)/.8)**2),sharp=.8))
    # belt, buckle, slung belt with pouches
    F.belt('belt',.045,.0,.017,leath(LEA,seed=2),.030,.006,bod); bc=F.front(0.,.045,o=.036); F.buck('bk',bc,np.eye(3),BRASS(1),.024,.022,.0050); F.belt('belt2',-.010,-.34,.012,leath('3c2820',seed=5),.036,.0055,bod)
    F.pouch('pch',pl+A([.128,-.070,-.085]),.75,(.034,.022,.038),leath('6b4630',seed=7),BRASS(4)); P+=F.P; F.P=[]
    # legs: loose breeches into tall boots
    for k,sd in(('R',1),('L',2)): h,kn,an=J['hip'+k],J['kn'+k],J['an'+k]; P.append(armP('leg'+k,[h+A([0,0,.03]),h+(kn-h)*.5,kn+(h-kn)*.10,kn+(an-kn)*.22,kn+(an-kn)*.5],[.074,.079,.070,.060,.046],cloth('3a3038','241c2a',seed=sd,ao=.9),wr=((.62,5,.010,.055),(.90,3,.008,.05),(.12,2,.006,.06)),seg=22,nt=36,seed=sd,up=(0,-1,0)))
    bl=leath('46302a',seed=11,grad=(.0,.30,'3a4030')); wetb=lambda base: (lambda c: (lambda o: (lambda k_: dict(c=mix(o['c'],o['c']*.55+H('4d5a34')*.12,k_),r=o['r']-.32*k_,m=o['m'],e=o['e']))(sst(.17,.05,c.P[:,2]+.05*(fbm(c.P,14,3,2)-.5))))(base(c)))
    for k,yw in(('R',-.22),('L',.58)): F.boot(k,yw,wetb(bl),wetb(paint('2a201e',None,.8)),1.02,.70,.066,.044,.150,fold=(leath('7a553a',seed=13),.070),straps=(.16,.50),strapc=leath('2e201a',seed=14),buck=BRASS(1),frill=.010)
    P+=F.P; F.P=[]
    # sleeves: slashed puff, fitted forearm, turned cuff and lace
    for k,sd in(('R',5),('L',8)):
        sh,el,wr=J['sh'+k],J['el'+k],J['wr'+k]; m=-1 if k=='R' else 1; u=u_(el-sh); u2=u_(wr-el); top=sh-A([m*.030,0,-.002])
        sl=lambda c,col: mix(col,H('b9566a'),sst(.10,.16,np.cos(c.S[:,0]*2*np.pi*6)-.58)*sst(.10,.16,c.S[:,1])*sst(.93,.87,c.S[:,1])*.9)
        P.append(armP('puff'+k,[top,sh+u*.020,sh+u*.075,sh+u*.125,sh+u*.140],[.046,.062,.070,.056,.040],cloth(*PLUM,seed=sd,extra=sl),seg=36,nt=14,seed=sd,up=(0,-1,0),flute=lambda th,t: .0055*np.cos(th*6)*np.sin(np.pi*np.clip(t,0,1))))
        P.append(ringP('pbnd'+k,sh+u*.140,u,.0425,.014,.008,leath(LEA,seed=3),seg=18)); P.append(armP('slv'+k,[sh+u*.138,el-u*.03,el+u2*.03,el+u2*.13],[.041,.043,.043,.046],cloth(*PLUM,seed=sd+1),wr=((.42,5,.0075,.085),),seg=20,nt=30,seed=sd,up=(0,-1,0)))
        P.append(ringP('cuf'+k,el+(wr-el)*.66,u2,.048,.066,.007,cloth(*WINE,seed=sd,extra=lambda c,col: mix(col,H('a07c44'),(np.abs(np.abs(c.S[:,1]-.5)-.40)<.035)*.9)),flare=.022,seg=26)); P.append(ruffP('lace'+k,el+(wr-el)*.88,aim((0,0,0),u2),.030,.058,11,.010,cloth(*BONE,seed=4),droop=-.012,k=5,nt=3)); F.fore(k,sk.p,(.034,.0235)); P+=F.P; F.P=[]
    gl='35241f'; gx=u_((.10,-.10,1.)); gc,gx=F.grip('R',gx,sk,gl,cut=.012,r=.0112,L=.96,hr=.0125,dist=.066); st,lc=lampstaff(gc,gx,.62,gc[2]/gx[2]*.985,face=(-.25,-1,0)); P+=st; hero.lamp=lc
    F.open('L',(.45,.80,.10),sk,gl,cut=.050,r=.0100,L=.92,curl=(.55,.75,.55),spread=.10,thumb=(.55,.5)); P+=F.P; F.P=[]
    # the mask they just took off
    wr,hd=J['wrL'],J['hdL']; mc_=wr+hd*.105+A([-.018,-.040,.035]); MR=rz(.25)@ry(-.35)@rx(-.12); P+=halfmask(mc_,MR,.088)
    # ruff and one-shouldered reed cape
    P.append(ruffP('ruff',n+A([.002,-.010,.022]),aim((0,0,0),u_(A([.0,-.24,1.]))),.046,.118,17,.0125,cloth(*BONE,seed=9,extra=lambda c,col: mix(col,H('b8848e'),sst(.90,.95,c.S[:,1])*.7)),droop=.012,k=6))
    P+=reedcape(n,J,-1); return P
def bod_x(J,z): L=np.linalg.norm(J['neck']-J['pel']); return (J['neck'][0]-J['pel'][0])/L*z
def halfmask(c,R,s,name='mask',white='ece4da'):
    """a painted porcelain half mask: almond holes, a little beaked nose, reed plumes"""
    c=A(c,float); eo=[(.30+.27*np.cos(a)*1.0,.02+.12*np.sin(a)+.055*np.cos(a)) for a in np.linspace(0,2*np.pi,20,endpoint=False)]; oute=[(0,.40),(.28,.50),(.62,.58),(.98,.62),(.92,.22),(.74,-.16),(.46,-.34),(.22,-.30),(.10,-.42),(0,-.52)]
    def f(p): q=(p-c)@R/s; x=np.abs(q[:,0]); z=q[:,2]; y=q[:,1]+.42-.52*q[:,0]**2-.10*z*z+.34*np.exp(-(x/.13)**2-((z+.30)/.26)**2); d2=np.maximum(poly2(x,z,oute),-poly2(x,z,eo)); return (np.maximum(np.abs(y)-.030,d2)-.012)*s*.7
    def col(cc,cl): q=(cc.P-c)@R/s; x=np.abs(q[:,0]); z=q[:,2]; e=poly2(x,z,eo); cl=mix(cl,H('7c2230'),sst(.075,.055,e)*.95); cl=mix(cl,H('a07c44'),sst(.035,.015,np.abs(poly2(x,z,oute)+.045))); cl=mix(cl,H('5b2a4e'),sst(.030,.012,seg2(x,z,[(.52,.40),(.72,.34),(.86,.46)]))); return mix(cl,H('2a1c24'),(q[:,1]>-.05+.52*q[:,0]**2-.40)*(cc.N@R)[:,1].clip(0,1)*.8)
    P=[Part(name,f,c-s*1.25,c+s*1.25,.0026,paint(white,'c2b2ae',.42,extra=col,ao=.6),1500,dens=1.5)]
    for i,(x,z,L,a) in enumerate(((.86,.50,1.0,.50),(.74,.54,1.25,.28),(.60,.54,1.05,.08))): w=lambda X,Z,Y=-.05: c+R@(A([X,Y,Z])*s); P.append(leafP(name+'pl%d'%i,[w(x,z),w(x+np.sin(a)*L*.5,z+np.cos(a)*L*.5,-.02),w(x+np.sin(a+.25)*L,z+np.cos(a+.25)*L,.10)],.015,cloth(('7c2230','5b2a4e','8a8a48')[i],None,i,extra=lambda cc,cl: mix(cl,cl*.55,(np.abs(cc.S[:,0]-.5)<.06)*1.)),up=R@A([0,-1.,0]),nt=6))
    return P
def reedcape(n,J,m,rows=((.088,.135,15,.0),(.100,.150,17,.055),(.112,.165,19,.115)),seed=3,name='reed',span=(-2.75,.42)):
    """bundles of cut reed laid like thatch over one shoulder"""
    rg=np.random.default_rng(seed); P=[]; sh=J['shR' if m<0 else 'shL']; cc=n*.42+sh*.58+A([0,.004,.0])
    for r,(rad,L,k,dz) in reversed(list(enumerate(rows))):
        for i in range(k):
            a=span[0]+(span[1]-span[0])*(i+.5)/k+rg.uniform(-.05,.05); d=A([np.sin(a),-np.cos(a)*.88,0]); r0=rad*.62+dz*.30; o=cc+d*r0+A([0,0,.040-dz*.80]); Lk=L*rg.uniform(.85,1.18); p1=o+d*.042+A([0,0,-Lk*.36]); p2=o+d*(.052+.02*rg.random())+A([0,0,-Lk]); cl=[('9a9350','5a6038'),('7f8a4a','4a5a38'),('a88f55','6a5a38'),('6d7c48','40523a')][rg.integers(4)]
            P.append(leafP('%s%d_%d'%(name,r,i),[o-d*.02+A([0,0,.010]),p1,p2],.0165*rg.uniform(.85,1.2),cloth(*cl,seed=i,weave=0,extra=lambda c,col: mix(col*(.82+.30*(.5+.5*np.sin(c.S[:,0]*40)))[:,None],H('c9b36a'),sst(.7,1.,c.S[:,1])*.45)),up=d+A([0,0,.35]),nt=4,ns=2,cup=.35,prof=((0,.75),(.4,1),(.85,.75),(1,.10)),thick=.003))
    P.append(tubeP('rcord',[cc+A([np.sin(a)*rows[0][0]*.60,-np.cos(a)*rows[0][0]*.56,.052]) for a in np.linspace(span[0]-.1,span[1]+.1,9)],[.010]*9,paint('a07c58',None,.9,extra=lambda c,col: col*(.75+.4*(np.sin(c.S[:,1]*160+c.S[:,0]*6.28)>0))[:,None]),8,3)); return P
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); bake2('hero_'+w,globals()[w](),r,ao=.18,floor=0.)

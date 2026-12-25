"""3 Storm print: long stretched shapes, stepped colour like a block print, four inks. Captain = Tide witch."""
from salt import *
style('print',dark='1c2550',sh='1c2550')
IND=('2f427c','212e5e'); DEEP=('1e2850','161d3e'); BONE=('eadfc4','c9b993'); RUST=('b9502f','8c3526'); JADE=('9fc4ae','6f9c8f'); SLA=('6b86a6','4d6488'); WOOD=('8a6a5a','664a44')
SKIN=dict(skin='c99a76',skin2='94664f',blush='b0553f',lip='8f4a42',lipd='2c1826')
def scal(u,v,s=1.):
    """scale pattern: rows of arcs. returns 0..1 rings"""
    v=v*s; u=u*s; r=np.floor(v); U=(u+.5*(r%2))%1-.5; d0=np.hypot(U,(v-r)); U2=(u+.5*((r-1)%2))%1-.5; d1=np.hypot(U2,(v-r)+1); return np.where(d0<.56,d0/.56,np.clip((d1-.56)/.56,0,1)*0+d1/1.12)
def wavepat(c,cl,su_=16,sv=14,a='cfe0d2'):
    s,t=c.S[:,0],c.S[:,1]; d=scal(s*su_,t*sv); return mix(cl,H(a),(sst(.86,.90,d)+sst(.04,.0,np.abs(d-.62))*.0+sst(.10,.07,np.abs(d-.55)))*.9)
def hero():
    J=rig(leg=(.475,.455),ank=.080,hipw=.075,tor=.43,sh=.140,arm=(.285,.275),neck=.090,lean=(.05,-.05),RA=((-.78,-.30,-.42),(-.28,-.62,.62)),LA=((.80,-.25,.20),(.52,-.42,.72)),RL=((-.10,-.06,-1),(-.02,.08,-1)),LL=((.22,-.22,-1),(.06,.20,-1)),shz=.012,LH=(.35,-.45,.85)); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk(SKIN['skin'],SKIN['skin2'])
    wr=lambda s,c,q,col: mix(col,H('6e4640'),np.clip(sum(sst(.011,.004,seg2(np.abs(q[:,0]),q[:,2],k)) for k in([(.58,-.10),(.72,-.04)],[(.58,-.17),(.74,-.17)],[(.56,-.23),(.70,-.29)],[(.16,-.30),(.30,-.44),(.36,-.66)],[(.10,-.24),(.24,-.30),(.42,-.30)],[(.0,.30),(.30,.36)],[(.0,.42),(.26,.47)],[(.06,.10),(.05,.22)])),0,1)*(q[:,1]<-.2)*.72)
    hc=J['head']+A([.0,-.035,.120]); f=Face(hc,.118,rz(.10)@ry(-.07)@rx(-.04),jaw=.47,jawz=-.62,cheek=.70,chin=(0,-.80,-1.06),chinr=(.12,.14,.13),nl=.34,nw=.070,nz=-.52,nup=-.10,ex=.35,ez=-.06,ew=.42,hu=(.100,.115),hl=(.060,.060),tilt=(.05,.05),browlift=(.02,.05),browa=(.0,.05),look=(.05,.02),ir=.125,pup=.050,iris='bfe0cc',iris2='2f6a68',mx=(-.22,.24),mz=(-.745,-.755,-.75,-.72,-.67),lu=.035,ll=.05,brow='e6e2d4',browp=[(.10,.16),(.30,.30),(.52,.33),(.78,.18)],lashw=.026,wing=.05,extra=wr,**SKIN)
    P+=[f.part(),f.balls(glow=.25),f.brows(w=(.022,.036,.030,.004))]
    # hair blown sideways in long bands, like a wave about to break
    L=[]; rg=np.random.default_rng(8)
    for i,(z0,y0,ln_,rise,w) in enumerate(((1.18,-.35,4.3,.95,.34),(1.10,-.62,3.7,.50,.30),(.95,-.78,2.7,.05,.24),(.72,-.80,2.3,-.35,.20),(1.22,.10,4.8,1.35,.36),(1.15,.55,3.6,.65,.32),(.85,.85,3.9,.20,.34),(.45,1.00,2.9,-.35,.30),(.05,1.02,2.5,-.80,.28),(-.35,.95,2.1,-1.20,.24),(.35,-.62,1.9,-.70,.15))):
        x=lambda t: -.55+t*ln_; L.append(([(-.30,y0*.9,z0),(.35,y0*1.05,z0+.10),(.90,y0*.95,z0*.80+rise*.25),(x(.62),y0*.8+.15,z0*.55+rise*.62-.18),(x(.84),y0*.7+.25,z0*.45+rise*.85+.10),(x(1.),y0*.6+.25,z0*.40+rise*1.05+.42)],w))
    for z0,y0,w in ((1.0,-.55,.22),(.95,-.15,.28),(1.05,.3,.3),(.8,.65,.3)): L.append(([(-.10,y0,z0+.20),(-.66,y0*.95,z0+.0),(-1.02,y0*.8,z0-.50),(-1.10,y0*.7,z0-1.05),(-1.32,y0*.6+.1,z0-1.50)],w))
    P+=hairbunch(f,L,'eef0e4','9db2bd','c4d2cf',ridge=.24,flat=.42,sub=6); P.append(cap(f,'b9c4c4','7f97a8',lim=lambda q: q[:,2]+.45-1.35*np.clip(-q[:,1]-.05,0,1)))
    # comb of coral and a band of shell
    for i,(x,h,b) in enumerate(((-.62,.62,-.22),(-.48,.86,-.10),(-.30,.70,.05))): P.append(tubeP('cor%d'%i,[f.w((x,.05,1.05)),f.w((x+b*.5,.02,1.05+h*.55)),f.w((x+b*1.6,.0,1.05+h))],[.055*f.S,.045*f.S,.018*f.S],paint(*RUST),7,3)); P.append(tubeP('cob%d'%i,[f.w((x+b*.5,.02,1.05+h*.50)),f.w((x+b*.5+.16,-.04,1.05+h*.80))],[.04*f.S,.015*f.S],paint(*RUST),6,2))
    P+=hoop(f,-1,z=-.44,r=.14,th=.022,col=paint(*JADE),n=2)
    bod=F.torso((.108,.086),(.080,.072),(.098,.088),bust=.036,sl=.034,zc=.68); F.neck(.036,sk.p,.03)
    F.add('shift',lambda p: np.maximum(bod(p)-.008,(p-n)[:,2]+.018),pl-A([.2,.18,.12]),n+A([.2,.16,.03]),.0040,paint(*BONE),1300); coat(F,J,bod,IND,trim=BONE[0],op=(.030,.060),o=.024,top=.006); P+=F.P; F.P=[]
    P.append(tails(J,BONE,L=.80,op=.02,name='under',n=9,amp=.022,seed=11,sway=(.13,.06),prof=((0,.100),(.25,.150),(.6,.21),(1,.27)),extra=lambda c,cl: mix(cl,H(RUST[0]),((c.S[:,1]>.86)&(np.sin(c.S[:,1]*150)>-.2))*1.),ns=70,nt=20,thick=.005))
    P.append(tails(J,IND,L=.72,op=.50,n=7,amp=.030,seed=6,sway=(.24,.08),back=.10,prof=((0,.118),(.18,.150),(.55,.25),(1,.36)),trim=BONE[0],tw=.02,lin=RUST[0],extra=lambda c,cl: wavepat(c,cl,13,9),lift=lambda a: .16*np.exp(-((a-1.7)/.9)**2),ns=90,nt=24))
    P+=sash(J,bod,RUST,z=.055,w=.040,ends=(.060,.50,1.6)); P+=F.P; F.P=[]
    for i in range(3): P.append(ropeP('rb%d'%i,[pl+A([np.sin(a)*.128,-np.cos(a)*.118,.018-.016*i+.02*np.sin(a+i)]) for a in np.linspace(0,2*np.pi,15)],.0085,BONE,6,2))
    for i,(a,z,r) in enumerate(((-.75,-.09,.036),(-1.15,-.13,.045),(-.40,-.16,.030))): c=pl+A([np.sin(a)*.165,-np.cos(a)*.150,z]); P.append(ballP('flt%d'%i,c,r,paint(*JADE,extra=lambda k,cl,c=c,r=r: mix(mix(cl,H('f2f7ea'),(ln(k.P-c-A([-.35,-.7,.45])*r)<.42*r)*1.),H('e2d2a8'),((np.abs((k.P-c)[:,0])<.10*r)|(np.abs((k.P-c)[:,2])<.10*r))*1.)),260)); P.append(tubeP('fls%d'%i,[c+A([0,0,r]),pl+A([np.sin(a)*.125,-np.cos(a)*.115,.0])],[.004,.004],paint(*BONE),5,2))
    P+=legs_(J,DEEP,rs=(.058,.060,.050,.046,.040))
    for k,yw in(('R',-.25),('L',.55)): F.boot(k,yw,paint(*WOOD),paint('1c2040'),1.10,.70,.056,.038,.170,fold=None,straps=(.12,.30,.48),strapc=paint(*BONE),frill=.0)
    # long bell sleeves pulled by the wind
    for k in 'RL':
        sh,el,w=J['sh'+k],J['el'+k],J['wr'+k]; u=u_(w-el); m=-1 if k=='R' else 1
        P.append(armP('slv'+k,[sh-A([m*.028,0,0]),sh+(el-sh)*.15,sh+(el-sh)*.6,el],[.036,.046,.046,.050],cloth(*IND),wr=((.5,3,.005,.16),),seg=18,nt=18,seed=3,up=(0,-1,0)))
        def bell(s,t,el=el,w=w,u=u,m=m):
            a=2*np.pi*s; c=el+(w-el)*(t*.92)[:,None]; R=aim((0,0,0),u,(0,-1,.1)); r=.050+.045*t**1.5; dn=np.clip(-(np.cos(a)[:,None]*R[:,0]+np.sin(a)[:,None]*R[:,1])[:,2],0,1)**1.4; q=c+(np.cos(a)*r)[:,None]*R[:,0]+(np.sin(a)*r)[:,None]*R[:,1]; drop=(.30*t**1.6)*dn; return q+drop[:,None]*A([.62,.10,-.78])+(.014*np.sin(a*5+t*6)*t)[:,None]*u
        b=SP('bel'+k,bell,40,16,cloth(*IND,seed=5,extra=lambda c,cl: mix(mix(wavepat(c,cl,7,4),H(BONE[0]),(c.S[:,1]>.93)*1.),H(RUST[0]),(c.S[:,2]<0)*1.)),thick=.005); q,N=b.PN(A([.0]),A([.3]),1.); b.flip=-1 if N[0]@(q[0]-(el+(w-el)*.276))<0 else 1; P.append(b); F.fore(k,sk.p,(.027,.020))
    P+=F.P; F.P=[]
    gx=u_((-.10,-.12,1.)); gc,gx=F.grip('R',gx,sk,None,r=.0112,L=1.0,hr=.0135,dist=.066); F.open('L',(-.5,.8,-.1),sk,None,r=.0105,L=1.10,curl=(.22,.30,.25),spread=.20,thumb=(.9,.3)); P+=F.P; F.P=[]
    dn=gc[2]/gx[2]*.985; Wp=lambda z,x=0.: gc+gx*z+A([x,0,0]); P.append(tubeP('staff',[Wp(-dn),Wp(-dn*.55,.012),Wp(-.1,-.008),Wp(.25,.010),Wp(.50,-.02),Wp(.66,.03)],[.017,.015,.014,.016,.020,.019],paint(*WOOD,st=(1,1,.2)),10,7)); hd_=Wp(.66,.03)
    P.append(tubeP('crk',[hd_-A([.004,0,.03]),hd_+A([-.05,0,.10]),hd_+A([-.03,0,.24]),hd_+A([.10,0,.30]),hd_+A([.205,0,.21]),hd_+A([.18,0,.09]),hd_+A([.10,0,.07])],[.020,.022,.022,.019,.015,.011,.005],paint(*WOOD),10,6)); P.append(ballP('pearl',hd_+A([.085,-.0,.175]),.052,paint(*BONE,e=.12,extra=lambda c,cl: mix(cl,H(JADE[0]),(np.sin(c.P[:,2]*130+c.P[:,0]*50)>.35)*1.)),420))
    for i,(dx,L_) in enumerate(((.0,.42),(.02,.30))): P.append(leafP('rib%d'%i,[hd_+A([-.03,0,.02]),hd_+A([.10,.05,-.04-.04*i]),hd_+A([.24,.04,.0-.06*i]),hd_+A([.24+L_*.6,.08,-.08*i+.03])],.030,cloth(*(RUST if i==0 else BONE)),up=(0,-1,.3),nt=14,ns=3,cup=.1,prof=((0,.5),(.5,1),(1,.9)),thick=.004))
    # the water she is holding up
    h=J['wrL']+J['hdL']*.17; pts=[h+A([.05,-.02,-.60]),h+A([.24,-.10,-.42])]+[h+A([np.cos(a)*r,-.10+np.sin(a)*r*.55,-.10+.075*a]) for a,r in((.3,.24),(1.5,.21),(2.8,.18),(4.1,.15),(5.4,.13),(6.7,.11),(8.0,.09),(9.0,.05))]
    P.append(tubeP('water',pts,[.006,.024,.042,.046,.044,.040,.036,.030,.022,.010],paint(*SLA,extra=lambda c,cl: mix(mix(cl,H(BONE[0]),(np.sin(c.S[:,0]*2*np.pi*2+c.S[:,1]*8)>.55)*1.),H(IND[0]),(np.sin(c.S[:,0]*2*np.pi*2+c.S[:,1]*8)<-.6)*1.)),12,7,flat=.55))
    for i,(a,b,r) in enumerate(((.30,.55,.020),(-.16,.62,.026),(.10,.74,.017),(.34,.18,.024),(-.22,.32,.015))): P.append(ballP('dr%d'%i,h+A([a,-.08,b]),r,paint(*(BONE if i%2 else SLA)),80))
    return P
def foe():
    """the drowned bosun: a jellyfish wearing the uniform"""
    J=rig(leg=(.46,.46),ank=.080,hipw=.080,tor=.52,sh=.165,arm=(.31,.31),neck=.08,lean=(.04,.12),RA=((-.62,-.22,-.76),(-.22,-.62,.30)),LA=((.66,-.42,-.42),(.10,-.72,.62)),RL=((-.12,-.16,-1),(-.08,.26,-1)),LL=((.22,.04,-1),(.06,.16,-1)),LH=(-.3,-.6,.7)); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk('6f9c8f','4d7a78')
    c=J['head']+A([0,-.03,.24]); R=rx(.18)@ry(-.10); Q=lambda p: (p-c)@R; W=lambda v: c+R@A(v,float); K=14
    def bell(p): q=Q(p); a=np.arctan2(q[:,0],q[:,1]); r=ln(q[:,:2]); rim=.034*np.abs(np.sin(a*K/2)); d=np.maximum(ell(q,(0,0,0),(.36,.36,.30)),-(q[:,2]+.055+rim)); return np.maximum(d,-ell(q,(0,0,-.10),(.315,.315,.22)))*.85
    def bc(k,cl): q=Q(k.P); a=np.arctan2(q[:,0],q[:,1]); st=np.abs(((a/(2*np.pi)*K)%1)-.5); r=ln(q[:,:2]); cl=mix(cl,H(RUST[0]),(st<.05+.18*np.clip((r-.10)/.26,0,1))*(r>.09)*1.); cl=mix(cl,H(BONE[0]),(np.abs(ell(q,(0,0,0),(.36,.36,.30)))<.02)*((q[:,2]<.01))*(st>.0)*0.); cl=mix(cl,H(IND[0]),(np.abs(r-.075)<.016)*(q[:,2]>.1)*1.); return dict(c=mix(cl,H('3a5a86'),(ell(q,(0,0,-.10),(.33,.33,.235))<.0)*1.),e=.10)
    P.append(Part('bell',bell,c-.42,c+.42,.0060,paint(*JADE,extra=bc),3400)); fc=c+R@A([0,.0,-.15])
    P.append(Part('mug',lambda p: su(ell(p,fc,(.155,.150,.20)),cone(p,fc,n+A([0,0,.0]),.11,.075),.05),fc-.36,fc+.24,.006,paint(*DEEP),700))
    for s in(-1,1): e=fc+A([s*.072,-.128,-.015]); P.append(Part('eye%d'%(s>0),lambda p,e=e,s=s: np.maximum(ell(p,e,(.050,.030,.050)),(p-e)@u_((s*.35,0,1.))-.014),e-.06,e+.06,.0025,lambda k,e=e: dict(c=mix(np.tile(H('f4f0cf'),(k.n,1)),H('1a2248'),(np.hypot(k.P[:,0]-e[0]+.008,k.P[:,2]-e[2]+.012)<.015)*1.),e=.55,r=.9),300))
    rg=np.random.default_rng(4)
    for i in range(18):
        a=2*np.pi*(i+.5)/18; r0=.31; L=rg.uniform(.42,.86)*(1.15 if abs(np.sin(a))>.5 else .8); w=rg.uniform(-.05,.05,4); d=A([np.sin(a),-np.cos(a),0]); 
        if np.cos(a)>.82: L*=.45
        p0=W(d*r0+A([0,0,-.06])); pts=[p0]+[p0+d*(.03+.07*np.sin(t*4+i))+A([w[j]+.10*t*t,0,-L*t]) for j,t in enumerate((.25,.5,.75,1.))]; P.append(tubeP('ten%d'%i,pts,[.017,.015,.012,.009,.003],paint(*(JADE if i%3 else RUST)),7,5))
    for i in range(7):       # frilled mouth arms as a beard
        x=(i-3)*.042; L=.34+.10*np.cos(i*1.7)-.03*abs(i-3); p0=fc+A([x*.8,-.125+.12*abs(x),-.08]); P.append(leafP('frl%d'%i,[p0,p0+A([x*.5,-.06,-L*.35]),p0+A([x*1.1+.03*np.sin(i*2),-.075,-L*.7]),p0+A([x*1.5+.05,-.04,-L])],.034,cloth(*(BONE if i%2 else JADE)),up=(0,-1,.2),nt=14,ns=4,cup=.5*np.sin(i)+.2,prof=((0,.7),(.3,1),(.55,.7),(.75,.9),(1,.08)),thick=.005))
    bod=F.torso((.135,.10),(.10,.09),(.112,.098),sl=.050,zc=.66); F.add('shirt',lambda p: np.maximum(bod(p)-.008,(p-n)[:,2]+.0),pl-A([.22,.2,.12]),n+A([.24,.2,.03]),.0045,paint(*BONE,extra=lambda c,cl: mix(cl,H(IND[0]),(np.sin((c.P-pl)[:,2]*110)>.2)*1.)),1100); coat(F,J,bod,DEEP,trim=BONE[0],op=(.045,.05),lapel=RUST[0]); P+=F.P; F.P=[]
    P.append(tails(J,DEEP,L=.66,op=.62,trim=None,lin=RUST[0],n=6,amp=.030,seed=9,sway=(.18,.10),prof=((0,.138),(.2,.17),(.6,.25),(1,.34)),extra=lambda c,cl: mix(cl,H(BONE[0]),(np.abs(c.S[:,1]-.80)<.018)*1.))); F.belt('belt',.035,.0,.020,paint(*WOOD),.036,.007,bod); bq=F.front(0,.035,o=.044); F.buck('bk',bq,np.eye(3),paint(*BONE),.030,.028,.007); P+=F.P; F.P=[]; P+=legs_(J,SLA,rs=(.066,.068,.056,.050,.042))
    for k,yw in(('R',-.3),('L',.4)): F.boot(k,yw,paint(*DEEP),paint('10152e'),1.15,.80,.062,.040,.170,fold=(paint(*RUST),.070)); P.append(arm_(J,k,DEEP,rs=(.058,.050,.044,.042),upto=.70,seed=9)); P.append(cuff_(J,k,RUST,r=.052,h=.10,flare=.035,at_=.66,trim=BONE[0])); F.fore(k,sk.p,(.032,.024))
    gx=u_((.06,-.16,1.)); gc,gx=F.grip('R',gx,sk,None,r=.0130,L=1.12,hr=.0135,dist=.072); fistP(F,'L',sk.p,(-.9,-.4,.2),1.12,.0130,.06); P+=F.P; F.P=[]; dn=gc[2]/gx[2]*.99; G=lambda z,x=0,y=0: gc+gx*z+A([x,y,0]); P.append(tubeP('hook',[G(-dn),G(0),G(.95)],[.015,.014,.014],paint(*WOOD,st=(1,1,.2)),10,5)); P.append(tubeP('hk2',[G(.80),G(1.0),G(1.12)],[.022,.020,.004],paint(*SLA),8,3)); P.append(tubeP('hk3',[G(.90),G(.98,.07),G(.95,.14),G(.84,.155)],[.015,.015,.012,.004],paint(*SLA),8,4))
    w=J['wrL']+J['hdL']*.09; P.append(tubeP('pipe',[w+A([.05,-.01,-.02]),w+A([-.06,-.05,.02]),w+A([-.15,-.07,.03])],[.011,.010,.009],paint(*BONE),8,3)); P.append(ballP('pip2',w+A([-.165,-.075,.020]),.022,paint(*BONE),160)); return P
HW=lambda y: np.interp(y,[-3.6,-1.5,1.5,3.6,5.2],[2.5,2.45,2.05,1.15,.10])
def deck(): return [planks('dk',-2.6,2.6,-3.6,5.2,.20,('a98468','9d785e','b38f72','8f6d58'),seed=7,gap=.055,ns=24,nt=30,nail='2a2a4a',relief=.012,hw=HW,wear=lambda c,cl: mix(cl,H('6b86a6'),sst(.60,.615,fbm(c.P,1.6,3,4))*.55))]
def rails():
    P=[]; ys=[-3.4,-1.5,.2,1.8,3.2,4.4,5.15]
    for s in(-1,1):
        for i in range(6): a,b=(s*HW(ys[i]),ys[i]),(s*HW(ys[i+1]),ys[i+1]); P.append(railP(a[0],a[1],b[0],b[1],.86+.055*i,WOOD,(RUST[0] if i<9 else BONE[0],),name='rl%d%d'%(s>0,i),n=2,top=BONE[0],cap=.085))
    P+=spar('spr',(0,4.6,.95),(0,10.5,3.9),.17,.07,paint(*WOOD,st=(1,.2,1)),((.12,.1),(.35,.08),(.6,.08)),paint(*BONE),14); return P
def wave():
    """the big one, about to break over the bow"""
    prof=A([(7.5,-2.2),(6.2,-.8),(5.4,1.2),(4.9,3.2),(3.9,5.0),(2.2,5.9),(.7,5.5),(.15,4.5),(.55,3.8)]); C=CubicSpline(np.linspace(0,1,len(prof)),prof); hgt=lambda s: (.30+.72*np.exp(-((s-.47)/.21)**2)+.05*np.sin(s*17))*sst(0,.16,s)*sst(1.,.84,s)
    X0,X1=-24.,12.
    def f(s,t): q=C(t); h=hgt(s); x=X0+(X1-X0)*s; z=-2.2+(q[:,1]+2.2)*h; y=8.2+(q[:,0]-1.)*(.55+.45*h)*1.; lob=.30*(.5+.5*np.sin(s*np.pi*14+.4))*sst(.72,1.,t); return np.stack([x+.9*np.sin(t*3)*h,y-lob*.6+.25*np.sin(s*20)*t,z-lob*.55],1)
    def col(c):
        s,t=c.S[:,0],c.S[:,1]; out=c.S[:,2]>0; fl=t*9+.55*np.sin(s*24)+.25*np.sin(s*61); st=fl%1; cl=np.tile(H(IND[0]),(c.n,1)); cl=mix(cl,H(SLA[0]),(st<.42)*1.); cl=mix(cl,H(JADE[0]),(st<.14)*1.); cl=mix(cl,H(DEEP[0]),(st>.90)*1.); e=.90-.055*np.abs(np.sin(s*np.pi*30))-.05*np.abs(np.sin(s*np.pi*11+1)); fo=t>e; cl=mix(cl,H(BONE[0]),fo*1.); cl=mix(cl,H(SLA[0]),fo*(np.abs(t-e-.022)<.006)*1.); d=scal(s*46,t*16); cl=mix(cl,H(BONE[1]),fo*(np.abs(d-.55)<.05)*(t>e+.05)*.9); return dict(c=cl*(.80+.20*c.ao)[:,None],r=.9)
    p=SP('wave',f,150,60,col,thick=.10); P=[p]; rg=np.random.default_rng(3)
    for i in range(210):      # foam heaped along the lip
        s=rg.uniform(.06,.94); t=rg.uniform(.90,1.); w=f(A([s]),A([t]))[0]; k=(.30+.62*hgt(s)); r=rg.choice([.14,.22,.34],p=[.45,.35,.20])*k; P.append(ballP('fo%d'%i,w+A([0,-.10*k,rg.uniform(-.25,.06)*k]),(r*1.15,r,r*.85),paint(*BONE,extra=lambda c,cl: mix(cl,H(SLA[0]),(c.N[:,2]<-.45)*1.)),70,res=.045))
    for i in range(40): s=rg.random(); q=f(A([s]),A([1.]))[0]; P.append(ballP('sp%d'%i,q+A([rg.uniform(-1,1),-rg.uniform(.2,2.2),rg.uniform(-2.2,.7)]),rg.uniform(.04,.13),paint(*BONE),50,res=.03))
    return P
def props():
    P=[]; P+=spar('mast',(-1.55,2.2,0),(-1.75,2.1,7.),.17,.11,paint(*WOOD,st=(1,1,.2)),((.05,.08),(.18,.06),(.33,.06)),paint(*BONE),12); P.append(tubeP('gaff',[(-1.68,2.05,4.5),(.2,2.3,5.6),(2.2,2.6,6.4)],[.07,.06,.05],paint(*WOOD),10,4))
    P.append(sailP('sail',[(-1.60,2.05,4.45),(2.1,2.6,6.35),(-1.55,2.0,2.10),(1.9,2.3,2.35)],RUST,billow=(.45,-.65,.0),n=8,seed=2,ns=40,nt=26,sag=.35,patch=[(.74,.80,.05,.07,SLA[0])],extra=lambda k,cl: mix(cl,H(BONE[0]),((np.abs(k.S[:,1]-.70-.03*np.sin(k.S[:,0]*40))<.012)|(np.abs(k.S[:,1]-.76-.03*np.sin(k.S[:,0]*40))<.008))*1.)))
    for i,(a,b) in enumerate((((-1.62,2.1,5.2),(-2.35,-.6,.95)),((-1.62,2.1,5.2),(-2.2,.6,.98)),((-1.62,2.1,5.2),(0,5.0,1.2)),((2.1,2.6,6.3),(2.2,.6,1.0)))): m=(A(a)+A(b))/2+A([.18,0,.05]); P.append(ropeP('rg%d'%i,[a,m,b],.020,BONE,6,8))
    P.append(tub((1.45,1.75,.36),.72,.25,WOOD,JADE[0],name='b1')); P.append(tub((1.05,2.35,.30),.60,.22,WOOD,JADE[0],name='b2',yaw=.6)); P.append(coil('co',(-1.35,1.15,0),.20,.030,5,BONE))
    0 and P.append(tubeP('wh',[(1.95+.26*np.cos(a)*0,-.35+.26*np.cos(a),.98+.26*np.sin(a)) for a in np.linspace(0,2*np.pi,13)],[.035]*3,paint(*BONE,extra=lambda c,cl: mix(cl,H(RUST[0]),(np.sin(c.S[:,1]*2*np.pi*4)>.0)*1.)),10,2)); return P
def sea(): grid_sea('sea3',amp=.85,seed=12,lam=8.,level=-2.3,choppy=1.15)
SKY=dict(top='#26335f',midc='#5b7796',hor='#d9cfae',mh=.30,sund=[.5,.16,-1.],sunc='#f3e8c8',suns=.9975,sune=.0002,glow=0.,cl='#8fa6b4',cs='#33426e',camt=.42,csoft=.010,cscale=[1.7,8.],ctop=.95,seed=2.4,band=9.)
SEA=dict(deep='#1e2a56',midc='#35508a',lite='#7f9fb4',foam='#eadfc4',hz='#93a6ac',hz0=26.,hz1=90.,hard=1.,foamt=.70,lines=.65)
LOOK=dict(shade='#4a5788',mid='#8f9cc0',rim=.65,rimc='#eadfc4',rimd=[-.6,.5,-.4],emit=1.); LOOKSET=dict(rim=.0)
SCN=dict(set=('rails','props','wave'),lights=[dict(t='dir',pos=[-3.4,-3.6,4.6],to=[0,0,0],c='#fff2d8',e=1.12,s=True,bias=.03,nbias=1.4,blur=.4)],hh=1.92,fh=2.15,facez=1.58,facefov=13,ppos=[.10,-4.45,1.90],pto=[.10,1.2,1.22],pfov=50,hero=dict(pos=(-.62,-1.35,0),rot=162),foe=dict(pos=(.55,1.05,0),rot=-16),hdx=.12)
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); g=globals()[w](); bake2('p3_'+w,g,r,ao=.20 if w in('hero','foe') else .5,floor=0. if w not in('deck','wave') else None,rays=40)

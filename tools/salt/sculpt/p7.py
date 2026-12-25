"""five more people for Salt, in the locked look: Iven, Sada, Tern, Berrit, Pell.  python3 p7.py <who> <res>   (LODTAG/LOWF as in all6.sh)"""
from p6 import *
KNOB=dict(edged=.52,ballr=.25,ballx=.035,wing=.0,lu=.03,ll=.035,shade=.9)
def person(J,off,S,R,warm,cool,creases,marks=None,k=.30,**kw):
    """a carved face on a neck. creases bow and fade, brush planes sit on top"""
    hc=J['head']+A(off); bf=brushface(warm,cool,k)
    def ex(s,c,q,col):
        g=lambda x,z,a,b: np.exp(-(((np.abs(q[:,0])-x)/a)**2+((q[:,2]-z)/b)**2)); fr=(q[:,1]<-.25)
        col=mix(col,H('b04a38'),(g(.45,-.33,.18,.10)*.30+g(0,-.40,.11,.09)*.38)*fr*(.7+.6*fbm(q,13,2,5)))      # wind on the nose and cheeks
        if marks is not None: col=marks(s,c,q,col,g,fr)
        col=bf(s,c,q,col); return mix(col,H(kw.get('crease','5e3430')),lines(q,creases)*fr*.55)
    K=dict(KNOB); K.update({a:b for a,b in kw.items() if a!='crease'}); f=Face(hc,S,R,extra=ex,**K); f.CR=creases; return f
def headbase(f,J,cols,brow=dict(),keep=2.0,neck=.043,tors=None):
    fp=f.part(tris=9000,res=.0016,dens=4.); fp.keep=keep if os.environ.get('LODTAG')!='lo' else 1.6; fp.disp=skindisp(f,f.CR); P=[fp,f.balls(dens=4.),f.brows(**brow)]
    F=Fig(J); (tors or torsoH)(F); F.neck(neck,paint(f.skin,f.skin2,.6,nz_=.05),.03); return P+F.P
def lockrow(f,starts,drop,w,cols,prefix,seed=0,curl=.12,back=.10,ridge=.24):
    """short locks that hang from a row of head points"""
    rg=np.random.default_rng(seed); L=[]
    for i,(x,y,z) in enumerate(starts):
        d=drop*rg.uniform(.80,1.15); s=np.sign(x) if abs(x)>.05 else rg.choice([-1,1]); L.append(([(x*.98,y,z+.10),(x*1.06,y+back*.4,z-d*.35),(x*1.05+s*curl*.3,y+back*.8,z-d*.72),(x*1.0+s*curl,y+back,z-d)],w*rg.uniform(.85,1.15)))
    return hairbunch(f,L,*cols,ridge=ridge,flat=.46,sub=5,seg=8,prefix=prefix)
def knitcap(f,col,band,z0=.10,h=1.28,slouch=(.10,.34),name='cap'):
    """a ribbed wool cap with a thick turned-up edge"""
    def g(q):
        k=q-np.stack([slouch[0]*np.clip(q[:,2]-.55,0,2)**1.3,slouch[1]*np.clip(q[:,2]-.55,0,2)**1.3,0*q[:,0]],1); a=np.arctan2(k[:,0],-k[:,1]+.1); d=ell(k,(0,.13,.32),(1.03,1.11,h-.20))-.012*np.sin(a*26); return np.maximum(d,-(k[:,2]-z0-.30*np.clip(-k[:,1]-.2,0,1)))
    def e(q): a=np.arctan2(q[:,0],-q[:,1]+.1); r=np.sqrt((q[:,0]/1.09)**2+((q[:,1]-.13)/1.17)**2); z=q[:,2]-z0-.12-.30*np.clip(-q[:,1]-.2,0,1); return np.maximum(np.abs(r-1.)*1.05-.065-.014*np.sin(a*30),np.abs(z)-.135)
    lo,hi=f.c-f.S*1.7,f.c+f.S*2.
    rib=lambda c,cl: (lambda q: mix(cl,cl*.62,sst(.35,.95,-np.sin(np.arctan2(q[:,0],-q[:,1]+.1)*26))*.55))(f.q(c.P))
    return [Part(name+'k',lambda p: g(f.q(p))*f.S*.75,lo,hi,.0042,paint(*col,.95,extra=rib),2200),Part(name+'e',lambda p: e(f.q(p))*f.S*.75,lo,hi,.0040,paint(*band,.95,extra=rib),1600)]
def kerchief(f,col,z0=.14,knot=(.30,1.12,-.05),spot=None):
    """cloth tied hard over the hair, two tails off the knot"""
    def g(q): d=ell(q,(0,.13,.31),(1.035,1.115,1.05)); d=d-.020*np.sin(q[:,0]*9+q[:,2]*7+3*q[:,1])*sst(-.6,.6,q[:,1]); return np.maximum(np.abs(d)-.035,-(q[:,2]-z0-.38*np.clip(-q[:,1]-.10,0,1)+.34*np.clip(q[:,1],0,1)))
    ex=(lambda c,cl: (lambda q: mix(cl,H(spot),(np.abs(np.abs(q[:,2]-z0-.38*np.clip(-q[:,1]-.10,0,1)+.34*np.clip(q[:,1],0,1)-.13)-.0)<.022)*.9))(f.q(c.P))) if spot else None
    P=[Part('kch',lambda p: g(f.q(p))*f.S*.75,f.c-f.S*1.6,f.c+f.S*1.7,.0040,paint(*col,.95,extra=ex),2400)]; k=f.w(knot); P.append(Part('kkn',lambda p: ell(p,k,(.024,.020,.020)),k-.05,k+.05,.0030,paint(*col),200))
    for i,(dx,dz,l) in enumerate(((.10,-.55,1.),(.34,-.30,.85))): a=A(knot); P.append(leafP('ktl%d'%i,[f.w(a),f.w(a+A([dx*.4,.18,dz*.35])*l),f.w(a+A([dx*.8,.24,dz*.75])*l),f.w(a+A([dx*1.2,.20,dz*1.1])*l)],.036,cloth(*col,seed=i),nt=10,ns=4,cup=.25*(-1)**i,prof=((0,.5),(.4,1),(1,.55)),thick=.005,dens=1.1))
    return P
# ================================================================ Iven Chalk, keeper of the harbour book. fifty-five, long face, counts everything twice
def ivenF():
    J=rigH(); CR=([(.53,-.12),(.70,-.05)],[(.53,-.18),(.73,-.18)],[(.51,-.23),(.68,-.30)],[(.13,-.36),(.29,-.45),(.42,-.60)],[(0,.33),(.28,.37),(.50,.31)],[(0,.43),(.26,.46)],[(.05,.10),(.045,.22)],[(.46,-.44),(.49,-.60)])
    return person(J,[.004,-.034,.134],.129,rx(.02),'f0c8a0','6a6078',CR,skin='c9a183',skin2='8f6a58',blush='b05a48',lip='a87864',lipd='5a322c',jaw=.44,jawz=-.66,cheek=.62,chin=(0,-.70,-1.10),chinr=(.14,.14,.14),nl=.27,nw=.078,nz=-.46,nup=-.045,ex=.345,ez=-.08,ew=.36,hu=(.066,.070),hl=(.046,.046),tilt=(-.030,-.030),browlift=(.03,.055),browa=(-.12,-.10),look=(.0,-.02),ir=.108,pup=.040,iris='8a9a86',iris2='3c4a3e',mx=(-.18,.18),mz=(-.795,-.790,-.786,-.790,-.800),brow='b9b2a4',browp=[(.08,.13),(.28,.21),(.50,.20),(.70,.08)],lash='3a2a28',lashw=.014,freckle=.15)
def iven():
    st6(0.); f=ivenF(); J=rigH(); P=headbase(f,J,None,dict(w=(.030,.052,.044,.010),tris=900,h=.080)); g=('b9b2a4','7a736c','ded8ca')
    # a chin beard with the lip shaved clean
    L=[]
    for i,a in enumerate(np.linspace(-1.05,1.05,13)): x=.60*np.sin(a); y=-.20-.55*np.cos(a); z=-.72-.30*np.cos(a); l=.30+.38*np.cos(a)**2; L.append(([(x,y,z+.12),(x*1.04,y-.06,z-.10),(x*.92+.04*np.sin(i*2.1),y-.05,z-.10-l*.55),(x*.72+.07*np.sin(i*3.7),y+.02,z-.10-l)],.115))
    P+=hairbunch(f,L,*g,ridge=.26,flat=.52,sub=5,prefix='bd'); P+=lockrow(f,[(s*.90,y,.02) for s in(-1,1) for y in(-.12,.12,.34)],.36,.13,g,'sd',2,curl=.02,back=.06)
    P+=knitcap(f,('4a5a58','2c3638'),('6a7a72','424c4c'),slouch=(.10,.40))
    # bone spectacles, low on the nose
    st6(0.); rim=paint(*BONE)
    for s in(-1,1): P.append(tubeP('sp%d'%(s>0),[f.w((s*.345+.195*np.sin(t),-.985+.10*abs(np.sin(t))*(s*np.sin(t)>0),-.155+.150*np.cos(t))) for t in np.linspace(0,2*np.pi,15)],[.0030]*15,rim,6,3)); P.append(tubeP('sa%d'%(s>0),[f.w((s*.535,-.90,-.12)),f.w((s*.80,-.45,-.07)),f.w((s*.90,.06,-.03))],[.0028]*3,rim,6,3))
    P.append(tubeP('sb',[f.w((-.150,-1.00,-.13)),f.w((0,-1.10,-.10)),f.w((.150,-1.00,-.13))],[.0030]*3,rim,6,3)); return P
# ================================================================ Sada Lean, shipwright. forties, broad and square, a marker behind her ear
def sadaF():
    J=rigH(); CR=([(.55,-.12),(.70,-.07)],[(.55,-.18),(.71,-.20)],[(.16,-.40),(.31,-.50),(.36,-.66)],[(0,.36),(.28,.40)])
    def mk(s,c,q,col,g,fr): return mix(col,H('b98a72'),sst(.017,.007,seg2(q[:,0],q[:,2],[(-.42,-.40),(-.56,-.62)]))*fr*.9)       # a chisel slipped once
    return person(J,[.004,-.034,.130],.132,rx(.0),'d89a70','4a3a4e',CR,mk,skin='8a5a42',skin2='573428',blush='8f4034',lip='8a4a42',lipd='3a1c1c',jaw=.56,jawz=-.57,cheek=.70,chin=(0,-.68,-.92),chinr=(.19,.14,.13),nl=.17,nw=.098,nz=-.39,nup=.02,ex=.365,ez=-.08,ew=.40,hu=(.092,.098),hl=(.050,.050),tilt=(.025,.025),browlift=(-.02,.045),browa=(.05,-.03),look=(.03,.0),ir=.118,pup=.046,iris='7a4a2a',iris2='2c1812',mx=(-.20,.24),mz=(-.655,-.690,-.690,-.665,-.615),lu=.050,ll=.066,brow='1c1416',browp=[(.09,.13),(.28,.215),(.50,.215),(.70,.10)],lash='140e10',lashw=.024)
def sada():
    st6(0.); f=sadaF(); J=rigH(); P=headbase(f,J,None,dict(w=(.028,.048,.038,.006),tris=900,h=.055)); g=('2a1f20','120d10','5a4038')
    # thick ropes of hair, caught at the back
    L=[]
    for i,x in enumerate(np.linspace(-.62,.62,8)): L.append(([(x,.80,.30),(x*1.02,1.12,-.20),(x*.70+.10,1.24,-.72),(x*.60+.26+.05*np.sin(i*2),1.22,-1.28-.10*(i%3))],.17))
    for s in(-1,1): L.append(([(s*.84,-.22,.30),(s*.97,-.20,.04),(s*.985,-.14,-.26),(s*.95,-.10,-.50)],.10))
    P+=hairbunch(f,L,*g,ridge=.34,flat=.78,sub=7,seg=9,prefix='rp'); P+=kerchief(f,RUST,spot=BONE[0]); P+=hoop(f,-1,z=-.42,r=.085,th=.020,col=paint(*BONE)); P+=hoop(f,1,z=-.42,r=.085,th=.020,col=paint(*BONE))
    P.append(tubeP('mrk',[f.w((.93,-.62,.10)),f.w((.98,.02,.02)),f.w((.97,.56,-.06))],[.0035,.0070,.0070],paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(c.S[:,1]<.14)*.9)),8,4)); return P
# ================================================================ Tern Low, dock spotter. twenty, quick, freckled, hair she cuts herself
def ternF():
    J=rigH(); CR=([(.12,-.42),(.27,-.52),(.31,-.63)],)
    return person(J,[.004,-.036,.128],.127,rx(-.02),'ffd0a8','6e6484',CR,skin='dcae8c',skin2='a8705a',blush='c4543e',lip='bf6e5c',lipd='5c2624',jaw=.47,jawz=-.54,cheek=.70,chin=(0,-.70,-.86),chinr=(.12,.12,.11),nl=.15,nw=.062,nz=-.36,nup=.055,ex=.365,ez=-.10,ew=.42,hu=(.130,.142),hl=(.066,.066),tilt=(.030,.030),browlift=(.03,.075),browa=(-.05,-.08),look=(-.03,.02),ir=.138,pup=.056,iris='6f9a8a',iris2='24443e',mx=(-.19,.25),mz=(-.625,-.665,-.665,-.630,-.560),lu=.040,ll=.054,brow='7a3e22',browp=[(.10,.15),(.29,.235),(.49,.235),(.66,.14)],lash='2a1614',lashw=.022,freckle=.95)
def tern():
    st6(0.); f=ternF(); J=rigH(); P=headbase(f,J,None,dict(w=(.022,.038,.032,.005),tris=800,h=.050)); g=('9a4a26','5a2616','d8854a')
    P.append(cap(f,'8a4224','5a2616',lim=lambda q: q[:,2]+.12+.42*np.clip(q[:,1]-.10,0,1)-1.0*np.clip(-q[:,1]-.05,0,1),tris=1500)); L=[]; rg=np.random.default_rng(8)
    on=lambda a,t,h=1.: A([np.sin(a)*np.sin(t)*h*1.0,.13-np.cos(a)*np.sin(t)*h*1.08,.31+np.cos(t)*.96*h])       # a point on the scalp: a round, t down from the crown
    # hacked short in two goes from a whorl behind the crown, all of it swept to her left
    wrap=lambda a: (a+np.pi)%(2*np.pi)-np.pi
    end=lambda a: np.interp(abs(wrap(a)),[0,.45,.95,1.45,2.1,np.pi],[1.30,1.34,1.62,1.98,2.36,2.46])     # how far down it reaches: brow, temple, ear, nape
    for ring,(t0,n,w,k,h) in enumerate(((.42,19,.180,1.,1.04),(.10,14,.190,.80,1.10))):
        for i in range(n):
            a0=2*np.pi*(i+.5*ring+rg.uniform(-.18,.18))/n; sw=.42+.22*np.cos(a0)+rg.uniform(-.10,.16); a1=a0+sw; te=end(a1)*k*rg.uniform(.93,1.07); T=np.linspace(t0,te,5)
            L.append(([tuple(on(a0+sw*u**1.2,t,h+.05*np.sin(np.pi*u)+(.10+.08*rg.random())*max(0,u-.72)/.28)) for u,t in zip(np.linspace(0,1,5),T)],w))
    P+=hairbunch(f,L,*g,ridge=.20,flat=.42,sub=4,prefix='hk',streak=lambda i: 'c07a3e' if i in(4,20) else None)
    # one gull-bone pin keeps it off her good eye
    k=f.w((-.80,-.66,.44)); P.append(Part('tgl',lambda p: np.minimum(cone(p,k+f.R@A([-.034,.006,.012]),k+f.R@A([.034,-.006,-.012]),.0068,.0060),9),k-.06,k+.06,.0020,paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.abs((c.P-k)[:,0])-.016)<.0025)*.9)),160)); return P
# ================================================================ navy: bone white coats, charcoal hats, one bone part each
def bicorne(f,tilt=0.,cock=RUST):
    st6(.9); R=f.R@ry(tilt); O=f.w((0,.10,.60)); pts=[(-1.62,.30),(-1.50,-.02),(-.8,-.10),(.8,-.10),(1.50,-.02),(1.62,.30),(1.30,.68),(.66,1.18),(0,1.32),(-.66,1.18),(-1.30,.68)]; Q=lambda p: (p-O)@R/f.S
    P=[Part('hat',lambda p: (lambda q: np.maximum(poly2(q[:,0],q[:,2],pts),np.minimum(np.abs(np.abs(q[:,1])-(.62-.30*np.clip(q[:,2],0,1.5)*.9-.05*q[:,0]**2)).clip(0)-.055,ell(q,(0,0,.05),(.96,.60,.86))))*f.S*.7)(Q(p)),O-f.S*1.9,O+f.S*2.,.0040,paint(*CHAR,extra=lambda c,cl: (lambda q: mix(cl,H(BONE[0]),sst(.115,.095,-poly2(q[:,0],q[:,2],pts))*(np.abs(q[:,1])>.2)*1.))(Q(c.P))),2600)]
    cc=O+R@(A([.62,-.56,.46])*f.S); P.append(Part('ccd',lambda p: ell(p,cc,(.019,.008,.019),R),cc-.05,cc+.05,.0025,paint(*cock),160)); st6(0.); return P
def berritF():
    J=rigC(); CR=([(.53,-.12),(.70,-.05)],[(.12,-.36),(.27,-.46),(.36,-.64)],[(.44,-.36),(.47,-.62)],[(0,.32),(.28,.36),(.48,.30)],[(.05,.10),(.045,.20)])
    return person(J,[0,-.032,.128],.123,rx(-.04),'f4d0b0','5a5a84',CR,skin='c49a7c',skin2='7e5a58',blush='a85048',lip='9c6458',lipd='46242a',jaw=.45,jawz=-.62,cheek=.60,chin=(0,-.72,-1.03),chinr=(.13,.14,.13),nl=.30,nw=.060,nz=-.43,nup=-.035,ex=.340,ez=-.075,ew=.40,hu=(.070,.074),hl=(.046,.046),tilt=(.045,.045),browlift=(-.03,.03),browa=(.14,.08),look=(-.03,.0),ir=.110,pup=.036,iris='8fb0c4',iris2='2f4c66',mx=(-.18,.18),mz=(-.725,-.722,-.722,-.720,-.712),brow='3a302e',browp=[(.09,.115),(.29,.205),(.51,.215),(.72,.120)],lash='241a1e',lashw=.020)
def berrit():
    st6(0.); f=berritF(); J=rigC(); P=headbase(f,J,None,dict(w=(.024,.040,.030,.004),tris=800,h=.050),neck=.038,tors=torsoC); g=('4a3c38','241c1e','8a7468'); P.append(cap(f,'3a302e','241c1e',lim=lambda q: q[:,2]+.10-1.0*np.clip(-q[:,1]-.05,0,1),tris=1300))
    L=[]                      # combed straight back into a short tied tail
    for x in np.linspace(-.7,.7,7): L.append(([(x*.9,.30,1.12),(x*1.02,.86,.70),(x*.80,1.16,.05),(x*.34,1.24,-.42)],.17))
    for i,(x,l) in enumerate(((-.10,.62),(.06,.74),(.18,.56))): L.append(([(x,1.18,-.40),(x*1.4,1.36,-.62),(x*1.7,1.38,-.62-l*.6),(x*2.2+.06,1.30,-.62-l)],.15))
    P+=hairbunch(f,L,*g,ridge=.22,flat=.50,sub=6,prefix='qu'); P.append(ringP('tie',f.w((.04,1.24,-.42)),f.R@u_((0,.35,-1)),.030,.026,.007,paint(*RUST),seg=16))
    # a carved bone measure over one eye: a ring with marks cut round it
    e=A([.340,-1.0,-.075]); P.append(tubeP('mon',[f.w(e+A([.225*np.sin(t),.05*abs(np.sin(t))*(np.sin(t)>0)*2,.215*np.cos(t)])) for t in np.linspace(0,2*np.pi,19)],[.0052]*19,paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs((c.S[:,1]*16)%1-.5)<.13)*.9)),8,3)); P.append(tubeP('mns',[f.w((.56,-.90,-.02)),f.w((.86,-.35,.10)),f.w((.98,.25,.18))],[.0035]*3,paint(*LEA),6,4))
    return P+bicorne(f,.05)
def pellF():
    J=rigC(); CR=([(.55,-.11),(.71,-.07)],[(.55,-.17),(.72,-.19)],[(.16,-.40),(.34,-.50),(.44,-.66)],[(0,.30),(.30,.34),(.54,.28)],[(0,.40),(.28,.44)],[(.05,.06),(.05,.20)])
    def mk(s,c,q,col,g,fr): col=mix(col,H('7a5a50'),(g(.40,-.70,.30,.26)*.55+g(0,-.92,.26,.16)*.5)*fr); return mix(col,H('e0b89c'),sst(.018,.008,seg2(q[:,0],q[:,2],[(.30,.40),(.46,.06),(.52,-.06)]))*fr*.95)
    def broke(s,q,m,d): return d-.030*np.exp(-(((q[:,0]-.07)/.07)**2+((q[:,2]+.12)/.07)**2+((q[:,1]+.95)/.12)**2))       # a nose that met a stave
    return person(J,[0,-.034,.126],.134,rx(.03),'eab48e','5c4a60',CR,mk,sdf=broke,skin='b4785a',skin2='74463a',blush='a83e32',lip='9a5a4a',lipd='44201e',jaw=.60,jawz=-.60,cheek=.70,chin=(0,-.66,-.98),chinr=(.22,.15,.14),nl=.20,nw=.104,nz=-.41,nup=-.02,ex=.360,ez=-.075,ew=.34,hu=(.056,.064),hl=(.044,.044),tilt=(-.010,-.010),browlift=(-.055,-.030),browa=(.10,.06),look=(-.02,.0),ir=.104,pup=.036,iris='7a7060',iris2='2e2a24',mx=(-.20,.20),mz=(-.755,-.745,-.742,-.748,-.765),brow='6a3420',browp=[(.07,.10),(.28,.17),(.52,.17),(.74,.06)],lash='2a1816',lashw=.016,muz=.03)
def pell():
    st6(0.); f=pellF(); J=rigC(); P=headbase(f,J,None,dict(w=(.040,.062,.052,.012),tris=1000,h=.085),neck=.052,tors=torsoC); g=('8a4426','4a2016','c07a48'); P.append(cap(f,'7a3c22','4a2016',lim=lambda q: q[:,2]+.12-1.0*np.clip(-q[:,1]-.05,0,1),tris=1300)); L=[]
    for s in(-1,1):         # a moustache like a hull fender, and sideburns to match
        for i in range(4): L.append(([(s*(.02+.03*i),-.98+.01*i,-.555-.02*i),(s*(.20+.03*i),-.99+.03*i,-.62-.03*i),(s*(.40+.04*i),-.84+.05*i,-.74-.05*i),(s*(.56+.05*i),-.66+.06*i,-.92-.10*i)],.105))
        for i in range(3): L.append(([(s*.86,-.30+.17*i,.02),(s*.92,-.32+.17*i,-.28),(s*.82,-.36+.17*i,-.56),(s*.70,-.42+.17*i,-.80)],.13))
    P+=hairbunch(f,L,*g,ridge=.28,flat=.62,sub=6,prefix='ms'); st6(0.)
    # a bone guard strapped under the chin, tallied
    def j(p): q=f.q(p); d=f.base(q); return np.maximum(np.abs(d-.050)-.022,np.maximum(np.maximum(q[:,2]+.86,-(q[:,2]+1.30)),q[:,1]+.16))*f.S*.8
    P.append(Part('grd',j,f.c-f.S*1.7,f.c+f.S*.2,.0024,paint(*BONE,extra=lambda c,cl: (lambda q: mix(cl,H(ETCH),((np.abs(((q[:,0]+.31)/.085)%1-.5)<.11)&(np.abs(q[:,2]+1.02)<.075)&(np.abs(q[:,0])<.30)|(np.abs(q[:,2]+.90)<.010))*.9))(f.q(c.P))),900))
    for s in(-1,1): P.append(tubeP('gs%d'%(s>0),[f.w((s*.62,-.30,-.92)),f.w((s*.86,-.12,-.40)),f.w((s*.98,-.02,.18))],[.0050]*3,paint(*LEA),6,5,flat=.5))
    return P+bicorne(f,-.04)
if __name__=='__main__':
    import mk; w=sys.argv[1]; r=int(sys.argv[2]); bake2('p7_'+w,globals()[w](),r,ao=.10,rays=40)

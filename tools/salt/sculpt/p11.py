"""the islands: landmarks nobody else has, one prop every 14 m along x so each can be lifted out alone, and the frozen ground they stand on.
python3 p11.py <isle_a|isle_b|isle_c|ground> <res>    front faces -y, feet on z=0"""
from s6 import *
from p7 import leafP
from room3 import rock,beam,pt
STEP=14.
SNOW='e2e9ee'; STONE=('6f7480','474c5c'); TEAL=('4f7f88','2c4d5c')
snowy=lambda k,cl,a=.35,b=.75: mix(cl,H(SNOW),sst(a,b,k.N[:,2]+.45*(fbm(k.P,3.,3,4)-.5))*.95)
bonec=lambda rows=(.3,.33): paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.min([np.abs(c.S[:,1]-r) for r in rows],0)<.008)*.85))
def ici(name,a,b,n,seed,l=(.08,.30)):
    rg=np.random.default_rng(seed); P=[]
    for i in range(n): q=A(a,float)+(A(b,float)-A(a,float))*(i+rg.uniform(.2,.8))/n; h=rg.uniform(*l); P.append(Part('%s%d'%(name,i),lambda p,q=q,h=h: cone(p,q,q-A([0,0,h]),.028,.002),q-A([.04,.04,h+.02]),q+.04,.010,paint('cfe0e6','8fb0c0'),36,dens=.6))
    return P
# ---------------------------------------------------------------- near: Knucklemere, Caulk Key, Three Pennies
def wheel(o):
    P=[]; c=o+A([0,0,1.35]); R=1.50; W=lambda a,r,x: c+A([x,np.cos(a)*r,np.sin(a)*r]); st6(.5)
    for s in(-1,1):
        P.append(tubeP('wr%d'%(s>0),[W(a,R,s*.27) for a in np.linspace(0,2*np.pi,25)],[.060]*25,paint(*OAK),6,2)); P.append(tubeP('wq%d'%(s>0),[W(a,R*.62,s*.27) for a in np.linspace(0,2*np.pi,17)],[.040]*17,paint(*OLD),5,2))
        for i in range(8): a=i*np.pi/4+.2; P.append(beam('sp%d%d'%(s>0,i),W(a,.12,s*.27),W(a,R,s*.27),.045,.045,paint(*OAK,st=(1,.3,.3)),i,60))
    st6(.8)
    for i in range(14): a=i*2*np.pi/14; q=W(a,R+.05,0); T=rx(a); P.append(Part('pd%d'%i,lambda p,q=q,T=T,i=i: box(p-q,(0,0,0),(.34,.20,.026),.008,T),q-.45,q+.45,.020,paint(*((OLD,OAK)[i%2]),st=(.2,1,1),seed=i,extra=snowy),80))
    st6(0.); P.append(tubeP('ax',[c-A([.95,0,0]),c+A([.62,0,0])],[.11,.11],bonec((.12,.86)),10,2)); P.append(ringP('hb',c,(1,0,0),.14,.34,.05,paint(*IRN),seg=14))
    for i in range(9): a=np.pi+.35+i*.30; q=W(a,R+.12,0); P+=ici('wi%d'%i,q-A([.28,0,0]),q+A([.28,0,0]),2,i,(.15,.42))
    st6(.6)      # the post that carries the outer end
    P.append(beam('pp',(o[0]+.50,o[1],0),(o[0]+.50,o[1],1.52),.10,.10,paint(*OAK,st=(1,1,.12)),3,120)); return P
def tally(o):
    """the crooked beam: three names, three weights, and a fourth hook with the clerk's seal"""
    P=[]; st6(.7)
    for s in(-1,1): st6(0.); P.append(bone_rib('tp%d'%(s>0),[o+A([s*4.0,0,-.1]),o+A([s*4.15,0,.9]),o+A([s*4.05,0,1.8]),o+A([s*3.70,0,2.55])],[.17,.18,.14,.05],10,(.30,.34),.32)); P.append(rock('tf%d'%(s>0),o+A([s*4.0,0,.05]),(.42,.38,.30),STONE[0],seed=3+s,tris=260,extra=snowy))
    st6(.9); P.append(beam('tb',o+A([-4.25,-.10,2.28]),o+A([4.25,-.10,2.10]),.13,.15,paint(*OAK,st=(.1,1,1)),7,420)); st6(0.)
    for s,z in((-1,2.30),(1,2.12)):
        for i in range(3): P.append(ropeP('tl%d%d'%(s>0,i),[o+A([s*4.02+.06*(i-1),-.02+np.cos(a)*.24,z+np.sin(a)*.21]) for a in np.linspace(0,2*np.pi,11)],.022,HEMP,6,2))
    for i,x in enumerate((-2.6,-1.0,.7,2.4)):
        z=2.10-.02*x; P.append(ropeP('hk%d'%i,[o+A([x,-.12,z]),o+A([x+.02,-.14,z-.42])],.014,HEMP,5,2)); c=o+A([x+.02,-.14,z-.66]); fourth=i==3
        ex=lambda k,cl,c=c,i=i: mix(mix(cl,H(ETCH),(np.min([np.abs((k.P-c)[:,2]-.13+.055*j) for j in range(3+i)],0)<.010)*(np.abs((k.P-c)[:,0])<.075)*.9),H(RUST[0]),((k.P-c)[:,2]<-.15)*.0)
        P.append(Part('ty%d'%i,lambda p,c=c,i=i: box(p-c,(0,0,0),(.13,.030,.25+.03*(i%2)),.02,ry(.05*(i-1))),c-.36,c+.36,.013,paint(*(BONE if not fourth else CHAR),extra=ex),240,dens=2.2))
        w=c+A([0,0,-.46]); P.append(ropeP('tw%d'%i,[c+A([0,0,-.24]),w+A([0,0,.12])],.012,HEMP,5,1))
        if not fourth: P.append(rock('wt%d'%i,w,(.17,.16,.15),STONE[0],seed=i+9,tris=180)); 
        else: P.append(Part('sl',lambda p: cyl(p,w+A([0,-.02,0]),w+A([0,.03,0]),.13,.012),w-.17,w+.17,.010,paint(*RUST,extra=lambda k,cl: mix(cl,H(BONE[0]),(np.abs(ln((k.P-w)[:,[0,2]])-.085)<.010)*1.)),200))
    P+=ici('ti',o+A([-3.6,-.12,2.13]),o+A([3.6,-.12,1.98]),16,4); return P
def stocks(o):
    """a hull half planked, up on timber"""
    P=[]; st6(.6); L=2.5; hb=lambda t: .92*np.sin(np.pi*np.clip(t*.86+.12,0,1))**.75; ky=lambda t: o[1]-L+2*L*t
    P.append(tubeP('kl',[o+A([0,-L-.35,1.75]),o+A([0,-L+.05,.75]),o+A([0,-L*.6,.52]),o+A([0,L*.6,.52]),o+A([0,L,.62]),o+A([0,L+.12,1.45])],[.05,.075,.08,.08,.075,.05],paint(*OAK,st=(1,.2,1)),8,4))
    for i in range(9):
        t=.06+.11*i; b=hb(t); y=ky(t)-o[1]
        for s in(-1,1): st6(0.); P.append(tubeP('rb%d%d'%(s>0,i),[o+A([0,y,.55]),o+A([s*b*.62,y,.62]),o+A([s*b*.98,y,1.02]),o+A([s*b*1.03,y,1.62])],[.05,.052,.046,.036],paint(*(BONE if i%2 else OLD)),6,3))
    st6(.9)
    for s in(-1,1):      # planks as high as they have got
        for j in range(3 if s<0 else 5):
            f=lambda u,v,s=s,j=j: (lambda t,h: np.stack([o[0]+s*(hb(t)*np.interp(h,[0,.35,.8,1.6],[.10,.66,1.02,1.08])+.05),ky(t),o[2]+.56+h],1))(.03+.93*u,.04+.175*(j+v*.94)); p=SP('pk%d%d'%(s>0,j),f,22,2,paint(*((OAK,OLD,('7a5648','4c3632'))[(j+(s>0))%3]),st=(1,.12,1),seed=j,extra=snowy),thick=.035); q,N=p.PN(A([.5]),A([.5]),1.); p.flip=-1 if N[0,0]*s<0 else 1; P.append(p)
    for y in(-1.5,0,1.5):
        P.append(beam('cb%d'%(y*2),o+A([-1.15,y,.42]),o+A([1.15,y,.42]),.10,.09,paint(*OAK,st=(.15,1,1)),int(y+5),140))
        for s in(-1,1): P.append(beam('cs%d%d'%(s>0,y*2),o+A([s*1.05,y,0]),o+A([s*1.0,y,.42]),.09,.09,paint(*OLD),3,80)); P.append(beam('cp%d%d'%(s>0,y*2),o+A([s*1.55,y,0]),o+A([s*1.0,y,1.15]),.05,.05,paint(*OAK),4,80))
    return P
def shed(o):
    """red roof on posts, open to the slip"""
    P=[]; W=1.75; D=2.3
    for sx,h in((-1,2.55),(1,3.15)):
        for sy in(-1,1): st6(.4); P.append(beam('sp%d%d'%(sx>0,sy>0),o+A([sx*W*.92,sy*D*.86,0]),o+A([sx*W*.92,sy*D*.86,h]),.10,.10,paint(*OAK,st=(1,1,.12)),int(sx+sy+3),160)); P.append(beam('sk%d%d'%(sx>0,sy>0),o+A([sx*W*.92,sy*D*.86,h-.65]),o+A([sx*W*.92,sy*D*.34,h-.05]),.055,.055,paint(*OLD),3,70))
        P.append(beam('sb%d'%(sx>0),o+A([sx*W*.92,-D-.1,h]),o+A([sx*W*.92,D+.1,h]),.09,.09,paint(*OAK,st=(1,.12,1)),5,160))
    st6(.55); a=np.arctan2(.60,2*W*.92); n=6; T=ry(-a); L=(2*W+.7)/np.cos(a)/n
    for i in range(n):
        t=(i+.5)/n; m=o+A([-W-.35+(2*W+.7)*t,0,2.70+.60*((-W-.35+(2*W+.7)*t)+W*.92)/(2*W*.92)])
        P.append(Part('sh%d'%i,lambda p,m=m,i=i: (lambda q: box(q-np.stack([0*q[:,0],0*q[:,0],.030*np.sin(np.floor(q[:,1]/.24)*5.1+i)],1),(0,0,0),(L*.62,D+.22,.032),.014))((p-m)@(T@ry(.09))),m-A([L+.1,D+.4,L*.6+.1]),m+A([L+.1,D+.4,L*.6+.1]),.026,paint(*RUST,st=(.2,1,1),seed=i,extra=lambda k,cl,i=i: mix((lambda q: cl*((.78+.34*((np.sin(np.floor(q/.24)*7.7+i*3)*43.7)%1))*(1-.5*sst(.05,.015,np.minimum((q/.24)%1,1-(q/.24)%1))))[:,None])(k.P[:,1]-o[1]),H(SNOW),sst(.46,.60,fbm(k.P,1.3,3,5))*sst(.3,.8,k.N[:,2])*.95)),420,dens=.8))
    P+=ici('si',o+A([-W-.42,-D,2.50]),o+A([-W-.42,D,2.50]),14,6); return P
def board(o):
    """what a berth costs, chalked up and argued over"""
    P=[]; st6(.6)
    for s in(-1,1): P.append(beam('bp%d'%(s>0),o+A([s*.98,0,0]),o+A([s*.98,0,2.25]),.085,.085,paint(*OAK,st=(1,1,.12)),int(s+2),130))
    def ex(k,cl):
        q=k.P-o; r=np.floor((q[:,2]-.45)/.235); v=((q[:,2]-.45)/.235)%1; n=1+(r*5+3)%6; u=(q[:,0]+.70)/.16; on=(u>0)&(u<n)&(np.abs(v-.5)<.30)&(np.abs((u%1)-.5+.12*(v-.5))<.10); return mix(mix(cl,H('d9dcd6'),on*(q[:,1]<0)*.85*sst(.25,.45,fbm(k.P,11,2,3))),H(RUST[0]),((np.abs(q[:,2]-1.17)<.012)&(np.abs(q[:,0])<.78)&(q[:,1]<0))*.9)
    P.append(Part('bs',lambda p: box(p-o,(0,0,1.16),(.90,.035,.76),.02),o+A([-1,-.1,.3]),o+A([1,.1,2.05]),.022,paint('3c4654','262e3c',extra=ex),500,dens=2.2)); st6(0.)
    for z in(.38,1.95): P.append(tubeP('bf%d'%(z>1),[o+A([-1.05,-.05,z]),o+A([0,-.06,z+.02]),o+A([1.05,-.05,z])],[.05,.056,.05],bonec((.1,.13,.87,.9)),7,3))
    st6(.9); P.append(pt('bt',lambda q: box(q,(0,0,0),(1.18,.26,.035),.015,rx(.22)),o+A([0,-.02,2.36]),(1.25,.35,-.15,.15),.022,paint(*RUST,extra=snowy),200)); return P
def penny(o,kind=0):
    """a stone coin taller than a person, looking out to sea"""
    P=[]; st6(0.); c=o+A([0,0,1.02]); T=rx(-.08)@ry(.05*(1-kind))
    def f(p):
        q=(p-c)@T; r=ln(q[:,[0,2]]); d=np.maximum(r-.92,np.abs(q[:,1])-.17); d=np.maximum(d,-(np.maximum(np.abs(r-.74)-.030,-(q[:,1]+.135)))); m=np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],1)
        face=np.min([ell(m,(.25,-.17,.26),(.20,.12,.050),ry(.18)),ell(q,(0,-.17,.0),(.085,.16,.24)),ell(q,(0,-.17,-.33),(.24,.11,.050)),ell(q,(0,-.17,-.44),(.16,.09,.045)),ell(m,(.40,-.17,-.10),(.16,.07,.19))],0); d=su(d,face,.04); d=ss(d,ell(m,(.24,-.21,.13),(.125,.09,.070)),.02); d=np.minimum(d,ell(m,(.24,-.165,.13),(.075,.06,.050)))
        return d-.020*(fbm(p,5,3,2+kind)-.5)-.05*sst(.62,.75,fbm(p,2.3,2,8+kind))*-1.
    ex=lambda k,cl: (lambda q: mix(snowy(k,mix(cl,H('5c6a78'),sst(.50,.62,fbm(k.P,2.4,3,5))*.5),.45,.8),H(ETCH),(((np.abs(ln(q[:,[0,2]])-.74)<.028)|(np.hypot((np.abs(q[:,0])-.24)/.125,(q[:,2]-.13)/.070)<1)*(np.hypot((np.abs(q[:,0])-.24)/.07,(q[:,2]-.13)/.045)>1)|((np.abs(q[:,2]+.385)<.012)&(np.abs(q[:,0])<.20)))&(q[:,1]<-.05))*.65))((k.P-c)@T)
    P.append(Part('pn',f,c-1.15,c+1.15,.024,paint('b5b0a6','7b7c86',extra=ex),4200,dens=1.6)); P.append(rock('pb',o+A([0,.05,.04]),(.72,.45,.28),STONE[0],seed=5+kind,tris=420,extra=snowy)); return P
def steps(o):
    P=[]; st6(0.)
    for i in range(5): h=.12+.11*i; P.append(pt('st%d'%i,lambda q,i=i,h=h: box(q+.05*(np.stack([fbm(q,1.7,3,i),fbm(q,1.7,3,i+7),q[:,2]*0+.5],1)-.5),(0,0,h/2),(1.45-.03*i,.20,h/2),.03),o+A([0,-.8+.38*i,0]),(1.6,.35,-.03,h+.1),.022,paint(*STONE,seed=i,extra=lambda k,cl: snowy(k,cl,.55,.95)),1300)); P[-1].keep=dict(lo=.6)
    return P
def boulders(o):
    st6(0.); return [rock('bo%d'%i,o+A([x,y,z]),s,STONE[i%2] if False else STONE[0],seed=21+i,tris=t,extra=snowy) for i,(x,y,z,s,t) in enumerate(((0,0,.18,(.62,.52,.46),520),(.78,-.22,.06,(.36,.34,.26),260),(-.62,-.34,.04,(.30,.26,.20),200)))]
def ridge(o):
    """the broken edge of the shore: 4 m of it, going down into the water"""
    st6(0.); P=[]; rg=np.random.default_rng(8)
    for i in range(6): x=-1.75+.70*i; P.append(rock('rg%d'%i,o+A([x,rg.uniform(-.12,.12),-.28+rg.uniform(-.06,.08)]),(rg.uniform(.52,.72),.55,rg.uniform(.42,.62)),('626a78','6f7480','585f70')[i%3],seed=40+i,tris=300,extra=lambda k,cl: mix(snowy(k,cl),H('2f3a4c'),sst(-.42,-.62,k.P[:,2])*.8)))
    return P
# ---------------------------------------------------------------- far
def lens(o):
    """the harbour light: a glass taller than its keeper, and shutters to turn it"""
    P=[]; c=o+A([0,0,1.95]); st6(.4)
    for s in(-1,1): P.append(beam('lp%d'%(s>0),o+A([s*1.55,.05,0]),o+A([s*1.42,.05,3.55]),.12,.12,paint(*OAK,st=(1,1,.12)),int(s+3),200)); P.append(beam('lk%d'%(s>0),o+A([s*1.55,1.25,0]),o+A([s*1.42,.1,2.6]),.08,.08,paint(*OLD),4,100)); P.append(beam('lo%d'%(s>0),o+A([s*1.52,-.55,.12]),o+A([s*1.52,1.3,.12]),.10,.10,paint(*OAK),5,90))
    P.append(beam('lt',o+A([-1.85,.05,3.55]),o+A([1.85,.05,3.55]),.13,.13,paint(*OAK,st=(.12,1,1)),8,220)); st6(0.)
    def gc(k,cl):
        q=k.P-c; r=ln(q[:,[0,2]]); i=np.floor(r/.135); g=(r/.135)%1; col=mix(np.tile(H('3f7f8c'),(k.n,1)),H('a9dcd6'),sst(.15,.85,g)*.8); col=mix(col,H('f6e2a6'),sst(.42,.05,r)*.85); col=mix(col,H('27485a'),sst(.12,.02,g)*.8); hl=sst(.10,.03,np.abs(q[:,0]*.8+q[:,2]*.6-.62))*.45; return dict(c=mix(col,[1,1,1],hl),e=np.clip(.10+.40*sst(.55,.0,r),0,1),r=np.full(k.n,.35))
    P.append(Part('gl',lambda p: (lambda q: (lambda r: np.maximum(np.maximum(r-1.10,np.abs(q[:,1])-(.10+.22*np.clip(1-(r/1.10)**2,0,1))+.05*((r/.135)%1)),-9))(ln(q[:,[0,2]])))(p-c)*.7,c-A([1.2,.5,1.2]),c+A([1.2,.5,1.2]),.022,paint(*TEAL,nz_=.02,extra=gc),2600))
    P.append(tubeP('lr',[c+A([np.sin(a)*1.16,0,np.cos(a)*1.16]) for a in np.linspace(0,2*np.pi,29)],[.085]*29,paint(*BRS,extra=lambda k,cl: mix(cl,H('2a2620'),(np.abs(np.sin(k.S[:,1]*np.pi*16))<.10)*.6)),8,2))
    for s in(-1,1): P.append(tubeP('lx%d'%(s>0),[c+A([s*1.16,0,0]),c+A([s*1.55,0,0])],[.07,.07],paint(*BRS),8,1))
    st6(.3)      # shutters, half drawn
    for i in range(5): z=2.98-.20*i; P.append(Part('sh%d'%i,lambda p,z=z: box(p-o,(0,-.42,z),(1.28,.018,.105),.01,rx(.45)),o+A([-1.4,-.6,z-.2]),o+A([1.4,-.25,z+.2]),.022,paint(*RUST,st=(.12,1,1),seed=i),130))
    for s in(-1,1): P.append(tubeP('sc%d'%(s>0),[o+A([s*1.22,-.42,3.45]),o+A([s*1.22,-.42,2.1])],[.022,.022],paint(*HEMP),5,1))
    return P
def linepole(o):
    P=[]; st6(.5); P+=spar('po',o+A([0,0,-.1]),o+A([.04,0,4.15]),.12,.08,paint(*OAK,st=(1,1,.12)),((.05,.10),(.55,.06)),paint(*BONE),9); st6(0.)
    P.append(ringP('pu',o+A([.02,-.14,3.68]),(0,1,0),.17,.09,.03,paint(*BRS),seg=16)); P.append(rock('pf',o+A([0,0,.02]),(.40,.38,.24),STONE[0],seed=2,tris=240,extra=snowy))
    for i in range(3): a=2*np.pi*i/3+.4; P.append(ropeP('pg%d'%i,[o+A([.02,0,3.5]),o+A([np.sin(a)*.6,np.cos(a)*.6,1.6]),o+A([np.sin(a)*1.0,np.cos(a)*1.0,0])],.014,HEMP,5,3))
    return P
def cloths(o):
    """washing with words on it"""
    P=[]; st6(0.); P.append(ropeP('cr',[o+A([x,0,3.66-.22*np.sin(np.pi*(x+5.1)/10.2)]) for x in np.linspace(-5.1,5.1,13)],.022,HEMP,6,3))
    for i in range(7):
        x=-4.2+1.4*i; z=3.62-.22*np.sin(np.pi*(x+5.1)/10.2); w=(.52,.44,.56,.48,.54,.42,.52)[i]; h=(1.55,1.20,1.70,1.30,1.60,1.25,1.45)[i]; col=(FLE,RUST,('c9bba2','93836f'),FLE,RUST,SLA,FLE)[i]
        wr=lambda k,cl,i=i: mix(cl,H(ETCH if i%3 else '6a5a50'),((((k.S[:,1]*11)%1)<.28)&(k.S[:,1]>.22)&(k.S[:,1]<.80)&(k.S[:,0]>.16)&(k.S[:,0]<.62+.24*np.sin(np.floor(k.S[:,1]*11)*3.1+i))&(np.sin(k.S[:,0]*150+np.floor(k.S[:,1]*11)*9)>-.55))*(.75 if i in(0,2,3,6) else 0.))
        P.append(sailP('cl%d'%i,[o+A([x-w,0,z]),o+A([x+w,0,z]),o+A([x-w*.96,-.16,z-h]),o+A([x+w*1.0,-.10,z-h*.96])],col,billow=(.03,-.20,0),n=5,seed=i+3,ns=14,nt=14,sag=.05,thick=.014,extra=wr))
        for s in(-1,1): P.append(Part('pg%d%d'%(i,s>0),lambda p,x=x,z=z,w=w,s=s: box(p-o,(x+s*w*.9,0,z+.01),(.022,.03,.06),.008),o+A([x+s*w*.9-.05,-.06,z-.08]),o+A([x+s*w*.9+.05,.06,z+.10]),.010,paint(*BONE),40))
    return P
def kiln(o):
    P=[]; st6(0.); prof=lambda z: np.interp(z,[0,.5,1.3,2.3,3.1,3.7],[1.36,1.42,1.28,.80,.50,.52])
    def f(p):
        q=p-o; r=ln(q[:,:2]); row=np.floor(q[:,2]/.23); a=np.arctan2(q[:,0],-q[:,1]); u=(a*5.5/np.maximum(prof(q[:,2]),.4)*prof(q[:,2])/1.+row*.5)%1; mort=np.minimum(np.minimum((q[:,2]/.23)%1,1-(q[:,2]/.23)%1)*.23,np.minimum(u,1-u)*.20); d=np.maximum((r-prof(q[:,2])+.03*sst(.030,.008,mort))*.85,np.maximum(q[:,2]-3.62,-q[:,2]-.02)); d=np.maximum(d,-np.maximum(r-.36,2.9-q[:,2])); arch=np.maximum(np.maximum(ln(np.stack([q[:,0],np.maximum(q[:,2]-.62,0)],1))-.46,-q[:,2]-.1),q[:,1]+.70); return np.maximum(d,-arch)-.03*(fbm(p,3,2,3)-.5)
    def ex(k,cl):
        q=k.P-o; row=np.floor(q[:,2]/.23); a=np.arctan2(q[:,0],-q[:,1]); b=np.floor(a*5.5+row*.5); cl=cl*(.74+.46*((np.sin(b*12.9+row*7.1)*437.5)%1))[:,None]; inn=(ln(np.stack([q[:,0],np.maximum(q[:,2]-.62,0)],1))<.50)&(q[:,1]<0); r=ln(q[:,:2]); deep=inn*sst(1.22,.95,r); cl=mix(cl,H('ffb35a'),deep*.95); cl=mix(cl,H('2c2428'),sst(2.6,3.5,q[:,2])*.6); cl=mix(cl,H('2c2428'),inn*sst(.9,1.3,r)*.55); return dict(c=mix(cl,H(SNOW),sst(.45,.85,k.N[:,2]+.4*(fbm(k.P,3,3,4)-.5))*(1-deep)*.8),e=deep*.75,r=np.full(k.n,.95))
    P.append(Part('kn',f,o+A([-1.6,-1.6,-.05]),o+A([1.6,1.6,3.75]),.032,paint('96705e','5e463f',extra=ex),4200)); st6(0.)
    P.append(tubeP('ka',[o+A([np.sin(a)*.56,-1.42,.62+np.cos(a)*.56]) for a in np.linspace(-1.9,1.9,11)],[.075]*11,bonec((.2,.24,.76,.8)),8,2))
    for z,r in((1.35,1.31),(2.32,.84)): P.append(tubeP('kh%d'%int(z),[o+A([np.sin(a)*r,np.cos(a)*r,z]) for a in np.linspace(0,2*np.pi,25)],[.035]*25,paint(*IRN),5,1))
    return P
def bells(o):
    P=[]; st6(.6)
    for s in(-1,1):
        P.append(beam('bp%d'%(s>0),o+A([s*2.65,0,0]),o+A([s*2.55,0,3.55]),.12,.12,paint(*OAK,st=(1,1,.12)),int(s+4),200)); P.append(beam('bk%d'%(s>0),o+A([s*2.58,0,2.65]),o+A([s*1.85,0,3.45]),.07,.07,paint(*OLD),3,80)); P.append(rock('bf%d'%(s>0),o+A([s*2.65,0,.03]),(.42,.40,.28),STONE[0],seed=6+s,tris=240,extra=snowy))
    st6(.9); P.append(beam('bb',o+A([-3.0,0,3.55]),o+A([3.0,0,3.50]),.15,.16,paint(*OAK,st=(.12,1,1)),9,360)); st6(0.)
    for n,(x,s,z) in enumerate(((-.70,.62,3.30),(.88,.36,3.32))):
        c=o+A([x,0,z]); pr=lambda u: np.interp(u,[0,.10,.35,.75,.92,1.],[.30,.52,.62,.78,.96,1.04]); H_=s*1.75
        ex=lambda k,cl,c=c,H_=H_: (lambda u: mix(mix(cl,H('3f6a66'),sst(.48,.66,fbm(k.P,4,3,6))*.55),H('3a3022'),(np.min([np.abs(u-v) for v in(.20,.24,.80,.84)],0)<.010)*.8))(-(k.P-c)[:,2]/H_)
        P.append(Part('bl%d'%n,lambda p,c=c,s=s,H_=H_: (lambda q: (lambda u,r: np.maximum(np.maximum(r-s*pr(u),-(r-s*pr(u)+.07)*(u>.12)-9*(u<=.12)),np.maximum(q[:,2],-q[:,2]-H_))*.75)(-q[:,2]/H_,ln(q[:,:2])))(p-c),c-A([s*1.15,s*1.15,H_+.05]),c+A([s*1.15,s*1.15,.05]),.018 if n else .026,paint('a8874c','6a5230',extra=ex),1300 if not n else 600)); P.append(tubeP('bc%d'%n,[c+A([0,0,-.2*s]),c+A([.05,0,-H_*.9])],[.03,.035],paint(*IRN),6,1)); P.append(ballP('bd%d'%n,c+A([.05,0,-H_*.98]),.13*s+.03,paint(*IRN),120))
        for j in range(3): P.append(ropeP('bs%d%d'%(n,j),[c+A([.07*(j-1),np.cos(a)*.20,.22+np.sin(a)*.24]) for a in np.linspace(0,2*np.pi,11)],.022,HEMP,6,2))
    P.append(ropeP('bt',[o+A([-.65,0,2.2]),o+A([-.60,-.10,1.5]),o+A([-.75,-.05,.85])],.022,HEMP,6,4)); return P
def marker(o):
    """a white stone that was always the first to stand up"""
    P=[]; st6(0.); f=lambda p: (lambda q: (lambda w: np.maximum(np.maximum(np.abs(q[:,0])-w,np.abs(q[:,1])-.24),np.abs(q[:,2]-1.2)-1.25)-.05*(fbm(p,2.4,3,4)-.5))(np.interp(q[:,2],[0,.6,1.7,2.3,2.5],[.50,.56,.44,.26,.10])))(p-o)*.8
    def ex(k,cl):
        q=k.P-o; fr=q[:,1]<-.1; ship=np.min([np.abs(np.hypot(q[:,0],(q[:,2]-1.62))-.24)*(q[:,2]<1.60)+(q[:,2]>=1.60)*9,np.abs(q[:,0])+(np.abs(q[:,2]-1.72)>.20)*9,np.abs(np.abs(q[:,0])-(1.90-q[:,2])*.55)+(np.abs(q[:,2]-1.74)>.15)*9],0); rows=(np.abs(((q[:,2]-.42)/.17)%1-.5)<.13)&(q[:,2]>.42)&(q[:,2]<1.22)&(np.abs(q[:,0])<.30)&(np.sin(q[:,0]*70+np.floor((q[:,2]-.42)/.17)*5)>-.4); return mix(snowy(k,cl,.5,.9),H(ETCH),((ship<.020)|rows)*fr*.85)
    P.append(Part('mk',f,o+A([-.75,-.45,-.05]),o+A([.75,.45,2.6]),.024,paint('dcd8ce','a3a29e',extra=ex),1500,dens=2.)); P.append(rock('mb',o+A([.1,-.05,.02]),(.85,.55,.24),STONE[0],seed=12,tris=360,extra=snowy)); return P
def namestone(o):
    P=[]; st6(0.); P.append(Part('ns',lambda p: (lambda q: su(ell(q,(0,0,.52),(.34,.20,.66)),ell(q,(0,0,.05),(.44,.30,.22)),.08)-.045*(fbm(p,3.4,3,9)-.5))(p-o),o+A([-.55,-.4,-.1]),o+A([.55,.4,1.35]),.020,paint('cfcabf','95959a',extra=lambda k,cl: (lambda q: mix(snowy(k,cl,.55,.9),H(ETCH),((np.abs(((q[:,2]-.45)/.15)%1-.5)<.14)&(q[:,2]>.45)&(q[:,2]<.90)&(np.abs(q[:,0])<.18)&(q[:,1]<-.02))*.85))(k.P-o)),700,dens=2.)); return P
def upturned(o):
    """a boat kept keel up for the winter"""
    P=[]; st6(.95); f=lambda p: (lambda q: np.maximum(np.maximum(ell(q,(0,0,-.05),(1.42,.62,.72)),-q[:,2]-.0),-np.maximum(ell(q,(0,0,-.05),(1.32,.54,.62)),-9))+.014*sst(.1,.03,np.minimum((q[:,2]/.13)%1,1-(q[:,2]/.13)%1)))(p-o-A([0,0,.14]))
    P.append(Part('ub',f,o+A([-1.55,-.75,.05]),o+A([1.55,.75,.95]),.026,paint(*IND,st=(.15,1,1),extra=lambda k,cl: mix(mix(cl,H(BONE[0]),(np.abs(k.P[:,2]-.30)<.035)*.9),H(SNOW),sst(.35,.75,k.N[:,2]+.45*(fbm(k.P,3.,3,4)-.5))*.95)),1200)); P.append(tubeP('uk',[o+A([-1.45,0,.12]),o+A([-1.2,0,.55]),o+A([0,0,.83]),o+A([1.2,0,.55]),o+A([1.45,0,.12])],[.03,.045,.045,.045,.03],paint(*OAK),6,3))
    for x in(-.8,.8): P.append(beam('uc%d'%(x>0),o+A([x,-.80,.07]),o+A([x,.80,.07]),.08,.08,paint(*OLD),2,70))
    return P
def loft(o):
    """the red loft: every hole has a town's name on it"""
    P=[]; st6(.3)
    for sx in(-1,1):
        for sy in(-1,1): P.append(beam('ll%d%d'%(sx>0,sy>0),o+A([sx*.92,sy*.85,0]),o+A([sx*.88,sy*.80,1.35]),.10,.10,paint(*OAK,st=(1,1,.12)),int(sx*2+sy+4),120))
    hw,hd,z0,z1=1.02,.95,1.30,3.15; holes=[(x,z) for z in(1.78,2.22,2.66) for x in(-.60,-.20,.20,.60)]
    def f(p):
        q=p-o; d=np.maximum(np.maximum(np.abs(q[:,0])-hw,np.abs(q[:,1])-hd),np.maximum(z0-q[:,2],(q[:,2]-z1-(hw-np.abs(q[:,0]))*.72)*.8)); v=np.minimum((q[:,0]/.23)%1,1-(q[:,0]/.23)%1); d=d+.012*sst(.10,.03,v)
        for x,z in holes: d=np.maximum(d,-np.maximum(np.maximum(np.abs(q[:,0]-x)-.115,np.maximum(z-.10-q[:,2],ln(np.stack([q[:,0]-x,np.maximum(q[:,2]-z,0)],1))-.115)),q[:,1]+.62))
        return d
    def ex(k,cl):
        q=k.P-o; cl=cl*(.80+.36*((np.sin(np.floor(q[:,0]/.23)*12.9)*437.5)%1))[:,None]
        for x,z in holes: h=np.maximum(np.abs(q[:,0]-x)-.115,np.maximum(z-.10-q[:,2],ln(np.stack([q[:,0]-x,np.maximum(q[:,2]-z,0)],1))-.115)); fr=q[:,1]<0; cl=mix(cl,H(BONE[0]),(np.abs(h-.020)<.018)*(q[:,1]<-hd+.03)*.95); cl=mix(cl,H('1c1620'),(h<.0)*fr*sst(-hd+.02,-hd+.14,q[:,1])*.9)
        return cl
    P.append(Part('lf',f,o+A([-1.1,-1.02,1.22]),o+A([1.1,1.02,4.0]),.024,paint(*RUST,st=(1,1,.12),extra=ex),3600)); st6(.95)
    for s in(-1,1): T=ry(s*np.arctan(.72)); m=o+A([s*.62,0,3.58]); P.append(Part('lr%d'%(s>0),lambda p,T=T,m=m: box((p-m)@T,(0,0,0),(.80,1.18,.045),.015),m-A([.95,1.3,.75]),m+A([.95,1.3,.75]),.028,paint('5f4c46','43363a',st=(.2,1,1),extra=snowy),420))
    st6(0.); P.append(bone_rib('lb',[o+A([0,-1.2,3.85]),o+A([0,-1.28,4.15]),o+A([0,-1.15,4.45])],[.07,.055,.01],7,(.3,.5),.4)); P.append(beam('lw',o+A([-1.05,-1.12,1.42]),o+A([1.05,-1.12,1.42]),.16,.035,paint(*OLD,st=(.12,1,1)),5,140))
    for i,(x,z,c1) in enumerate(((-.62,1.46,'c9ccd4'),(.35,1.46,'8a93a4'),(.78,1.46,'c9ccd4'),(-.20,2.12,'8a93a4'))):      # the postmen
        b=o+A([x,-1.14 if i<3 else -.98,z]); s=(-1)**i; P.append(Part('bd%d'%i,lambda p,b=b,s=s: (lambda q: np.min([su(ell(q,(0,0,.11),(.115,.075,.085)),ell(q,(s*.095,0,.205),(.050,.045,.050)),.05),cone(q,A([-s*.08,0,.10]),A([-s*.24,0,.055]),.045,.012),cone(q,A([s*.14,0,.20]),A([s*.185,0,.19]),.014,.004)],0))(p-b),b+A([-.3,-.12,0]),b+A([.3,.12,.30]),.011,paint(c1,'5c6474',extra=lambda k,cl,b=b,s=s: (lambda q: mix(mix(cl,H('3f6a66'),(np.abs(q[:,2]-.165)<.02)*(q[:,0]*s>.03)*.8),H('15121a'),(np.hypot(q[:,0]-s*.112,q[:,2]-.215)<.011)*1.))(k.P-b)),260))
    return P
def rack(o):
    """bolts of silk nobody will sign for"""
    P=[]; st6(.6)
    for s in(-1,1):
        for y in(-.62,.62): P.append(beam('rp%d%d'%(s>0,y>0),o+A([s*1.35,y,0]),o+A([s*1.30,y*.25,2.35]),.08,.08,paint(*OAK,st=(1,1,.12)),int(s+y+3),130))
    for j,(y,z) in enumerate(((-.10,2.28),(-.34,1.45),(.34,1.45))): P.append(beam('rb%d'%j,o+A([-1.62,y,z]),o+A([1.62,y,z]),.055,.055,paint(*OLD,st=(.12,1,1)),j,120))
    st6(0.)
    for i,(x,w,y,z,h,c) in enumerate(((-.80,.42,-.12,2.33,1.75,TEAL),(.12,.40,-.12,2.33,2.05,('c9a25c','8a6a3a')),(.95,.34,-.12,2.33,1.60,RUST),(-.30,.40,-.38,1.50,1.10,('b9a9c4','75688a')),(.72,.42,-.38,1.50,1.25,FLE))):
        P.append(sailP('sk%d'%i,[o+A([x-w,y,z]),o+A([x+w,y,z]),o+A([x-w*.92,y-.18,z-h]),o+A([x+w*.88,y-.14,z-h*.96])],c,billow=(0,-.12,0),n=7,seed=i+2,ns=16,nt=14,sag=.03,thick=.014,extra=lambda k,cl: mix(cl,np.minimum(cl*1.7,1),sst(.55,.95,np.sin(k.S[:,0]*26+2*k.S[:,1]))*.45)))
    st6(.3)
    for i in range(3): x=-.75+.62*i; P.append(tubeP('bo%d'%i,[o+A([x-.42,-.95,.16+.0*i]),o+A([x+.42,-1.05,.16])],[.14,.14],cloth(*((TEAL,RUST,('c9a25c','8a6a3a'))[i])),9,2))
    return P
def mud(o):
    """the green: mud under a skin of ice"""
    st6(0.); P=[]
    def ex(k,cl):
        q=k.P-o; e=np.maximum(np.abs(q[:,0])/3.5,np.abs(q[:,1])/.62); n=fbm(k.P,1.6,3,5); cr_=np.abs(np.sin(6*fbm(k.P,1.1,3,8)+q[:,0]*1.3)); cl=mix(np.tile(H('4a5c4a'),(k.n,1)),H('8fae96'),sst(.42,.62,n)); cl=mix(cl,H('cfe0da'),sst(.06,.02,cr_)*.8); return mix(cl,H('33382f'),sst(.80,.97,e+.16*(fbm(k.P,4,2,3)-.5))*.9)
    P.append(SP('md',lambda s,t: (lambda a,r: np.stack([o[0]+3.5*np.sign(np.cos(a))*np.abs(np.cos(a))**.55*r*(1+.05*np.sin(a*5)),o[1]+.62*np.sign(np.sin(a))*np.abs(np.sin(a))**.8*r*(1+.12*np.sin(a*3+1)),.035+.03*(1-r)],1))(2*np.pi*s,1-t*.98),40,3,paint('4a5c4a',None,extra=ex,nz_=.04),thick=.02)); q,N=P[0].PN(A([.1]),A([.5]),1.); P[0].flip=-1 if N[0,2]<0 else 1; return P
def boards(o):
    st6(.7); return [Part('bd%d'%i,lambda p,i=i: box(p-o,(.02*(-1)**i,-.45+.30*i,.10+.012*(i%2)),(.62,.135,.030),.01,rz(.03*(-1)**i)),o+A([-.75,-.72+.30*i,.03]),o+A([.75,-.18+.30*i,.18]),.016,paint(*((OAK,OLD)[i%2]),st=(.12,1,1),seed=i,extra=lambda k,cl: snowy(k,cl,.7,1.1)),110) for i in range(4)]+[beam('bs%d'%(s>0),o+A([s*.45,-.62,.04]),o+A([s*.45,.62,.04]),.05,.05,paint(*OLD),2,60) for s in(-1,1)]
def stair(o):
    """black rock, cut to go up and worn by people coming down"""
    st6(0.); P=[]
    for i in range(9):
        h=.16+.185*i; P.append(pt('st%d'%i,lambda q,i=i,h=h: box(q+.10*(np.stack([fbm(q,1.3,3,i),fbm(q,1.3,3,i+7)*.6,q[:,2]*0+.3],1)-.5),(0,.02,h/2),(1.62-.02*i,.215,h/2),.03)+.03*np.exp(-(q[:,0]/.45)**2)*sst(h-.06,h,q[:,2]),o+A([0,-1.45+.36*i,0]),(1.8,.40,-.03,h+.12),.030,paint('3e4250','23262f',st=(.3,1,1),seed=i,extra=lambda k,cl: mix(snowy(k,cl,.62,1.0),H('8fb0c0'),sst(.06,.02,np.abs(fbm(k.P,1.4,3,3)-.5))*.35)),1200)); P[-1].keep=dict(lo=.6)
    P.append(rock('sr0',o+A([-1.75,.6,.35]),(.55,1.2,.75),'3e4250',seed=4,tris=500,extra=snowy)); P.append(rock('sr1',o+A([1.75,.7,.40]),(.55,1.1,.85),'3e4250',seed=9,tris=500,extra=snowy)); return P
def whiterail(o):
    st6(0.); P=[bone_rib('wr',[o+A([-1.95,0,.95]),o+A([-1.0,0,1.02]),o+A([0,0,.98]),o+A([1.0,0,1.04]),o+A([1.95,0,.96])],[.09,.115,.115,.115,.08],9,(.12,.15,.85,.88),.5)]
    for x in(-1.45,0,1.45): P.append(bone_rib('wp%d'%int(x*2+4),[o+A([x,0,-.25]),o+A([x+.03,0,.35]),o+A([x,0,.98])],[.10,.085,.075],8,(.3,.34),.6))
    for x in(-1.45,0,1.45): P+=[ropeP('wl%d%d'%(int(x*2+4),i),[o+A([x+.05*(i-1),np.cos(a)*.15,.99+np.sin(a)*.15]) for a in np.linspace(0,2*np.pi,9)],.018,HEMP,5,2) for i in range(3)]
    return P
def rib(o): st6(0.); return [bone_rib('rb',[o+A([0,0,-.2]),o+A([.16,0,.8]),o+A([.06,0,1.9]),o+A([-.42,0,2.75]),o+A([-1.05,0,3.10])],[.20,.21,.17,.11,.012],11,(.22,.25,.50,.53),.236),rock('rf',o+A([0,0,.02]),(.48,.42,.28),STONE[0],seed=15,tris=280,extra=snowy)]
def flagpole(o):
    P=[]; st6(.5); P+=spar('fp',o+A([0,0,-.1]),o+A([.03,0,4.45]),.105,.05,paint(*OAK,st=(1,1,.12)),((.06,.10),(.45,.06)),paint(*BONE),9); st6(0.); P.append(sailP('ff',[o+A([.06,0,4.30]),o+A([1.75,-.22,4.15]),o+A([.06,0,3.35]),o+A([1.60,-.10,3.20])],RUST,billow=(0,-.24,.0),n=5,seed=4,ns=22,nt=12,sag=.06,thick=.014,extra=lambda k,cl: mix(cl,H(BONE[0]),(np.maximum(np.abs(np.abs(k.S[:,0]-.42)-.12)-.022,np.abs(k.S[:,1]-.5)-.26)<0)*.0+((np.abs(np.hypot((k.S[:,0]-.45)*1.7,k.S[:,1]-.5)-.24)<.035)*.95)))); P.append(rock('fr',o+A([0,0,.02]),(.55,.50,.28),STONE[0],seed=18,tris=300,extra=snowy)); P.append(ropeP('fh',[o+A([.08,-.10,4.3]),o+A([.14,-.14,2.4]),o+A([.09,-.12,.9])],.010,HEMP,5,3)); return P
def berth(o):
    """an empty bunk, kept made"""
    P=[]; st6(.3); P.append(Part('bb',lambda p: (lambda q: np.maximum(box(q,(0,0,.22),(.42,.95,.22),.02),-box(q,(0,0,.34),(.36,.88,.20),.01)))(p-o),o+A([-.5,-1.05,-.02]),o+A([.5,1.05,.5]),.020,paint(*OAK,st=(1,.12,1)),380)); P.append(Part('bq',lambda p: box(p-o,(0,-.14,.24),(.35,.72,.10),.06)-.02*(fbm(p,4,2,2)-.5),o+A([-.45,-1.,.05]),o+A([.45,.7,.45]),.020,cloth(*SLA,extra=lambda k,cl: mix(cl,H(BONE[0]),(np.abs((k.P-o)[:,1]-.44)<.06)*1.)),260)); P.append(Part('bh',lambda p: ell(p-o,(0,.70,.30),(.27,.15,.09)),o+A([-.35,.5,.15]),o+A([.35,.9,.45]),.018,cloth(*FLE),120)); st6(0.); P.append(tubeP('bm',[o+A([-.42,.98,.44]),o+A([-.40,1.0,.75]),o+A([0,1.02,.90]),o+A([.40,1.0,.75]),o+A([.42,.98,.44])],[.05,.05,.05,.05,.05],bonec((.2,.24,.76,.8)),7,2)); return P
KITS=dict(isle_a=(wheel,tally,stocks,shed,board,penny,steps,boulders,ridge),isle_b=(lens,linepole,cloths,kiln,bells,marker,namestone,upturned),isle_c=(loft,rack,mud,boards,stair,whiterail,rib,flagpole,berth))
def kit(w):
    P=[]
    for i,f in enumerate(KITS[w]):
        if os.environ.get('ONLY') and f.__name__ not in os.environ['ONLY'].split(','): continue
        for p in f(A([STEP*i,0.,0.])): p.name='%s_%s'%(f.__name__,p.name); P.append(p)
    return P
def ground():
    """frozen ground: moss, shingle and snow, the same sheet size as the quay so it turns over the same way"""
    st6(0.); f=lambda s,t: (lambda x,y: np.stack([x,y,-.03+.05*fbm(np.stack([x,y,0*x],1),.55,3,6)],1))(-6.4+9.4*s,-3.8+12.8*t)
    def ex(k,cl):
        P=k.P*A([1,1,0]); n=fbm(P,.9,4,3); m=fbm(P,3.1,3,8); d,_,i=wor(P*A([1,1,0])+A([0,0,.5]),2.6,4); peb=sst(.10,.26,d); cl=mix(np.tile(H('5b5f58'),(k.n,1)),H('7d7a68'),sst(.40,.62,n)); cl=mix(cl,H('8a8f94')*1.,(1-peb)*sst(.50,.40,n)*.55); cl=cl*(.84+.32*m)[:,None]; return mix(mix(cl,H('8ea0b0'),sst(.47,.53,.62*fbm(P,1.0,3,9)+.38*fbm(P,4.5,2,3))*.6),H('e2e9ee'),sst(.51,.60,.62*fbm(P,1.0,3,9)+.38*fbm(P,4.5,2,3))*.97)
    p=SP('gd',f,30,40,paint('6a6a60',None,extra=ex,nz_=.06),thick=.02,disp=lambda s,t: .03*sst(.50,.60,.62*fbm(f(s,t)*A([1,1,0]),1.0,3,9)+.38*fbm(f(s,t)*A([1,1,0]),4.5,2,3))+.02*fbm(f(s,t)*A([1,1,0]),5,2,3)); q,N=p.PN(A([.5]),A([.5]),1.); p.flip=-1 if N[0,2]<0 else 1; return [p]
if __name__=='__main__':
    import mk; w=sys.argv[1]; r=int(sys.argv[2]); bake2('p11_'+w,ground() if w=='ground' else kit(w),r,ao=.30,floor=0. if w!='ground' else None,rays=40)

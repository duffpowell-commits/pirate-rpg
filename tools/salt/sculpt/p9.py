"""ships as they are seen from the water: your three hulls and the navy's.  python3 p9.py <who> <res>   (LODTAG/LOWF as in bake.sh)
same footprint as the plain hulls they replace: 6.6 m long, 2.2 m across the beam, bow toward -y"""
from p6 import *
from p7 import leafP
TB=('7d6352','6c5548','8a7060','5e4a42'); GLOW='f6c978'
def lines_(beam=1.10,stern=.74,rise=.42,srise=.26):
    B=pc([0,.12,.35,.62,.82,.94,1.],[stern*beam,.90*beam,beam,.97*beam,.68*beam,.32*beam,.035]); Z=pc([0,.15,.45,.75,1.],[.92+srise,.92+srise*.45,.90,.98,.92+rise]); Y=lambda t: 3.30-6.60*np.asarray(t,float); return B,Z,Y
def hull(col,stripe,B,Z,Y,low='3a3436',seed=0,trim=BONE[0]):
    def f(s,t):
        a=(s-.5)*2; q=np.abs(a); b=B(t); z=Z(t); fl=1.06-.10*sst(0,.5,q); x=np.sign(a)*b*np.clip(q*1.5,0,1)**.62*(1+.05*np.sin(np.pi*q)); up=np.clip((q-.30)/.70,0,1)**1.12; zz=-.42+(z+.42)*up; k=.16*sst(.80,1.,t)*up; return np.stack([x*fl,Y(t)-k*2.2,zz],1)
    def cl(c,k):
        q=np.abs(c.S[:,0]-.5)*2; r=(q-.30)/.70; i=np.floor(r*9); k=k*(.80+.34*((np.sin(i*12.9+np.floor(c.S[:,1]*5+i*.37)*7.7)*437.5)%1))[:,None]; k=k*(1-.55*sst(.12,.04,np.minimum((r*9)%1,1-(r*9)%1)))[:,None]; k=mix(k,H(low),sst(.40,.34,r)); k=mix(k,H(stripe),sst(.015,.010,np.abs(r-.80)-.055)*.95); return mix(k,H('dfe7ec'),sst(.56,.68,fbm(c.P,3.1,3,seed+4))*sst(.90,.99,r)*.8)
    p=SP('hul',f,46,40,paint(*col,.95,extra=cl,st=(1,.12,1),seed=seed),thick=.05,disp=lambda s,t: -.018*sst(.14,.03,np.minimum((((np.abs(s-.5)*2-.3)/.7)*9)%1,1-(((np.abs(s-.5)*2-.3)/.7)*9)%1))); q,N=p.PN(A([.95]),A([.4]),1.); p.flip=-1 if N[0,0]<0 else 1; p.keep=1.4
    tr=SP('trn',lambda s,t: np.stack([(s-.5)*2*B(0.)*1.02*(1-.28*(1-t)**2),np.full(len(s),3.30)+.10*t,-.25+(Z(0.)+.25)*t],1),12,8,paint(*col,.95,extra=lambda c,k: mix(k*(1-.5*sst(.10,.04,np.minimum((c.S[:,1]*6)%1,1-(c.S[:,1]*6)%1)))[:,None],H(trim),((np.abs(c.S[:,1]-.93)<.05)|(np.abs(np.abs(c.S[:,0]-.5)-.47)<.03))*1.),st=(.12,1,1)),thick=.06); q,N=tr.PN(A([.5]),A([.5]),1.); tr.flip=-1 if N[0,1]<0 else 1
    ends=[tubeP('kel',[(0,Y(1.)-.34,Z(1.)+.06),(0,Y(1.)-.10,.45),(0,Y(.93),-.10),(0,Y(.80),-.40)],[.060,.065,.065,.05],paint(*OAK),8,4)]
    return [p,tr]+ends
def edge(B,Z,Y,col,z=0.,r=.052,out=.02,name='cap',n=13): return [tubeP(name+'%d'%(s>0),[(s*(B(t)+out),Y(t)-.32*sst(.80,1.,t),Z(t)+z) for t in np.linspace(.0,1.,n)],[r]*n,col,7,3) for s in(-1,1)]
def deck(B,Z,Y,frost=.52,seed=7): return [planks('dk',-1.1,1.1,-3.1,3.25,.17,TB,z=.70,seed=seed,gap=.06,ns=14,nt=26,nail='241c20',relief=.008,hw=lambda y: B(np.clip((3.30-np.asarray(y,float))/6.60,0,1))*.97,wear=lambda c,cl: mix(cl,H('dfe7ec'),sst(frost,frost+.14,.62*fbm(c.P,2.6,3,9)+.38*fbm(c.P,9,2,3))*.85))]
def ribs(B,Z,Y,ts,h=.62,col=None):
    P=[]
    for s in(-1,1):
        for i,t in enumerate(ts): x,y,z=B(t),Y(t),Z(t); P.append(tubeP('rb%d%d'%(s>0,i),[(s*(x*.96),y,.05),(s*(x+.09),y,.50),(s*(x+.13),y+.01,z+.05),(s*(x+.08),y+.04,z+h*.62),(s*(x-.08),y+.07,z+h)],[.058,.066,.058,.036,.004],paint(*(col or BONE),extra=lambda c,cl: mix(mix(cl,H(ETCH),((np.abs(c.S[:,1]-.60)<.012)|(np.abs(c.S[:,1]-.68)<.010))*.85),H('8a7a68'),sst(.12,0,c.S[:,1])*.6)),7,4))
        P.append(ropeP('rp%d'%(s>0),[(s*(B(t)+.10),Y(t)+.03,Z(t)+h*.60-.05*(k%2)) for k,t in enumerate(np.linspace(ts[0],ts[-1],2*len(ts)-1))],.018,HEMP,6,3))
    return P
def mast(x,y,h,r=.085,yard=1.45,yz=.86,name='ms',z0=.68): 
    P=spar(name,(x,y,z0),(x,y+.03,h),r,r*.55,paint(*OAK,st=(1,1,.14)),((.06,.10),(.30,.05),(.62,.05)),paint(*BONE),9); zz=h*yz; P.append(tubeP(name+'y',[(x-yard,y-.10,zz-.05),(x-yard*.5,y-.12,zz+.02),(x,y-.12,zz+.04),(x+yard*.5,y-.12,zz+.02),(x+yard,y-.10,zz-.05)],[.028,.045,.052,.045,.028],paint(*OAK),7,4)); return P
def sail(name,x,y,zt,zb,wt,wb,col,seed=2,mark=None,patch=None,b=.34):
    ex=lambda k,cl: mix(mix(cl if mark is None else mark(k,cl),H(BONE[0]),((np.abs(k.S[:,1]-.86-.020*np.sin(k.S[:,0]*34))<.014)|(np.abs(k.S[:,1]-.925)<.007))*.9),A(H(col[1]))*.8,sst(.52,.68,fbm(k.P*A([1,1,.4]),2.4,3,seed))*.45)
    P=[sailP(name,[(x-wt,y-.12,zt),(x+wt,y-.12,zt),(x-wb,y-.16,zb),(x+wb,y-.16,zb)],col,billow=(0,-b,0),n=6,seed=seed,ns=26,nt=18,sag=.16,patch=patch,extra=ex,thick=.020)]
    for s in(-1,1): P.append(ropeP(name+'s%d'%(s>0),[(x+s*wb,y-.16,zb),(x+s*(wb*.82),y+.45,.98)],.012,HEMP,5,3))
    return P
def flag(x,y,z,col,L=.62,name='flg'): return [leafP(name,[(x,y,z),(x+L*.25,y+.10,z+.05),(x+L*.6,y+.16,z-.05),(x+L,y+.26,z+.02)],.105,cloth(*col),up=(0,1,.2),nt=8,ns=3,cup=.15,prof=((0,.9),(.5,1.),(1,.35)),thick=.008)]
def guns(B,ys,s=.40,iron=IRN):
    P=[]
    for i,y in enumerate(ys):
        for m in(-1,1): P+=[p for p in cannon((m*.62,y,.70),m*-np.pi/2*-1 if False else (-m)*-np.pi/2,s,iron=iron,wd=OAK,band=BRS[0],name='cn%d%d'%(i,m>0))]
    for p in P: p.tris=max(24,p.tris//5) if hasattr(p,'tris') else None
    return P
def rigging(y,h,B,Y,Z,ts=(.28,.40,.70),name='rg'):
    P=[]
    for s in(-1,1):
        for i,t in enumerate(ts): P.append(ropeP(name+'%d%d'%(s>0,i),[(0,y,h*.90),(s*(B(t)+.03)*.52,(y+Y(t))/2,h*.46+.40),(s*(B(t)+.03),Y(t),Z(t)+.04)],.012,HEMP,5,3))
    return P
def bow(Z,Y,tusk=True,L=1.25):
    P=spar('bsp',(0,Y(.90),1.02),(0,Y(1.)-L,1.02+L*.52),.062,.026,paint(*OAK),((.35,.06),(.62,.05)),paint(*BONE),8)
    if tusk:
        for s in(-1,1): P.append(tubeP('tsk%d'%(s>0),[(s*.10,Y(1.)-.18,.72),(s*.27,Y(1.)-.55,.62),(s*.30,Y(1.)-.92,.82),(s*.20,Y(1.)-1.10,1.12)],[.070,.075,.050,.006],paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),((np.abs(c.S[:,1]-.25)<.02)|(np.abs(c.S[:,1]-.33)<.014))*.9)),8,5))
    return P
def cabin(y0,y1,w,h,col,B,z=.70,win=3,roof=OAK,lit=True):
    c=A([0,(y0+y1)/2,z+h/2]); s=A([w,(y1-y0)/2,h/2]); P=[Part('cab',lambda p: box(p,c,(w*(1.),s[1],s[2]),.03),c-s-.06,c+s+.06,.022,paint(*col,.95,extra=lambda k,cl: (lambda g: mix(cl*(1-.45*sst(.06,.02,np.minimum(g,1-g)))[:,None],H(BONE[0]),((np.abs(np.abs(k.P[:,0])-w)<.035)&(np.abs(np.abs(k.P[:,1]-c[1])-s[1])<.035))*1.))((k.P[:,2]*7)%1),st=(1,1,.15)),420)]
    P.append(planks('cbr',-w-.10,w+.10,y0-.10,y1+.10,.16,TB if roof is OAK else (roof[0],roof[1]),z=z+h+.03,seed=3,gap=.06,ns=8,nt=8,cam=.05,wear=lambda k,cl: mix(cl,H('dfe7ec'),sst(.48,.60,fbm(k.P,2.8,3,2))*.9),relief=.006)); P[-1].thick=.05
    for i in range(win): x=(i-(win-1)/2)*w*1.9/win; q=A([x,y1+.012,z+h*.55]); P.append(Part('wn%d'%i,lambda p,q=q: box(p,q,(w*.62/win,.022,h*.24),.01),q-.3,q+.3,.012,paint(GLOW if lit else '9fb0ba','d08a48' if lit else '5f7280',nz_=.03,extra=lambda k,cl,q=q: mix(cl,H('3a2a26'),((np.abs(k.P[:,0]-q[0])<.014)|(np.abs(k.P[:,2]-q[2])<.013)|(np.abs(np.abs(k.P[:,0]-q[0])-w*.62/win)<.022)|(np.abs(np.abs(k.P[:,2]-q[2])-h*.24)<.022))*1.)),70))
    return P
PATCH=[(.76,.70,.07,.09,OLD[0]),(.24,.42,.06,.09,'7c4a3c')]
def cutter():         # Oar Tax Cutter: small, quick, one big rust sail, oars it was taxed for
    st6(0.); B,Z,Y=lines_(); P=hull(OAK,RUST[0],B,Z,Y)+edge(B,Z,Y,paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.sin(c.S[:,1]*60))<.08)*.7)))+deck(B,Z,Y)+ribs(B,Z,Y,(.14,.30,.46,.62,.77)); P+=mast(0,.05,3.95)+sail('sl',0,.05,3.36,1.62,1.34,1.22,RUST,patch=PATCH)+rigging(.05,3.95,B,Y,Z)+flag(0,.07,3.92,RUST)+bow(Z,Y)+guns(B,(.95,-.95))
    for s in(-1,1): P.append(tubeP('oar%d'%(s>0),[(s*.52,1.9,.84),(s*.60,.2,.90),(s*.66,-1.4,.92)],[.026,.024,.022],paint(*OAK),6,2)); P.append(ballP('obl%d'%(s>0),(s*.67,-1.75,.93),(.022,.30,.075),paint(OLD[0],RUST[0]),70,res=.02))
    P.append(tub((.30,2.45,.70+.17),.34,.125,OAK,'6a6455',name='b1',hw=.014)); P.append(crateP((-.36,2.30,.70+.12),.12,.3,('8a6a54','5e463c'),brass=BRS[0])); P.append(tubeP('til',[(0,3.25,1.02),(0,2.75,1.14),(0,2.45,1.12)],[.035,.028,.022],paint(*OAK),6,2)); [setattr(p,'tris',160) for p in P[-3:-1]]; return P
def ketch():          # Limebank Ketch: two masts, lime-washed planks, a cabin aft
    st6(0.); B,Z,Y=lines_(1.12,.80,.44,.34); P=hull(('b8ad98','877b70'),IND[0],B,Z,Y,seed=3)+edge(B,Z,Y,paint(*OAK))+deck(B,Z,Y,seed=5)+ribs(B,Z,Y,(.10,.42,.58,.76)); P+=cabin(1.55,2.95,.62,.46,('8a7a68','5e5148'),B); P+=mast(0,-.45,4.05)+sail('sl',0,-.45,3.46,1.60,1.36,1.24,RUST,seed=5,patch=[PATCH[0]]); P+=mast(0,1.72,3.35,.066,1.0,.90,'m2',1.15)+sail('s2',0,1.72,2.98,1.78,.94,.88,('c9bba2','93836f'),seed=8,b=.24,patch=[(.30,.55,.10,.12,RUST[0])]); P+=rigging(-.45,4.05,B,Y,Z,(.36,.50,.78))+flag(0,-.43,4.02,RUST)+bow(Z,Y)+guns(B,(.65,-1.35)); return P
def packet():         # Copper Packet: broad, copper to the waterline, a stern cabin with its windows lit
    st6(0.); B,Z,Y=lines_(1.16,.92,.50,.62); P=hull(('8a5a40','5a382c'),BONE[0],B,Z,Y,low='9a5a3c',seed=6)+edge(B,Z,Y,paint('b0784e','7a4a34'),r=.060)+deck(B,Z,Y,seed=11)+ribs(B,Z,Y,(.38,.54,.70,.82)); P+=cabin(.95,3.12,.80,.62,('7a4c38','4a2f28'),B); P+=cabin(1.55,3.10,.60,.44,('8a5a40','55392c'),B,z=1.36,win=2)
    P+=mast(0,-.55,4.30,.095,1.62)+sail('sl',0,-.55,3.68,1.74,1.52,1.40,RUST,seed=4,mark=lambda k,cl: mix(cl,H(BONE[0]),sst(.012,.004,np.abs(np.hypot((k.S[:,0]-.5)*1.15,k.S[:,1]-.46)-.17)-.012)*.95),b=.42)+mast(0,1.25,3.72,.070,1.05,.92,'m2',1.9)+sail('s2',0,1.25,3.38,2.42,.98,.92,('c9bba2','93836f'),seed=9,b=.20); P+=rigging(-.55,4.30,B,Y,Z,(.38,.52,.80))+flag(0,-.53,4.26,RUST,.8)+bow(Z,Y,L=1.45)+guns(B,(.30,-.75,-1.75)); return P
def navy():           # bone-white hull, charcoal sails, one spine of teeth down the bow
    st6(0.); B,Z,Y=lines_(1.10,.76,.56,.34); P=hull(NAV,CHAR[0],B,Z,Y,low='3a3c48',seed=9,trim=CHAR[0])+edge(B,Z,Y,paint(*CHAR),r=.058)+deck(B,Z,Y,seed=13)+ribs(B,Z,Y,(.12,.30,.48,.66,.80),h=.50,col=('cfc6b4','9a9084')); P+=cabin(1.75,3.05,.66,.50,NAV,B,lit=True)
    P+=mast(0,-.10,4.10)+sail('sl',0,-.10,3.50,1.62,1.36,1.24,CHAR,seed=6,mark=lambda k,cl: mix(cl,H(BONE[0]),(np.maximum(np.abs(k.S[:,0]-.5)-.030*(1+1.2*np.abs(np.sin((k.S[:,1]-.2)*np.pi*5))),np.abs(k.S[:,1]-.45)-.25)<0)*.9))+rigging(-.10,4.10,B,Y,Z)+flag(0,-.08,4.06,NAV)+guns(B,(.85,-.95),iron=('8a949c','4a545e'))
    P+=spar('bsp',(0,Y(.90),1.10),(0,Y(1.)-1.2,1.74),.060,.026,paint(*CHAR),((.4,.05),),paint(*BONE),8)
    for i in range(5): t=i/4; q=A([0,Y(1.)-.36+.14*t*t,1.16-.98*t]); P.append(tubeP('th%d'%i,[q,q+A([0,-.20+.05*t,-.03]),q+A([0,-.33+.09*t,.05])],[.058-.007*i,.040-.004*i,.003],paint(*BONE),7,2))
    return P
if __name__=='__main__':
    import mk; w=sys.argv[1]; r=int(sys.argv[2]); bake2('p9_'+w,globals()[w](),r,ao=.14,rays=40)

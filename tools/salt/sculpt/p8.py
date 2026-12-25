"""what the other six classes carry and wear, over the finished captain.  python3 p8.py <w|b>_<class> <res>   (LODTAG/LOWF as in bake.sh)
w_ = the weapon, in the right hand. b_ = hat or hair, and what hangs off the coat."""
from p6 import *
from p7 import kerchief,knitcap
GLS=('7fc3b4','2c6a72')
def body(): J=rigH(); F=Fig(J); F.bod=torsoH(F); return J,F,F.bod
def grip():
    J=rigH(); F=Fig(J); gx=u_((-.42,-.78,.36)); gc,gx=F.grip('R',gx,Sk('c98d68','8d5844'),LEA[1],cut=.20,r=.0132,L=1.06,hr=.0140,dist=.070); R=aim(gc,gc+gx,(0,-.3,-1)); return gc,gx,lambda x,y,z: gc+R@A([x,y,z])
bone=lambda n=20,w=.10,**k: paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.sin(c.S[:,1]*n))<w)*.8),**k)
rusty=lambda c,cl: mix(cl,H('5a5048'),sst(.58,.70,fbm(c.P,26,3,4))*.6)
def hilt(W,wrap='3a2a26',l=.066,r=.0135,pom=.019): return [tubeP('grp',[W(0,0,.05),W(0,0,-l)],[r,r],paint(wrap,extra=lambda c,cl: cl*(.80+.35*(np.sin(c.S[:,1]*60+c.S[:,0]*6.28)>0))[:,None]),8,3),ballP('pom',W(0,0,-l-.010),(pom,pom,pom*.9),paint(*BONE),200)]
def bl(gc,gx,out,col,th=.0055,tris=700): return blade('blade',gc,gx,(0,-.3,-1),out,col,th,tris=tris)[0]
# ---------------------------------------------------------------- weapons
def w_duelist():        # basket blade: long, straight, a cage of bone round the fist
    st6(0.); gc,gx,W=grip(); P=hilt(W); P.append(bl(gc,gx,[(-.011,.05),(.011,.05),(.0095,.45),(.006,.80),(0,.90),(-.006,.80),(-.0095,.45)],paint(*STL,extra=rusty),.0052))
    for i,a in enumerate((-1.25,-.62,0,.62,1.25)): c,s=np.cos(a),np.sin(a); P.append(tubeP('bsk%d'%i,[W(.014*c,.014*s,.062),W(.050*c,.050*s,.040),W(.060*c,.060*s,-.004),W(.044*c,.044*s,-.048),W(.012*c,.012*s,-.072)],[.0065,.0085,.0075,.0075,.006],bone(14),6,3))
    P.append(tubeP('bskr',[W(.060*np.cos(a),.060*np.sin(a),-.004) for a in np.linspace(-1.35,1.35,7)],[.006]*7,paint(*BONE),6,2)); P.append(tubeP('qlo',[W(-.062,0,.052),W(0,0,.056),W(.030,0,.056)],[.008,.011,.009],paint(*BONE),8,2)); return P
def w_gunner():         # ironwood cutter: a short heavy chopper grown round an old gun barrel
    st6(0.); gc,gx,W=grip(); P=hilt(W,'4a3024',.060,.0155,.021); P.append(bl(gc,gx,[(-.026,.060),(.030,.060),(.066,.150),(.082,.330),(.074,.480),(.030,.560),(-.020,.520),(-.026,.200)],paint(*IRN,extra=lambda c,cl: mix(rusty(c,cl),H('b9c2c8'),sst(.012,.004,np.abs(((c.P-gc)@aim(gc,gc+gx,(0,-.3,-1)))[:,0]-np.interp((c.P-gc)@gx,[.06,.15,.33,.48,.56],[.030,.066,.082,.074,.030])))*.8)),.0105,900))
    P.append(tubeP('brl',[W(-.034,0,.030),W(-.034,0,.30),W(-.034,0,.62)],[.0215,.0195,.0185],paint('6a4a34','3e2a22',extra=lambda c,cl: mix(cl,H(IRN[0]),((c.S[:,1]>.80)|(np.abs(c.S[:,1]-.40)<.035)|(c.S[:,1]<.08))*1.)),10,5)); P.append(tubeP('brm',[W(-.034,0,.605),W(-.034,0,.640)],[.0255,.0255],paint(*IRN),10,1)); P.append(ballP('bor',W(-.034,0,.640),(.013,.013,.006),paint('14141c'),80))
    P.append(tubeP('kng',[W(.026,0,.056),W(.058,0,.030),W(.058,0,-.040),W(.010,0,-.066)],[.0085,.0095,.0095,.0075],paint(*IRN),8,3)); return P
def w_tide_witch():     # tideglass: a wave that stopped halfway, set in shell
    st6(0.); gc,gx,W=grip(); P=hilt(W,HEMP[1],.064,.0140,.017); R=aim(gc,gc+gx,(0,-.3,-1)); z=np.linspace(.05,.74,12); cx=.030*np.sin((z-.05)*13); hw=np.interp(z,[.05,.16,.50,.70,.74],[.017,.034,.030,.014,.002])
    out=[(x-h,q) for x,h,q in zip(cx,hw,z)]+[(x+h,q) for x,h,q in list(zip(cx,hw,z))[::-1]]
    P.append(bl(gc,gx,out,paint(*GLS,extra=lambda c,cl: (lambda k: mix(mix(cl,H('dff3e6'),sst(.55,.9,np.sin(k[:,2]*62+k[:,0]*70+3*fbm(c.P,20,2,3)))*.75),H('1d4a58'),sst(.30,.05,k[:,2])*.5))((c.P-gc)@R)),.0100,900))
    for i,(x,zz,r) in enumerate(((0,.052,.030),(.030,.046,.020),(-.032,.046,.022),(.050,.036,.013))): P.append(Part('shl%d'%i,lambda p,x=x,zz=zz,r=r: ell(p,W(x,0,zz),(r,r*.9,r*.72)),W(x,0,zz)-r*1.3,W(x,0,zz)+r*1.3,.0026,paint(*BONE,extra=lambda c,cl,x=x,zz=zz: mix(cl,H(ETCH),(np.sin(np.linalg.norm(c.P-W(x,0,zz+.02),axis=1)*620)>.72)*.75)),160)); return P
def w_surgeon():        # clean knife: small, bright, no nonsense
    st6(0.); gc,gx,W=grip(); P=hilt(W,BONE[0],.066,.0125,.012); P[0]=tubeP('grp',[W(0,0,.05),W(0,0,0),W(0,0,-.068)],[.0115,.0140,.0120],bone(34,.14),8,3); R=aim(gc,gc+gx,(0,-.3,-1))
    P.append(bl(gc,gx,[(-.008,.05),(.010,.05),(.024,.10),(.027,.26),(.012,.42),(-.007,.50),(-.010,.30)],paint('d6dfe6','9fb0bd',extra=lambda c,cl: mix(cl,H('f4f8fa'),sst(.55,.95,np.sin(((c.P-gc)@R)[:,2]*24))*.6)),.0045,600)); P.append(tubeP('col',[W(0,0,.044),W(0,0,.062)],[.0165,.0145],paint(*BRS),10,1)); P.append(tubeP('rng',[W(0,.016*np.sin(a),-.098-.016*np.cos(a)) for a in np.linspace(0,2*np.pi,11)],[.0045]*11,paint(*BRS),6,2)); return P
def w_silver_tongue():  # hollow floret: a flute that is also a sword
    st6(0.); gc,gx,W=grip(); P=hilt(W,RUST[1],.066,.0120,.015); P.append(tubeP('flr',[W(0,0,.05),W(0,0,.30),W(0,0,.62),W(0,0,.93)],[.0125,.0115,.0080,.0015],paint(*BONE,extra=lambda c,cl: mix(mix(cl,H('2a1c28'),((np.abs((c.S[:,1]*13)%1-.5)<.20)&(c.S[:,1]<.62)&(np.abs(c.S[:,0]-.25)<.11))*1.),H(ETCH),(np.abs(((c.S[:,1]*13)%1)-.02)<.05)*(c.S[:,1]<.66)*.8)),10,7))
    P.append(Part('cup',lambda p: np.maximum(np.abs(ell(p,W(0,0,.012),(.056,.056,.050)))-.0045,-(p-W(0,0,.030))@gx),W(0,0,.03)-.08,W(0,0,.03)+.08,.0030,paint(*BRS,extra=lambda c,cl: mix(cl,H(BONE[0]),(np.abs(((c.P-W(0,0,.012))@gx)-.030)<.004)*1.)),420))
    for i,(a,l) in enumerate(((.5,.20),(-.4,.26))): q=W(0,0,-.078); P.append(leafP('tas%d'%i,[q,q+A([a*.05,.02,-l*.35]),q+A([a*.10+.03,.03,-l*.7]),q+A([a*.12,.02,-l])],.017,cloth(*RUST,seed=i),nt=7,ns=2,cup=.2,prof=((0,.4),(.4,.9),(1,1.)),thick=.004))
    return P
def w_rigger():         # yard-cleaver: an axe that used to split spars
    st6(0.); gc,gx,W=grip(); R=aim(gc,gc+gx,(0,-.3,-1)); P=[tubeP('shf',[W(0,0,-.20),W(0,0,.10),W(.004,0,.45),W(0,0,.84)],[.0165,.0150,.0160,.0170],paint(*OAK,extra=lambda c,cl: mix(cl,H(HEMP[0]),((np.abs(c.S[:,1]-.20)<.085)&(np.sin(c.S[:,1]*190+c.S[:,0]*6.28)>-.4))*1.)),10,7)]
    P.append(bl(gc,gx,[(-.012,.520),(.030,.530),(.120,.440),(.158,.560),(.160,.720),(.110,.850),(.030,.790),(-.012,.800)],paint(*IRN,extra=lambda c,cl: (lambda k: mix(rusty(c,cl),H('c3ccd2'),sst(.122,.140,k[:,0])*.85))((c.P-gc)@R)),.0115,900)); P.append(tubeP('clt',[W(-.012,0,.66),W(-.060,0,.655),W(-.105,0,.70),W(-.118,0,.77)],[.0175,.0165,.0120,.004],bone(12),8,4))
    for i,z in enumerate((.545,.780)): P.append(tubeP('bnd%d'%i,[W(0,0,z-.016),W(0,0,z+.016)],[.0225,.0225],paint(*BRS),10,1))
    P.append(ballP('pom',W(0,0,-.205),(.021,.021,.016),paint(*BONE),150)); return P
# ---------------------------------------------------------------- what they wear
def on_body(bod,J,h,a,o):       # out from the spine at height h (0 hip, 1 neck) toward angle a (0 front, + her left) until o off the coat
    c=J['pel']+(J['neck']-J['pel'])*h; d=A([np.sin(a),-np.cos(a),0]); r=np.linspace(0,.45,300); k=bod(c+d*r[:,None])-o; i=np.argmax(k>0); return c+d*r[i]
def hat_(f,col,**k): h,W=tricorn(f,col,**k); h[0].keep=1.5; h[1].keep=1.4; return h,W
def b_duelist():
    st6(0.); f=faceH('sly'); J,F,bod=body(); n=J['neck']; h,W=hat_(f,('3b3f55','22253a'),trim=BONE[0],R=1.95,up=.50,c=(0,.10,.60),tilt=(.08,.16),crown=(1.10,1.18,.74),phase=.55,k3=.75,seed=2,wob=.06,band=RUST[0]); P=h
    P+=feather('plm',[W((.62,.30,.30)),W((.95,.70,.95)),W((1.25,1.35,1.20)),W((1.50,2.10,.95)),W((1.62,2.65,.35))],.105,(BONE[0],BONE[0],RUST[0]),n=17,seed=3)
    # half a cape, off the left shoulder and across the back
    o=n+A([.010,.010,-.035]); P.append(skirtP('cape',o,1.20,3.95,((0,.115),(.12,.175),(.5,.225),(1,.30)),.50,cloth(*IND,seed=4,extra=lambda c,cl: mix(mix(cl,H(RUST[0]),(c.S[:,2]<0)*1.),H(BONE[0]),((np.abs(c.S[:,1]-.93)<.014)|(np.abs(c.S[:,1]-.885)<.008))*(c.S[:,2]>=0)*1.)),n=6,amp=.026,seed=6,thick=.010,ns=44,nt=16,sway=(.05,.10))); P[-1].keep=1.3
    q=on_body(bod,J,.90,.78,.050); P.append(Part('clp',lambda p: ell(p,q,(.024,.014,.024)),q-.04,q+.04,.0028,paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.linalg.norm((c.P-q)[:,[0,2]],axis=1)-.015)<.0025)*.9)),160)); return P
def b_gunner():
    st6(0.); f=faceH('sly'); J,F,bod=body(); P=[]; z0=.20
    e=lambda q: q[:,2]-z0-.30*np.clip(-q[:,1]-.10,0,1)+.30*np.clip(q[:,1],0,1)
    P.append(Part('lcp',lambda p: (lambda q: np.maximum(np.abs(ell(q,(0,.13,.31),(1.08,1.17,1.06)))-.045,-e(q)))(f.q(p))*f.S*.75,f.c-f.S*1.6,f.c+f.S*1.8,.0042,paint(*LEA,extra=lambda c,cl: (lambda q: mix(mix(cl,H(HEMP[0]),(np.abs(q[:,0])<.030)*(np.sin(q[:,1]*30+q[:,2]*30)>-.2)*.9),H(IRN[0]),(np.abs(e(q)-.09)<.075)*1.))(f.q(c.P))),1500))
    for s in(-1,1):       # flash goggles pushed up on the brow
        g=f.w((s*.40,-1.02,.66)); ax=u_(f.R@A([s*.16,-1,.42])); P.append(tubeP('ggl%d'%(s>0),[g-ax*.012,g+ax*.014],[.036,.038],paint(*BRS),14,1)); P.append(ballP('ggg%d'%(s>0),g+ax*.012,(.027,.020,.027),paint('2f4a5c','16202c',extra=lambda c,cl,g=g: mix(cl,H('cfe6ee'),sst(.012,.004,np.linalg.norm(c.P-g-A([-.008,-.030,.014]),axis=1))*.9)),140))
    P.append(tubeP('ggs',[f.w((1.16*np.sin(a),.12-1.22*np.cos(a),.60+.02*np.cos(a))) for a in np.linspace(.62,2*np.pi-.62,13)],[.010]*13,paint(*LEA),6,2,flat=.5))
    # a bandolier of bone cartridges, the other way across the coat
    P.append(beltP('bnd',J,bod,((0,0,.20),(-.55,0,.80)),.026,paint('4a3228','2c1e1c'),.058,.009,700))
    for i,a in enumerate(np.linspace(-1.0,.95,8)):
        hh=.50-.47*np.sin(a)*.62; q=on_body(bod,J,np.clip(hh,.05,.86),a,.070); P.append(Part('ctg%d'%i,lambda p,q=q: cone(p,q-A([.010,0,.030]),q+A([.006,0,.026]),.0115,.0080),q-.05,q+.05,.0026,paint(*BONE,extra=lambda c,cl,q=q: mix(cl,H(BRS[0]),((c.P-q)[:,2]<-.014)*1.)),70))
    s=J['shL']; ux=u_((.55,-.05,.83)); c=s+A([.022,0,-.030]); P.append(Part('ipl',lambda p: np.maximum(np.abs(ell(p,c,(.118,.122,.108)))-.008,-(p-c)@ux+.004),c-.15,c+.15,.0038,paint(*IRN,extra=lambda k,cl: (lambda h,a: mix(mix(rusty(k,cl),H('1c2028'),(np.abs(h-.030)<.0035)*.8),H(BRS[0]),((np.abs(h-.016)<.006)&(np.abs(((a/.55)%1)-.5)<.13))*1.))((k.P-c)@ux,np.arctan2((k.P-c)[:,1],(k.P-c)[:,0]))),900)); return P
def b_tide_witch():
    st6(0.); f=faceH('sly'); J,F,bod=body(); P=[]; rg=np.random.default_rng(5)
    P.append(tubeP('crc',[f.w((1.10*np.sin(a),.13-1.17*np.cos(a),.50+.10*np.cos(a))) for a in np.linspace(0,2*np.pi,23)],[.0105]*23,bone(60,.2),7,2))
    for i,(a,l,b) in enumerate(((-1.35,.50,-.2),(-.92,.78,-.15),(-.45,1.02,-.1),(.02,1.20,.05),(.50,1.00,.12),(.98,.80,.2),(1.42,.52,.25))):      # branch coral, tallest in the middle
        d=A([np.sin(a),-np.cos(a),0]); b0=A([1.10*d[0],.13+1.17*d[1],.54]); pt=lambda t,k=0.: f.w(b0+d*(.05+.22*t*l)+A([k*t,0,l*t*.92])); col=paint('d9a08a','8e4a42',extra=lambda c,cl: mix(cl,H('f2dccb'),sst(.55,1.,c.S[:,1])*.85)); P.append(tubeP('crl%d'%i,[pt(0),pt(.35,b),pt(.7,-b*.4),pt(1.,b)],[.0135,.0115,.0085,.0025],col,7,4))
        for j,(t,sg) in enumerate(((.42,1),(.66,-1))): q=pt(t,b*(1-t)); e=f.R@A([np.cos(a)*sg*.8,np.sin(a)*sg*.8,.75])*f.S*l*.34; P.append(tubeP('crb%d%d'%(i,j),[q,q+e*.55,q+e],[.0080,.0065,.0018],col,6,2))
    for s,x in((-1,-.98),(1,.98)):      # strings of shell down past the ears
        for j in range(5): q=f.w((x*(1.03-.02*j),-.34+.03*j,.36-.20*j)); P.append(ballP('bd%d%d'%(s>0,j),q,(.0105-.001*j,.0095,.0125-.001*j),paint(*(BONE if j%2 else GLS)),50))
    s=J['shL']      # barnacles where a shoulder plate would sit
    for i,(x,y,z,r,h) in enumerate(((.030,-.030,.052,.050,.060),(.072,.020,.026,.044,.052),(-.018,.030,.066,.040,.050),(.075,-.045,-.005,.034,.040),(.010,-.075,.036,.030,.036),(.050,.068,.010,.030,.034))): q=s+A([x,y,z]); ax=u_(A([x+.03,y,z+.035])); P.append(Part('brn%d'%i,lambda p,q=q,ax=ax,r=r,h=h: np.maximum(cone(p,q-ax*h*.45,q+ax*h*.50,r,r*.42),-ell(p,q+ax*h*1.05,(r*.42,)*3)),q-r*2,q+r*2,.0034,paint('cfd3c6','7f8c8c',extra=lambda c,cl,q=q,ax=ax: (lambda v: mix(cl,H('4c5a62'),(np.abs(np.sin(np.arctan2(v@u_(np.cross(ax,[0,1,.2])),v@u_(np.cross(ax,np.cross(ax,[0,1,.2]))))*5))<.22)*.75))(c.P-q)),260))
    # a net over the back of the coat
    P.append(skirtP('net',J['neck']+A([.006,.008,-.030]),1.15,5.13,((0,.118),(.2,.172),(1,.215)),.34,cloth(*HEMP,seed=2,weave=0,extra=lambda c,cl: mix(cl,H('2c4a50'),((np.abs(((c.S[:,0]*13+c.S[:,1]*5)%1)-.5)<.36)&(np.abs(((c.S[:,0]*13-c.S[:,1]*5)%1)-.5)<.36))*.92)),n=5,amp=.014,seed=2,thick=.008,ns=40,nt=10,hem=lambda a: .10*np.sin(a*5))); return P
def b_surgeon():
    st6(0.); f=faceH('sly'); J,F,bod=body(); pl=J['pel']; h,W=hat_(f,('4a3630','2a2022'),trim=None,R=1.66,up=.10,c=(0,.11,.56),tilt=(.06,-.04),crown=(1.10,1.18,.60),k3=0.,seed=5,wob=.03,band=FLE[0]); h[1]=Part('hatc',lambda p: (lambda q: np.maximum(np.maximum(np.abs(ell(q,(0,.13,.30),(1.09,1.18,1.13)))-.045,-(q[:,2]-.46+.16*(q[:,1]-.1))),ell(q,(0,.13,.10),(1.6,1.6,1.30))))(f.q(p))*f.S*.75,f.c-f.S*1.6,f.c+f.S*2.,.0042,paint('4a3630','2a2022',extra=lambda c,cl: (lambda q: mix(cl,H(FLE[0]),(np.abs(q[:,2]-.66+.16*(q[:,1]-.1))<.085)*1.))(f.q(c.P))),1100); P=h
    g=W((-.62,-1.02,.16)); P.append(tubeP('lpr',[g+f.R@A([.030*np.cos(a),0,.030*np.sin(a)]) for a in np.linspace(0,2*np.pi,15)],[.0060]*15,paint(*BRS),6,2)); P.append(ballP('lpg',g,(.026,.006,.026),paint('a9cdd6','5e8a9a'),90)); P.append(tubeP('lpa',[g+f.R@A([.030,0,.004]),W((-.10,-1.12,.10)),W((.40,-1.04,.08))],[.005,.005,.005],paint(*BRS),6,2))
    # an apron over the coat: clean, boiled, mended
    x=lambda k: bod.x(k); P.append(Part('bib',lambda p: (lambda k: np.maximum(np.maximum(np.maximum(np.abs(bod(p)-.049)-.0055,np.abs(x(k))-.092+.10*np.clip(k[:,2]-.20,0,1)),np.abs(k[:,2]-.165)-.165),k[:,1]))(p-pl),pl-A([.2,.26,.04]),pl+A([.2,.05,.40]),.0042,paint(*FLE,extra=lambda c,cl: (lambda k: mix(mix(cl,H(ETCH),((np.abs(np.abs(x(k))-(.080-.10*np.clip(k[:,2]-.20,0,1)))<.0022)&(np.sin(k[:,2]*330)>-.2))*.9),H('8a3a34'),sst(.62,.72,fbm(c.P,16,3,9))*(k[:,2]<.10)*.55))(c.P-pl)),900))
    P.append(skirtP('apr',pl+A([0,.010,.040]),-.74,.74,((0,.150),(.25,.178),(1,.225)),.40,cloth(*FLE,seed=3,extra=lambda c,cl: mix(mix(cl,H(ETCH),((np.abs(c.S[:,1]-.95)<.008)|(np.abs(np.abs(c.S[:,0]-.5)-.47)<.006))*(np.sin(c.S[:,0]*160+c.S[:,1]*90)>-.2)*.9),H('8a3a34'),sst(.60,.72,fbm(c.P,14,3,5))*sst(.25,.6,c.S[:,1])*.5)),n=4,amp=.012,seed=8,thick=.008,ns=26,nt=12))
    n=J['neck']      # one strap round the back of the collar
    P.append(tubeP('str',[on_body(bod,J,.74,-.40,.056),n+A([-.098,-.075,.004]),n+A([-.092,.055,.052]),n+A([.004,.108,.060]),n+A([.100,.055,.052]),n+A([.106,-.075,.004]),on_body(bod,J,.74,.40,.056)],[.013]*7,paint(*FLE),6,4,flat=.45))
    c=on_body(bod,J,.02,1.45,.085)+A([0,0,-.050]); P.append(Part('bag',lambda p: box(p,c,(.034,.066,.056),.014),c-.10,c+.10,.0036,paint(*LEA),260)); P.append(Part('bgf',lambda p: box(p,c+A([.006,0,.030]),(.036,.070,.034),.014),c-.11,c+.11,.0036,paint('85604a','553a30'),200)); P.append(ballP('bgb',c+A([.044,0,.004]),(.008,.013,.013),paint(*BONE),60))
    for i in range(2): q=c+A([.0,-.030+.056*i,.075]); P.append(tubeP('rol%d'%i,[q-A([.030,0,0]),q+A([.030,0,0])],[.024,.024],paint(*FLE,extra=lambda k,cl: mix(cl,H('a08c80'),(np.abs(np.sin(k.S[:,1]*14))<.12)*.6)),10,1))
    return P
def b_silver_tongue():
    st6(0.); f=faceH('sly'); J,F,bod=body(); n=J['neck']; h,W=hat_(f,('4c3f6a','2a2440') if 0 else ('46506e','272d48'),trim=BONE[0],R=2.05,up=.24,c=(0,.10,.60),tilt=(.02,-.20),crown=(1.0,1.08,.98),phase=2.6,k3=.45,seed=7,wob=.07,band=BONE[0]); P=h
    for i,(dx,sc,c3) in enumerate(((0,1.,BONE),(.22,.78,RUST))): P+=feather('plm%d'%i,[W((-.72,.10+dx,.36)),W((-1.05,.45+dx,1.05)),W((-1.05,1.25+dx,1.62*sc)),W((-.75,2.15+dx,1.55*sc)),W((-.50,2.85+dx,.85*sc))],.120*sc,(BONE[0],c3[0],c3[1]),n=16 if i==0 else 11,seed=4+i)
    for i,(r1,z,a) in enumerate(((.168,.020,.020),(.140,.052,.017))): P.append(ruffP('rf%d'%i,n+A([.006,-.012,z]),aim((0,0,0),u_((0,-.18,1))),.050,r1,13,a,cloth(*FLE,seed=i,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(c.S[:,1]-.90)<.035)*.8)),droop=.026,k=6,nt=3))
    for i in range(4): q=on_body(bod,J,.70-.17*i,-.36-.02*i,.050); P.append(ballP('btn%d'%i,q,(.0145,.010,.0145),paint(*BONE,extra=lambda c,cl,q=q: mix(cl,H(ETCH),(np.abs(np.linalg.norm((c.P-q)[:,[0,2]],axis=1)-.0085)<.0018)*.9)),80))
    q=on_body(bod,J,.80,.62,.056)      # a rosette with two tails
    for i in range(7): a=2*np.pi*i/7; d=A([np.cos(a),-.25,np.sin(a)]); P.append(leafP('rst%d'%i,[q,q+d*.022,q+d*.042],.019,cloth(*RUST,seed=i),nt=3,ns=2,cup=.4,prof=((0,.5),(.6,1),(1,.55)),thick=.004))
    P.append(ballP('rsc',q+A([0,-.014,0]),(.014,.010,.014),paint(*BONE),70)); 
    for i,x in enumerate((-.03,.03)): P.append(leafP('rtl%d'%i,[q,q+A([x*.6,-.006,-.070]),q+A([x,-.004,-.150])],.016,cloth(*RUST,seed=i+9),nt=5,ns=2,cup=.15,prof=((0,.6),(1,1.1)),thick=.004))
    return P
def b_rigger():
    st6(0.); f=faceH('sly'); J,F,bod=body(); P=kerchief(f,FLE,z0=.12,spot=ETCH); 
    # three turns of rope, right shoulder to left hip
    for k,(o,tw) in enumerate(((.066,0.),(.080,.035),(.070,.075))):
        pts=[]
        for a in np.linspace(0,2*np.pi,25): h=np.clip(.45-.40*np.sin(a-.20)+tw*.6,.03,.80); q=on_body(bod,J,h,a,o); t=sst(.62,.80,h); pts.append(q*(1-t)+(J['neck']+A([-.105,.34*(q[1]-J['neck'][1]),.018+.012*k]))*t)
        P.append(ropeP('rop%d'%k,pts,.0165,HEMP,7,3,tw=330.))
    # a marlinspike and a block at the belt
    q=on_body(bod,J,.06,.75,.080); P.append(Part('spk',lambda p: cone(p,q+A([0,0,.050]),q+A([.030,-.010,-.150]),.0150,.0025),q-.18,q+.10,.0032,bone(0,0) if 0 else paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs((c.P-q)[:,2]-.020)<.004)*.9)),160)); b=on_body(bod,J,.0,-1.05,.090)+A([0,0,-.055])
    P.append(Part('blk',lambda p: ell(p,b,(.034,.040,.052)),b-.07,b+.07,.0036,paint(*OAK,extra=lambda c,cl: mix(cl,H(HEMP[1]),(np.abs((c.P-b)[:,1])<.007)*1.)),260)); P.append(ballP('blp',b+A([-.034,0,0]),(.010,.012,.012),paint(*BRS),60)); P.append(ropeP('blr',[b+A([0,0,.050]),b+A([.010,0,.085]),on_body(bod,J,.06,-1.05,.060)],.009,HEMP,6,2))
    # tarred canvas pads on both shoulders
    for s,k in((-1,'R'),(1,'L')): c=J['sh'+k]+A([s*.012,0,.006]); ux=u_((s*.50,0,.86)); P.append(Part('pad'+k,lambda p,c=c,ux=ux: np.maximum(np.abs(ell(p,c,(.100,.104,.094)))-.009,-(p-c)@ux+.030),c-.13,c+.13,.0040,paint('5c5046','352e2c',extra=lambda v,cl,c=c,ux=ux: mix(cl,H(HEMP[0]),((np.abs((v.P-c)@ux-.044)<.003)&(np.sin(np.arctan2((v.P-c)[:,1],(v.P-c)[:,0])*26)>-.2))*.9)),420))
    return P
if __name__=='__main__':
    w=sys.argv[1]; r=int(sys.argv[2]); bake2('p8'+w,globals()[w](),r,ao=.10,rays=40)

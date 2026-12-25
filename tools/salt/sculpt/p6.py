"""Mix of 2, 3 and 5: a world planed out of old timber and bone, then left out in the cold. One surface treatment (brush-painted), no outlines."""
from salt import *
import p2,p3,p5
from p1 import foxmark
def st6(frost=0.): style('wood',dark='16203c',sh='16203c'); STY['frost']=frost
st6()
OAK=('86604a','55392f'); OLD=('9a8576','65544e'); BONE=('ded2ba','a99a86'); ETCH='2b3d66'; IND=('3d4a68','252e48'); DEEP=('2a3248','191f32'); RUST=('a8452e','6c2822'); LEA=('6a4634','3e2a26'); WOOL=('c9bba2','93836f'); FLE=('dcd2c2','a89c94'); BRS=('8f7a50','56503c'); IRN=('4f5663','2b303e'); NAV=('d5cbb9','988d84'); CHAR=('3a3c48','20222c'); HEMP=('a88d64','6a543c'); STL=('9fabb6','5f6c7c'); SLA=('6d8296','44566c')
def etched(c,cl,rows=((.90,.012,0,0),(.84,.006,0,0),(.74,.010,22,.022)),col=ETCH): return p5.etch(c,cl,rows,col)
def brushface(warm='f0b48c',cool='6a5a78',k=.30,L=(-.55,-.55,.65)):
    """planes of light and shade laid on the skin with a flat brush"""
    L=u_(L)
    def f(s,c,q,col):
        n=c.N@s.R; w=(fbm(q*A([1,1,.55]),7,2,11)-.5)*.55+(fbm(q*A([1.6,1,.5]),19,2,12)-.5)*.30; v=np.round((np.clip(n@L*.5+.5+w,0,1))*3)/3; col=mix(col,col*.45+H(warm)*.55,np.clip((v-.62)*2.2,0,1)*k); return mix(col,col*.55+H(cool)*.30,np.clip((.42-v)*2.2,0,1)*k*1.25)
    return f
def lines(q,L,w=.010):       # creases: bowed, fading out at both ends
    r=0
    for k in L:
        k=A(k,float); k=k if len(k)>2 else np.stack([k[0],(k[0]+k[1])/2+A([0,.008]),k[1]]); c=cr(k,np.linspace(0,1,9)); d=seg2(np.abs(q[:,0]),q[:,2],c); t=np.clip(((np.stack([np.abs(q[:,0]),q[:,2]],1)-c[0])@(c[-1]-c[0]))/((c[-1]-c[0])@(c[-1]-c[0])),0,1); r=r+sst(w,w*.1,d)*np.sin(np.pi*np.clip(t*.9+.05,0,1))**.7
    return np.clip(r,0,1)
def skindisp(f,L=(),amp=.0004):
    """creases and dry skin, as relief"""
    def d(P): q=f.q(P); return .00035*fbm(q*A([1,1,.6]),26,3,3)-amp*lines(q,L,.034)*(q[:,1]<-.2)
    return d
# ================================================================ the captain (Navigator)
def rigH(): return rig(leg=(.425,.410),ank=.082,hipw=.088,tor=.450,sh=.160,arm=(.255,.240),neck=.070,lean=(.05,.07),RA=((-.66,-.10,-.75),(-.34,-.86,-.14)),LA=((.78,.02,-.62),(.02,-.90,.30)),RL=((-.30,-.30,-1),(-.12,.26,-1)),LL=((.40,-.06,-1),(.12,.26,-1)),shz=.018,shy=.030,LH=(-.20,-.90,.30))
UPT=dict(sly=[(-.175,-.688),(-.06,-.700),(.10,-.688),(.255,-.625)],shout=[(-.185,-.655),(-.07,-.672),(.09,-.672),(.20,-.645)],hurt=[(-.215,-.640),(-.07,-.668),(.09,-.672),(.215,-.655)])
LOT=dict(sly=[(.235,-.665),(.13,-.772),(.0,-.770),(-.105,-.742),(-.160,-.705)],shout=[(.185,-.80),(.09,-.905),(-.06,-.910),(-.165,-.81)],hurt=[(.20,-.735),(.07,-.752),(-.08,-.748),(-.205,-.725)])
def mouthful(expr,skinlip='a3524a'):
    """an open mouth: a dent, lips round it, teeth and dark painted inside"""
    up,lo_=UPT[expr],LOT[expr]; sm=lambda k: [tuple(x) for x in cr(k,np.linspace(0,1,9))]; poly=sm(up)+sm(lo_)
    def dent(s,q,m,d): e=poly2(q[:,0],q[:,2],poly); fr=sst(-.30,-.50,q[:,1]); return d+fr*((.011 if expr=='sly' else .020)*sst(.010,-.030,e)-(.011 if expr=='sly' else .018)*np.exp(-((e-.028)/.022)**2))
    def paint_(q,col):
        fr=(q[:,1]<-.35); e=poly2(q[:,0],q[:,2],poly); col=mix(col,H(skinlip),sst(.046,.026,e)*sst(-.35,-.6,q[:,1])*.62); col=mix(col,np.minimum(H(skinlip)*1.45,1),np.exp(-((e-.030)/.012)**2)*(q[:,2]<-.74)*fr*.35); col=mix(col,H('2c1016'),sst(.010,.001,e)*fr)
        zu=np.interp(q[:,0],[a[0] for a in up],[a[1] for a in up]); zl=np.interp(q[:,0],[a[0] for a in lo_[::-1]],[a[1] for a in lo_[::-1]]); inn=e<-.008; tu=inn&(q[:,2]>zu-(.062 if expr!='hurt' else .050)); tl=inn&(q[:,2]<zl+(.034 if expr!='hurt' else .046))&(expr!='sly'); gap=np.minimum((q[:,0]/.074+.5)%1,1-(q[:,0]/.074+.5)%1); col=mix(col,H('ece2cc'),((tu|tl)*fr)*.96); col=mix(col,H('8a6a58'),((tu|tl)*fr)*sst(.10,.04,gap)*.55)
        if expr=='shout': col=mix(col,H('9a3f40'),(inn&~tu&~tl&(np.hypot(q[:,0]/.12,(q[:,2]+.84)/.055)<1))*fr*.9)
        return col
    return dent,paint_
EXH=dict(sly=dict(mz=(-2.,)*5,hu=(.076,.112),hl=(.050,.052),browlift=(-.050,.060),browa=(.16,-.02),look=(-.045,.0)),shout=dict(mz=(-2.,)*5,hu=(.104,.108),hl=(.050,.050),browlift=(-.045,-.040),browa=(.26,.26),look=(-.03,-.01),chin=(0,-.69,-1.03)),hurt=dict(mz=(-2.,)*5,hu=(.036,.070),hl=(.020,.042),browlift=(-.035,.010),browa=(.14,-.12),look=(-.02,-.03)))
def faceH(expr='sly'):
    J=rigH(); dn_,mp=mouthful(expr); hc=J['head']+A([.004,-.036,.132]); CR=([(.55,-.13),(.70,-.09)],[(.55,-.19),(.72,-.20)],[(.24,-.47),(.32,-.58),(.33,-.70)]); bf=brushface()
    def ex(s,c,q,col):
        g=lambda x,z,a,b,m=None: np.exp(-(((np.abs(q[:,0])-x)/a)**2+((q[:,2]-z)/b)**2)); fr=(q[:,1]<-.25)
        col=mix(col,H('b04a38'),(g(.45,-.33,.20,.10)*.40+g(0,-.40,.11,.09)*.42+g(0,-.22,.06,.10)*.25)*fr*(.7+.6*fbm(q,13,2,5))); col=mix(col,H('6a4a5c'),g(.33,-.215,.17,.035)*.35*fr); col=bf(s,c,q,col); col=mix(col,H('6e3a34'),lines(q,CR)*fr*.50)
        col=mix(col,H('e6b8a0'),sst(.018,.008,seg2(q[:,0],q[:,2],[(-.30,.26),(-.36,.10)]))*fr*.95); return mp(q,col)
    KW=dict(edged=.55,ballr=.25,ballx=.036,jaw=.49,jawz=-.60,cheek=.675,chin=(0,-.70,-.955),chinr=(.145,.135,.125),nl=.215,nw=.074,nz=-.40,nup=.0,ex=.350,ez=-.075,ew=.375,hu=(.098,.110),hl=(.054,.054),tilt=(.035,.040),browlift=(-.035,.030),browa=(.05,-.02),look=(-.035,.0),ir=.112,pup=.046,iris='7fa3a0',iris2='2c4a56',skin='c98d68',skin2='8d5844',blush='b04a38',lip='c98d68',lipd='a86e52',mx=(-.06,.06),mz=(-.80,-.80,-.80,-.80,-.80),lu=.002,ll=.002,brow='3c2820',browp=[(.09,.125),(.27,.205),(.48,.205),(.68,.105)],lash='1c1216',lashw=.028,wing=.05,freckle=.45,shade=.9,extra=ex,sdf=dn_); KW.update(EXH[expr]); f=Face(hc,.130,rz(-.23)@ry({'sly':.11,'shout':-.06,'hurt':-.13}[expr])@rx({'sly':.05,'shout':-.07,'hurt':.10}[expr]),**KW)
    f.CR=CR; return f
def hairH(f):
    L=[]; rg=np.random.default_rng(4)
    # long heavy hair blown to her left, out from under the hat
    for i,(y,z0,ln_,dz,w) in enumerate(((-.60,.30,2.3,-.10,.20),(-.40,.25,2.9,.22,.24),(-.05,.20,3.4,.42,.27),(.35,.20,3.5,.20,.28),(.70,.18,3.3,-.10,.28),(.95,.05,3.0,-.42,.26),(.90,-.30,2.6,-.85,.25),(.55,-.40,2.3,-1.20,.22),(1.0,.35,3.2,.55,.24))):
        x0=.62; L.append(([(x0,y,z0+.15),(x0+.36,y*.95,z0-.22),(x0+ln_*.38,y*.8+.10,z0-.40+dz*.25),(x0+ln_*.66,y*.65+.20,z0-.16+dz*.62),(x0+ln_*.86,y*.55+.24,z0-.24+dz*.85),(x0+ln_,y*.5+.22,z0+.02+dz)],w))
    for y,z0,w in ((.98,.10,.30),(1.04,-.10,.28),(.80,.0,.28)): L.append(([(-.45,y,z0+.2),(-.38,y+.12,z0-.45),(-.02,y+.18,z0-1.0),(.55,y+.16,z0-1.28),(1.15,y+.12,z0-1.22)],w))
    # a few pieces on her right side and across the brow
    for p,w in (([(-.80,-.30,.28),(-.95,-.42,-.15),(-.92,-.50,-.62),(-.70,-.58,-1.02),(-.42,-.60,-1.22)],.15),([(-.84,.05,.25),(-1.02,.0,-.25),(-.98,-.06,-.80),(-.72,-.10,-1.25)],.19),([(-.30,-.86,.52),(-.52,-.98,.28),(-.62,-.96,-.02),(-.60,-.92,-.24)],.085),([(.66,-.62,.40),(.86,-.72,.05),(.98,-.68,-.36),(1.22,-.60,-.62)],.13)): L.append((p,w))
    return hairbunch(f,L,'3b2a2a','1a1318','7a5a48',ridge=.24,flat=.46,sub=6,seg=8,streak=lambda i: 'b9b2aa' if i in(2,12) else None,prefix='hh')
def head(expr='sly'):
    st6(0.); f=faceH(expr); J=rigH(); P=[]; fp=f.part(tris=9000,res=.0016,dens=4.2); fp.keep=2.3 if os.environ.get('LODTAG')!='lo' else 1.7; fp.disp=skindisp(f,f.CR); P+=[fp,f.balls(dens=4.),f.brows(w=(.020,.036,.030,.005),tris=900,h=.050)]; P.append(cap(f,'2c2022','1a1318',lim=lambda q: q[:,2]+.16-1.0*np.clip(-q[:,1]-.05,0,1),tris=1500)); P+=hairH(f); P+=hoop(f,-1,z=-.42,r=.10,th=.022,col=paint(*BONE))
    F=Fig(J); bod=torsoH(F); F.neck(.043,paint(f.skin,f.skin2,.6,nz_=.05),.03); P+=F.P; st6(.8)
    ht,W=tricorn(f,('4a3630','2a2022'),trim=BONE[0],R=1.78,up=.66,c=(0,.10,.60),tilt=(.10,-.05),crown=(1.02,1.10,.66),seed=3,wob=.07,band=RUST[0]); ht[0].keep=1.6; ht[1].keep=1.4; P+=ht
    for i in range(3): o=W((.80,-.42+.16*i,.18)); P.append(Part('tk%d'%i,lambda p,o=o,i=i: cone(p,o,o+A([.02,.01,.075-.012*i]),.011,.003),o-.05,o+.15,.0030,paint(*BONE),90))
    st6(0.); return P
def torsoH(F): return F.torso((.130,.102),(.100,.088),(.110,.096),bust=.034,sl=.044,zc=.68)
def hero():
    st6(0.); J=rigH(); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk('c98d68','8d5844'); bod=torsoH(F)
    F.add('knit',lambda p: np.maximum(np.maximum(bod(p)-.012,(p-n)[:,2]-.010),-(p-pl)[:,2]-.004),pl-A([.22,.2,.12]),n+A([.22,.18,.05]),.0042,paint(*WOOL,extra=lambda c,cl: mix(cl*(.86+.22*(np.sin((c.P-pl)[:,0]*230)>-.2))[:,None],H('5a4c4a'),((c.P-pl)[:,2]<.015)*1.)),1700)
    st6(.55); coat(F,J,bod,IND,trim=None,op=(.050,.050),o=.030,th=.009,top=.004); F.P[-1].col=paint(*IND,.95,extra=lambda c,cl: (lambda k: mix(cl,H(FLE[0]),(np.where(k[:,1]<0,np.abs(bod.x(k))-(.050+.050*sst(.12,.36,k[:,2])),1)<.020)*1.))(c.P-pl)); P+=F.P; F.P=[]
    P.append(tails(J,IND,L=.62,op=.52,lin=RUST[0],n=7,amp=.034,seed=4,sway=(.30,.12),back=.10,prof=((0,.140),(.18,.170),(.55,.27),(1,.40)),lift=lambda a: .24*np.exp(-((a-1.6)/.85)**2)+.05,extra=lambda c,cl: etched(c,cl,((.955,.014,0,0),(.885,.012,15,.026)),BONE[0]),thick=.012,ns=90,nt=24)); st6(0.)
    # sheepskin collar turned up against the wind
    def colf(s,t): a=-2.35+4.70*s; r=.098+.052*t+.012*np.sin(a*7)*t; z=.004+.100*t-.052*np.exp(-(a/.75)**2)*t; return np.stack([n[0]+.006+r*np.sin(a+np.pi),n[1]+.004-r*.92*np.cos(a+np.pi),n[2]+z],1)
    cs=SP('colr',colf,46,8,cloth(*IND,seed=2,extra=lambda c,cl: mix(cl,H(FLE[0])*(.82+.30*fbm(c.P,60,2,3))[:,None],((c.S[:,2]<0)|(c.S[:,1]>.86))*1.)),thick=.018); q,N=cs.PN(A([.5]),A([.5]),1.); cs.flip=-1 if N[0]@(q[0]-n)*A(1)<0 else 1; P.append(cs)
    # scarf: two turns and a long tail
    for i,(r,z) in enumerate(((.086,.030),(.080,.062))): P.append(armP('scf%d'%i,[n+A([np.sin(a)*r+.004,-np.cos(a)*r*.96-.012,z+.012*np.sin(a*2+i)]) for a in np.linspace(np.pi,3*np.pi,11)],[.028,.031,.028,.031,.028],cloth(*RUST,seed=i),wr=((.3,3,.004,.14),(.7,3,.004,.12)),seg=12,nt=40,seed=i))
    for i,(l,dz,w) in enumerate(((.86,.10,.058),(.62,-.10,.050))): q0=n+A([.085,.050,.040]); P.append(leafP('sct%d'%i,[q0,q0+A([l*.25,.06,.045+dz*.2]),q0+A([l*.52,.08,-.035+dz*.6]),q0+A([l*.78,.10,.050+dz]),q0+A([l,.10,-.01+dz])],w,cloth(*RUST,seed=i,extra=lambda c,cl: mix(cl,H(BONE[0]),((np.abs(c.S[:,1]-.90)<.012)|(np.abs(c.S[:,1]-.94)<.008))*1.)),up=(0,-.35,1),nt=22,ns=5,cup=.25*(-1)**i,prof=((0,.55),(.2,.9),(1,1.05)),thick=.008,dens=1.1))
    F.belt('belt',.030,.03,.024,paint(*LEA),.052,.010,bod); bq=F.front(.01,.030,o=.064); F.buck('bk',bq,np.eye(3),paint(*BONE),.040,.034,.009); P.append(beltP('bald',J,bod,((0,0,.18),(.62,0,.78)),.022,paint(*LEA),.050,.008)); F.pouch('pch',pl+A([-.150,-.085,-.050]),-.6,(.040,.026,.046),paint(*LEA),paint(*BONE)); P+=F.P; F.P=[]
    P+=legs_(J,('5a4c4a','372e34'),rs=(.080,.084,.070,.062,.050))
    for k,yw in(('R',-.35),('L',.50)): F.boot(k,yw,paint(*LEA),paint('241a1e'),1.22,.84,.072,.046,.158,fold=(paint('85604a','553a30'),.080),straps=(.14,.42),strapc=paint('3e2a26'),buck=paint(*BONE),frill=.010)
    for k,sd in(('R',5),('L',8)):
        st6(.45); P.append(arm_(J,k,IND,rs=(.066,.060,.054,.050),upto=.70,seed=sd,wr=((.42,5,.0085,.085),(.80,3,.005,.06)))); st6(0.); P.append(cuff_(J,k,IND,r=.062,h=.090,flare=.026,at_=.66,th=.012)); u=u_(J['wr'+k]-J['el'+k]); P.append(ringP('flc'+k,J['el'+k]+(J['wr'+k]-J['el'+k])*.845,u,.060,.030,.022,paint(*FLE,extra=lambda c,cl: cl*(.80+.36*fbm(c.P,60,2,3))[:,None]),seg=22,fl=lambda a,t: .004*np.sin(a*9)))
    # carved plate on the left shoulder
    s=J['shL']; ux=u_((.55,-.05,.83))
    for i,(o,r,h_) in enumerate(((.040,.098,.060),(-.018,.092,.058))):
        c=s+A([.012+.045*(1-i),0,-.045+.045*i]); P.append(Part('pld%d'%i,lambda p,c=c,r=r: np.maximum(np.abs(ell(p,c,(r,r*1.10,r*.92)))-.0075,-(p-c)@ux+.018),c-.13,c+.13,.0036,paint(*BONE,extra=lambda k,cl,c=c,r=r: (lambda h: mix(cl,H(ETCH),(np.min([np.abs(h-.026),np.abs(h-.035),np.abs(h-.052-.006*np.sin(np.arctan2((k.P-c)[:,1],(k.P-c)[:,0]-(k.P-c)[:,2])*14))],0)<.0021)*.85))((k.P-c)@ux)),900,dens=1.3))
    gx=u_((-.42,-.78,.36)); gc,gx=F.grip('R',gx,sk,LEA[1],cut=.20,r=.0132,L=1.06,hr=.0140,dist=.070); g2=u_((.40,-.30,.86)); hcn,g2=F.grip('L',g2,sk,LEA[1],cut=.20,r=.0132,L=1.06,hr=.0200,dist=.072); P+=F.P; F.P=[]
    cut_=[(-.018,.05),(.018,.05),(.024,.22),(.020,.42),(-.004,.62),(-.052,.78),(-.046,.60),(-.026,.40),(-.017,.20)]; P.append(blade('blade',gc,gx,(0,-.3,-1),cut_,paint(*STL,extra=lambda c,cl: mix(cl,H('5a5048'),sst(.58,.70,fbm(c.P,26,3,4))*.6)),.0058,tris=900)[0]); P[-1].keep=dict(lo=3.,hi=1.5); R=aim(gc,gc+gx,(0,-.3,-1)); W=lambda x,y,z: gc+R@A([x,y,z])
    P.append(tubeP('grd',[W(0,-.0,.046),W(.045,-.01,.050),W(.066,-.005,.0),W(.050,0,-.052),W(.008,0,-.070)],[.012,.014,.012,.010,.008],paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.abs(np.sin(c.S[:,1]*20))<.10)*.8)),8,4)); P.append(tubeP('grq',[W(-.045,0,.050),W(0,0,.048)],[.008,.013],paint(*BONE),8,2)); P.append(tubeP('grp',[W(0,0,.05),W(0,0,-.066)],[.0135,.0135],paint('3a2a26'),8,2)); P.append(ballP('pom',W(0,0,-.076),(.019,.019,.017),paint(*BONE),200))
    # the carved horn
    h=hcn; P.append(tubeP('horn',[h-g2*.17+A([.020,.03,-.02]),h-g2*.07,h+g2*.05,h+g2*.17+A([.015,-.02,.01]),h+g2*.27+A([.055,-.05,.02])],[.012,.018,.027,.040,.060],paint(*BONE,extra=lambda c,cl: mix(mix(cl,H(ETCH),(np.min([np.abs(c.S[:,1]-t-(w*(np.abs(((c.S[:,0]*7)%1)-.5)*4-1))) for t,w in((.66,0),(.71,.020),(.78,0),(.90,0))],0)<.0075)*.9),H(BRS[0]),((c.S[:,1]>.955)|(c.S[:,1]<.05))*1.)),18,6,dens=1.3)); return P
head_shout=lambda: head('shout')
head_hurt=lambda: head('hurt')
# ================================================================ the Commodore
def rigC(): return rig(leg=(.485,.470),ank=.082,hipw=.080,tor=.485,sh=.158,arm=(.285,.275),neck=.095,lean=(-.03,-.05),RA=((-.60,-.30,-.74),(-.18,-.86,.10)),LA=((.60,-.22,-.76),(-.12,-.80,.58)),RL=((-.12,-.04,-1),(-.04,.06,-1)),LL=((.22,-.10,-1),(.06,.14,-1)),shz=.008,LH=(-.30,-.84,.30))
def faceC(expr='sneer'):
    J=rigC(); hc=J['head']+A([0,-.032,.128]); CR=([(.54,-.12),(.70,-.06)],[(.54,-.17),(.72,-.17)],[(.52,-.22),(.68,-.28)],[(.12,-.28),(.28,-.35),(.46,-.33)],[(.13,-.34),(.30,-.42),(.44,-.42)],[(0,.30),(.30,.34),(.52,.28)],[(0,.40),(.28,.44)],[(.055,.08),(.05,.20)],[(.46,-.38),(.50,-.52)]); bf=brushface('e6dcd2','56628e',.34)
    def ex(s,c,q,col): g=lambda x,z,a,b: np.exp(-(((np.abs(q[:,0])-x)/a)**2+((q[:,2]-z)/b)**2)); fr=(q[:,1]<-.2); col=mix(col,H('5a4a68'),(g(.33,-.17,.24,.13)*.62+g(.33,.02,.22,.06)*.35+g(.50,-.52,.12,.14)*.45)*fr); col=mix(col,H('b86a5c'),(g(0,-.42,.10,.09)*.65+g(.44,-.36,.10,.06)*.20)*fr); col=bf(s,c,q,col); return mix(col,H('6a4a56'),lines(q,CR)*fr*.55)
    KW=dict(edged=.5,ballr=.25,ballx=.034,bally=-.785,jaw=.47,jawz=-.62,cheek=.635,chin=(0,-.72,-1.08),chinr=(.15,.15,.14),nl=.34,nw=.066,nz=-.47,nup=-.05,ex=.335,ez=-.08,ew=.355,hu=(.072,.080),hl=(.046,.046),tilt=(-.02,-.02),browlift=(.05,.07),browa=(-.10,-.02),look=(.03,-.02),ir=.100,pup=.030,iris='c9dfe6',iris2='5f86a0',white='e4e0d8',skin='cfb8ac',skin2='8f7a86',blush='a86a66',lip='9a7a7c',lipd='3a2030',mx=(-.18,.18),mz=(-.74,-.75,-.75,-.75,-.74),lu=.02,ll=.02,brow='d8d6d0',browp=[(.08,.14),(.28,.25),(.50,.25),(.72,.12)],lash='3a2834',lashw=.016,wing=.0,extra=ex); KW.update(dict(sneer=dict(hu=(.050,.084),hl=(.044,.046),browlift=(-.040,.115),browa=(.16,-.10),look=(-.055,-.02)),laugh=dict(hu=(.052,.050),hl=(.022,.022),browlift=(.075,.085),browa=(-.16,-.16),look=(-.03,.01),sdf=lambda s,q,m,d: np.maximum(d,-(q[:,2]+.615-.30*np.clip(np.abs(q[:,0])-.10,0,1)))))[expr]); f=Face(hc,.122,rz(.10 if expr=='sneer' else .16)@ry(-.10 if expr=='sneer' else .10)@rx(-.12 if expr=='sneer' else -.20),**KW); f.CR=CR; return f
def jawP(f,op=0.):
    """the lower jaw, carved from bone, hinged at the cheek. it only does one expression"""
    ed=lambda q: -.600+.34*np.clip(np.abs(q[:,0])-.10,0,1)**1.15+.10*sst(-.45,-.05,q[:,1])
    PV=A([0,-.05,-.46]); RT=rx(op); back=lambda q: (q-PV)@RT+PV     # hinged at the cheeks
    def j(p):
        q=back(f.q(p)); s0=f.sdf; f.sdf=None; d=f.base(q)*.82-.030; f.sdf=s0; e=np.maximum(d,(q[:,2]-ed(q))*.8); e=np.maximum(e,(q[:,1]-.02)*.8); t=q[:,2]-ed(q); return np.maximum(e,-np.where((np.abs(t+.125)<.012)&(q[:,1]<-.2)&(np.abs(q[:,0])<.50),.030+d,9.))*f.S
    def jc(c,cl):
        q=back(f.q(c.P)); t=q[:,2]-ed(q); a=np.arctan2(q[:,0],-q[:,1]-.10); fr=(q[:,1]<-.15); T=(t>-.125)&fr&(np.abs(q[:,0])<.50); B=(t<=-.125)&(t>-.225)&fr&(np.abs(q[:,0])<.44); tw=.155; gap=np.minimum((a/tw)%1,1-(a/tw)%1); gb=np.minimum((a/tw+.5)%1,1-(a/tw+.5)%1)
        cl=mix(cl,H('efe6d2'),(T|B)*.8); cl=mix(cl,H('2a1c28'),(T*sst(.085,.045,gap)+B*sst(.085,.045,gb))*.95); cl=mix(cl,H('2a1c28'),sst(.020,.010,np.abs(t+.125))*fr*(np.abs(q[:,0])<.50)); cl=mix(cl,H('2a1c28'),sst(.012,.005,np.abs(t+.232))*fr*(np.abs(q[:,0])<.47)*.9)
        x=np.abs(q[:,0]); z=q[:,2]; pat=np.min([np.abs(t+.275),np.abs(t+.355-.020*np.sin(a*24)),np.abs(t+.415-.020*np.sin(a*24+.6))],0); cl=mix(cl,H(ETCH),sst(.0115,.005,pat)*(t<-.25)*.85); return mix(cl,H(ETCH),sst(.012,.005,np.abs(np.hypot(x-.50,z+.60)-.075))*(q[:,1]>-.55)*.85)
    P=[Part('jaw',j,f.c-f.S*1.5,f.c+f.S*1.3,.0017,paint(*BONE,nz_=.05,extra=jc),3600,dens=3.4)]
    if op: P.append(Part('gul',lambda p: ell(f.q(p),(0,-.30,-.66),(.44,.42,.30))*f.S*.8,f.c-f.S*1.4,f.c+f.S*.3,.004,paint('3a1820','241018',nz_=.05),300)); P.append(Part('uth',lambda p: (lambda q: np.maximum(np.maximum(np.abs(np.sqrt((q[:,0]/.40)**2+((q[:,1]+.34)/.405)**2)-1)*.40-.030,np.abs(q[:,2]+.655-.30*np.clip(np.abs(q[:,0])-.10,0,1))-.072),q[:,1]+.36))(f.q(p))*f.S*.8,f.c-f.S*1.4,f.c+f.S*.3,.0024,paint('ece2cc','a8906f',nz_=.05,extra=lambda c,cl: (lambda q: mix(cl,H('4a3030'),sst(.12,.05,np.minimum((q[:,0]/.10+.5)%1,1-(q[:,0]/.10+.5)%1))*.7))(f.q(c.P))),700))
    for s in(-1,1): h=f.w((s*.60,-.10,-.46)); ax=f.R@A([s*1.,-.25,0]); P.append(Part('hng%d'%(s>0),lambda p,h=h,ax=ax: cyl(p,h-u_(ax)*.012,h+u_(ax)*.010,.0125,.003),h-.04,h+.04,.0022,paint(*BRS),160,dens=1.6)); P.append(tubeP('hns%d'%(s>0),[h,f.w((s*.66,-.02,-.22)),f.w((s*.64,-.06,.02))],[.0055,.0055,.0045],paint(*BRS),6,3))
    return P
def headc(expr='sneer'):
    st6(0.); f=faceC(expr); J=rigC(); P=[]; op=.34 if expr=='laugh' else 0.; fp=f.part(tris=9000,res=.0015,dens=4.); fp.keep=2.0 if os.environ.get('LODTAG')!='lo' else 1.6; fp.disp=skindisp(f,f.CR,.0007); P+=[fp,f.balls(dens=4.,glow=.12),f.brows(w=(.022,.040,.034,.006),tris=800,h=.075)]; P+=jawP(f,op)
    L=[]; rg=np.random.default_rng(6)
    for s in(-1,1):
        for y,z,w in((-.42,.30,.10),(-.20,.25,.14),(.10,.22,.17)): L.append(([(s*.84,y,z),(s*1.00,y+.02,z-.40),(s*.96,y+.05,z-.95),(s*1.04+.14,y+.10,z-1.45),(s*.98+.42,y+.14,z-1.85-.2*rg.random())],w))
    for i in range(7): a=-.75+.25*i; L.append(([(a,.92,.30),(a*.9,1.10,-.20),(a*.45,1.20,-.70),(a*.25+.15,1.30,-1.20),(a*.30+.65,1.36,-1.90-.15*(i%3)),(a*.4+1.20,1.34,-2.25-.2*(i%2))],.22))
    P+=hairbunch(f,L,'d6d4cc','8a90a0','f0eee6',ridge=.26,flat=.42,sub=6,prefix='hc'); P.append(cap(f,'4e4a4a','2e2c30',lim=lambda q: q[:,2]+.10-1.0*np.clip(-q[:,1]-.05,0,1),tris=1200))
    F=Fig(J); bod=torsoC(F); F.neck(.036,paint(f.skin,f.skin2,.6,nz_=.05),.03); P+=F.P; st6(.95)
    O=f.w((0,.10,.60)); pts=[(-1.62,.30),(-1.50,-.02),(-.8,-.10),(.8,-.10),(1.50,-.02),(1.62,.30),(1.30,.72),(.66,1.28),(0,1.46),(-.66,1.28),(-1.30,.72)]; Q=lambda p: (p-O)@f.R/f.S
    P.append(Part('hat',lambda p: (lambda q: np.maximum(poly2(q[:,0],q[:,2]+.10*np.abs(q[:,0])*0,pts),np.minimum(np.abs(np.abs(q[:,1])-(.62-.30*np.clip(q[:,2],0,1.5)*.9-.10*q[:,0]**2*.5)).clip(0)-.055,ell(q,(0,0,.05),(.96,.60,.86))))*f.S*.7)(Q(p)),O-f.S*1.9,O+f.S*2.,.0040,paint(*CHAR,extra=lambda c,cl: (lambda q: mix(mix(cl,H(BONE[0]),sst(.115,.095,-poly2(q[:,0],q[:,2],pts))*(np.abs(q[:,1])>.2)*1.),H(ETCH),0*q[:,0]))(Q(c.P))),2600))
    cc=O+f.R@(A([.62,-.56,.52])*f.S); P.append(Part('ccd',lambda p: ell(p,cc,(.019,.008,.019),f.R),cc-.05,cc+.05,.0025,paint(*RUST),160)); st6(0.); return P
def torsoC(F): return F.torso((.128,.096),(.094,.082),(.100,.088),sl=.046,zc=.68)
def villain():
    st6(0.); J=rigC(); F=Fig(J); n,pl=F.n,F.pl; P=[]; sk=Sk('cfb8ac','8f7a86'); bod=torsoC(F)
    F.add('wc',lambda p: np.maximum(np.maximum(bod(p)-.012,(p-n)[:,2]+.010),-(p-pl)[:,2]-.0),pl-A([.2,.18,.12]),n+A([.2,.16,.03]),.0042,paint(*RUST,extra=lambda c,cl: (lambda k: mix(mix(cl,H('5a221c'),(np.abs(np.sin(k[:,2]*70+6*np.abs(bod.x(k))))<.09)*.7),H(BRS[0]),(np.abs(bod.x(k))<.010)*(np.abs((k[:,2]/.052)%1-.5)<.16)*(k[:,1]<0)*1.))(c.P-pl) if False else (lambda k: mix(mix(mix(cl,H('5a221c'),(np.abs(np.sin(k[:,2]*70+6*np.abs(bod.x(k))))<.09)*.7),H(BRS[0]),(np.abs(bod.x(k))<.010)*(np.abs((k[:,2]/.052)%1-.5)<.16)*(k[:,1]<0)*1.),H(CHAR[0]),(k[:,2]<.015)*1.))(c.P-pl)),1500)
    st6(.5); coat(F,J,bod,NAV,trim=CHAR[0],op=(.044,.036),o=.028,th=.008,lapel=CHAR[0],top=.004); P+=F.P; F.P=[]
    P.append(tails(J,NAV,L=.82,op=.42,lin=RUST[0],trim=CHAR[0],tw=.022,n=7,amp=.030,seed=9,sway=(.20,.06),back=.12,prof=((0,.128),(.18,.155),(.55,.235),(1,.35)),lift=lambda a: .14*np.exp(-((a-1.6)/.8)**2),extra=lambda c,cl: etched(c,cl,((.90,.010,17,.020),(.855,.006,0,0)),CHAR[0]),thick=.010,ns=90,nt=26)); st6(0.)
    def colf(s,t): a=-2.55+5.10*s; r=.078+.040*t; z=.0+.115*t; return np.stack([n[0]+r*np.sin(a+np.pi),n[1]+.004-r*.95*np.cos(a+np.pi),n[2]+z],1)
    cs=SP('colr',colf,44,8,cloth(*NAV,seed=2,extra=lambda c,cl: mix(mix(cl,H(RUST[0]),(c.S[:,2]<0)*1.),H(CHAR[0]),((c.S[:,1]>.88)|(c.S[:,0]<.022)|(c.S[:,0]>.978))*1.)),thick=.012); q,N=cs.PN(A([.5]),A([.5]),1.); cs.flip=-1 if N[0]@(q[0]-n)<0 else 1; P.append(cs)
    for i,(r,z) in enumerate(((.082,.018),(.074,.046),(.064,-.020))): P.append(ruffP('crv%d'%i,n+A([0,-.022-.012*(i==2),z]),aim((0,0,0),u_((0,-.25-.5*(i==2),1))),.034,r,9,.013,cloth(*FLE,seed=i),droop=.022,k=7,nt=3))
    F.belt('belt',.035,.0,.018,paint(*LEA),.046,.008,bod); bq=F.front(0,.035,o=.056); F.buck('bk',bq,np.eye(3),paint(*BONE),.030,.028,.007)
    for i in range(3):       # teeth for medals
        q=F.front(.062+.030*i,.335-.004*i,o=.040); P.append(leafP('rbn%d'%i,[q+A([0,-.004,.020]),q+A([0,-.008,-.012])],.011,cloth(*(RUST,SLA,FLE)[i]),nt=3,ns=2,cup=0,prof=((0,1),(1,1)),thick=.003)); P.append(Part('mdl%d'%i,lambda p,q=q: fcone(p,q+A([0,-.010,-.012]),q+A([.003,-.012,-.058]),.0105,.003,(1,.7,1)),q-.09,q+.05,.0024,paint(*BONE),120,dens=1.3))
    P+=F.P; F.P=[]; P+=legs_(J,('55535c','34323c'),rs=(.066,.068,.056,.050,.042))
    for k,yw in(('R',-.38),('L',.42)): F.boot(k,yw,paint(*CHAR),paint('16161e'),1.16,.90,.064,.040,.168,fold=(paint(*RUST),.072),frill=.006)
    for k,sd in(('R',5),('L',8)):
        st6(.4); m=-1 if k=='R' else 1; P.append(arm_(J,k,NAV,rs=(.058,.050,.044,.041),upto=.72,seed=sd)); st6(0.); P.append(cuff_(J,k,CHAR,r=.052,h=.100,flare=.030,at_=.66,trim=BONE[0],th=.010)); P.append(ruffP('lac'+k,J['el'+k]+(J['wr'+k]-J['el'+k])*.90,aim((0,0,0),u_(J['wr'+k]-J['el'+k])),.026,.058,9,.012,cloth(*FLE,seed=4),droop=-.014,k=6,nt=3)); s=J['sh'+k]
        P.append(Part('epl'+k,lambda p,s=s,m=m: np.maximum(ell(p,s+A([m*.012,0,.044]),(.082,.070,.026)),-9),s-.12,s+.12,.0036,paint(*BONE,extra=lambda c,cl,s=s: mix(cl,H(ETCH),(np.abs(((c.P-s)[:,1]/.020)%1-.5)<.10)*.8)),500))
        for i in range(9): a=-1.35+2.7*i/8; o=s+A([m*(.012+.080*np.cos(a)),.068*np.sin(a),.040]); l=.075+.035*((i*5)%3)/2; P.append(Part('epi%s%d'%(k,i),lambda p,o=o,l=l,m=m: cone(p,o,o+A([m*.012,0,-l]),.0105,.0015),o-A([.03,.03,.14]),o+.03,.0034,paint('cfe0e6','8fb0c0'),50))
    gx=u_((.03,-.05,1.)); gc,gx=F.grip('R',gx,sk,CHAR[0],cut=.20,r=.0122,L=1.08,hr=.0150,dist=.070); F.open('L',(-.1,-.25,1.),sk,CHAR[0],cut=.20,r=.0112,L=1.08,curl=(.40,.55,.40),spread=.10,thumb=(.55,.5)); P+=F.P; F.P=[]
    dn=gc[2]/gx[2]*.99; P.append(tubeP('cane',[gc-gx*dn,gc-gx*dn*.5,gc,gc+gx*.22],[.007,.013,.0165,.0185],paint(*BONE,extra=lambda c,cl: mix(cl,H('8a7a6a'),sst(.35,.75,np.sin(c.S[:,0]*2*np.pi*2+c.S[:,1]*95))*.75)),12,9,disp=lambda a,t: .0028*np.sin(a*2*np.pi*2+t*95))); kn=gc+gx*.245; P.append(Part('knob',lambda p: su(ell(p,kn,(.030,.030,.030)),cone(p,kn+A([0,-.018,.004]),kn+A([0,-.052,-.006]),.013,.006),.012),kn-.07,kn+.05,.0030,paint(*BRS),420))
    a=J['wrL']+J['hdL']*.088+A([-.002,-.004,.012]); P.append(Part('cup',lambda p: (lambda q: np.maximum(np.maximum(ln(q[:,:2])-np.interp(q[:,2],[0,.014,.056],[.018,.031,.042]),np.abs(q[:,2]-.029)-.029),-np.maximum(ln(q[:,:2])-np.interp(q[:,2],[0,.014,.056],[.012,.026,.037]),.046-q[:,2])))(p-a)*.8,a-A([.06,.06,.01]),a+A([.06,.06,.07]),.0024,paint(*FLE,extra=lambda k,cl: mix(mix(cl,H(ETCH),(np.abs((k.P-a)[:,2]-.042-.004*np.sin(np.arctan2((k.P-a)[:,0],(k.P-a)[:,1])*9))<.0035)*1.),H('6a3a20'),((ln((k.P-a)[:,:2])<.036)&((k.P-a)[:,2]>.040))*1.)),700,dens=1.4)); P.append(Part('sau',lambda p: (lambda q: np.maximum(np.abs(q[:,2]+.002-.11*ln(q[:,:2]))-.0032,ln(q[:,:2])-.062))(p-a),a-.075,a+.075,.0026,paint(*FLE),300)); P.append(tubeP('cph',[a+A([-.038,0,.046]),a+A([-.062,0,.040]),a+A([-.056,0,.018]),a+A([-.032,0,.014])],[.004]*4,paint(*FLE),6,3)); return P
headc_laugh=lambda: headc('laugh')
# ================================================================ the sea bull
def beast():
    """a tusked sea bull wearing the ship it sank. the tusks keep score"""
    st6(0.); P=[]; SK=('74665f','463d48'); B0=A([0,.95,.92]); H0=A([0,-.20,1.34])
    def skin(k,cl):
        sc=seg2(k.P[:,0],k.P[:,2],cr([(.36,1.76),(.33,1.62),(.27,1.46),(.23,1.28),(.25,1.16)],np.linspace(0,1,9)),[.004,.010,.013,.013,.011,.010,.008,.005,.002]); cl0=cl; cl=mix(cl,H('84503f'),sst(.52,.68,fbm(k.P,2.1,3,3))*.40); cl=mix(cl,H('a89488'),sst(.58,.72,fbm(k.P,4.5,3,8))*.5); cl=mix(cl,H('a87a6a'),np.exp(-((k.P[:,1]+.62)/.28)**2)*.35*(k.P[:,2]>.7)); cl=mix(cl,H('c99a8c'),sst(.006,-.003,sc)*(k.P[:,1]<-.15)*.95); return mix(cl,H('c8d6de'),sst(.55,.85,k.N[:,2]+.5*(fbm(k.P,6,3,4)-.5))*sst(-.1,.6,k.P[:,1])*.55)
    fold_=lambda p: .035*np.sin((p[:,1]*1.0-p[:,2]*.55)*17+1.2*np.sin(p[:,0]*3))*np.exp(-((p[:,1]-.28)/.34)**2)
    def body(p):
        m=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],1); d=ell(p,B0,(.86,1.10,.86)); d=su(d,ell(p,(0,2.05,.55),(.60,.95,.50)),.4); d=su(d,ell(p,(0,.25,1.10),(.66,.62,.72)),.35); d=su(d,ell(p,H0,(.42,.46,.40)),.22); d=su(d,ell(m,(.17,-.60,1.13),(.23,.24,.21)),.10); d=su(d,ell(p,(0,-.52,.90),(.20,.22,.13)),.10); d=su(d,ell(p,(0,-.70,1.30),(.13,.13,.09)),.08)
        d=ss(d,ell(m,(.055,-.835,1.315),(.030,.05,.022),rz(.4)),.02); d=su(d,chain(m,[(.04,-.60,1.52),(.20,-.60,1.60),(.38,-.42,1.58)],[.060,.085,.060],.05),.07); d=ss(d,ell(m,(.265,-.60,1.455),(.105,.10,.070)),.04)
        d=su(d,chain(m,[(.62,.35,.62),(.92,.05,.32),(1.02,-.30,.10)],[.30,.20,.13],.12),.18); d=su(d,ell(m,(1.06,-.50,.075),(.25,.34,.085),rz(-.25)),.10); d=ss(d,ell(p,(0,-.62,.985),(.24,.13,.030)),.03)
        return d-fold_(p)*(d<.3)-.018*(fbm(p,3.2,3,2)-.5)
    P.append(Part('body',body,(-1.42,-1.05,-.02),(1.42,3.05,1.98),.0165,paint(*SK,nz_=.12,extra=skin),9000,lambda p: .004*np.sin((p[:,1]*.9-p[:,2]*.6)*46+3*fbm(p,3,2,3)),dens=.62,de=.004,cve=.02))
    for s in(-1,1):
        e=A([s*.262,-.535,1.462]); g=u_((s*.42,-1,-.04)); sc=(s>0)
        def ey(k,e=e,g=g,sc=sc): d=nz(k.P-e); r=np.arccos(np.clip(d@g,-1,1)); cl=mix(np.tile(H('d8cdb4'),(k.n,1)),H('c07a2a') if not sc else H('b8c4c8'),sst(.80,.74,r)); cl=mix(cl,H('5a2c14') if not sc else H('8a98a0'),(np.abs(r-.74)<.07)*1.); cl=mix(cl,H('120c12') if not sc else H('dce4e4'),sst(.36,.30,r)); hl=np.arccos(np.clip(d@u_(g+A([-.35,0,.42])),-1,1))<.15; return dict(c=mix(cl,[1,1,1],hl*1.),e=.12,r=.4)
        P.append(ballP('eye%d'%(s>0),e,.078,ey,600)); P.append(Part('lid%d'%(s>0),lambda p,e=e,s=s: np.maximum(np.abs(ell(p,e,(.090,.090,.090)))-.010,-(p-e)@u_((-s*.42,-.10,1.))+.020),e-.11,e+.11,.0045,paint('6e5c56','443a44',nz_=.05),420)); P.append(Part('lil%d'%(s>0),lambda p,e=e,s=s: np.maximum(np.abs(ell(p,e,(.088,.088,.088)))-.009,(p-e)@u_((0,.20,1.))+.050),e-.11,e+.11,.0045,paint('6e5c56','443a44',nz_=.05),300))
        T=[(s*.20,-.70,1.06),(s*.26,-.86,.82),(s*.36,-1.02,.52),(s*.44,-1.20,.26),(s*.42,-1.42,.10)]; T=T if not sc else T[:4]
        def tc(c,cl):       # a tally: four strokes and a slash
            t=c.S[:,1]; a=c.S[:,0]; u=(t-.24)/.175; g=u%1; on=(u>=0)&(u<3.); k=(a-.5)/.17; tal=np.min([np.abs(g-x) for x in(.14,.31,.48,.65)],0)<.030; sl=np.abs((g-.395)-.38*k)<.034; cl=mix(cl,H(ETCH),(on&(np.abs(k)<1)&(tal|sl))*.9); cl=mix(cl,H('6a5a48'),sst(.16,.05,t)*.7); return mix(cl,H(ETCH),((np.abs(t-.18)<.006)|(np.abs(t-.82)<.006)|(np.abs(t-.86-.012*np.sin(a*2*np.pi*6))<.006))*.8)
        P.append(tubeP('tsk%d'%(s>0),T,[.098,.092,.078,.056,.012] if not sc else [.098,.092,.080,.074],paint(*BONE,extra=tc),16,7,dens=1.4))
        rg=np.random.default_rng(5+s)
        for i in range(11): a=A([s*rg.uniform(.10,.34),-.76+rg.uniform(0,.10),1.05+rg.uniform(0,.17)]); L=rg.uniform(.24,.46); P.append(ropeP('wsk%d%d'%(s>0,i),[a,a+A([s*L*.45,-.10,-.02]),a+A([s*L*.85,-.12,-L*.38]),a+A([s*L*.95,-.10,-L*.85])],.0125,HEMP,6,4,dens=.7)); q=a+A([s*L*.95,-.10,-L*.85]); P.append(Part('wic%d%d'%(s>0,i),lambda p,q=q: cone(p,q,q-A([0,0,.09]),.014,.002),q-A([.03,.03,.11]),q+.03,.005,paint('cfe0e6','8fb0c0'),40,dens=.7))
        for i in range(4): q=A([s*(.90+.09*i),-.80+.03*abs(i-1.5),.055]); P.append(Part('clw%d%d'%(s>0,i),lambda p,q=q: cone(p,q,q+A([0,-.13,-.035]),.030,.005),q-.19,q+.06,.007,paint(*BONE),70))
    # the wreck on its back
    st6(.95); rg=np.random.default_rng(9)
    for r in range(4):
        y=.40+.44*r; Rr=.80+.08*np.sin(r*1.2+.6); zc=.98+.03*r
        for i in range(9):
            a=-1.30+2.6*i/8+rg.uniform(-.05,.05); rad=Rr+.10+.035*(i%2); c=A([np.sin(a)*rad,y+rg.uniform(-.04,.04),zc+np.cos(a)*rad*.98]); T=ry(a)@rz(rg.uniform(-.12,.12))@rx(-.14+rg.uniform(-.05,.05)); hy=.27*rg.uniform(.85,1.15)
            P.append(Part('pk%d_%d'%(r,i),lambda p,c=c,T=T,hy=hy,i=i: (lambda q: box(q+.012*(np.stack([fbm(p,3,2,i),q[:,1]*0+.5,fbm(p,3,2,i+4)],1)-.5),(0,0,0),(.128,hy,.026),.010)+.03*np.maximum(0,np.abs(q[:,1])-hy+.05)*np.sin(q[:,0]*70+i))((p-c)@T),c-.36,c+.36,.0115,paint(*((OAK,OLD,('7a5648','4c3632'))[(i+r)%3]),st=(1,.15,1),seed=i+r*9,extra=lambda k,cl,c=c,T=T,hy=hy: (lambda q: mix(cl,H('241a20'),(np.hypot(np.abs(q[:,0])-.075,np.abs(q[:,1])-hy+.075)<.015)*1.))((k.P-c)@T)),110,dens=.62))
    for r in range(3): y=.62+.44*r; P.append(tubeP('rib%d'%r,[(np.sin(a)*(.98+.02*r),y,.98+.03*r+np.cos(a)*(.98+.02*r)) for a in np.linspace(-1.75,1.75,11)],[.030,.055,.062,.055,.030],paint(*BONE,extra=lambda c,cl: mix(cl,H(ETCH),(np.min([np.abs(np.abs(c.S[:,1]-.5)-z) for z in(.10,.12,.30,.32)],0)<.005)*.85)),10,4))
    m0=A([.10,.95,1.78]); P.append(tubeP('mst',[m0,m0+A([.06,.10,.65]),m0+A([.16,.22,1.30])],[.105,.095,.085],paint(*OAK,st=(1,1,.2)),12,5)); P.append(Part('msp',lambda p: np.max([cone(p,m0+A([.15,.21,1.24]),m0+A([.20,.27,1.62]),.085,.02)+.05*(fbm(p*A([1,1,.12]),16,2,3)-.45)],0),m0+A([.0,.05,1.18]),m0+A([.36,.45,1.70]),.012,paint('b08a68','7a5a46',st=(1,1,.2)),260)); P.append(tubeP('yrd',[m0+A([-.62,-.02,.86]),m0+A([.10,.10,1.02]),m0+A([.80,.22,1.16])],[.045,.055,.045],paint(*OAK),8,4))
    P.append(sailP('ban',[m0+A([-.56,-.02,.82]),m0+A([.74,.21,1.10]),m0+A([-.50,.42,-.02]),m0+A([1.05,.95,.10])],RUST,billow=(.12,.38,.10),n=6,seed=3,ns=30,nt=20,sag=.25,thick=.014,extra=lambda k,cl: mix(cl,H(BONE[0]),(np.abs(k.S[:,1]-.66-.03*np.sin(k.S[:,0]*30))<.016)*1.)))
    st6(0.)
    for i in range(3): P.append(ropeP('net%d'%i,[(-.95+.2*i,.32+.30*i,.55),(-.62+.1*i,.25+.32*i,1.62),(.12,.28+.34*i,1.92),(.72,.30+.33*i,1.60),(.98,.36+.30*i,.60)],.026,HEMP,7,6))
    rg=np.random.default_rng(2)
    for i in range(26): a=rg.uniform(-1.15,1.15); y=rg.uniform(.2,1.7); q=A([np.sin(a)*1.0,y,.98+np.cos(a)*1.0-.03]); l=rg.uniform(.10,.30); q[2]-=.02; P.append(Part('ici%d'%i,lambda p,q=q,l=l: cone(p,q,q-A([0,.01,l]),.024,.002),q-A([.04,.05,l+.02]),q+.04,.008,paint('cfe0e6','8fb0c0'),40,dens=.6)) if abs(a)>.75 else None
    for i in range(16): s=rg.choice([-1,1]); th=rg.uniform(.2,1.2); q=A([s*(.52+.30*rg.random()),rg.uniform(-.05,.35),rg.uniform(.65,1.25)]); g,_s=grad(body,q[None],.01); q=q-nz(g)[0]*body(q[None])[0]; nn=nz(g)[0]; r=rg.uniform(.022,.045); P.append(Part('brn%d'%i,lambda p,q=q,nn=nn,r=r: np.maximum(cone(p,q-nn*.01,q+nn*r*1.1,r,r*.55),-cone(p,q+nn*r*.6,q+nn*r*1.6,r*.30,r*.45)),q-.07,q+.07,.0052,paint('b8b0a2','7a7470'),80,dens=.7))
    return P
if __name__=='__main__':
    import sys; import s6 as S6, mk
    if hasattr(S6,sys.argv[1]) and not sys.argv[1] in globals(): mk.COARSE=3.
    if sys.argv[1].startswith('w_'): import s6w as S6; mk.COARSE=3.
    w=sys.argv[1]; r=int(sys.argv[2]); g=(globals().get(w) or getattr(S6,w))(); bake2('p6_'+w,g,r,ao={'beast':.45}.get(w,.10 if w.startswith('head') else .20 if w in('hero','villain') else .5),floor=0. if w in('hero','villain','beast','props','harb','quayp','w_harb','w_quayp') else None,rays=40)

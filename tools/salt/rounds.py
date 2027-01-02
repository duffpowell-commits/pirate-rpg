"""the round controls and the barter table, from the same timber, bone and brass as the boards: shapes laid over a turned disc as
relief, then lit and brushed by boards.paint.    python3 rounds.py <outdir>     drawn at twice the size they sit on screen"""
import numpy as np, sys, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt
from boards import H,sst,mix,noise,paint,disc,grain,rbox,OAK,BONE,IND,BRS,RUST,NAIL
STEEL=('b9bec4','5f6a78')
def cut(n,draw):
    """a shape drawn four times over on a square of -1..1, back as soft edges and how far in each dot is"""
    k=4; im=Image.new('L',(n*k,n*k)); d=ImageDraw.Draw(im); at=lambda p: [((x+1)/2*n*k,(y+1)/2*n*k) for x,y in p]
    draw(d,at,n*k/2); a=np.asarray(im.resize((n,n),Image.LANCZOS)).astype(float)/255; return a,edt(a>.5)
def turn(p,deg,c=(0,0)): t=np.radians(deg); return [(c[0]+(x-c[0])*np.cos(t)-(y-c[1])*np.sin(t),c[1]+(x-c[0])*np.sin(t)+(y-c[1])*np.cos(t)) for x,y in p]
def lay(hgt,c,a,inn,tone,n,seed,lift=9.,soft=7.):
    """one piece pegged on top: rounded at its edge, with the dark of its own shadow round it"""
    c=c*(1-.55*np.clip(gf(a,n*.016)-a*.2,0,1))[...,None]; col=mix(np.broadcast_to(H(tone[1]),c.shape),H(tone[0]),np.clip(.35+.8*noise(n,n,n/5,n/4,seed),0,1))
    return hgt+a*(lift*np.sqrt(np.clip(1-(1-np.clip(inn/soft,0,1))**2,0,1))+2),mix(c,col,a)
# ---- what each control is, as plain shapes
def sword(d,at,s):
    def p(q,f=255): d.polygon(at(turn(q,42)),fill=f)
    p([(-.075,.36),(-.075,-.70),(0,-.86),(.075,-.70),(.075,.36)])
def hilt(d,at,s):
    d.polygon(at(turn([(-.30,.34),(.30,.34),(.30,.45),(-.30,.45)],42)),fill=255); d.polygon(at(turn([(-.055,.43),(.055,.43),(.055,.76),(-.055,.76)],42)),fill=255)
    (x,y),=at(turn([(0,.80)],42)); d.ellipse([x-s*.10,y-s*.10,x+s*.10,y+s*.10],fill=255)
def shield(d,at,s):
    t=np.linspace(0,1,30); R=[(.58*np.cos(a*np.pi/2)**.75,-.10+.86*np.sin(a*np.pi/2)) for a in t]; d.polygon(at([(-.58,-.56),(0,-.70),(.58,-.56)]+R+[(-x,y) for x,y in R[::-1]]),fill=255)
def boss(d,at,s):
    d.polygon(at([(-.07,-.60),(.07,-.60),(.07,.62),(-.07,.62)]),fill=255); d.polygon(at([(-.50,-.20),(.50,-.20),(.50,-.06),(-.50,-.06)]),fill=255); (x,y),=at([(0,-.13)]); d.ellipse([x-s*.17,y-s*.17,x+s*.17,y+s*.17],fill=255)
def boot(d,at,s): d.polygon(at([(-.06,-.66),(.40,-.66),(.37,-.10),(.44,.14),(.74,.28),(.78,.48),(.76,.56),(-.10,.56),(-.12,.20)]),fill=255)
def gust(d,at,s):
    for y,x0,x1 in((-.44,-.74,-.24),(-.10,-.86,-.26),(.24,-.70,-.28)): d.polygon(at([(x0,y+.03),(x1,y-.06),(x1,y+.10)]),fill=255)
def cuff(d,at,s): d.polygon(at([(-.12,-.72),(.46,-.72),(.44,-.50),(-.10,-.50)]),fill=255)
def spark(d,at,s):
    for cx,cy,R in((-.10,.06,.62),(.50,-.46,.27),(.48,.52,.20)): d.polygon(at([(cx+(R if i%2==0 else R*.30)*np.sin(i*np.pi/4),cy-(R if i%2==0 else R*.30)*np.cos(i*np.pi/4)) for i in range(8)]),fill=255)
def barrel(d,at,s): d.polygon(at(turn([(-.66,-.20),(-.56,-.27),(.50,-.17),(.66,-.22),(.70,-.20),(.70,.20),(.66,.22),(.50,.17),(-.56,.27),(-.66,.20)],-16)),fill=255); (x,y),=at(turn([(-.74,0)],-16)); d.ellipse([x-s*.09,y-s*.09,x+s*.09,y+s*.09],fill=255)
def carriage(d,at,s):
    d.polygon(at([(-.58,.20),(.20,.08),(.36,.46),(-.58,.46)]),fill=255)
    for cx in(-.38,.16): (x,y),=at([(cx,.52)]); d.ellipse([x-s*.17,y-s*.17,x+s*.17,y+s*.17],fill=255)
def hoops(d,at,s):
    for x in(-.36,.06,.58): d.polygon(at(turn([(x-.045,-.27),(x+.045,-.27),(x+.045,.27),(x-.045,.27)],-16)),fill=255)
def hull(d,at,s):
    t=np.linspace(0,1,24); R=[(.40*np.sin(np.pi*(.5*a**.62)),-.94+1.06*a) for a in t]+[(.40,.30),(.34,.74),(.26,.88)]; d.polygon(at(R+[(-x,y) for x,y in R[::-1]]),fill=255)
def deckline(d,at,s):
    t=np.linspace(0,1,24); R=[(.29*np.sin(np.pi*(.5*a**.62)),-.76+.90*a) for a in t]+[(.29,.28),(.24,.68),(.18,.76)]; d.polygon(at(R+[(-x,y) for x,y in R[::-1]]),fill=255)
def yards(d,at,s):
    for y,w in((-.30,.56),(.22,.64)): d.polygon(at([(-w,y+.07),(0,y-.07),(w,y+.07),(w,y+.15),(0,y+.06),(-w,y+.15)]),fill=255)
def masts(d,at,s):
    for y in(-.32,.20): (x,y_),=at([(0,y)]); d.ellipse([x-s*.07,y_-s*.07,x+s*.07,y_+s*.07],fill=255)
def other(fn):
    return lambda d,at,s: fn(d,lambda p: at([(-x,y) for x,y in p]),s)
def sack(d,at,s):
    t=np.linspace(0,np.pi*2,60); d.polygon(at([(.60*np.cos(a)*(1+.10*np.sin(a)),.22+.56*np.sin(a)) for a in t]),fill=255); d.polygon(at([(-.20,-.22),(-.36,-.66),(-.12,-.56),(.04,-.72),(.18,-.55),(.38,-.64),(.20,-.22)]),fill=255)
def tie(d,at,s): d.polygon(at([(-.25,-.34),(.25,-.34),(.27,-.22),(-.27,-.22)]),fill=255)
def token(d,at,s): (x,y),=at([(0,.26)]); d.ellipse([x-s*.27,y-s*.27,x+s*.27,y+s*.27],fill=255)
def spill(d,at,s):
    for px,py in((-.66,.72),(.70,.70),(.50,.84)): (x,y),=at([(px,py)]); d.ellipse([x-s*.16,y-s*.13,x+s*.16,y+s*.13],fill=255)
def wreck(d,at,s): d.polygon(at(turn([(-.74,-.10),(-.56,.34),(.50,.34),(.74,-.18),(.52,-.10),(-.50,-.02)],-34,(0,.1))),fill=255)
def mast(d,at,s): d.polygon(at(turn([(-.045,-.86),(.045,-.86),(.045,0),(-.045,0)],-34,(0,.1))),fill=255)
def rag(d,at,s): d.polygon(at(turn([(.06,-.78),(.50,-.66),(.44,-.40),(.56,-.20),(.06,-.16)],-34,(0,.1))),fill=255)
def waves(d,at,s):
    x=np.linspace(-.92,.92,90); d.polygon(at([(a,.30+.085*np.sin(a*10.5)) for a in x]+[(.70,.80),(-.70,.80)]),fill=255)
def crest(d,at,s):
    x=np.linspace(-.90,.90,90); d.polygon(at([(a,.30+.085*np.sin(a*10.5)) for a in x]+[(a,.38+.085*np.sin(a*10.5)) for a in x[::-1]]),fill=255)
ICONS=dict(crossed=[(other(sword),STEEL),(other(hilt),BRS),(sword,STEEL),(hilt,BRS)],sack=[(spill,BRS),(sack,('a98557','5f4630')),(tie,RUST),(token,('e0bd62','8a6428'))],sinking=[(mast,OAK),(rag,RUST),(wreck,OAK),(waves,('4d7690','27425c')),(crest,BONE)],sword=[(sword,STEEL),(hilt,BRS)],shield=[(shield,OAK),(boss,BRS)],boot=[(gust,BONE),(boot,('7a4a30','3c2420')),(cuff,BONE)],spark=[(spark,('ecc878','9a6a2c'))],cannon=[(carriage,OAK),(barrel,('5d6470','2a2e38')),(hoops,BRS)])
def face(n,tone,press=0,dead=False,seed=5):
    """a turned disc of oak in a hoop of rib, lashed at the quarters like the stick"""
    def f(x,y,r,a):
        g=noise(n,n,10,260,seed); rings=.5+.5*np.sin(r*46+3*noise(n,n,60,60,seed+2)); wood=np.clip(.25+.55*g+.25*rings,0,1); c=mix(np.broadcast_to(H(tone[1]),(n,n,3)),H(tone[0]),wood); hgt=5*g+1.6*rings-9*sst(.55,.82,r)
        T=.070; q=(r-.905)/T; b=noise(n,n,40,40,6); k=np.abs(q)<1; bc=mix(np.broadcast_to(H(BONE[1]),(n,n,3)),H(BONE[0]),np.clip(.4+b*.8,0,1)); hgt=np.where(k,17*np.sqrt(np.clip(1-q**2,0,1)),hgt); c=np.where(k[...,None],bc,c)
        s=np.abs((((a+np.pi/4)/(np.pi/2)+.5)%1)-.5)*(np.pi/2); on=(s<.10)&(np.abs(q)<1.2); z=np.sqrt(np.clip(1-(((s/.04)%1)*2-1)**2,0,1)); hgt=np.where(on,19*np.sqrt(np.clip(1-(q/1.2)**2,0,1))+5*z+3,hgt); c=np.where(on[...,None],mix(np.broadcast_to(H('24304e'),(n,n,3)),H('4b628c'),z),c)
        if press: hgt=hgt*.6; c=c*.62
        if dead: hgt=gf(hgt,1.6)*.6; l=c.mean(-1,keepdims=True); c=(l*.75+c*.25)*.62
        return paint(hgt,c,sst(.995,.965,r),seed)
    return disc(n,f)
def icon(n,parts,seed=3):
    hgt=np.zeros((n,n)); c=np.broadcast_to(H('2a1f22'),(n,n,3)).copy(); al=np.zeros((n,n))
    for i,(fn,tone) in enumerate(parts): a,inn=cut(n,fn); hgt,c=lay(hgt,c,a,inn,tone,n,seed+i); al=np.maximum(al,a)
    rim=np.clip(gf(al,n*.012)*2.6,0,1); return paint(hgt,c,np.maximum(al,rim*.8),seed,amb=.56)
def coin(n=128):
    def f(x,y,r,a):
        hgt=np.where(r>.80,11,4)+2*noise(n,n,20,20,4); s,inn=cut(n,lambda d,at,k: spark(d,lambda p:[((u*.62+.06+1)/2*n*4,(v*.62-.03+1)/2*n*4) for u,v in p],k)); c=mix(np.broadcast_to(H('6f7884'),(n,n,3)),H('d9dde0'),np.clip(.3+.7*noise(n,n,30,30,8),0,1)); return paint(hgt+6*s,mix(c,H('5f6a78'),s*.5),sst(.98,.93,r),4)
    return disc(n,f)
def die(k,n=168):
    """a die sawn from bone, its pips burnt in"""
    y,x=(np.mgrid[0:n,0:n]+.5-n/2)/(n/2); d=rbox(n,n,26,5); b=noise(n,n,40,40,11+k); hgt=13*sst(2,-16,d)+2*b; c=mix(np.broadcast_to(H(BONE[1]),(n,n,3)),H(BONE[0]),np.clip(.45+b*.7,0,1)); o=.46
    for px,py in {1:[(0,0)],2:[(-o,-o),(o,o)],3:[(-o,-o),(0,0),(o,o)],4:[(-o,-o),(o,-o),(-o,o),(o,o)],5:[(-o,-o),(o,-o),(0,0),(-o,o),(o,o)],6:[(-o,-o),(o,-o),(-o,0),(o,0),(-o,o),(o,o)]}[k]: r=np.hypot(x-px,y-py); hgt=hgt-9*sst(.19,.10,r); c=mix(c,H(RUST[1] if k==1 else IND),sst(.19,.15,r)*.95)
    return paint(hgt,c,sst(1.,-1.,d),9)
def pip(n,fn,tone,seed): a,inn=cut(n,fn); h_,c=lay(np.zeros((n,n)),np.broadcast_to(H('2a1f22'),(n,n,3)).copy(),a,inn,tone,n,seed,8,9); return paint(h_,c,np.clip(gf(a,1.2)*1.5,0,1),seed,amb=.56)
def heart(d,at,s):
    t=np.linspace(0,2*np.pi,90); d.polygon(at([(.052*16*np.sin(u)**3,-.052*(13*np.cos(u)-5*np.cos(2*u)-2*np.cos(3*u)-np.cos(4*u))-.06) for u in t]),fill=255)
def stave(d,at,s): d.polygon(at([(-.34,-.84),(.36,-.88),(.32,.86),(-.38,.84)]),fill=255)
if __name__=='__main__':
    o=sys.argv[1]; os.makedirs(o,exist_ok=True); W=('7c5240','452d28')
    P=dict(round=face(336,W),round_lit=face(336,('d89a3c','8a4f1c')),round_down=face(336,W,press=1),round_dead=face(336,('6a6266','3e3a42'),dead=True))
    for k,v in ICONS.items(): P['icon_'+k]=icon(224,v)
    P['helm_ship']=icon(224,[(hull,('7c5240','452d28')),(deckline,('b08a62','6f4f3a')),(yards,RUST),(masts,BONE)])
    P.update(coin=coin(),heart=pip(64,heart,('c4473a','7a221e'),3),stave=pip(64,stave,('a97a52','5d3f2e'),4)); P.update({f'die_{k}':die(k) for k in range(1,7)})
    for k,im in P.items(): im.save(f'{o}/ui_{k}.png'); print(k,im.size)

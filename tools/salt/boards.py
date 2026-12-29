"""the menus, cut from the same timber and bone as the rest: a height map and a colour, lit from the upper left and brushed.
python3 boards.py <outdir>     drawn at twice the size they sit on screen (scripts/salt/board.gd)"""
import numpy as np, sys, os
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, zoom
H=lambda h: np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])**2.2
sst=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
mix=lambda a,b,k: a+(b-a)*np.asarray(k)[...,None]
OAK,OLD,DARK=('8a634c','55392f'),('8f8076','5a4a46'),('38343f','1d1f2c')
BONE=('e6dac2','a4957f'); IND='34466c'; NAIL='1c181e'; BRS=('b0935a','5e5236'); RUST=('a8452e','6c2822')
def noise(h,w,sy,sx,seed,oc=4):
    r=np.random.default_rng(seed); o=np.zeros((h,w)); a=1.; t=0
    for i in range(oc):
        gy,gx=max(2,int(h/sy*2**i)+2),max(2,int(w/sx*2**i)+2); g=r.random((gy+2,gx+2)); y=np.linspace(0,gy-1,h); x=np.linspace(0,gx-1,w); z=zoom(g,((h+8)/(gy+2),(w+8)/(gx+2)),order=3)[:h,:w]; z=np.pad(z,((0,h-z.shape[0]),(0,w-z.shape[1])),mode='edge'); o+=a*z; t+=a; a*=.55
    o/=t; return np.clip((o-o.mean())/(o.std()*4.4)+.5,0,1)
def paint(h,col,a=None,seed=1,amb=.46,steps=5,relief=1.):
    """light a height map the way the models are lit: warm where it faces the sun, cool where it doesn't, in brushed steps"""
    hh,w=h.shape; gy,gx=np.gradient(gf(h,.8)*relief); n=np.stack([-gx,-gy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); L=np.array([-.46,-.62,.64]); d=np.clip(n@(L/np.linalg.norm(L)),0,1)
    ao=np.clip(1-.055*np.clip(gf(h,7)-h,0,12)-.030*np.clip(gf(h,18)-h,0,16),.30,1); s=d*ao; j=noise(hh,w,14,60,seed+7,3)-.5; q=s*steps+j*1.1; f=np.floor(q); s=.45*s+.55*np.clip((f+sst(.30,.70,q-f))/steps,0,1.05)
    warm,cool=np.array([1.16,1.03,.88]),np.array([.62,.72,1.0]); c=col*(cool*amb*ao[...,None]+warm*(1.32*s)[...,None]); c=np.clip(c,0,1)**(1/2.2); c=(np.clip(c,0,1)*255).astype(np.uint8)
    return Image.fromarray(np.dstack([c,(np.clip(a if a is not None else np.ones_like(h),0,1)*255).astype(np.uint8)]))
def grain(h,w,seed,n=1,jag=0.,nail=True,m=0):
    """n planks one over the other: height, how light, and where the seams are"""
    y,x=np.mgrid[0:h,0:w].astype(float); u=(y-m)/(h-2*m)*n; u=np.clip(u,0,n-1e-6); i=np.floor(u); v=u-i; pw=(h-2*m)/n; e=np.minimum(v,1-v)*pw+jag*(noise(h,w,30,40,seed+3)-.5)
    g=np.zeros((h,w)); t=np.zeros((h,w)); rg=np.random.default_rng(seed)
    for k in range(n): z=noise(h,w,9,260,seed+11*k); z2=noise(h,w,4,150,seed+11*k+5,3); q=(i==k); g[q]=(.65*z+.35*z2)[q]; t[q]=rg.uniform(-.13,.13)
    H_=9*g+5.*sst(0,7,e)-7*sst(.80,.93,noise(h,w,7,190,seed+40))        # grain, eased edges, a few long checks
    return H_,np.clip(g*1.15-.06+t,0,1),e
def nails(h_,c,P,r=6.):
    y,x=np.mgrid[0:h_.shape[0],0:h_.shape[1]]
    for px,py in P: d=np.hypot(x-px,y-py); h_=h_+3.2*np.sqrt(np.clip(1-(d/r)**2,0,1))-2.5*np.exp(-((d-r*1.2)/2.2)**2); c=mix(c,H(NAIL),sst(r+1,r-1,d)*.92); c=mix(c,H('6a4438'),np.exp(-(np.hypot((x-px)/2.,(y-py-9)/11.))**2)*.30)
    return h_,c
def rbox(h,w,r,pad=0): y,x=np.mgrid[0:h,0:w]+.5; q=np.stack([np.abs(x-w/2)-(w/2-pad-r),np.abs(y-h/2)-(h/2-pad-r)]); return np.hypot(*np.maximum(q,0))+np.minimum(q.max(0),0)-r
def board(w=1024,h=640):
    """a panel: tarred boards in a frame of whale rib, lashed at the corners"""
    H_,t,e=grain(h,w,5,5,2.,m=26); c=mix(np.broadcast_to(H(DARK[1]),(h,w,3)),H(DARK[0]),t*.85); c=mix(c,H('12131c'),sst(5,1,e)); H_=H_*.55; d=rbox(h,w,40,3)+3.2*(noise(h,w,60,60,9)-.5); y,x=np.mgrid[0:h,0:w].astype(float)
    in_=-d; T=19.; k=(in_<T); prof=15*np.sqrt(np.clip(1-((in_-T/2)/(T/2))**2,0,1)); b=noise(h,w,30,30,21); bc=mix(np.broadcast_to(H(BONE[1]),(h,w,3)),H(BONE[0]),np.clip(.35+b*.95,0,1)); bc=mix(bc,H('5a4a44'),sst(.80,.92,noise(h,w,16,16,33))*.6)
    for r in(6.3,8.3): bc=mix(bc,H(IND),(np.abs(in_-r-1.5)<.75)*sst(.30,.45,noise(h,w,90,90,40))*.75)
    H_=np.where(k,prof+8+2*b,H_-7*sst(16,0,in_-T)); c=np.where(k[...,None],bc,c)
    cx,cy=np.minimum(x,w-1-x),np.minimum(y,h-1-y)                       # lashings, one each side of a corner
    for q,al in((cx,cy),(cy,cx)):
        u=(q-74)/15.; on=(np.abs(u)<1)&(al<30); rp=((q-59)/7.5)%1; z=np.sqrt(np.clip(1-(rp*2-1)**2,0,1)); w_=np.sqrt(np.clip(1-((al-12.5)/16.)**2,0,1)); H_=np.where(on&(w_>0),12+16*w_+5*z,H_); c=np.where((on&(w_>.02))[...,None],mix(np.broadcast_to(H('24304e'),(h,w,3)),H('4b628c'),z*.9),c)
    return paint(H_,c,sst(1.,-.6,d),3)
def plank(seed,tone,w=640,h=160,press=0,dead=False):
    """a button: one worn plank with a peg at each end"""
    H_,t,e=grain(h,w,seed,1); d=rbox(h,w,17,3)+3.4*(noise(h,w,34,40,seed+2)-.5); c=mix(np.broadcast_to(H(tone[1]),(h,w,3)),H(tone[0]),np.clip(t*1.05,0,1)); c=mix(c,H('2a1f22'),sst(-13,-1,d)*.45); c=mix(c,H(BONE[0]),sst(2.6,1.0,np.abs(d+13)+3*(noise(h,w,12,30,seed+8)-.5))*(.0 if dead else .42))
    H_=gf(H_,2.2)*.5 if dead else H_*.8; c=gf(c,(1.5,6,0)) if dead else c
    H_=H_+17*sst(1,-15,d)-3*sst(3,1,np.abs(d+13)); H_,c=nails(H_,c,[(25,h/2),(w-25,h/2)],6.)
    if press: H_=H_*.6-10*sst(0,-26,d); c=c*.62
    return paint(H_,c,sst(1.,-.8,d),seed)
def disc(n,f):  y,x=(np.mgrid[0:n,0:n]+.5-n/2)/(n/2); return f(x,y,np.hypot(x,y),np.arctan2(y,x))
def star(r,a,R,k): st=R*(.36+.64*np.abs(np.cos(a*k/2))**9); return r<st,np.sin(a*k)>0
def compass(n=160):
    """a bone card in a turned oak box"""
    def f(x,y,r,a):
        b=noise(n,n,30,30,3); hgt=np.where(r>.76,16*np.sqrt(np.clip(1-((r-.87)/.115)**2,0,1))+4,2+1.5*b)-6*np.exp(-((r-.75)/.03)**2); c=np.where((r>.76)[...,None],mix(np.broadcast_to(H(OAK[1]),(n,n,3)),H(OAK[0]),noise(n,n,30,30,5)),mix(np.broadcast_to(H(BONE[1]),(n,n,3)),H(BONE[0]),.55+b*.5))
        for R,k,rot in((.46,4,np.pi/4),(.68,4,0)): on,h_=star(r,a+rot,R,k); hgt=hgt+np.where(on,3*(1-r/R),0); c=np.where(on[...,None],np.where(h_[...,None],H(RUST[0] if R>.5 else '8a7a6a'),H('26324e')),c)
        c=mix(c,H(IND),(np.abs(r-.71)<.012)*.9); hgt=hgt+6*np.sqrt(np.clip(1-(r/.09)**2,0,1)); c=mix(c,H(BRS[0]),(r<.09)*1.); return paint(hgt,c,sst(.995,.965,r),4)
    return disc(n,f)
def ring(n=512):
    """the walking stick's edge: a hoop of rib, lashed at the quarters"""
    def f(x,y,r,a):
        px=n/2; T=.060; q=(r-.915)/T; b=noise(n,n,40,40,6); hgt=14*np.sqrt(np.clip(1-q**2,0,1)); c=mix(np.broadcast_to(H(BONE[1]),(n,n,3)),H(BONE[0]),np.clip(.4+b*.8,0,1)); al=sst(1.04,.94,np.abs(q))
        s=np.abs(((a/(np.pi/2)+.5)%1)-.5)*(np.pi/2); on=(s<.085)&(np.abs(q)<1.28); z=np.sqrt(np.clip(1-(((s/.034)%1)*2-1)**2,0,1)); hgt=np.where(on,16*np.sqrt(np.clip(1-(q/1.28)**2,0,1))+5*z+4,hgt); c=np.where(on[...,None],mix(np.broadcast_to(H('24304e'),(n,n,3)),H('4b628c'),z),c); al=np.maximum(al,on*sst(1.28,1.2,np.abs(q)))
        in_=sst(.89,.87,r); wash=.62*in_; o=np.asarray(paint(hgt,c,al,7)).astype(float); k=o[...,3:]/255; dk=np.array([27,29,44.]); A_=k[...,0]+wash*(1-k[...,0]); rgb=(o[...,:3]*k+dk*(wash*(1-k[...,0]))[...,None])/np.maximum(A_,1e-3)[...,None]; return Image.fromarray(np.dstack([rgb,A_*255]).clip(0,255).astype(np.uint8))
    return disc(n,f)
def knob(n=160,tone=BONE,mark=True):
    def f(x,y,r,a):
        b=noise(n,n,40,30,12); hgt=26*np.sqrt(np.clip(1-(r/.98)**2,0,1))+3*b; c=mix(np.broadcast_to(H(tone[1]),(n,n,3)),H(tone[0]),np.clip(.45+b*.7,0,1))
        if mark: on,h_=star(r,a,.52,4); c=np.where(on[...,None],np.where(h_[...,None],H(IND),H('26324e')),c); c=mix(c,H(IND),(np.abs(r-.62)<.022)*.85)
        return paint(hgt,c,sst(.99,.95,r),12)
    return disc(n,f)
def chart(w=1280,h=212):
    """sailcloth with the three waters washed on. the places themselves are drawn over it by the game"""
    y,x=np.mgrid[0:h,0:w].astype(float); d=rbox(h,w,6,5)+8*(noise(h,w,26,26,3)-.5); n=noise(h,w,150,190,19,5); wv=.8*np.sin(x*1.6)+.8*np.sin(y*1.6); c=mix(np.broadcast_to(H('c3ab82'),(h,w,3)),H('ead9b4'),noise(h,w,120,200,8)); n=n-.17+.10*np.abs(y/h-.5); sea=sst(.505,.495,n); c=mix(c,H('a9bcbd'),sea*.60); c=mix(c,H('8b9ea6'),sea*sst(.03,.0,np.abs(n-.44))*.35); c=mix(c,H(IND),sst(.010,.004,np.abs(n-.50))*.75)
    for k in range(1,3): c=mix(c,H(RUST[0]),(np.abs(x-w*k/3-5*np.sin(y/19))<1.3)*((y/13)%1<.6)*.75)
    g=(np.minimum(x%80,80-x%80)<.9)|(np.minimum((y-26)%53,53-(y-26)%53)<.9); c=mix(c,H(IND),g*.20)
    for cx,cy,R in((w-112,h/2,66.),):
        dx,dy=x-cx,y-cy; r=np.hypot(dx,dy); a=np.arctan2(dy,dx)
        for i in range(16): t=i*np.pi/8; c=mix(c,H(IND),(np.abs(dx*np.sin(t)-dy*np.cos(t))<.8)*(r>R*1.1)*(r<560)*.20)
        for rr,rot in((R*.62,np.pi/4),(R*.95,0)): on,h_=star(r,a+rot,rr,4); c=np.where(on[...,None],np.where(h_[...,None],H(RUST[0]),H(IND)),c)
        c=mix(c,H(IND),(np.abs(r-R)<1.4)*.9)
    e=-d; c=mix(c,H(IND),((np.abs(e-13)<1.2)|(np.abs(e-18)<.7))*.8); c=mix(c,H('7a5c40'),sst(20,0,e)*.40); c=mix(c,H('8d7150'),sst(.72,.86,noise(h,w,60,80,31))*.35); f=np.minimum.reduce([np.abs(x-w*q) for q in(.25,.5,.75)]); return paint(3*noise(h,w,40,60,6)+wv*.5+4*sst(0,8,e)-2.6*np.exp(-(f/2.5)**2),c,sst(.5,-1.,d),5,amb=.62)
def sea(w=1240,h=514):
    """the whole lattice, a low island drawn under each name where the game writes it (spine.gd _chart: 930 by 385)"""
    import json; k=w/930; I=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/pirate.json')))['voyage']['islands']
    y,x=np.mgrid[0:h,0:w].astype(float); d=rbox(h,w,8,6)+9*(noise(h,w,30,30,3)-.5); wv=.8*np.sin(x*1.6)+.8*np.sin(y*1.6); n=noise(h,w,44,60,19,5)-.5; f=np.full((h,w),9.)
    for i in I: cx,cy=(float(i[2])*790+30)*k,(float(i[3])*360-20)*k; f=np.minimum(f,np.hypot((x-cx)/(68*k),(y-cy)/(18*k)))
    f=f+n*.9; c=mix(np.broadcast_to(H('8fa7b0'),(h,w,3)),H('b9cbc8'),noise(h,w,160,260,8)); c=mix(c,H('cfd6c8'),sst(1.55,1.15,f)*.55); c=mix(c,H('ecdcb6'),sst(1.03,.99,f)); c=mix(c,H(IND),sst(.05,.02,np.abs(f-1.01))*.75); c=mix(c,H(IND),(np.abs(((f-1.01)/.13)%1-.5)<.07)*(f>1.06)*(f<1.42)*.30)
    for q in(1,2): c=mix(c,H(RUST[0]),(np.abs(x-w*(.02+.36*q)-14*np.sin(y/60+q))<1.5)*((y/16)%1<.6)*(f>1.05)*.65)
    g=(np.minimum(x%103,103-x%103)<.9)|(np.minimum((y-51)%103,103-(y-51)%103)<.9); c=mix(c,H(IND),g*.20)
    cx,cy,R=w-118,h-112,74.; dx,dy=x-cx,y-cy; r=np.hypot(dx,dy); a=np.arctan2(dy,dx)
    for i in range(16): t=i*np.pi/8; c=mix(c,H(IND),(np.abs(dx*np.sin(t)-dy*np.cos(t))<.8)*(r>R*1.1)*.16)
    for rr,rot in((R*.62,np.pi/4),(R*.95,0)): on,h_=star(r,a+rot,rr,4); c=np.where(on[...,None],np.where(h_[...,None],H(RUST[0]),H(IND)),c)
    c=mix(c,H(IND),(np.abs(r-R)<1.4)*.9); e=-d; c=mix(c,H(IND),((np.abs(e-15)<1.3)|(np.abs(e-21)<.8))*.8); c=mix(c,H('7a5c40'),sst(24,0,e)*.40); c=mix(c,H('8d7150'),sst(.74,.88,noise(h,w,70,90,31))*.30); fd=np.minimum(np.minimum.reduce([np.abs(x-w*q) for q in(.25,.5,.75)]),np.abs(y-h/2))
    return paint(3*noise(h,w,40,60,6)+wv*.5+4*sst(0,8,e)+4*sst(1.05,.8,f)-2.4*np.exp(-(fd/2.5)**2),c,sst(.5,-1.,d),5,amb=.62)
if __name__=='__main__':
    o=sys.argv[1]; os.makedirs(o,exist_ok=True)
    P=dict(board=board(),plank=plank(21,('6c483a','3d2825')),plank_over=plank(21,('80594a','4c332c')),plank_down=plank(21,('6c483a','3d2825'),press=1),plank_dead=plank(24,('5c5658','3a373e'),dead=True),compass=compass(),ring=ring(),knob=knob(),grab=knob(48,mark=False),chart=chart(),sea=sea())
    for k,im in P.items(): im.save(f'{o}/ui_{k}.png'); print(k,im.size)

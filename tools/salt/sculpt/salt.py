"""Salt & Articles style test: shared pieces for five looks. Built on the crew's sculpt kit (core, anat, kit2, kit3, room3, mk)."""
from mk import *
import kit2, json, subprocess, sys, os
STY=kit2.STY
def style(mode,dark='141b2e',sh='141b2e',top=.10): STY.update(mode=mode,dark=dark); SH['sh']=H(sh); SH['top']=top
# ---------------------------------------------------------------- figures
def bx_(J,z): L=np.linalg.norm(J['neck']-J['pel']); return (J['neck'][0]-J['pel'][0])/L*z
def coat(F,J,bod,col,trim=None,o=.022,th=.0055,op=(.062,.050),collar=None,tris=2600,lining=None,top=.0,bot=.010,lapel=None):
    """coat body: a shell over the torso, open at the front. op=(half gap at the waist, extra at the chest)"""
    pl,n=J['pel'],J['neck']; fr=lambda z: op[0]+op[1]*sst(.12,.36,z)
    def cb(p): k=p-pl; d=np.maximum(np.abs(bod(p)-o)-th,np.maximum(-(k[:,2]+bot),(p-n)[:,2]+.004-top)); return np.maximum(d,np.where(k[:,1]<0,(fr(k[:,2])-np.abs(bod.x(k)))*.8,-1))
    def ex(c,cl):
        k=c.P-pl; e=np.where(k[:,1]<0,np.abs(bod.x(k))-fr(k[:,2]),1)
        if lapel: cl=mix(cl,H(lapel),sst(.056,.052,e-.05*sst(.10,.34,k[:,2])+.03)*(k[:,2]>.05))
        return mix(cl,H(trim),sst(.0075,.0055,np.abs(e-.012))*.95) if trim else cl
    F.add('coat',cb,pl-A([.30,.28,.03+bot]),n+A([.30,.26,.05+top]),.0044,paint(*col,.95,extra=ex,ao=.9),tris)
def tails(J,col,L=.50,op=.62,prof=((0,.128),(.18,.158),(.55,.232),(1,.300)),trim=None,tw=.035,lin=None,z=.030,n=7,amp=.030,seed=4,sway=(.06,.05),back=.10,extra=None,name='tails',lift=None,sharp=.8,sq=1.12,ns=84,nt=20,thick=.006,a1=None):
    wst=J['pel']+A([bx_(J,.03),0,z])
    def ex(c,cl):
        s,t=c.S[:,0],c.S[:,1]
        if extra is not None: cl=extra(c,cl)
        if trim: d=np.minimum(np.abs(t-(1-tw)),np.minimum(np.abs(s-.018),np.abs(s-.982))*1.6); cl=mix(cl,H(trim),sst(.012,.009,d))
        return mix(cl,H(lin),(c.S[:,2]<0)*1.) if lin else cl
    return skirtP(name,wst,op,(2*np.pi-op if a1 is None else a1),list(prof),lambda a: L+back*(1-np.cos(a))/2,cloth(*col,seed=seed,extra=ex),n=n,amp=amp,seed=seed,sway=sway,ns=ns,nt=nt,lift=lift,sharp=sharp,sq=sq,thick=thick)
def arm_(J,k,col,rs=(.050,.047,.044,.040),wr=((.42,5,.0065,.085),),top=(.030,0,.0),seed=5,upto=.72,extra=None,seg=22,nt=36,full=0.):
    sh,el,w=J['sh'+k],J['el'+k],J['wr'+k]; m=-1 if k=='R' else 1; u=u_(el-sh); u2=u_(w-el); L2=np.linalg.norm(w-el); L1=np.linalg.norm(el-sh)
    return armP('slv'+k,[sh-A([m*top[0],top[1],top[2]]),sh+u*.020,sh+u*L1*.5,el-u*.03,el+u2*.03,el+u2*L2*upto],[rs[0]*.80,rs[0],rs[1]+full,rs[2],rs[2],rs[3]],cloth(*col,seed=seed,extra=extra),wr=wr,seg=seg,nt=nt,seed=seed,up=(0,-1,0))
def cuff_(J,k,col,r=.050,h=.070,flare=.026,at_=.70,trim=None,btn=None,seg=28,th=.007):
    el,w=J['el'+k],J['wr'+k]; u=u_(w-el); return ringP('cuf'+k,el+(w-el)*at_,-u,r,h,th,cloth(*col,seed=3,extra=(lambda c,cl: mix(cl,H(trim),(np.abs(np.abs(c.S[:,1]-.5)-.40)<.045)*.95)) if trim else None),flare=flare,seg=seg)
def legs_(J,col,rs=(.074,.079,.070,.060,.046),wr=((.62,5,.010,.055),(.90,3,.008,.05),(.12,2,.006,.06)),upto=.5,extra=None):
    P=[]
    for k,sd in(('R',1),('L',2)): h,kn,an=J['hip'+k],J['kn'+k],J['an'+k]; P.append(armP('leg'+k,[h+A([0,0,.03]),h+(kn-h)*.5,kn+(h-kn)*.10,kn+(an-kn)*.22,kn+(an-kn)*upto],rs,cloth(*col,seed=sd,ao=.9,extra=extra),wr=wr,seg=22,nt=36,seed=sd,up=(0,-1,0)))
    return P
def sash(J,bod,col,z=.04,w=.045,o=.034,stripes=None,ends=None,seed=2,n=5):
    """wrapped cloth belt with hanging ends"""
    F=Fig(J); F.bod=bod; pl=J['pel']; ex=(lambda c,cl: mix(cl,H(stripes),(np.sin((c.P-pl)[:,2]*260+(c.P[:,0])*18)>.45)*.95)) if stripes else None
    F.belt('sash',z,.05,w,paint(*col,.95,extra=ex),o+.006,.010,bod,900); P=F.P
    if ends:
        x,L,s=ends; q=F.front(x,z,o=o+.02); ex2=(lambda c,cl: mix(cl,H(stripes),(np.sin(c.S[:,1]*40)>.45)*.95)) if stripes else None
        for i,(dx,l,sw) in enumerate(((-.012,L,-.05*s),(.020,L*.78,.06*s))): P.append(leafP('send%d'%i,[q+A([dx,0,.0]),q+A([dx+sw*.3,-.030,-l*.35]),q+A([dx+sw,-.040,-l])],.030,cloth(*col,seed=i,extra=ex2),nt=14,ns=6,cup=-.25,prof=((0,.55),(.3,.9),(1,1.15)),thick=.004,dens=1.))
        P.append(Part('sknot',lambda p: ell(p,q+A([0,-.012,0]),(.030,.022,.028)),q-A([.05,.05,.05]),q+A([.05,.05,.05]),.003,paint(*col),160))
    return P
def hoop(f,sg,z=-.42,r=.085,th=.014,col=None,x=.90,y=.06,n=1):
    return [tubeP('hoop%d%d'%(sg>0,i),[f.w((sg*(x+.015*i),y+r*np.sin(a)*.9,z-.10*i-r*np.cos(a)*-1)) for a in np.linspace(.25,2*np.pi-.25,11)],[th*f.S]*11,col,6,3) for i in range(n)]
def tricorn(f,col,trim=None,R=1.62,up=.62,c=(0,.10,.72),tilt=(0,0),crown=(.93,1.0,.62),name='hat',phase=np.pi/3,wob=.05,k3=1.,plume=None,band=None,seed=0,dent=.0):
    """three-cornered hat in head units"""
    T=f.R@rx(tilt[0])@ry(tilt[1]); O=f.w(c); S=f.S
    def fb(s,t): a=2*np.pi*s; lobe=.5+.5*np.cos(3*(a-phase)); r=(.92+(R-.92)*t)*(1-.17*(1-lobe)*t*k3); z=up*t**1.5*(1-lobe)**.8*1.05+.10*t*t*lobe+wob*np.sin(a*5+seed)*t*t; r=r-.42*up*t**2*(1-lobe)**1.2; return O+(np.stack([r*np.sin(a)*crown[0],-r*np.cos(a)*crown[1],z],1)*S)@T.T
    ex=lambda cc,cl: mix(cl,H(trim),sst(.86,.88,cc.S[:,1])) if trim else cl
    b=SP(name+'b',fb,64,8,cloth(*col,seed=seed,extra=ex),thick=.045*S,closed=False); q,N=b.PN(A([.1]),A([.3]),1.); b.flip=-1 if (N[0]@T[:,2])<0 else 1; P=[b]
    def cf(p): q=((p-O)@T)/S; d=ell(q,(0,0,.02),(crown[0]*.98,crown[1]*.98,crown[2]*1.25)); d=np.maximum(d,-(q[:,2]+.10)); d=su(d,ell(q,(0,.1,crown[2]*.75),(crown[0]*.72,crown[1]*.75,crown[2]*.50)),.12); return (ss(d,ell(q,(0,-.1,crown[2]*1.42),(.16,.7,.22)),.12) if dent else d)*S*.85
    P.append(Part(name+'c',cf,O-1.5*S,O+1.5*S,.0036,paint(*col,.95,seed=seed,extra=(lambda c,cl: mix(cl,H(band),sst(.24,.22,((c.P-O)@T/S)[:,2])) ) if band else None),1100)); return P,(lambda v: O+T@(A(v,float)*S))
def feather(name,pts,w,cols,n=26,seed=0,cup=.35):
    """big soft plume: a spine with barbs that curl"""
    rg=np.random.default_rng(seed); C=CubicSpline(np.linspace(0,1,len(pts)),A(pts,float),bc_type='natural'); P=[tubeP(name+'q',pts,[w*.10,w*.08,w*.04],paint(cols[0]),6,5)]
    for i in range(n):
        t=.10+.88*i/n; c=C(t); T=u_(C.derivative()(t)); sd=u_(np.cross(T,[0,-1,.15])); L=w*(np.sin(np.pi*min(1,t*.85+.12))**.6)*rg.uniform(.85,1.12)
        for m in(-1,1): d=u_(T*.75+sd*m); P.append(leafP('%s%d%s'%(name,i,'ab'[m>0]),[c,c+d*L*.55+T*L*.10,c+d*L+T*L*.35-A([0,0,L*cup])],w*.20,paint(cols[1] if i%5 else cols[2]) if False else cloth(cols[1] if i%4 else cols[2],None,i,weave=0),nt=3,ns=2,cup=.3,prof=((0,.6),(.4,1),(1,.12)),thick=.0024,dens=.6))
    return P
def blade(name,gc,gx,face,out,col,th=.0055,res=.0028,tris=700):
    fn,R=blade_(gc,gx,face,out,th); W=[gc+R@A([x,y,z]) for x in(min(o[0] for o in out),max(o[0] for o in out)) for y in(-.02,.02) for z in(min(o[1] for o in out),max(o[1] for o in out))]; lo,hi=bbox(.015,*W); return Part(name,fn,lo,hi,res,col,tris,dens=1.2),R
def hairbunch(f,specs,base,root,tip,prefix='hr',hi=.4,ridge=.16,streak=None,seed=0,flat=.40,sub=5,seg=8):
    P=[]
    for i,(pts,w) in enumerate(specs):
        W=[f.w(p) for p in pts]; m=A(pts[len(pts)//2],float); n=nz(m-A([0,.12,.2])); P.append(lock('%s%d'%(prefix,i),W,w*f.S,lockcol(base,root,tip,seed+i,hi,streak(i) if streak else None),flat,up=tuple(f.R@n),seg=seg,sub=sub,ridge=ridge))
    return P
def cap(f,col,col2,lim=lambda q: q[:,2]+.30-1.05*np.clip(-q[:,1]-.05,0,1),r=(.985,1.065,1.0),tris=1100): return Part('cap',lambda p: (lambda q: np.maximum(ell(q,(0,.14,.31),r),-np.minimum(lim(q),9))*f.S*.9)(f.q(p)),f.c-f.S*1.5,f.c+f.S*1.6,.0030,hairp(col,col2,gloss=.9,hi=.1),tris,dens=.8)
def shell(az,th,o=0.,r=(.93,1.01,.94),crown=(0,.12,.30),fall=1.5):
    a=np.radians(az); t=np.radians(min(th,92)); x=np.sin(a)*np.sin(t); y=-np.cos(a)*np.sin(t); ex=max(th-92,0)/60*fall; k=1+o; return A([crown[0]+x*r[0]*k,crown[1]+y*r[1]*k,crown[2]+np.cos(t)*r[2]*k-ex])
def ropeP(name,pts,r,col=('a88a5e','6f5636'),seg=8,sub=6,tw=170.,dens=.9):
    P_=A(pts,float); L=ln(np.diff(P_,axis=0)).sum(); k=L/r*.9
    c=lambda c_: (lambda s: dict(c=mix(H(col[1]),H(col[0]),sst(-.5,.3,s))*(.75+.25*c_.ao)[:,None],r=.95))(np.sin(c_.S[:,0]*2*np.pi*3-c_.S[:,1]*k*1.6)); return tubeP(name,pts,[r]*3,c,seg,sub,dens=dens,disp=lambda a,t: .25*r*np.sin(a*2*np.pi*3-t*k*1.6))
def coil(name,c,R,r,n=4,col=('a88a5e','6f5636')): c=A(c,float); return ropeP(name,[c+A([np.cos(a)*(R-.004*i+.01*np.sin(i)),np.sin(a)*(R-.004*i),r+(i/16)*r*1.7]) for i,a in enumerate(np.linspace(0,2*np.pi*n,16*n+1))],r,col,6,2)
# ---------------------------------------------------------------- ship and shore
def sheetP(name,f,ns,nt,col,up=(0,0,1),disp=None,dens=1.,thick=0.):
    p=SP(name,f,ns,nt,col,thick=thick,closed=False,disp=disp,dens=dens); q,N=p.PN(A([.5]),A([.5]),1.); p.flip=-1 if N[0]@A(up,float)<0 else 1; return p
def planks(name,x0,x1,y0,y1,w,tones,z=0.,seed=0,cam=.0,ns=30,nt=40,gap=.05,nail='2c2622',wear=None,ax='y',dens=1.,extra=None,relief=.004,hw=None):
    """deck or wharf boards. tones: list of board colours"""
    T=[H(t) for t in tones]; rg=np.random.default_rng(seed); K=int((x1-x0 if ax=='y' else y1-y0)/w)+2; tn=rg.integers(0,len(T),K*9); of=rg.uniform(0,1,K); BL=1.9
    def uvw(P): u=((P[:,0]-x0) if ax=='y' else (P[:,1]-y0))/w; v=P[:,1] if ax=='y' else P[:,0]; i=np.clip(np.floor(u),0,K-1).astype(int); j=np.floor((v+of[i]*BL)/BL).astype(int); return u%1,v,i,j,((v+of[i]*BL)/BL)%1
    def cl(c,col):
        u,v,i,j,fv=uvw(c.P); k=A(T)[tn[(i*7+j*3)%len(tn)]]; col=col*k/np.maximum(H('808080'),.01); ed=np.minimum(np.minimum(u,1-u),np.minimum(fv,1-fv)*BL/w); col=col*(1-.72*sst(gap,gap*.35,ed))[:,None]; hl=sst(gap*1.2,gap*1.7,ed)*sst(gap*3.2,gap*2.2,ed); col=mix(col,np.minimum(col*1.25+.02,1),hl*.45)
        for a in(.25,.75): col=mix(col,H(nail),sst(.055,.040,np.sqrt((u-a)**2+(np.minimum(fv,1-fv)*BL/w-.18)**2)))
        if wear is not None: col=wear(c,col)
        return col if extra is None else extra(c,col)
    def dp(s,t): P=ff(s,t); u,v,i,j,fv=uvw(P); ed=np.minimum(np.minimum(u,1-u),np.minimum(fv,1-fv)*BL/w); return -relief*sst(gap*1.6,gap*.3,ed)
    def ff(s,t):
        x=x0+(x1-x0)*s; y=y0+(y1-y0)*t; x=x if hw is None else (s-.5)*2*hw(y); return np.stack([x,y,z-cam*(x/(x1-x0)*2)**2],1)
    st=(1,.10,1) if ax=='y' else (.10,1,1); return sheetP(name,ff,ns,nt,paint('808080','6c6c6c',.95,extra=cl,st=st,seed=seed,nz_=.12),disp=dp,dens=dens)
def sailP(name,cs,col,billow=(0,-.35,0),stripes=None,n=9,seed=0,ns=26,nt=22,patch=None,thick=.012,sag=.10,pw=(1.,1.),dens=1.,extra=None):
    """cs: four corners (top left, top right, bottom left, bottom right)"""
    a,b,c,d=[A(x,float) for x in cs]; B=A(billow,float)
    def f(s,t): P=(a[None]*(1-s)[:,None]+b*s[:,None])*(1-t)[:,None]+(c*(1-s)[:,None]+d*s[:,None])*t[:,None]; w=np.sin(np.pi*np.clip(s,0,1))**pw[0]*np.sin(np.pi*np.clip(t*.92+.04,0,1))**pw[1]; up=u_(a-c); return P+B*w[:,None]+up*(sag*np.sin(np.pi*s)*t**3)[:,None]+B*(.045*np.sin(s*np.pi*n*1.0+seed)*np.sin(np.pi*t))[:,None]
    def ex(k,cl):
        s,t=k.S[:,0],k.S[:,1]
        if stripes: cl=mix(cl,H(stripes),sst(-.06,.06,np.sin(s*np.pi*n))*.97)
        sm=np.minimum(np.abs((s*n)%1-.0),np.abs((s*n)%1-1.)); cl=cl*(1-.18*sst(.04,.02,sm))[:,None]; cl=cl*(1-.14*sst(.008,.004,np.abs(t-.30))-.14*sst(.008,.004,np.abs(t-.66)))[:,None]
        if patch: 
            for (x,y,w,h,cc) in patch: d_=np.maximum(np.abs(s-x)/w,np.abs(t-y)/h); cl=mix(cl,H(cc),sst(1.,.97,d_)); cl=mix(cl,H(cc)*.5,sst(.07,.03,np.abs(d_-.86))*(np.sin((s*60+t*60)*6)>0))
        return cl if extra is None else extra(k,cl)
    return SP(name,f,ns,nt,cloth(*col,seed=seed,extra=ex),thick=thick,dens=dens)
def spar(name,a,b,r0,r1,col,bands=(),bcol=None,seg=12): P=[tubeP(name,[A(a,float)+(A(b,float)-A(a,float))*t for t in np.linspace(0,1,5)],[r0,(r0+r1)/2*1.03,r1],col,seg,3)]; u=u_(A(b,float)-A(a,float)); L=np.linalg.norm(A(b,float)-A(a,float)); P+=[ringP(name+'b%d'%i,A(a,float)+u*L*t,u,r0+(r1-r0)*t+.004,h,.010,bcol,seg=14) for i,(t,h) in enumerate(bands)]; return P
def crateP(c,s,yaw,col,name='crt',brass=None,mark=None,h=None):
    h=h or s; f=lambda q: np.min([box(q,(0,0,0),(s*.92,s*.92,h*.92),.01)]+[box(q,(a*s,b*s,0),(.045*s/.2,.045*s/.2,h),.012) for a in(-1,1) for b in(-1,1)]+[box(q,(0,b*s,e*h),(s,.045*s/.2,.045*s/.2),.012) for b in(-1,1) for e in(-1,1)]+[box(q,(a*s,0,e*h),(.045*s/.2,s,.045*s/.2),.012) for a in(-1,1) for e in(-1,1)],0)
    def ex(k,cl):
        q=(k.P-A(c,float))@rz(yaw); z=(q[:,2]/(h*.46))%1; cl=cl*(1-.45*sst(.06,.02,np.minimum(z,1-z)))[:,None]
        if brass is not None: cn=np.minimum(np.minimum(np.abs(np.abs(q[:,0])-s),np.abs(np.abs(q[:,1])-s))+np.abs(np.abs(q[:,2])-h),9); cl=mix(cl,H(brass),sst(.30*s,.28*s,cn+.0))
        return mark(q,cl) if mark is not None else cl
    return pt(name,f,c,(s*1.35,s*1.35,-h*1.3,h*1.3),max(.006,s*.035),paint(*col,.95,extra=ex,st=(.25,1,1)),900,yaw)
def tub(c,h,r,col,hoop,name='brl',bulge=1.14,yaw=0.,tilt=None,lid=True,n=13,tris=1500,mark=None,hw=.028):
    """stave barrel"""
    T=rz(yaw)@(tilt if tilt is not None else np.eye(3)); c=A(c,float); R=lambda z: r*(1+(bulge-1)*np.cos(np.clip(z/(h/2),-1,1)*np.pi/2)); hz_=(-.38,-.16,.16,.38)
    def f(q): a=np.arctan2(q[:,1],q[:,0]); rr=ln(q[:,:2]); g=np.abs(((a/(2*np.pi)*n)%1)-.5); d=np.maximum(rr-R(q[:,2])+.010*r/.23*sst(.44,.5,g),np.abs(q[:,2])-h/2)*.8; d=np.maximum(d,-np.maximum(rr-r*.86,h/2-.03-q[:,2])) if lid else d; e=np.min([np.maximum(np.abs(rr-R(q[:,2])-.004)-.006,np.abs(q[:,2]-z*h)-hw) for z in hz_],0); return np.minimum(d,e*.8)
    def ex(k,cl): q=(k.P-c)@T; rr=ln(q[:,:2]); e=np.min([np.abs(q[:,2]-z*h) for z in hz_],0); a=np.arctan2(q[:,1],q[:,0]); i=np.floor(a/(2*np.pi)*n+n); cl=cl*(.86+.28*((np.sin(i*12.9)*437.5)%1))[:,None]; cl=mix(cl,H(hoop)*(.8+.4*fbm(k.P,30,2,3))[:,None],sst(hw+.004,hw,e)*(rr>R(q[:,2])-.004)); return mark(q,cl) if mark is not None else cl
    e=r*bulge+.03; return pt(name,f,c,(e,e,-h/2-.01,h/2+.01),max(.006,r*.03),paint(*col,.95,extra=ex,st=(1,1,.12)),tris,yaw,tilt)
def cannon(c,yaw,s=1.,iron=('3a3f48','23262e'),wd=('7a4a30','4e2e20'),band='8a7448',name='can',pitch=.10):
    R=rz(yaw); c=A(c,float); W=lambda v: c+R@(A(v,float)*s); d=A([0,-np.cos(pitch),np.sin(pitch)]); b0=A([0,.36,.42]); ts=(0,.03,.10,.12,.55,.58,.92,.96,1.0); rs=(.02,.13,.145,.135,.118,.128,.098,.125,.115)
    P=[tubeP(name+'t',[W(b0+d*1.05*t) for t in np.linspace(0,1,9)],np.interp(np.linspace(0,1,17),ts,rs)*s,paint(*iron,.9,extra=lambda k,cl: mix(mix(cl,H(band),sst(.012,.008,np.min([np.abs(k.S[:,1]-t) for t in(.11,.57,.95)],0))),H('0c0d12'),0*k.S[:,1])),18,3),Part(name+'m',lambda p: (lambda q: cyl(q,b0+d*1.02,b0+d*1.06,.066,.004))(((p-c)@R)/s)*s,*bbox(.10*s,W(b0+d*1.04)),.006*s,paint('0b0c10'),80),Part(name+'k',lambda p: ell(((p-c)@R)/s,b0-d*.06,(.055,.055,.055))*s,*bbox(.08*s,W(b0-d*.06)),.005*s,paint(*iron),160)]
    f=lambda q_: (lambda q: np.min([np.maximum(poly2(q[:,1],q[:,2],[(-.36,.12),(.46,.12),(.46,.24),(.26,.24),(.26,.34),(.04,.34),(.04,.46),(-.36,.46)]),np.abs(np.abs(q[:,0])-.155)-.035)*.8,box(q,(0,.05,.15),(.15,.36,.035),.01)]+[cyl(np.stack([np.abs(q[:,0]),q[:,1],q[:,2]],1),(.19,y,.10),(.25,y,.10),.10,.012) for y in(-.25,.34)],0))(q_/s)*s
    P.append(pt(name+'c',f,c,(.28*s,.52*s,-.01,.50*s),.010*s,paint(*wd,.95,st=(1,.2,1)),1500,yaw)); return P
def railP(x0,y0,x1,y1,h,col,col2,name='rail',n=6,w=.05,post=None,cap=.075,solid=True,seed=0,wob=.0,top=None):
    """bulwark: capped rail with posts and boards"""
    a,b=A([x0,y0,0.]),A([x1,y1,0.]); P=[]; L=np.linalg.norm(b-a); yaw=np.arctan2(b[1]-a[1],b[0]-a[0]); R=rz(yaw); m=(a+b)/2
    f=lambda q: np.min([box(q,(0,0,h),(L/2+.02,cap,.032),.014),box(q,(0,0,.05),(L/2,.05,.05),.012)]+[box(q,(-L/2+L*(i+.5)/n,0,h/2),(w,w,h/2),.012) for i in range(n)]+([box(q,(0,.012,h*.5),(L/2,.016,h*.5),.004)] if solid else [box(q,(0,0,h*.55),(L/2,.022,.026),.008)]),0)+(wob*(fbm(q,2.2,2,seed)-.5) if wob else 0)
    def ex(k,cl): q=(k.P-m)@R; z=(q[:,2]/.155)%1; bd=(q[:,2]<h-.05)&(np.abs(q[:,1]-.012)<.022); cl=mix(cl,H(col2[0])*(1-.5*sst(.10,.04,np.minimum(z,1-z)))[:,None],bd*1.); return mix(cl,H(top),(q[:,2]>h-.04)*1.) if top else cl
    return pt(name,f,m,(L/2+.04,.12,-.02,h+.05),.012,paint(*col,.95,extra=ex,st=(.2,.2,1),seed=seed),1800+n*120,yaw)
def grid_sea(name,W=70.,n=230,amp=.35,seed=0,near=2.0,choppy=1.,lam=4.,dirs=7,crest=.6,level=-1.2,y0=None,extra=None):
    """displaced sea sheet, finer near the ship; COLOR = height, crest, noise"""
    t=np.linspace(-1,1,n); s=np.sign(t)*np.abs(t)**2.2*W; X,Y=np.meshgrid(s,s,indexing='ij'); Z=np.zeros_like(X); rg=np.random.default_rng(seed); DX=np.zeros_like(X);DY=np.zeros_like(X); r=np.hypot(X,Y)
    for i in range(dirs): l=lam*rg.uniform(.35,1.5); a=rg.uniform(-.9,.9)+.4; k=2*np.pi/l; fade=1/(1+(r/(l*14))**4); A_=amp*(l/lam)**1.1/np.sqrt(dirs)*fade; ph=k*(X*np.sin(a)+Y*np.cos(a))+rg.uniform(0,6.28)+.8*np.sin(X*.13+i)+.6*np.sin(Y*.17+i*2); Z+=A_*np.sin(ph); DX+=A_*choppy*np.sin(a)*np.cos(ph); DY+=A_*choppy*np.cos(a)*np.cos(ph)
    P=np.stack([X+DX,Y+DY,Z+level],-1); 
    if extra is not None: P=extra(P)
    gx=np.gradient(P,axis=0); gy=np.gradient(P,axis=1); N=np.cross(gx,gy); N/=np.maximum(np.linalg.norm(N,axis=-1,keepdims=True),1e-9); h=np.clip(Z/(amp*1.5)*.5+.5,0,1); cr_=np.clip((Z/amp-.25)*.8,0,1); no=fbm(np.stack([X.ravel(),Y.ravel(),0*X.ravel()],1),1.3,3,seed).reshape(X.shape); C=np.stack([h,cr_,no,np.ones_like(h)],-1).reshape(-1,4); i,j=[x.ravel() for x in np.meshgrid(np.arange(n-1),np.arange(n-1),indexing='ij')]; q=lambda a,b: (i+a)*n+j+b; F=np.vstack([np.stack([q(0,0),q(1,0),q(1,1)],1),np.stack([q(0,0),q(1,1),q(0,1)],1)]); write(name,P.reshape(-1,3),N.reshape(-1,3),np.zeros((n*n,2)),F,C)
def dome(name='dome',R=300.,n=48):
    a=np.linspace(0,2*np.pi,n+1); e=np.linspace(-.12,np.pi/2,20); Az,E=np.meshgrid(a,e,indexing='ij'); P=np.stack([np.sin(Az)*np.cos(E),np.cos(Az)*np.cos(E),np.sin(E)],-1)*R; m=len(e); i,j=[x.ravel() for x in np.meshgrid(np.arange(n),np.arange(m-1),indexing='ij')]; F=np.vstack([np.stack([i*m+j,(i+1)*m+j,(i+1)*m+j+1],1),np.stack([i*m+j,(i+1)*m+j+1,i*m+j+1],1)]); V=P.reshape(-1,3); write(name,V,-V/R,np.zeros((len(V),2)),F)
def ridge(name,pts,base=-1.5,y=60.,rough=0.,seed=0):
    """far land: a cut-out ribbon. pts: (x, height)"""
    X=np.linspace(pts[0][0],pts[-1][0],160); Hh=np.interp(X,[p[0] for p in pts],[p[1] for p in pts]); Hh=Hh+rough*(fbm(np.stack([X,X*0,X*0],1),.35,4,seed)-.5)*np.minimum(1,np.minimum(X-X[0],X[-1]-X)/4); n=len(X); V=np.vstack([np.stack([X,np.full(n,y),np.full(n,base)],1),np.stack([X,np.full(n,y),np.maximum(Hh,base)],1)]); i=np.arange(n-1); F=np.vstack([np.stack([i,i+1,i+1+n],1),np.stack([i,i+1+n,i+n],1)]); write(name,V,np.tile([0,-1.,0],(2*n,1)),np.zeros((2*n,2)),F)
# ---------------------------------------------------------------- render
def shoot(name,objects,lights,env,shots,only=(),timeout=280):
    c=dict(name=name,objects=objects,env=env,lights=lights,shots=shots); f=OUT+name+'.json'; json.dump(c,open(f,'w'))
    r=subprocess.run(['xvfb-run','-a','godot','--path','/home/user/work/gd','--rendering-driver','opengl3','--audio-driver','Dummy','--script','show.gd','--',f]+list(only),capture_output=True,text=True,timeout=timeout); print('\n'.join(l for l in (r.stdout+r.stderr).splitlines() if any(k in l for k in ('SHOT','ERROR','error','Invalid'))))

def fistP(F,k,col,ax,L=1.,r=.0145,at_=.05):
    """closed fist, knuckles forward"""
    J=F.J; w,h=J['wr'+k],J['hd'+k]; c=w+h*at_*L; F.bx('fist'+k,lambda p: fist(p,c,u_(ax),h,1 if k=='R' else -1,r,L,.008,w),(c,w),.075*L,.0028,col,900,dens=1.2)
def beltP(name,J,bod,pts,w,col,o=.03,th=.008,tris=800):
    """strap across the torso through a plane: pts = (point on plane, normal)"""
    pl=J['pel']; q0,nn=A(pts[0],float),u_(pts[1]); return Part(name,lambda p: np.maximum(np.maximum(np.abs(bod(p)-o)-th,np.abs((p-pl-q0)@nn)-w),(p-J['neck'])[:,2]+.014),pl-A([.36,.34,.10]),J['neck']+A([.36,.34,.08]),.0042,col,tris)
def ballP(name,c,r,col,tris=300,res=None): c=A(c,float); r=A([r]*3 if np.ndim(r)==0 else r,float); return Part(name,lambda p: ell(p,c,r),c-r*1.15,c+r*1.15,res or max(.0022,r.min()*.10),col,tris)

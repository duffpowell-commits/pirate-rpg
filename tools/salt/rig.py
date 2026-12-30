"""rig the approved captain and commodore, in the pose they were carved in, onto the studio's shared skeleton. numpy + pillow only.
python3 rig.py hi|lo  -> out/<tier>/captain.glb, commodore.glb, and one glb with only a head for each of the named people"""
import numpy as np, json, struct, sys, io, os
from PIL import Image
from bins import load,comps,O
import tang, faces
A=lambda v: np.asarray(v,float); u_=lambda v: A(v)/np.linalg.norm(A(v)); sst=lambda a,b,x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
C=A([[1,0,0],[0,0,1],[0,-1,0]])
CLASSES=('duelist','gunner','tide_witch','surgeon','silver_tongue','rigger')      # what each carries and wears, over the captain
PEOPLE=dict(captain=('iven','sada','tern','eda','pip','hali','lav','moss','hunter','dolle','linch','soss'),commodore=('berrit','pell','officer'))      # heads carved over that kit's shoulders
COATS=dict(captain=('oil','smock','shawl','parka','jerkin','great'),commodore=('pea','cloak'))      # other cuts, in place of the coat each kit was carved in
def rx(t): c,s=np.cos(t),np.sin(t); return A([[1,0,0],[0,c,-s],[0,s,c]])
def ry(t): c,s=np.cos(t),np.sin(t); return A([[c,0,s],[0,1,0],[-s,0,c]])
def rz(t): c,s=np.cos(t),np.sin(t); return A([[c,-s,0],[s,c,0],[0,0,1]])
def pose(leg,ank,hipw,tor,sh,arm,neck,lean,RA,LA,RL,LL,shz=0.,shy=0.):
    J={}; dr=u_(RL[0])*leg[0]+u_(RL[1])*leg[1]; dl=u_(LL[0])*leg[0]+u_(LL[1])*leg[1]; pel=A([0,0,ank+max(-dr[2],-dl[2])]); J['pel']=pel; ax=u_([lean[0],-lean[1],1]); J['ax']=ax; J['neck']=pel+ax*tor; J['head']=J['neck']+u_([lean[0]*.5,-lean[1]*1.2-.15,1])*neck
    for s,k,a,l in ((-1,'R',RA,RL),(1,'L',LA,LL)):
        J['hip'+k]=pel+A([s*hipw,0,-.01]); J['kn'+k]=J['hip'+k]+u_(l[0])*leg[0]; J['an'+k]=J['kn'+k]+u_(l[1])*leg[1]; J['sh'+k]=J['neck']-ax*.055+A([s*sh,s*shy,s*shz]); J['el'+k]=J['sh'+k]+u_(a[0])*arm[0]; J['wr'+k]=J['el'+k]+u_(a[1])*arm[1]
    J['leg']=leg; J['ank']=ank; J['hipw']=hipw; return J
WHO=dict(
 captain=dict(J=pose((.425,.410),.082,.088,.450,.160,(.255,.240),.070,(.05,.07),((-.66,-.10,-.75),(-.34,-.86,-.14)),((.78,.02,-.62),(.02,-.90,.30)),((-.30,-.30,-1),(-.12,.26,-1)),((.40,-.06,-1),(.12,.26,-1)),.018,.030),yaw=(-.35,.50),
   hd=dict(R=None,L=(-.20,-.90,.30)),gx=dict(R=(-.42,-.78,.36),L=(.40,-.30,.86)),fist=dict(R=.070*1.06/1.1,L=.072*1.06/1.1),head=rz(-.23)@ry(.11)@rx(.05),body='p6_hero',heads=dict(smirk='p6_head',shout='p6_head_shout',hurt='p6_head_hurt')),
 commodore=dict(J=pose((.485,.470),.082,.080,.485,.158,(.285,.275),.095,(-.03,-.05),((-.60,-.30,-.74),(-.18,-.86,.10)),((.60,-.22,-.76),(-.12,-.80,.58)),((-.12,-.04,-1),(-.04,.06,-1)),((.22,-.10,-1),(.06,.14,-1)),.008),yaw=(-.38,.42),
   hd=dict(R=None,L=(-.30,-.84,.30)),gx=dict(R=(.03,-.05,1.),L=(-.1,-.25,1.)),fist=dict(R=.070*1.08/1.1,L=0.),head=rz(.10)@ry(-.10)@rx(-.12),body='p6_villain',heads=dict(sneer='p6_headc',laugh='p6_headc_laugh')))
UAL=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'shared_skeleton_rest.json'))); UI={b['n']:i for i,b in enumerate(UAL)}
KEEP=['root','pelvis','spine_01','spine_02','spine_03','neck_01','Head']+[b+s for s in('_l','_r') for b in('clavicle','upperarm','lowerarm','hand')]+[b+s for s in('_l','_r') for b in('thigh','calf','foot','ball')]
TAILS=[('a',-.72),('b',-1.75),('c',np.pi),('d',1.75),('e',.72)]
def frame(d,f): d=u_(d); f=A(f)-d*(A(f)@d); f=u_(f); return np.stack([d,f,np.cross(d,f)],1)
def solve(d0,f0,d1,f1): return frame(d1,f1)@frame(d0,f0).T
def skeleton(who,M,cmp,HM,hc):
    """name -> parent, sculpt joint, D (turn from the shared T-pose to the carved pose)"""
    W=WHO[who]; Z=W['J']; J={k:C@v if isinstance(v,np.ndarray) else v for k,v in Z.items()}; ual=lambda n: A(UAL[UI[n]]['o']); B={}
    ax=J['ax']; pel,nk=J['pel'],J['neck']; Dt=solve((0,1,0),(0,0,1),ax,(0,0,1)); I=np.eye(3)
    B['root']=(None,A([0,0,0]),I); B['pelvis']=('root',pel,I)
    for n,p,t in(('spine_01','pelvis',.28),('spine_02','spine_01',.50),('spine_03','spine_02',.74)): B[n]=(p,pel+(nk-pel)*t,Dt)
    B['neck_01']=('spine_03',nk,Dt); B['Head']=('neck_01',J['head'],C@W['head']@C.T)
    for s,k,m in(('_l','L',1),('_r','R',-1)):
        sh,el,wr=J['sh'+k],J['el'+k],J['wr'+k]; B['clavicle'+s]=('spine_03',nk-ax*.05+A([m*.03,0,.01]),Dt)
        u1,u2=u_(el-sh),u_(wr-el); h=u_(np.cross(u1,u2)); r1=u_(ual('lowerarm'+s)-ual('upperarm'+s)); r2=u_(ual('hand'+s)-ual('lowerarm'+s)); fw=A([0,0,1.])
        B['upperarm'+s]=('clavicle'+s,sh,solve(r1,fw,u1,np.cross(h,u1))); B['lowerarm'+s]=('upperarm'+s,el,solve(r2,fw,u2,np.cross(h,u2)))
        g=u_(C@A(W['gx'][k])); hd=u2 if W['hd'][k] is None else u_(C@A(W['hd'][k])); gc=wr+hd*W['fist'][k]
        if W['fist'][k]: pl=u_(hd-g*(hd@g)); D=solve(A([m,0,0]),fw,pl,g); B['hand'+s]=('lowerarm'+s,wr,D,gc-pl*W['fist'][k]); W['gc'+k]=gc; W['ga'+k]=g
        else: up=u_(g-hd*(g@hd)); B['hand'+s]=('lowerarm'+s,wr,solve(A([m,0,0]),(0,1,0),hd,up),wr)
        yw=W['yaw'][0 if k=='R' else 1]; f=C@A([np.sin(yw),-np.cos(yw),0]); hp,kn,an=J['hip'+k],J['kn'+k],J['an'+k]; v1,v2=u_(kn-hp),u_(an-kn); q1=u_(ual('calf'+s)-ual('thigh'+s)); q2=u_(ual('foot'+s)-ual('calf'+s))
        B['thigh'+s]=('pelvis',hp,solve(q1,fw,v1,f)); B['calf'+s]=('thigh'+s,kn,solve(q2,fw,v2,f)); Df=solve(fw,(0,1,0),f,(0,1,0)); B['foot'+s]=('calf'+s,an,Df); B['ball'+s]=('foot'+s,an+f*.125+A([0,.018-an[1],0]),Df)
    # coat tails: five chains that follow the carved cloth
    V=M['V']; ti=TI[who]; tv=V[np.isin(cmp,ti)]; ph,t=tailco(who,tv,J)
    for n,a in TAILS:
        d=np.abs((ph-a+np.pi)%(2*np.pi)-np.pi); par='pelvis'
        for i,tt in enumerate((.08,.36,.66,.97)):
            w=np.exp(-(d/.30)**2-((t-tt)/.06)**2); B['tail_%s%d'%(n,i+1)]=(par,(tv*w[:,None]).sum(0)/w.sum(),I); par='tail_%s%d'%(n,i+1)
    # hair and scarf
    hv,ht=hairco(who,HM,hc); par='Head'
    for i,tt in enumerate((.12,.40,.68,.97)): w=np.exp(-((ht-tt)/.09)**2); B['hair_%d'%(i+1)]=(par,(hv*w[:,None]).sum(0)/w.sum(),B['Head'][2]); par='hair_%d'%(i+1)
    if who=='captain':
        sv=V[np.isin(cmp,(32,33,34,35))]; x=(sv[:,0]-sv[:,0].min())/np.ptp(sv[:,0]); par='spine_03'
        for i,tt in enumerate((.05,.35,.65,.97)): w=np.exp(-((x-tt)/.08)**2); B['scarf_%d'%(i+1)]=(par,(sv*w[:,None]).sum(0)/w.sum(),Dt); par='scarf_%d'%(i+1)
    else:
        for i in range(4): B['scarf_%d'%(i+1)]=('spine_03' if i==0 else 'scarf_%d'%i,nk+A([.1+.1*i,0,0]),Dt)
    return B,J
TI=dict(captain=(27,28),commodore=(38,39))
def tailco(who,V,J):
    o=J['pel']+A([0,.03,0]); d=V-o; ph=np.arctan2(d[:,0],d[:,2]); r=np.hypot(d[:,0],d[:,2]); s=np.sqrt(np.maximum(-d[:,1],0)**2+(.6*np.maximum(r-.15,0))**2); L=np.percentile(s,97); return ph,np.clip(s/L,0,1)
def grp_head(who,HM,hc):
    """component -> face | hair | hat | neck"""
    g={}
    for i in range(hc.max()+1):
        v=HM['V'][hc==i]; c=v.mean(0); e=np.ptp(v,axis=0)
        if who=='captain': g[i]='neck' if i==6 else 'hat' if i in(7,8,9,10,28,29) else 'hair' if i==5 or 11<=i<=26 else 'face'
        else: g[i]='hat' if (c[1]>1.84 and (e[0]>.3 or e[0]<.06)) else 'neck' if c[1]<1.52 else 'hair' if (e[1]>.2 and e[2]<.06) or (e[0]>.23 and e[2]>.23 and e[1]<.2) else 'face'
    return g
def lockset(who,HM,hc):
    g=grp_head(who,HM,hc); r=[]
    for i,k in g.items():
        if k!='hair': continue
        e=np.ptp(HM['V'][hc==i],axis=0)
        if who=='captain':
            if 11<=i<=22: r.append(i)
        elif e[1]>.2 and e[2]<.06: r.append(i)
    return r
def hairco(who,HM,hc,sel=None):
    m=np.isin(hc,lockset(who,HM,hc)); v=HM['V'][m] if sel is None else sel
    return (v,np.clip((v[:,0]-.10)/.42,0,1)) if who=='captain' else (v,np.clip((1.74-v[:,1])/.33,0,1))
def chainw(t,names,base,t0=.08):
    """soft weights down a chain of 3 moving bones"""
    k=A([t0,.36,.66]); W={base:1-sst(t0-.08,t0+.10,t)}; r=1-W[base]; a=sst(.28,.48,t); b=sst(.58,.78,t); W[names[0]]=r*(1-a); W[names[1]]=r*a*(1-b); W[names[2]]=r*b; return W
def blend(P,j,u1,u2,w): return sst(-w,w,(P-j)@u_(u_(u1)+u_(u2)))
def weights(who,V,cmp,B,J,parts=None):
    n=len(V); names=list(B); ix={k:i for i,k in enumerate(names)}; W=np.zeros((n,len(names)),'f4')
    def put(m,D):
        for k,v in D.items(): W[m,ix[k]]+=v
    ax=J['ax']; pel,nk=J['pel'],J['neck']
    def trunk(P):
        t=((P-pel)@ax)/np.linalg.norm(nk-pel); a=sst(.14,.36,t); b=sst(.38,.60,t); c=sst(.62,.84,t); d=sst(.96,1.10,t)*(np.hypot(P[:,0]-nk[0],P[:,2]-nk[2])<.09)
        return {'pelvis':1-a,'spine_01':a*(1-b),'spine_02':b*(1-c),'spine_03':c*(1-d),'neck_01':c*d}
    def shoulder(P,k):
        s='_l' if k=='L' else '_r'; m=1 if k=='L' else -1; u=u_(J['el'+k]-J['sh'+k]); return sst(-.055,.050,(P-J['sh'+k])@u_(u+A([m*.35,0,0])))
    def torso(P,arms=1.):
        T=trunk(P); hi=lambda k: sst(-.15,-.03,(P-J['sh'+k])@ax); l,r=shoulder(P,'L')*arms*(P[:,0]>0)*hi('L'),shoulder(P,'R')*arms*(P[:,0]<0)*hi('R'); q=1-l-r; D={a:v*q for a,v in T.items()}
        for s,w in(('_l',l),('_r',r)): D['upperarm'+s]=w
        return D
    def arm(P,k):
        s='_l' if k=='L' else '_r'; w=shoulder(P,k); e=blend(P,J['el'+k],J['el'+k]-J['sh'+k],J['wr'+k]-J['el'+k],.050); return {'spine_03':(1-w)*.4,'clavicle'+s:(1-w)*.6,'upperarm'+s:w*(1-e),'lowerarm'+s:w*e}
    def leg(P,k):
        s='_l' if k=='L' else '_r'; h=sst(-.05,.08,(P-J['hip'+k])@u_(J['kn'+k]-J['hip'+k])); e=blend(P,J['kn'+k],J['kn'+k]-J['hip'+k],J['an'+k]-J['kn'+k],.060); return {'pelvis':1-h,'thigh'+s:h*(1-e),'calf'+s:h*e}
    def boot(P,k):
        s='_l' if k=='L' else '_r'; f=B['foot'+s][2]@A([0,0,1.]); a=J['an'+k]; e=sst(-.035,.040,(P-a)@u_(f-A([0,1.,0])*1.)); q=sst(-.02,.035,(P-B['ball'+s][1])@f); return {'calf'+s:1-e,'foot'+s:e*(1-q),'ball'+s:e*q}
    one=lambda b: (lambda P: {b:np.ones(len(P))}); two=lambda a,b,w: (lambda P: {a:np.full(len(P),1-w),b:np.full(len(P),w)})
    if who=='captain':
        F={0:torso,1:torso,2:lambda P: torso(P,.5),3:trunk,4:trunk,5:one('pelvis'),6:one('pelvis'),7:two('clavicle_l','upperarm_l',.65),8:two('clavicle_l','upperarm_l',.45),23:one('hand_r'),24:one('hand_l'),25:one('hand_r'),26:one('hand_r'),29:two('spine_03','neck_01',.35),30:two('spine_03','neck_01',.5),31:two('spine_03','neck_01',.7),36:lambda P: leg(P,'R'),37:lambda P: leg(P,'L'),38:lambda P: arm(P,'R'),42:lambda P: arm(P,'L'),46:one('hand_r'),47:one('hand_r'),48:one('hand_r'),49:one('hand_l')}
        def wrist(P,k): s='_l' if k=='L' else '_r'; w=sst(-.055,.035,(P-J['wr'+k])@u_(J['wr'+k]-J['el'+k])); return {'lowerarm'+s:1-w,'hand'+s:w}
        F[50]=lambda P: wrist(P,'R'); F[51]=lambda P: wrist(P,'L')
        for i in(39,40,41): F[i]=one('lowerarm_r')
        for i in(43,44,45): F[i]=one('lowerarm_l')
        for i in(9,10): F[i]=lambda P: boot(P,'R')
        for i in(16,17): F[i]=lambda P: boot(P,'L')
        for i in range(11,16): F[i]=one('calf_r')
        for i in range(18,23): F[i]=one('calf_l')
    else:
        F={0:torso,1:torso,5:trunk,6:trunk,33:one('hand_r'),34:one('hand_l'),35:one('hand_r'),66:one('hand_r'),36:one('hand_l'),37:one('hand_l'),67:one('hand_l'),40:two('spine_03','neck_01',.35),41:two('spine_03','neck_01',.35),54:lambda P: leg(P,'R'),55:lambda P: leg(P,'L'),56:lambda P: arm(P,'R'),61:lambda P: arm(P,'L')}
        for i in(2,3,4,48,49,50,51,52,53): F[i]=lambda P: {'spine_03':np.ones(len(P))}
        for i in range(7,17): F[i]=two('clavicle_r','upperarm_r',.45)
        for i in range(17,27): F[i]=two('clavicle_l','upperarm_l',.45)
        for i in(27,28): F[i]=lambda P: boot(P,'R')
        for i in(30,31): F[i]=lambda P: boot(P,'L')
        F[29]=one('calf_r'); F[32]=one('calf_l')
        for i in range(42,46): F[i]=two('spine_03','neck_01',.6)
        for i in(46,47): F[i]=two('spine_03','neck_01',.15)
        for i in(57,58,59,60): F[i]=one('lowerarm_r')
        for i in(62,63,64,65): F[i]=one('lowerarm_l')
    if parts is not None:              # a coat cut later: each piece hangs by its name
        ref=load(O_TIER[0]+'_'+WHO[who]['body']); rc,_=comps(ref); tv=ref['V'][np.isin(rc,TI[who])]; o=J['pel']+A([0,.03,0]); d=tv-o; hang=np.percentile(np.sqrt(np.maximum(-d[:,1],0)**2+(.6*np.maximum(np.hypot(d[:,0],d[:,2])-.15,0))**2),97)
        def skirts(P,top=0.):
            d=P-o; ph=np.arctan2(d[:,0],d[:,2]); s=np.sqrt(np.maximum(-d[:,1],0)**2+(.6*np.maximum(np.hypot(d[:,0],d[:,2])-.15,0)*(d[:,1]<0))**2); t=np.clip(s/hang,0,1); q=np.stack([np.exp(-(np.abs((ph-a+np.pi)%(2*np.pi)-np.pi)/.42)**2) for _,a in TAILS],1); q/=q.sum(1,keepdims=True); D={}
            for c,(nme,_) in enumerate(TAILS):
                for k,v in chainw(t,['tail_%s%d'%(nme,j) for j in(1,2,3)],'pelvis').items(): D[k]=D.get(k,0)+v*q[:,c]
            return D
        def cape(P,give=.45):          # it lies on the shoulders, lifts a little with an arm, and follows the back below
            T=trunk(P); l,r=shoulder(P,'L')*(P[:,0]>0)*give,shoulder(P,'R')*(P[:,0]<0)*give; q=1-l-r; D={a:v*q for a,v in T.items()}; D['upperarm_l']=l; D['upperarm_r']=r; return D
        def cloak(P):
            f=sst(.10,-.10,P[:,1]-pel[1]-.06); D={k:v*(1-f) for k,v in cape(P,.15).items()}
            for k,v in skirts(P).items(): D[k]=D.get(k,0)+v*f
            return D
        def cuff(P,k): s='_l' if k=='L' else '_r'; w=sst(-.04,.05,(P-J['wr'+k])@u_(J['wr'+k]-J['el'+k])); return {'lowerarm'+s:1-w,'hand'+s:w}
        for i,nme in enumerate(parts):
            m=np.where(cmp==i)[0]; P=V[m]; b=nme.lstrip('x'); k=b[-1] if b[-1:] in 'LR' else None
            if not len(m): continue
            D=skirts(P) if b[:2]=='sk' else cloak(P) if b=='clk' else cape(P) if b[:4] in('cape','wrap') else arm(P,k) if b[:3]=='slv' else cuff(P,k) if b[:3] in('cuf','flc','for') else arm(P,k) if b[:3]=='rol' else two('clavicle_'+k.lower(),'upperarm_'+k.lower(),.6)(P) if b[:3]=='pad' and k else two('spine_03','neck_01',.35)(P) if b[:4] in('colr','hood') or b=='rim' else torso(P) if b=='torso' else trunk(P); put(m,D)
        return W
    for i in range(cmp.max()+1):
        m=np.where(cmp==i)[0]; P=V[m]
        if i in TI[who]:
            ph,t=tailco(who,P,J); an=A([a for _,a in TAILS]); d=np.stack([np.abs((ph-a+np.pi)%(2*np.pi)-np.pi) for a in an],1); q=np.exp(-(d/.42)**2); q/=q.sum(1,keepdims=True)
            for c,(nme,_) in enumerate(TAILS): put(m,{k:v*q[:,c] for k,v in chainw(t,['tail_%s%d'%(nme,j) for j in(1,2,3)],'pelvis').items()})
        elif who=='captain' and i in(32,33,34,35): x=np.clip((P[:,0]-.08)/.88,0,1); put(m,chainw(x,['scarf_1','scarf_2','scarf_3'],'spine_03',.05))
        else: put(m,F[i](P))
    return W
def headw(who,HM,hc,B,J):
    V=HM['V']; names=list(B); ix={k:i for i,k in enumerate(names)}; W=np.zeros((len(V),len(names)),'f4'); W[:,ix['Head']]=1; g=grp_head(who,HM,hc)
    for i,k in g.items():
        m=np.where(hc==i)[0]
        if k=='neck': t=sst(-.02,.05,(V[m]-J['head'])@J['ax']); b=sst(-.11,-.01,(V[m]-J['neck'])@J['ax']); W[m]=0; W[m,ix['Head']]=t; W[m,ix['neck_01']]=(1-t)*b; W[m,ix['spine_03']]=(1-t)*(1-b)
    L=lockset(who,HM,hc)
    for i in L:
        m=np.where(hc==i)[0]; _,t=hairco(who,HM,hc,V[m]); W[m]=0
        for k,v in chainw(t,['hair_1','hair_2','hair_3'],'Head',.12).items(): W[m,ix[k]]+=v
    return W,g
def wrists(who,tier,M,cmp,J):
    """the captain's sleeves were carved a hand's breadth short of the gloves. a glove cuff closes the gap: it starts inside the sleeve and ends inside the fist"""
    if who!='captain': return cmp
    col=np.asarray(Image.open(O+f'{tier}_p6_hero_col.png').convert('RGB').resize((1024,1024),Image.BOX)).astype(float); orm=np.asarray(Image.open(O+f'{tier}_p6_hero_orm.png').convert('RGB').resize((1024,1024),Image.BOX)).astype(float)[...,0]; n=10
    for k,hand in(('R',23),('L',24)):
        el,wr,gc=J['el'+k],J['wr'+k],WHO[who]['gc'+k]; P=np.stack([el+(wr-el)*.62,el+(wr-el)*.84,el+(wr-el)*.98,wr*.52+gc*.48,gc]); r=[.040,.037,.031,.033,.024]
        u=M['U'][cmp==hand]; x=(u*[col.shape[1],col.shape[0]]).astype(int).clip(0,col.shape[0]-1); c=col[x[:,1],x[:,0]]; best=np.argmin(np.abs(c-np.median(c,0)).sum(1)+(255-orm[x[:,1],x[:,0]])*.6); V,N=[],[]      # one spot of the glove's own leather
        for i in range(5):
            t=u_(P[min(i+1,4)]-P[max(i-1,0)]); a=u_(np.cross(t,[.3,.2,.9])); b=np.cross(t,a)
            for j in range(n): d=a*np.cos(2*np.pi*j/n)+b*np.sin(2*np.pi*j/n); V.append(P[i]+d*r[i]); N.append(d)
        F=[]; 
        for i in range(4):
            for j in range(n): q,w=i*n+j,i*n+(j+1)%n; F+=[(q,w,q+n),(w,w+n,q+n)]
        V,N,F=A(V),A(N),np.array(F); f=F[0]; F=F if np.cross(V[f[1]]-V[f[0]],V[f[2]]-V[f[0]])@N[f[0]]*WIND(M)>0 else F[:,::-1]; o=len(M['V']); nv=len(V)
        M['V']=np.concatenate([M['V'],V.astype('f4')]); M['N']=np.concatenate([M['N'],N.astype('f4')]); M['U']=np.concatenate([M['U'],np.repeat(u[best:best+1],nv,0)]); M['F']=np.concatenate([M['F'],(F+o).astype(M['F'].dtype)]); cmp=np.concatenate([cmp,np.full(nv,cmp.max()+1)])
    return cmp
def WIND(M): f=M['F']; V=M['V']; return np.sign(np.median((np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]])*M['N'][f[:,0]]).sum(1)))
def wornw(V,c,J,ix,nb):
    """hats turn with the head, pads ride the shoulders, an apron hangs like the coat skirts, straps and capes follow the back"""
    W=np.zeros((len(V),nb),'f4'); pel,nk,ax=J['pel'],J['neck'],J['ax']; L=np.linalg.norm(nk-pel)
    for i in range(c.max()+1):
        m=np.where(c==i)[0]; P=V[m]; o=P.mean(0); lo,hi=P.min(0),P.max(0)
        if lo[1]>nk[1]+.045 or o[1]>nk[1]+.12: W[m,ix['Head']]=1; continue
        for s,k in(('_l','L'),('_r','R')):
            q=o-J['sh'+k]
            if np.linalg.norm(q)<.13 and np.ptp(P,axis=0).max()<.27 and q[1]>-.06: W[m]=0; W[m,ix['clavicle'+s]]=.6; W[m,ix['upperarm'+s]]=.4; break
        else:
            if lo[1]<pel[1]-.20 and o[2]>pel[2]+.06:
                ph,t=tailco('captain',P,J); an=A([a for _,a in TAILS]); d=np.stack([np.abs((ph-a+np.pi)%(2*np.pi)-np.pi) for a in an],1); q=np.exp(-(d/.50)**2); q/=q.sum(1,keepdims=True)
                for j,(nme,_) in enumerate(TAILS):
                    for b,v in chainw(t,['tail_%s%d'%(nme,z) for z in(1,2,3)],'pelvis').items(): W[m,ix[b]]+=v*q[:,j]
            else:
                t=((P-pel)@ax)/L; a=sst(.14,.36,t); b=sst(.38,.60,t); e=sst(.62,.84,t); W[m,ix['pelvis']]=1-a; W[m,ix['spine_01']]=a*(1-b); W[m,ix['spine_02']]=b*(1-e); W[m,ix['spine_03']]=e
    return W
GRP=dict(captain=lambda i: 'tails' if i in(27,28) else 'ribbon' if i in(32,33,34,35) else 'coat' if i in(1,29,38,39,40,42,43,44) else 'fleece' if i in(41,45) else 'scarf' if i in(30,31) else 'plate' if i in(7,8) else 'blade' if i in(25,26,46,47,48) else 'horn' if i==49 else 'body',
         commodore=lambda i: 'medals' if i in(2,3,4,48,49,50,51,52,53) else 'cane' if i in(35,66) else 'cup' if i in(36,37,67) else 'tails' if i in(38,39) else 'epaul' if 7<=i<=26 else 'coat' if i in(1,40,41) or 56<=i<=65 else 'body')
class GLB:
    def __init__(s): s.b=bytearray(); s.v=[]; s.a=[]; s.j=dict(asset=dict(version='2.0',generator='salt rig.py'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],skins=[],accessors=s.a,bufferViews=s.v,materials=[])
    def acc(s,x,ct,ty,tgt=None,mm=False):
        while len(s.b)%4: s.b.append(0)
        r=x.tobytes(); v=dict(buffer=0,byteOffset=len(s.b),byteLength=len(r)); 
        if tgt: v['target']=tgt
        s.b+=r; s.v.append(v); a=dict(bufferView=len(s.v)-1,componentType=ct,count=len(x),type=ty)
        if mm: a['min']=[float(q) for q in x.min(0)]; a['max']=[float(q) for q in x.max(0)]
        s.a.append(a); return len(s.a)-1
    def save(s,p):
        while len(s.b)%4: s.b.append(0)
        s.j['buffers']=[dict(byteLength=len(s.b))]; j=json.dumps(s.j,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); open(p,'wb').write(struct.pack('<III',0x46546C67,2,12+8+len(j)+8+len(s.b))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(s.b),0x004E4942)+bytes(s.b))
def m4(R,t): M=np.eye(4); M[:3,:3]=R; M[:3,3]=t; return M
def quat(R):
    K=np.array([[R[0,0]-R[1,1]-R[2,2],0,0,0],[R[0,1]+R[1,0],R[1,1]-R[0,0]-R[2,2],0,0],[R[0,2]+R[2,0],R[1,2]+R[2,1],R[2,2]-R[0,0]-R[1,1],0],[R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1],R[0,0]+R[1,1]+R[2,2]]])/3; w,v=np.linalg.eigh(K,UPLO='L'); q=v[:,-1]; return q/np.linalg.norm(q)
O_TIER=['hi']
def build(who,tier,out):
    O_TIER[0]=tier
    W=WHO[who]; bn=tier+'_'+W['body']; M=load(bn); cmp,_=comps(M); h0=list(W['heads'].values())[0]; HM=load(tier+'_'+h0); hc,_=comps(HM); B,J=skeleton(who,M,cmp,HM,hc); cmp=wrists(who,tier,M,cmp,J); names=list(B); ix={k:i for i,k in enumerate(names)}
    if who=='commodore':       # he fences with the cane, so it sits the other way up in his fist: knob behind, point ahead
        g,c=W['gaR'],W['gcR']; m=np.isin(cmp,(35,66)); a=u_(np.cross(g,[0,0,1.])); R=2*np.outer(a,a)-np.eye(3); q=(M['V'][m]-c)@R.T; al=q@g; q=q-np.outer(np.maximum(al-0,0)*.30,g); M['V'][m]=(q+c+g*-.02).astype('f4'); M['N'][m]=M['N'][m]@R.T
    Ru={n:A(UAL[UI[n]]['b']).reshape(3,3) if n in UI else np.eye(3) for n in names}; G=GLB(); Pst={n:B[n][1] for n in names}; T={}
    for n in names:
        p=B[n][0]
        if p is None: T[n]=(A([0,0,0]),Ru[n]); continue
        off=B[p][2].T@(Pst[n]-Pst[p]); loc=Ru[p].T@off
        if n=='pelvis': loc=Ru[p].T@A([0,W['J']['ank']+sum(W['J']['leg'])+.012,0])
        T[n]=(loc,Ru[p].T@Ru[n])
    def bones(G):
        for n in names:
            t,R=T[n]; G.j['nodes'].append(dict(name=n,translation=[float(x) for x in t],rotation=[float(x) for x in quat(R)],children=[ix[k] for k in names if B[k][0]==n])); 
            if not G.j['nodes'][-1]['children']: del G.j['nodes'][-1]['children']
        ibm=np.stack([np.linalg.inv(m4(B[n][2]@Ru[n],B[n][3] if len(B[n])>3 else B[n][1])).T for n in names]).astype('<f4'); G.j['skins'].append(dict(joints=list(range(len(names))),skeleton=0,inverseBindMatrices=G.acc(ibm.reshape(-1,16),5126,'MAT4')))
        G.j['nodes'].append(dict(name='Armature',children=[0])); G.j['scenes'][0]['nodes'].append(len(names)); 
    bones(G)
    def mesh(nm,M,w,gi,G=G,T=None):       # T: a face's shapes, with gi telling its moving triangles from the rest of the head
        N,Tn=tang.tangents(M); M['N2'],M['T']=N,Tn; o=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,o,1); ww=ww/ww.sum(1,keepdims=True); F=M['F']; fg=gi[F[:,0]] if T is None else np.where(gi,'live','face')
        for k in sorted(set(fg)):          # one node a group, so a hat or a horn can be left off
            f=F[fg==k]; us,inv=np.unique(f,return_inverse=True); f=inv.reshape(-1,3)[:,::-1]
            at=dict(POSITION=G.acc(M['V'][us].astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(N[us],5126,'VEC3',34962),TANGENT=G.acc(Tn[us],5126,'VEC4',34962),TEXCOORD_0=G.acc(M['U'][us].astype('<f4'),5126,'VEC2',34962),JOINTS_0=G.acc(o[us].astype('<u2'),5123,'VEC4',34962),WEIGHTS_0=G.acc(ww[us].astype('<f4'),5126,'VEC4',34962))
            G.j['meshes'].append(dict(name=nm+'_'+k,primitives=[dict(attributes=at,indices=G.acc(f.astype('<u4').reshape(-1),5125,'SCALAR',34963))]))
            if k=='live': G.j['meshes'][-1]['primitives'][0]['targets']=[dict(POSITION=G.acc(T[x][0][us].astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(T[x][1][us].astype('<f4'),5126,'VEC3',34962)) for x in faces.SHAPES]; G.j['meshes'][-1].update(weights=[0.]*len(faces.SHAPES),extras=dict(targetNames=list(faces.SHAPES)))
            G.j['nodes'].append(dict(name=nm+'_'+k,mesh=len(G.j['meshes'])-1,skin=0)); G.j['scenes'][0]['nodes'].append(len(G.j['nodes'])-1)
    w=weights(who,M['V'],cmp,B,J); assert (np.abs(w.sum(1)-1)<.02).all(),(w.sum(1).min(),w.sum(1).max()); mesh('body',M,w,A([GRP[who](i) for i in range(cmp.max()+1)],) if 0 else np.array([GRP[who](i) for i in range(cmp.max()+1)])[cmp]); tex(bn,M,out,who+'_body',1024)
    for k,h in W['heads'].items():
        H=load(tier+'_'+h); c,_=comps(H); w,g=headw(who,H,c,B,J); mesh(k,H,w,np.array([g[i] for i in range(c.max()+1)])[c]); tex(tier+'_'+h,H,out,who+'_'+k,512)
    for k in PEOPLE[who]:              # one mesh each: everything on the head turns with it, the neck and collar bend
        H=load(f'{tier}_p7_{k}'); c,_=comps(H); V=H['V']; nk=min((i for i in range(c.max()+1) if np.ptp(V[c==i][:,0])>.06 and abs(V[c==i][:,0].mean())<.06),key=lambda i: V[c==i][:,1].min()); m=np.where(c==nk)[0]; w=np.zeros((len(V),len(names)),'f4'); w[:,ix['Head']]=1
        for i in range(c.max()+1):         # a braid long enough to lie on the coat rides with the chest there
            q=np.where(c==i)[0]
            if i!=nk and V[q][:,1].min()<J['neck'][1]-.02: h=sst(-.02,.10,(V[q]-J['neck'])@J['ax']); w[q]=0; w[q,ix['Head']]=h; w[q,ix['spine_03']]=1-h
        t=sst(-.02,.05,(V[m]-J['head'])@J['ax']); b=sst(-.11,-.01,(V[m]-J['neck'])@J['ax']); w[m]=0; w[m,ix['Head']]=t; w[m,ix['neck_01']]=(1-t)*b; w[m,ix['spine_03']]=(1-t)*(1-b)
        cut=J['neck'][1]-.030; H['F']=H['F'][~((c[H['F'][:,0]]==nk)&(V[H['F']][...,1].max(1)<cut))]      # the bust it was carved on stays out of the shirt
        n0=len(V); moves,push_,sw=faces.live(H,c,k); w=np.concatenate([w,np.zeros((len(H['V'])-n0,len(names)),'f4')]); w[n0:,ix['Head']]=1; P=GLB(); bones(P); mesh('head',H,w,moves,P,push_); P.save(f'{out}/{k}.glb'); tex(f'{tier}_p7_{k}',H,out,k+'_head',512,tier=='lo',sw); print(k,tier,'tris',len(H['F']))
    for k in COATS[who]:
        H=load(f'{tier}_p17_{k}'); names_=open(O+f'{tier}_p17_{k}_parts.txt').read().split(); pid=np.zeros(len(H['V']),int); pid[H['F'].ravel()]=np.repeat(np.load(O+f'{tier}_p17_{k}_pid.npy'),3); w=weights(who,H['V'],pid,B,J,names_); assert (np.abs(w.sum(1)-1)<.02).all(),(k,[names_[i] for i in set(pid[np.abs(w.sum(1)-1)>.02])])
        P=GLB(); bones(P); mesh('coat',H,w,np.array(['trim' if n[0]=='x' else 'cut' for n in names_])[pid],P); P.save(f'{out}/{k}.glb'); tex(f'{tier}_p17_{k}',H,out,k+'_coat',512,tier=='lo'); print(k,tier,'tris',len(H['F']))
    for k in CLASSES if who=='captain' else ():
        P=GLB(); bones(P); n=0
        for part,src in(('blade','w'),('worn','b')):
            H=load(f'{tier}_p8{src}_{k}'); c,_=comps(H); w=np.zeros((len(H['V']),len(names)),'f4')
            if part=='blade': w[:,ix['hand_r']]=1
            else: w=wornw(H['V'],c,J,ix,len(names))
            mesh(part,H,w,np.full(len(H['V']),'gear'),P); tex(f'{tier}_p8{src}_{k}',H,out,f'{k}_{part}',256 if part=='blade' or tier=='lo' else 512,tier=='lo'); n+=len(H['F'])
        P.save(f'{out}/{k}.glb'); print(k,tier,'tris',n)
    G.save(f'{out}/{who}.glb'); json.dump({n:[list(map(float,T[n][0])),B[n][0]] for n in names},open(f'{out}/{who}.json','w')); print(who,tier,'verts',len(M['V']),'bones',len(names))
def tex(src,M,out,nm,res,calm=False,mouth=None):
    if os.environ.get('NOTEX'): return
    c=Image.open(O+src+'_col.png').convert('RGB').resize((res,res),Image.LANCZOS); n=tang.nao(M,src,min(res,512 if src.startswith('lo_') else 1024),calm)
    if mouth:
        for uv,paint,shade in zip(mouth,(faces.TOOTH,faces.DARK),(235,170)): faces.dab(c,uv,paint); faces.dab(n,uv,(128,128,shade))
    c.save(f'{out}/{nm}_col.png'); n.save(f'{out}/{nm}_nao.png')
if __name__=='__main__':
    for t in sys.argv[1:]:
        out=os.path.join(os.environ.get('SALT_OUT','/tmp/salt'),t); os.makedirs(out,exist_ok=True)
        for w in('captain','commodore'): build(w,t,out)

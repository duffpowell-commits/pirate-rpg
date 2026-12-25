"""the warm islands: the same harbour, carved from the same timber and bone, but bleached by sun instead of bitten by frost. a sketch"""
import re
src=open('/home/user/work/src/s6.py').read()
for a,b in (("'e4eaee'","'e8cf9c'"),("'e2e9ee'","'efd9a6'"),("'5a6872'","'8a7a5c'"),("('7a5e4e','4e3c38')","('5f9490','3c5f68')"),("('5e6670','3e4452')","('d9c39c','a08668')"),("('84584a','553a38')","('b5674a','7a4038')"),("'5f4c46','43363a'","'b4945a','7c6240'"),("'7f90a4','56657e'","'cfa67c','96705e'"),("'dfe8ee'","'8d9a58'"),("'4a5a74'","'a87a5c'"),("'6a6e78','464a58'","'c9a886','94745e'"),("'e6ecf0'","'f0dcae'")): src=src.replace(a,b)
i=src.index('\n',src.index('from p6 import *')); src=src[:i]+"\nOAK=('a5805a','70523e'); OLD=('c6b08c','8e785c'); HEMP=('b89c70','7c6448'); kit2.STY['frostc']='f0dcac'"+src[i:]
if 'import kit2' not in src: src='import kit2\n'+src
exec(src)
def palm(n,x,y,h,lean,seed=0):
    r=np.random.default_rng(seed); st6(0.); top=A([x+lean[0],y+lean[1],h]); P=[tubeP(n+'t',[(x,y,-.1),(x+lean[0]*.15,y+lean[1]*.15,h*.35),(x+lean[0]*.5,y+lean[1]*.5,h*.72),top],[.17,.12,.105,.10],paint('a08060','6e5444',st=(1,1,.3),extra=lambda c,cl: mix(cl,H('5a4438'),sst(.30,.12,np.abs((c.S[:,1]*17)%1-.5)*1.)*.75)),9,7,disp=lambda a,t: .016*np.abs((t*17)%1-.5))]
    for i in range(11):
        a=2*np.pi*i/11+r.uniform(-.2,.2); L=r.uniform(1.5,2.0); d=A([np.cos(a),np.sin(a),0]); u=r.uniform(.25,.65); pts=[top,top+d*L*.35+A([0,0,u]),top+d*L*.72+A([0,0,u*.55]),top+d*L+A([0,0,-.55-.5*r.random()])]
        T=23; pr=[(k/T,(.25 if k<2 else (1. if k%2 else .52))*(1-(k/T)**3.*.85)) for k in range(T+1)]
        P.append(leafP(n+'f%d'%i,pts,.30,cloth('8a9450' if i%3 else 'b89a52','4c6040',extra=lambda c,cl: mix(mix(cl,H('d8cf98'),(np.abs(c.S[:,0]-.5)<.045)*.8),H('35503c'),(np.abs(((c.S[:,1]*11.5-np.abs(c.S[:,0]-.5)*1.6)%1)-.5)<.08)*.5)),up=(0,0,1),nt=46,ns=4,cup=.25,prof=pr,thick=.016))
    for i in range(3): P.append(ballP(n+'c%d'%i,top+A([.13*np.cos(i*2.1),.13*np.sin(i*2.1),-.12]),(.10,.10,.12),paint('7a5a40','4e3a30'),90,res=.02))
    return P
def w_quay6(): return quay6()
def w_cliffs(): return cliffs()
def w_harb():
    P=harb(); P+=palm('pa',-2.75,2.35,3.5,(.75,-.25),1)+palm('pb',2.55,6.6,4.3,(-.9,.1),2)+palm('pc',-5.2,5.9,5.0,(.8,-.5),3)
    st6(0.); f=lambda s,t: np.stack([-2.45+1.55*s,-.15+1.9*t+0*s,2.02-.42*s-.13*np.sin(np.pi*s)*(1-.0*t)-.05*np.sin(t*np.pi*3)*s],1)      # an awning over the stall
    P.append(SP('awn',f,10,12,cloth(*RUST,extra=lambda c,cl: mix(cl,H(BONE[0]),(((c.S[:,1]*7)%1)<.30)*1.)),thick=.016)); 
    for y in (-.12,1.72): P.append(tubeP('aw%d'%(y>0),[(-.93,y,-.02),(-.92,y,.8),(-.90,y,1.62)],[.040,.036,.034],paint(*OAK),7,2))
    return P
def w_quayp(): return quayp()

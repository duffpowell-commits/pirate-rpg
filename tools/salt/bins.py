import numpy as np, sys
from PIL import Image
import os
O=os.environ.get('SALT_MODELS','/home/user/art/models/')      # the baked sculpts: salt-hi-lo-models.tgz, unpacked
def load(m):
    b=open(O+m+'.bin','rb').read(); nv,nf=np.frombuffer(b[:8],'<i4'); o=8
    def g(n,w,t='<f4'):
        nonlocal o; a=np.frombuffer(b[o:o+n*w*4],t).reshape(n,w); o+=n*w*4; return a.copy()
    return dict(V=g(nv,3),N=g(nv,3),U=g(nv,2),C=g(nv,4),F=g(nf,3,'<i4'))
def comps(M):
    V,F=M['V'],M['F']; k=np.round(V*20000).astype(np.int64); _,w=np.unique(k,axis=0,return_inverse=True); w=w.ravel()
    p=np.arange(w.max()+1)
    f=w[F]
    while True:
        m=np.minimum.reduce([p[f[:,0]],p[f[:,1]],p[f[:,2]]]); q=p.copy()
        for i in range(3): np.minimum.at(q,f[:,i],m)
        q=q[q]
        if (q==p).all(): break
        p=q
    c=p[w]; u=[]; 
    first={}
    for i,x in enumerate(c): first.setdefault(x,i)
    order={x:i for i,x in enumerate(sorted(first,key=first.get))}
    return np.array([order[x] for x in c]),w
if __name__=='__main__':
    for m in sys.argv[1:]:
        M=load(m); c,w=comps(M); T=np.asarray(Image.open(O+m+'_col.png').convert('RGB')); H,W=T.shape[:2]
        print(m,'v',len(M['V']),'f',len(M['F']),'comps',c.max()+1,'tex',W,H,'bb',M['V'].min(0).round(3),M['V'].max(0).round(3))
        fc=c[M['F'][:,0]]
        for i in range(c.max()+1):
            s=c==i; u=M['U'][s]; col=T[np.clip((u[:,1]*H).astype(int),0,H-1),np.clip((u[:,0]*W).astype(int),0,W-1)].mean(0).astype(int)
            print(i,'f',(fc==i).sum(),'v0',np.argmax(s),'c',M['V'][s].mean(0).round(2),'e',(M['V'][s].max(0)-M['V'][s].min(0)).round(2),'col',col)

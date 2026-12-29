"""turn the sculpts' object-space normal maps into tangent space so skinned pieces light right; AO rides in blue"""
import numpy as np
from PIL import Image
from bins import O
nz=lambda v: v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def tangents(M):
    V,U,F,N=M['V'],M['U'],M['F'],nz(M['N']); a,b,c=(V[F[:,i]] for i in range(3)); u=U[F]; e1,e2=b-a,c-a; d1,d2=u[:,1]-u[:,0],u[:,2]-u[:,0]
    det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; s=np.sign(det); r=1/np.where(np.abs(det)<1e-12,1e-12,det); T=(e1*d2[:,1:2]-e2*d1[:,1:2])*r[:,None]; Bt=(e2*d1[:,0:1]-e1*d2[:,0:1])*r[:,None]
    A=np.linalg.norm(np.cross(e1,e2),axis=1)[:,None]; t=np.zeros_like(V); bt=np.zeros_like(V)
    for i in range(3): np.add.at(t,F[:,i],nz(T)*A); np.add.at(bt,F[:,i],nz(Bt)*A)
    t=t-N*(t*N).sum(1,keepdims=True); bad=np.linalg.norm(t,axis=1)<1e-9; t[bad]=np.cross(N[bad],[.3,.5,.8]); t=nz(t); w=np.where((np.cross(N,t)*bt).sum(1)<0,-1.,1.); return N.astype('f4'),np.concatenate([t,w[:,None]],1).astype('f4')
def raster(M,res):
    """per texel: triangle id and barycentrics"""
    U,F=M['U'],M['F']; tid=np.full((res,res),-1,np.int32); bc=np.zeros((res,res,3),'f4')
    p=U[F]*res-.5
    for k,t in enumerate(p):
        x0,y0=np.floor(t.min(0)).astype(int)-1; x1,y1=np.ceil(t.max(0)).astype(int)+1; x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,res-1),min(y1,res-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); d=(t[1,1]-t[2,1])*(t[0,0]-t[2,0])+(t[2,0]-t[1,0])*(t[0,1]-t[2,1])
        if abs(d)<1e-9: continue
        a=((t[1,1]-t[2,1])*(X-t[2,0])+(t[2,0]-t[1,0])*(Y-t[2,1]))/d; b=((t[2,1]-t[0,1])*(X-t[2,0])+(t[0,0]-t[2,0])*(Y-t[2,1]))/d; c=1-a-b; q=np.stack([a,b,c],-1); m=np.minimum(np.minimum(a,b),c); e=1.2/max(np.sqrt(abs(d)),1.); inn=m>=-1e-4
        T=tid[y0:y1+1,x0:x1+1]; ok=inn|((m>-max(e,.02)*2)&(T<0)); T[ok]=k; bc[y0:y1+1,x0:x1+1][ok]=np.clip(q,0,1)[ok]
    return tid,bc/np.maximum(bc.sum(-1,keepdims=True),1e-6)
def nao(M,name,res,calm=False):
    N,T=M['N2'],M['T']; im=Image.open(O+name+'_nrm.png'); a=np.asarray(im.convert('RGB').resize((res,res),Image.BOX)).astype('f4')/255*2-1; ao=np.asarray(Image.open(O+name+'_orm.png').convert('RGB').resize((res,res),Image.BOX))[...,0]
    tid,bc=raster(M,res); ok=tid>=0; f=M['F'][tid[ok]]; w=bc[ok]; n=nz((N[f]*w[...,None]).sum(1)); t=nz((T[f][...,:3]*w[...,None]).sum(1)); b=np.cross(n,t)*np.sign((T[f][...,3]*w).sum(1))[:,None]; b=nz(b); o=nz(a[ok])
    out=np.zeros((res,res,3),np.uint8); out[...,0]=out[...,1]=128; out[...,2]=ao; x=(o*t).sum(1); y=(o*b).sum(1); z=(o*n).sum(1); bad=z<.05; x[bad]*=.3; y[bad]*=.3
    if calm: k=np.clip((z-.25)/.45,0,1); x*=k; y*=k                      # few-triangle faces: a normal that leans too far is a fold, not a wrinkle
    q=np.stack([x,y],1); out[ok,:2]=np.clip(np.round((q*.5+.5)*255),0,255); return Image.fromarray(out)

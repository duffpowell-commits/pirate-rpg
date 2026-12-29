"""the ship rooms: one carved hull they share, what each room is for, and the thing you buy for it, each its own file.
the ring that says stand here comes along too.
python3 rooms.py hi|lo   (same SALT_MODELS and SALT_OUT as place.py)"""
import numpy as np, sys, os
from PIL import Image
from bins import load,O
from rig import GLB
import tang
SZ=dict(hi=dict(shell=1024,fit=512,room=1024),lo=dict(shell=512,fit=256,room=512))
ROOMS='cabin chart hold galley quarters bilge'.split()
WHAT=dict(shell='shell',**{r:'room' for r in ROOMS},**{r+'_fit':'fit' for r in ROOMS},mark='fit')
SRC=dict(cabin_fit='p14_lamp',mark='p16_mark')
if __name__=='__main__':
    t=sys.argv[1]; out=os.path.join(os.environ.get('SALT_OUT','/tmp/salt'),t); os.makedirs(out,exist_ok=True)
    for n,kind in WHAT.items():
        src=f'{t}_{SRC.get(n,"p14_"+n)}'; M=load(src); N,T=tang.tangents(M); M['N2'],M['T']=N,T; G=GLB(); at=dict(POSITION=G.acc(M['V'].astype('<f4'),5126,'VEC3',34962,True),NORMAL=G.acc(N,5126,'VEC3',34962),TANGENT=G.acc(T,5126,'VEC4',34962),TEXCOORD_0=G.acc(M['U'].astype('<f4'),5126,'VEC2',34962))
        G.j['meshes'].append(dict(name=n,primitives=[dict(attributes=at,indices=G.acc(M['F'][:,::-1].astype('<u4').reshape(-1),5125,'SCALAR',34963))])); G.j['nodes'].append(dict(name=n,mesh=0)); G.j['scenes'][0]['nodes'].append(0); del G.j['skins']; G.save(f'{out}/room_{n}.glb')
        s=SZ[t][kind]; im=Image.open(O+src+'_col.png').convert('RGBA'); a=np.asarray(im)[...,3]; c=im.convert('RGB').resize((s,s),Image.LANCZOS)
        if a.max()>8: c.putalpha(Image.fromarray(255-a).resize((s,s),Image.LANCZOS))      # what is lit sits just under full alpha
        c.save(f'{out}/{n}_room_col.png'); tang.nao(M,src,min(s,512)).save(f'{out}/{n}_room_nao.png'); print(n,t,'tris',len(M['F']),'lit',int(a.min()),s)

"""the approved studio mark without the black square it sits on, for screens that aren't black.
only the outside is cut away: the drawing itself is untouched. python3 tools/salt/studio_mark.py"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
i=Image.open('branding/studio_logo.webp').convert('RGB'); a=np.asarray(i).astype(float); H,W=a.shape[:2]
y,x=np.mgrid[:H,:W]; dark=a.max(2)<34; lab,_=nd.label(dark); edge=np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])); out=np.isin(lab,edge[edge>0])
keep=nd.binary_dilation(~out,iterations=3)|(np.hypot((x-320)/280,(y-319)/317)<1); keep=nd.binary_fill_holes(keep)      # a thin dark rim keeps the gold crisp on a pale sky
lab,n=nd.label(keep); keep=lab==1+np.argmax(nd.sum(keep,lab,range(1,n+1)))
al=np.clip(nd.gaussian_filter(keep.astype(float),1.1),0,1); o=Image.fromarray(np.dstack([a,al*255]).round().astype(np.uint8),'RGBA')
o.resize((512,512),Image.LANCZOS).save('branding/studio_mark.webp',quality=92,method=6,exact=True)

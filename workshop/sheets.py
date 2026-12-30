# adds Mrs. Vane's blanket (bodies/vane.py) and the pillow to the two morgue sheets that sheets.js takes out of the browser game
import json,numpy as np
from scipy.ndimage import gaussian_filter
d=json.load(open('sheets.json'))
nx,ny=131,73;x=np.linspace(-.31,.31,nx);z=np.linspace(-.21,.21,ny);X,Z=np.meshgrid(x,z)
f=lambda q:np.clip(1-np.abs(q)**3.2,0,1)**.5
H=.15*f(X/.31)*f(Z/.21);H-=.042*np.exp(-((X/.10)**2+((Z+.01)/.105)**2))
r=np.random.default_rng(4);n=gaussian_filter(r.normal(size=H.shape),(5,9));n/=n.std();H-=.0045*np.abs(n)*f(X/.31);H=np.maximum(H,0)
d['pillow']=[round(float(v),5) for v in np.stack([X,H,Z],-1).ravel()]
q=np.array(json.load(open('bodies/blanket.json'))['vane']).reshape(131,73,3).transpose(1,0,2);d['vane']=[float(v) for v in q[::-1].ravel()]
json.dump(d,open('sheets.json','w'))

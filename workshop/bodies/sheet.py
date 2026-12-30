import json,numpy as np,base64,os
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
v=np.array(json.load(open(HERE+'ruth.json')));nx,nz=131,73;L,Wd=2.22,1.36
print(v.min(0),v.max(0))
x=.807-v[:,1];z=v[:,0];h=v[:,2]-np.percentile(v[:,2],1)+.01
H=np.zeros((nz,nx));i=np.round((x+L/2)/L*(nx-1)).astype(int).clip(0,nx-1);j=np.round((z+Wd/2)/Wd*(nz-1)).astype(int).clip(0,nz-1);np.maximum.at(H,(j,i),h)
def nb(A):
    E=np.pad(A,1,mode='edge');return .25*(E[:-2,1:-1]+E[2:,1:-1]+E[1:-1,:-2]+E[1:-1,2:])
def nbmax(A):
    E=np.pad(A,1);return np.maximum.reduce([E[:-2,1:-1],E[2:,1:-1],E[1:-1,:-2],E[1:-1,2:]])
for _ in range(3):
    k=(H<.6*nbmax(H))&(nb(H)>.5*nbmax(H));H=np.where(k,nb(H),H)
base=H.copy();D=H.copy()
for _ in range(120):D=np.maximum(base,nb(D)-.00035)
for _ in range(4):D=.4*D+.6*nb(D)
r=np.random.default_rng(4)
def ridg(sx,sz):
    n=r.standard_normal((nz,nx));fx=np.fft.fftfreq(nx);fz=np.fft.fftfreq(nz)[:,None];n=np.fft.ifft2(np.fft.fft2(n)*np.exp(-((fx*sx)**2+(fz*sz)**2)*12)).real;return np.exp(-np.abs(n/n.std())*1.8)
g=np.hypot(*np.gradient(D));D=D+(.006*ridg(5,9)+.004*ridg(3,6))*(1+g*30).clip(0,2);D=.6*D+.4*nb(D);print(D.max())
open(HERE+'../../the-last-examination/js/people/sheet.js','w').write('window.SHEET="'+base64.b64encode((D/.4*255).clip(0,255).astype('u1').tobytes()).decode()+'";\n')

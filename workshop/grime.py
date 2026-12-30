# soft masks for dirt, stains, shadows and scratches (one byte per pixel, 256 x 256)
import numpy as np,zstandard,base64
from scipy.ndimage import gaussian_filter as gf
from PIL import Image
R=np.random.default_rng(11);N=256;Y,X=np.mgrid[0:N,0:N];x=(X+.5)/N*2-1;y=(Y+.5)/N*2-1;r=np.hypot(x,y);c=lambda a:np.clip(a,0,1)
def fbm(s=48,o=5):
    a=np.zeros((N,N));w=1
    for i in range(o):n=gf(R.normal(size=(N,N)),max(s/2**i,.6),mode='wrap');a+=w*n/n.std();w*=.55
    return a/a.std()
M={}
def blobs(k,n,lo,hi,sp=.8):
    a=np.zeros((N,N))
    for _ in range(n):
        cx,cy=R.normal(0,sp*.45,2);q=R.uniform(lo,hi);d=np.hypot(x-cx,(y-cy)*R.uniform(.8,1.3))/q;a=np.maximum(a,c((1-d)*6)*R.uniform(.5,1))
    return a
rr=r+.13*fbm(40);ring=np.exp(-((rr-.72)/.035)**2)+.6*np.exp(-((rr-.5)/.03)**2);M['stain']=c(ring*.75*c(.7+.4*fbm(30))+.32*c((.74-rr)*5)*c(.7+.3*fbm(20)))*c((1-r)*8)
a=np.zeros((N,N))
for _ in range(26):
    cx=R.uniform(10,N-10);L=R.uniform(.25,1)*N;w=R.uniform(1.2,5);px=cx+gf(R.normal(size=N),30)*30;f=np.exp(-((X-px[:,None])/w)**2)*c(1-Y/L)**.7*c(Y/8);a=np.maximum(a,f*R.uniform(.25,.9))
M['streak']=c(a*c(.8+.25*fbm(12)))
a=np.zeros((N,N))
for _ in range(34):
    cx,cy=R.uniform(-1,1,2)*3;q=R.uniform(2,5);t0=np.arctan2(-cy,-cx)+R.uniform(-.2,.2);t=np.arctan2(y-cy,x-cx);d=np.hypot(x-cx,y-cy)-np.hypot(cx,cy)+R.uniform(-.5,.5);a=np.maximum(a,np.exp(-(d/.008)**2)*np.exp(-((t-t0)/R.uniform(.05,.2))**2)*R.uniform(.3,1))
M['scuff']=c(a*c((1-r)*3)+.12*c(fbm(30)-.4)*c((1-r)*2))
q=np.maximum(np.abs(x)-.55,0)**2+np.maximum(np.abs(y)-.55,0)**2;M['shadow']=c(1-np.sqrt(q)/.45)**1.7
M['edge']=c(((y+1)/2)**3.2*(.75+.3*fbm(20))+.25*c(fbm(12)-.8)*((y+1)/2)**1.3)
M['splat']=c(blobs(0,16,.02,.13)+.8*blobs(0,60,.006,.03,1.2))*c(.85+.15*fbm(8))
a=np.zeros((N,N))
def walk(px,py,t,L,w):
    for _ in range(int(L)):
        t+=R.normal(0,.13);px+=np.cos(t);py+=np.sin(t)
        if not(1<px<N-2 and 1<py<N-2):return
        a[int(py),int(px)]=max(a[int(py),int(px)],w)
        if R.random()<.007 and w>.3:walk(px,py,t+R.choice([-.9,.9]),L*.45,w*.65)
walk(70,40,1.0,330,1);walk(70,40,2.6,60,.7);iy,ix=np.nonzero(a);a=np.roll(a,(128-(iy.min()+iy.max())//2,128-(ix.min()+ix.max())//2),(0,1));M['crack']=c(gf(a,.6)*2.1+gf(a,2.5)*.5)
M['dirt']=c(.55*c(fbm(44)*.6+.35)+.25*c(fbm(10)-.5))*c((1-r)*2.2)
M['puddle']=c((.62-r-.12*fbm(50,3))*14)
a=np.zeros((N,N));el=lambda cx,cy,w,h,t:c((1-np.hypot(((x-cx)*np.cos(t)+(y-cy)*np.sin(t))/w,(-(x-cx)*np.sin(t)+(y-cy)*np.cos(t))/h))*5)
for cx,cy,w,h,t in((0,.38,.3,.3,0),(-.3,-.28,.075,.3,-.2),(-.1,-.42,.078,.34,-.06),(.11,-.4,.078,.33,.07),(.31,-.24,.07,.27,.22),(-.47,.2,.08,.26,-.9)):a=np.maximum(a,el(cx,cy,w,h,t))
M['hand']=c(a*c(.55+.45*fbm(9))*(.7+.3*np.sin((Y+3*np.sin(X/14))*1.5)))
a=np.zeros((N,N));th=np.arctan2(y+1,x+1);d=np.hypot(x+1,y+1)
for i in range(11):a=np.maximum(a,np.exp(-((th-i*np.pi/20)*d/.007)**2)*c((1.7-d+.12*np.sin(i*7))*8))
for i in range(12):q=.14+i*.13;sag=.05*np.cos(th*20);a=np.maximum(a,.8*np.exp(-((d-q-sag*q*.6)/.007)**2)*(d<1.65))
M['web']=c(a*.8+gf(a,2)*.3)
M['grain']=c(.5+.22*R.normal(size=(N,N)))
names=list(M);raw=b''.join((M[k]*255).astype('u1').tobytes() for k in names);b=base64.b64encode(zstandard.ZstdCompressor(level=19).compress(raw)).decode();print(names,len(b)//1024,'KB');import glob,os
for f in glob.glob('grimedata/*'):os.remove(f)
os.makedirs('grimedata',exist_ok=True);P=[b[i:i+190000] for i in range(0,len(b),190000)]
for i,p in enumerate(P):open(f'grimedata/{i+1}.luau','w').write('return "'+p+'"\n')
open('grimedata/Info.luau','w').write('-- Masks for dirt and shadows, 256 x 256 each, one byte per pixel\nreturn { chunks = %d, size = 256, names = {%s} }\n'%(len(P),','.join('"'+k+'"' for k in names)))
im=Image.new('L',(256*7,512))
for i,k in enumerate(names):im.paste(Image.fromarray((M[k]*255).astype('u1')),(i%7*256,i//7*256))
im.save('grime.png')

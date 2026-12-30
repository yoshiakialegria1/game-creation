# Hester Vane, 90, in the last bed of the Tallow Road Home: head and arms over the blanket, and the blanket itself
import os,sys,re
HERE=os.path.dirname(os.path.abspath(__file__))+'/';os.environ['OUT']=HERE+'js/'
from bake import *
F0=HERE
def uni(k):return np.array(k)/np.linalg.norm(k)
def between(a,b):
    a,b=uni(a),uni(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c+1e-9)
def axis(v,a):
    v=uni(v);K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
FXU='expression/units/caucasian/'
V=human('female',1,-.55,-.6,-.25,{'cheek/*-cheek-volume-decr':.45,'eyes/*-eye-bag-incr':.55,'head/head-oval':.35,'head/head-age-incr':.5,'mouth/mouth-upperlip-volume-decr':.5,'mouth/mouth-lowerlip-volume-decr':.4,'mouth/mouth-laugh-lines-in':.4,'nose/nose-scale-vert-incr':.2,'eyes/*-eye-eyefold-down':.35,FXU+'eye-left-closure':.22,FXU+'eye-right-closure':.22,FXU+'mouth-corner-puller':.55,FXU+'eyebrows-left-inner-up':.25,FXU+'eyebrows-right-inner-up':.25})
HAIR=os.environ.get('HAIR','long01')
m=Man(V);kh=m.hide.copy();m.proxy('proxies/hair/'+HAIR,'hair');m.hide=kh
TI=np.array(G['helper-tights']);hand=W[:,[KI[n] for n in keep if n.startswith(('wrist','finger'))]].sum(1);ny=V[rig[names.index('neck01')]['head']].mean(0)[1];hy=V[rig[names.index('upperleg01.L')]['head']].mean(0)[1]
ok=(V[:,1]>hy-3)&(V[:,1]<ny+.02)&(hand<.35);F=TI[ok[TI].all(1)];P=V.copy();E=np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]);E=np.vstack([E,E[:,::-1]])
for _ in range(9):
    a=np.zeros_like(P);c=np.zeros(nv);np.add.at(a,E[:,0],P[E[:,1]]);np.add.at(c,E[:,0],1);k=c>0;P[k]=.6*P[k]+.4*a[k]/c[k,None]
N=normals(P,F);P+=N*.17;ang=np.arctan2(P[:,2]-.3,P[:,0]);uv=np.stack([(ang/np.pi*.5+.5)%1,((P[:,1]+8)/16).clip(0,1)],1);m.part('gown',P,F,uv,W)
lo_=W[:,[KI[n] for n in keep if n.startswith(('lowerarm','wrist','finger'))]].sum(1)
hid=np.zeros(nv,bool);hid[:13380]=(V[:13380,1]<ny-.75)&(hand[:13380]<.03);m.body(hid);m.proxy('eye','eye');m.proxy('proxies/eyebrows/eyebrow001','brow');m.proxy('proxies/eyelashes/eyelashes01','lash',morph=True);ey=V[rig[names.index('eye.L')]['head']].mean(0)
h,hn=hairtex('proxies/hair/'+HAIR+'.webp',1024,(204,200,192),flat=.93,streak=.07)
r=np.random.default_rng(3);S=512;yy,xx=np.mgrid[0:S,0:S];cl=np.full((S,S),1.);n=fblur(r.standard_normal((S,S)),1.2);cl+=.02*n/n.std();st=(np.abs((xx*22/S)%1-.5)<.07)
for sx,sy,a in((40,12,.05),(16,30,.05),(8,9,.025)):n=fblur(r.standard_normal((S,S)),(sy,sx));cl+=a*np.abs(n/n.std())-a
gown=cl[...,None]*np.array([198,192,178]);gown[st]=(cl[...,None]*np.array([150,160,176]))[st];gown=Image.fromarray(gown.clip(0,255).astype('u1'))
m.save(os.environ.get('NAME','Vane').lower(),{'hair':(h,'PNG',80),'hairN':(hn,'JPEG',85),'skin':(tone(im('skins/old_caucasian_female.jpg',2048),.50,1.12,(1,.985,.965)),'JPEG',88),'eye':(eye('ice'),'JPEG',85),'brow':(im('proxies/eyebrows/eyebrow001.webp',256,'RGBA'),'PNG',80),'lash':(im('proxies/eyelashes/eyelashes01.webp',256,'RGBA'),'PNG',80),'gown':(gown,'JPEG',88)},{'eye':[round(float(x)*.1,4) for x in ey]})
# ---- lying on her back, the head on a pillow, both hands on the turned-down sheet
y0=min(p['p'][:,1].min() for p in m.parts if p['name']=='skin');y0=V[:13380,1].min()
J=np.array([V[rig[names.index(n)]['head']].mean(0) if len(rig[names.index(n)]['head']) else np.zeros(3) for n in keep]);J[:,1]-=y0;J*=.1
pa=[KI[anc(par[n])] if par[n] else -1 for n in keep];R=[None]*len(keep);T=np.zeros((len(keep),3));L={n:np.eye(3) for n in keep};AIM={}
def aim(b,c,x,y,z):AIM[b]=between(J[KI[c]]-J[KI[b]],[x,y,z])
for n,a in(('spine01',.07),('spine02',.06),('neck01',.12),('neck02',.08),('neck03',.06),('head',.08)):
    if n in KI:L[n]=axis((1,0,0),a)
L['head']=axis((0,1,0),.30)@L['head'] # turned a little toward the chair
for s,k in(('.L',1),('.R',-1)):
    if k==1:aim('upperarm01'+s,'lowerarm01'+s,k*.42,-1,.20);aim('lowerarm01'+s,'wrist'+s,-k*.80,-.42,.34);aim('wrist'+s,'finger3-1'+s,-k*.95,-.25,-.10)
    else:aim('upperarm01'+s,'lowerarm01'+s,k*.40,-1,.18);aim('lowerarm01'+s,'wrist'+s,-k*.62,-.66,.30);aim('wrist'+s,'finger3-1'+s,-k*.85,-.45,-.12)
    aim('upperleg01'+s,'lowerleg01'+s,k*.05,-1,.03);aim('lowerleg01'+s,'foot'+s,k*.04,-1,-.04)
    for f in range(2,6):
        for j in range(1,4):
            n=f'finger{f}-{j}{s}'
            if n in KI:L[n]=axis((0,1,0),-k*.30*(1 if j>1 else .6)*(1+(f-3)*.12)) if 0 else axis((0,0,-k),-.32*(1 if j>1 else .5)*(1+(f-3)*.15))
for i,n in enumerate(keep):
    P0=R[pa[i]] if pa[i]>=0 else np.eye(3);R[i]=AIM[n] if n in AIM else P0@L[n];T[i]=(T[pa[i]]+P0@(J[i]-J[pa[i]])) if pa[i]>=0 else J[i]
R=np.array(R)
D_=json.loads(re.match(r'.*?=(\{.*\});\s*$',open(OUT+os.environ.get('NAME','Vane').lower()+'.js').read(),re.S).group(1));tx=D_['tex'];out=[]
hexl=lambda h:[float((lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4)(((h>>s)&255)/255)) for s in(16,8,0)]
col={'skin':0xece0d8,'eye':0xb9b6b2,'cornea':0xffffff,'brow':0x9a958c,'lash':0x5a5650,'hair':0xffffff,'gown':0xffffff}
pts={}
for p in m.parts:
    q=p['p'].copy();q[:,1]-=y0;q*=.1;o=np.zeros_like(q)
    for k in range(4):
        b=p['si'][:,k];w=p['sw'][:,k:k+1];o+=w*(np.einsum('nij,nj->ni',R[b],q-J[b])+T[b])
    p['o']=o;p['arm']=sum(p['sw'][:,k]*lo_a for k,lo_a in[(k,np.isin(p['si'][:,k],[KI[n] for n in keep if n.startswith(('upperarm','lowerarm','wrist','finger','shoulder'))])) for k in range(4)])
top=max(p['o'][:,1].max() for p in m.parts if p['name']=='skin');print('height',round(top,3),'neck y',round(float(T[KI['neck01']][1]),3))
# ---- the blanket: laid over the body, and hanging down at the sides. In the frame of the bed: across, up, toward the head
body=np.vstack([p['o'][p['arm']<.25] for p in m.parts if p['name'] in('skin','gown')]);full=V[:13380].copy();full[:,1]-=y0;full*=.1;o=np.zeros_like(full)
si=np.argsort(-W[:13380],1)[:,:4];sw=np.take_along_axis(W[:13380],si,1);sw/=sw.sum(1,keepdims=True)
for k in range(4):b=si[:,k];o+=sw[:,k:k+1]*(np.einsum('nij,nj->ni',R[b],full-J[b])+T[b])
ar=np.isin(si,[KI[n] for n in keep if n.startswith(('upperarm','lowerarm','wrist','finger'))]);arm=(sw*ar).sum(1);body=np.vstack([body,o[arm<.25]])
back=np.percentile(body[(body[:,1]>.55*top)&(body[:,1]<.8*top)][:,2],1);FL=back+.02 # the mattress
nx,ny=73,131;edge=.695*top;u=np.linspace(-.55,.55,nx);v=np.linspace(-.12,edge,ny);H=np.full((ny,nx),FL)
from scipy.ndimage import maximum_filter,gaussian_filter
for x,y,z in body:
    if y>edge+.03:continue
    i=(x+.55)/1.1*(nx-1);j=(y+.12)/(edge+.12)*(ny-1)
    for a in range(int(i)-2,int(i)+3):
        for b in range(int(j)-3,int(j)+4):
            if 0<=a<nx and 0<=b<ny:H[b,a]=max(H[b,a],z)
B=H.copy();H=gaussian_filter(maximum_filter(H,(7,5)),(5,3.6))
for _ in range(3):H=gaussian_filter(H+maximum_filter(np.clip(B-H,0,None),(7,5))*.8,(2.6,1.9))
H+=.012
r=np.random.default_rng(11);U_,V_=np.meshgrid(u,v)
def fold(sy,sx,seed):
    n=gaussian_filter(np.random.default_rng(seed).normal(size=(ny,nx)),(sy,sx));n/=n.std();return -np.abs(n)
H+=.0075*fold(16,3.2,1)+.006*fold(5,9,2)+.003*fold(2.5,2.5,3)+.014
H=np.maximum(H,FL+.006)
tu=np.clip((v-(edge-.21))/.02,0,1)[:,None];H+=.012*tu # the sheet, turned down over the blanket
H-=.022*np.clip((v-(edge-.012))/.012,0,1)[:,None] # and its rounded edge
# the sides: over the edge of the mattress and straight down
X=np.sign(U_)*np.minimum(np.abs(U_),.435+.006*np.sin(V_*13)+.004*np.sin(V_*29+1));dn=np.clip(np.abs(U_)-.435,0,None);Z=H-np.where(dn>0,dn*2.1,0);X+=np.sign(U_)*np.where(dn>0,.034+.012*np.sin(V_*24+U_*4)*np.clip(dn/.09,0,1),0)
gr=np.stack([X,V_*np.ones_like(X),Z],-1)
def lie(p): # from standing to lying: up is toward the head of the bed, forward is up
    return np.stack([-p[...,0],p[...,2]-FL,p[...,1]],-1)
json.dump(dict(vane=[round(float(x),5) for x in lie(gr).ravel()]),open(F0+'blanket.json','w'));print('blanket',lie(gr).reshape(-1,3).min(0),lie(gr).reshape(-1,3).max(0),'FL',FL)
S=768;yy,xx=np.mgrid[0:S,0:S];q=np.random.default_rng(6);n=fblur(q.standard_normal((S,S)),1.);n/=n.std();wv=.03*np.sin(xx*2*np.pi/4)+.03*np.sin(yy*2*np.pi/4);w=1+.05*n+wv;t=yy/S;bl=w[...,None]*np.array([112,106,96.]);band=((t>.10)&(t<.115))|((t>.125)&(t<.16))|((t>.17)&(t<.185));bl[band]=(w[...,None]*np.array([74,84,104.]))[band]
band=((t>.66)&(t<.675))|((t>.685)&(t<.72))|((t>.73)&(t<.745));bl[band]=(w[...,None]*np.array([74,84,104.]))[band]
f0=(edge-.21+.12)/(edge+.12);sh=t>f0;bl[sh]=((1+.012*n)[...,None]*np.array([198,194,184.]))[sh];e=(t>f0-.004)&(t<f0+.004);bl[e]*=.72;Image.fromarray(bl.transpose(1,0,2).clip(0,255).astype('u1')).save(F0+'blanket.png')
for p in m.parts:
    n=p['name'];o=p['o'];t=p['t'].reshape(-1,3);keepf=(o[t][:,:,1].min(1)>edge-.16)|(p['arm'][t].max(1)>.3);t=t[keepf];src=tx.get(n)
    out.append(dict(nm=n,pos=[round(float(x),5) for x in o.ravel()],uv=[round(float(x),5) for x in (p['uv']%1.00001).ravel()],ix=t.ravel().tolist(),src=src,c=hexl(col[n]),op=.1 if n=='cornea' else 1))
json.dump(dict(parts=out,FL=FL,top=float(top),edge=float(edge)),open(F0+os.environ.get('NAME','Vane')+'.json','w'));print('FL',round(FL,4),'top',round(top,3),'edge',round(edge,3),{p['nm']:len(p['ix'])//3 for p in out})

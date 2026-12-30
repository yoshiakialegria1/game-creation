# the Mercers: Daniel, Nell and Theo. Clothed bodies, posed to hold a torch, with the weights that say which piece moves with which joint
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__))+'/';os.environ['OUT']=HERE+'js/'
from bake import *
F0=HERE
who=sys.argv[1]
def uni(k):return np.array(k)/np.linalg.norm(k)
def between(a,b):
    a,b=uni(a),uni(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c+1e-9)
def axis(v,a):
    v=uni(v);K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def cloth(path,size,f):
    a=np.asarray(im(path,size,'RGB'),float);return Image.fromarray(f(a).clip(0,255).astype('u1'))
FXU='expression/units/caucasian/'
def common(m,brow,lash='eyelashes01'):
    H=hands(m.V);H[13380:]=False;m.shell('glove',H,.018);m.body(H);m.proxy('eye','eye');m.proxy('proxies/eyebrows/'+brow,'brow');m.proxy('proxies/eyelashes/'+lash,'lash',morph=True)
def yarn(rgb,rib=0):
    # flat colour with the light and shade of the cloth kept
    def f(a):
        l=a.mean(2);h,w=l.shape;bl=fblur(l,h/90);n=np.random.default_rng(4).standard_normal((h,w));n=fblur(n,1.1);n/=n.std();return np.array(rgb)[None,None]*(1+n[...,None]*.02)
    return f
if who=='Daniel':
    V=human('male',.34,0,.05,.2,{'head/head-oval':.4,'nose/nose-scale-horiz-decr':.2,'eyes/*-eye-bag-incr':.25});src='daniel'
    medic('daniel',V,tone(im('skins/middleage_caucasian_male.jpg',1024),.62,.82,(1,.985,.96)),'brown','eyebrow012',('short02',(58,50,44)))
elif who=='Nell':
    V=human('female',0,-.1,-.12,.12,{'head/head-oval':.5,'nose/nose-scale-horiz-decr':.3,'cheek/*-cheek-volume-incr':.2,'mouth/mouth-scale-vert-incr':.1},kid=.12)
    m=Man(V);m.proxy('proxies/clothes/male_casualsuit03','suit');m.proxy('proxies/clothes/shoes02','shoe');kh=m.hide.copy();m.proxy('proxies/hair/ponytail01','hair');m.hide=kh;common(m,'eyebrow001','eyelashes02');ey=V[rig[names.index('eye.L')]['head']].mean(0)
    def tex(a):
        h,w=a.shape[:2];yy,xx=np.mgrid[0:h,0:w]/np.array([h,w])[:,None,None];jeans=(yy<.585)&(xx>.085)&(xx<.80);sh=yarn((138,100,42))(a);l=a.mean(2,keepdims=True);j=l*np.array([.42,.46,.58])*.62+6;return np.where(jeans[...,None],j,sh)
    s=cloth('proxies/clothes/male_casualsuit03.webp',1024,tex);h,hn=hairtex('proxies/hair/ponytail01.webp',1024,(92,58,34),flat=.9)
    m.save('nell',{'hair':(h,'PNG',80),'hairN':(hn,'JPEG',85),'skin':(tone(im('skins/young_caucasian_female.jpg',1024),.7,.84,(1,.985,.965)),'JPEG',85),'eye':(eye('green'),'JPEG',85),'brow':(im('proxies/eyebrows/eyebrow001.webp',256,'RGBA'),'PNG',80),'lash':(im('proxies/eyelashes/eyelashes02.webp',256,'RGBA'),'PNG',80),'suit':(s,'JPEG',88),'suitN':(wrinkle(im('proxies/clothes/male_casualsuit03_normal.webp',1024),1024,.4,6),'JPEG',85),'shoe':(im('proxies/clothes/shoes02.webp',512),'JPEG',85)},{'eye':[round(float(x)*.1,4) for x in ey]})
else:
    V=human('male',0,-.25,-.3,.1,{'head/head-oval':.3,'nose/nose-scale-vert-decr':.3,'cheek/*-cheek-volume-incr':.3},kid=.36)
    m=Man(V);m.proxy('proxies/clothes/male_casualsuit05','suit');m.proxy('proxies/clothes/shoes05','shoe');ey=V[rig[names.index('eye.L')]['head']].mean(0);kh=m.hide.copy();m.proxy('proxies/hair/short03','hair');m.hide=kh;common(m,'eyebrow004')
    def tex(a):
        h,w=a.shape[:2];yy,xx=np.mgrid[0:h,0:w]/np.array([h,w])[:,None,None];l=a.mean(2);red=fblur((a[...,0]-a[...,1]).clip(0),6)>5;jeans=(yy>.55)&(xx<.62);sh=yarn((122,26,24))(a);l3=l[...,None];j=l3*np.array([.42,.46,.58])*.5+6;v=l3*np.array([.42,.46,.52])*1.15+4;return np.where(jeans[...,None],j,np.where(red[...,None],sh,v))
    s=cloth('proxies/clothes/male_casualsuit05.webp',1024,tex);h,hn=hairtex('proxies/hair/short03.webp',1024,(58,40,28))
    m.save('theo',{'hair':(h,'PNG',80),'hairN':(hn,'JPEG',85),'skin':(tone(im('skins/young_caucasian_male.jpg',1024),.68,.88,(1,.985,.965)),'JPEG',85),'eye':(eye('brown'),'JPEG',85),'brow':(im('proxies/eyebrows/eyebrow004.webp',256,'RGBA'),'PNG',80),'lash':(im('proxies/eyelashes/eyelashes01.webp',256,'RGBA'),'PNG',80),'suit':(s,'JPEG',88),'suitN':(wrinkle(im('proxies/clothes/male_casualsuit05_normal.webp',1024),1024,.4,7),'JPEG',85),'shoe':(im('proxies/clothes/shoes05.webp',512),'JPEG',85)},{'eye':[round(float(x)*.1,4) for x in ey]})
# ---- stand, one arm loose and the other bent to hold a torch
m=LAST[0];V=m.V;y0=min(p['p'][:,1].min() for p in m.parts)
J=np.array([V[rig[names.index(n)]['head']].mean(0) if len(rig[names.index(n)]['head']) else np.zeros(3) for n in keep]);J[:,1]-=y0;J*=.1
pa=[KI[anc(par[n])] if par[n] else -1 for n in keep];R=[None]*len(keep);T=np.zeros((len(keep),3));L={n:np.eye(3) for n in keep};AIM={}
def aim(b,c,x,y,z):AIM[b]=between(J[KI[c]]-J[KI[b]],[x,y,z])
for s,k in(('.L',1),('.R',-1)):
    if s=='.L':aim('upperarm01'+s,'lowerarm01'+s,k*.17,-1,.02);aim('lowerarm01'+s,'wrist'+s,k*.05,-1,.2);aim('wrist'+s,'finger3-1'+s,k*.0,-1,.16)
    else:aim('upperarm01'+s,'lowerarm01'+s,k*.2,-1,.10);aim('lowerarm01'+s,'wrist'+s,k*-.05,-.66,.76);aim('wrist'+s,'finger3-1'+s,k*-.03,-.6,.8)
    aim('upperleg01'+s,'lowerleg01'+s,k*.035,-1,.0);aim('lowerleg01'+s,'foot'+s,k*.03,-1,-.03)
    a=.34 if s=='.L' else 1.42
    for f in range(2,6):
        for j in range(1,4):
            n=f'finger{f}-{j}{s}'
            if n in KI:L[n]=axis((0,0,-k) if s=='.L' else (0,0,-k),-a*(.7 if j==1 else 1)*(1+(f-3)*(.12 if s=='.L' else .03)))
    n='finger1-2'+s
    if n in KI:L[n]=axis((0,1,0),k*-(.4 if s=='.L' else .75))
for i,n in enumerate(keep):
    P0=R[pa[i]] if pa[i]>=0 else np.eye(3);R[i]=AIM[n] if n in AIM else P0@L[n];T[i]=(T[pa[i]]+P0@(J[i]-J[pa[i]])) if pa[i]>=0 else J[i]
R=np.array(R)
SEG=['torso','head','uaL','faL','uaR','faR','thL','shL','ftL','thR','shR','ftR']
def seg(n):
    b=n.split('.')[0].rstrip('0123456789-');s='L' if n.endswith('.L') else 'R'
    if n in('head','jaw','eye.L','eye.R','neck03','neck02'):return 'head'
    if b=='upperarm':return 'ua'+s
    if b in('lowerarm','wrist','finger'):return 'fa'+s
    if b=='upperleg':return 'th'+s
    if b=='lowerleg':return 'sh'+s
    if b=='foot':return 'ft'+s
    return 'torso'
SM=np.zeros((len(keep),len(SEG)))
for i,n in enumerate(keep):SM[i,SEG.index(seg(n))]=1
import re
D_=json.loads(re.match(r'.*?=(\{.*\});\s*$',open(OUT+who.lower()+'.js').read(),re.S).group(1));tx=D_['tex'];out=[];COL=dict(Daniel=dict(scrub=(.022,.044,.063)))
hexl=lambda h:[float((lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4)(((h>>s)&255)/255)) for s in(16,8,0)]
col={'skin':0xd2c8c2,'eye':0xb9b6b2,'cornea':0xffffff,'brow':{'Daniel':0x6a5f55,'Nell':0x5a4030,'Theo':0x4a382c}[who],'lash':0x222222,'hair':0xffffff,'scrub':0x2a3c47,'cap':0x2a4a46,'mask':0x7f979c,'glove':0x2b3a5c,'shoe':0xffffff,'suit':0xffffff}
prev={m_['nm']:m_ for m_ in json.load(open(HERE+'../people.json'))['Daniel']}
for p in m.parts:
    q=p['p'].copy();q[:,1]-=y0;q*=.1;o=np.zeros_like(q);sw=np.zeros((len(q),len(SEG)))
    for k in range(4):
        b=p['si'][:,k];w=p['sw'][:,k:k+1];o+=w*(np.einsum('nij,nj->ni',R[b],q-J[b])+T[b]);sw+=w*SM[b]
    n=p['name'];src=tx.get({'arm':'skin'}.get(n,n));
    if n in('cap','mask'):src=prev[n]['src']
    out.append(dict(nm=n,pos=[round(float(x),5) for x in o.ravel()],uv=[round(float(x),5) for x in (p['uv']%1.00001).ravel()],ix=p['t'].ravel().tolist(),src=src,c=hexl(col[n]),op=.1 if n=='cornea' else 1,sw=[round(float(x),3) for x in sw.ravel()]))
jn=dict(hipL='upperleg01.L',hipR='upperleg01.R',kneeL='lowerleg01.L',kneeR='lowerleg01.R',ankL='foot.L',ankR='foot.R',shoL='upperarm01.L',shoR='upperarm01.R',elbL='lowerarm01.L',elbR='lowerarm01.R',wriR='wrist.R',grip='finger3-1.R',pelvis='root')
json.dump(dict(parts=out,seg=SEG,joints={a:[round(float(x),4) for x in T[KI[b]]] for a,b in jn.items()}),open(F0+who+'.json','w'))
print(who,{a:[round(float(x),2) for x in T[KI[b]]] for a,b in jn.items()},'top',max(max(o['pos'][1::3]) for o in out),'low',min(min(o['pos'][1::3]) for o in out))

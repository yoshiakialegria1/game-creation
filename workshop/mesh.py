# people for Roblox: smooth meshes + baked textures, packed small. usage: mesh.py who
import json,numpy as np,base64,io,sys,re,struct,zstandard
from PIL import Image,ImageFilter
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt,gaussian_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
who=sys.argv[1];src={'WardStanding':'ward','Hand':'ruth'}.get(who,who.lower())
if who.startswith('Sheet'):
    q=np.array(json.load(open('sheets.json'))[who[5:].lower()]).reshape(73,131,3);k=1 if who=='SheetBody' else 2;q=q[::k,::k];h,w=q.shape[:2];U,V=np.meshgrid(np.linspace(0,1,w),np.linspace(1,0,h));i=(np.arange(h-1)[:,None]*w+np.arange(w-1)).ravel()
    P=[dict(nm='cloth',pos=q.ravel().tolist(),uv=np.stack([U,V],-1).ravel().tolist(),ix=np.vstack([np.stack([i,i+w,i+1],1),np.stack([i+1,i+w,i+w+1],1)]).ravel().tolist(),c=[.6,.63,.62],src=None,op=1)]
    if who=='SheetVane':b=io.BytesIO();Image.open('bodies/blanket.png').save(b,'PNG');P[0].update(c=[1.,1.,1.],src='data:image/png;base64,'+base64.b64encode(b.getvalue()).decode())
    if who=='SheetPillow':P[0]['c']=[.56,.54,.48]
FAM=json.load(open('bodies/'+who+'.json')) if who in('Daniel','Nell','Theo','Vane') else None
if FAM:P=FAM['parts']
elif not who.startswith('Sheet'):P=json.load(open('people.json'))[who]
def creases():
    "a cotton sheet: long soft folds, small creases, a square of ironed lines"
    r=np.random.default_rng(5);N=768;H=np.zeros((N,N))
    for sx,sy,a in((60,14,1.),(16,50,.8),(9,26,.35),(24,7,.35),(5,5,.12)):
        n=gaussian_filter(r.normal(size=(N,N)),(sy,sx),mode='wrap');n/=n.std();H+=a*np.abs(n)*-1*(sx*sy)**.5*.055
    x=np.arange(N)
    for c in(N//4,N//2,3*N//4):H-=1.1*np.exp(-((x-c)/2.5)**2)[None,:];H-=.9*np.exp(-((x-c)/2.5)**2)[:,None]
    gy,gx=np.gradient(H);n=np.stack([-gx*1.7,gy*1.7,np.ones_like(H)],-1);return n/np.linalg.norm(n,axis=-1,keepdims=True)
s2l=lambda c:np.where(c<=.04045,c/12.92,((np.maximum(c,0)+.055)/1.055)**2.4);l2s=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,0,1)**(1/2.4)-.055)
js='' if who.startswith('Sheet') else open(('bodies/js/' if FAM else '../the-last-examination/js/people/')+src+'.js').read()
def nmap(k):
    m=re.search(r'"'+k+r'":"([^"]+)"',js)
    if not m:return None
    a=np.asarray(Image.open(io.BytesIO(base64.b64decode(m.group(1).split(',')[-1]))).convert('RGB'),float)/255*2-1;return a
def image(s):return np.asarray(Image.open(io.BytesIO(base64.b64decode(s.split(',')[1]))).convert('RGBA'),float)/255
def samp(a,uv):
    H,W=a.shape[:2];x=(uv[...,0]%1.00001)*(W-1);y=(1-uv[...,1]%1.00001)*(H-1);x0=x.astype(int).clip(0,W-2);y0=y.astype(int).clip(0,H-2);f=(x-x0)[...,None];g=(y-y0)[...,None]
    return (a[y0,x0]*(1-f)+a[y0,x0+1]*f)*(1-g)+(a[y0+1,x0]*(1-f)+a[y0+1,x0+1]*f)*g
def cut(p,uv,t,al,lv):
    "split the cards finely and keep only what the texture shows"
    for l in range(lv+1):
        # throw away triangles that are clearly empty, split the rest that sit on an edge
        A,B,C=t.T;w=np.array([[1,1,1],[4,1,1],[1,4,1],[1,1,4],[1,1,0],[0,1,1],[1,0,1],[1,0,0],[0,1,0],[0,0,1]],float);w/=w.sum(1,keepdims=True)
        a=np.stack([samp(al[...,None],q[0]*uv[A]+q[1]*uv[B]+q[2]*uv[C])[:,0] for q in w],1);on=a>.4
        if l==lv: # follow the outline exactly instead of leaving a saw edge
            v=samp(al[...,None],uv)[:,0]-.4;s=v[t]>0;c=s.sum(1);T=[t[c==3]];Ps,Us=[p],[uv];n=len(p)
            def mix(a,b):
                nonlocal n
                f=(v[a]/(v[a]-v[b]))[:,None];Ps.append(p[a]+(p[b]-p[a])*f);Us.append(uv[a]+(uv[b]-uv[a])*f);r=np.arange(len(a))+n;n+=len(a);return r
            for k in range(3):
                a,b,d=t[:,k],t[:,(k+1)%3],t[:,(k+2)%3];m=(c==1)&s[:,k];A,B,C=a[m],b[m],d[m];T.append(np.stack([A,mix(A,B),mix(A,C)],1))
                m=(c==2)&~s[:,k];A,B,C=a[m],b[m],d[m];x,y=mix(B,A),mix(C,A);T+=[np.stack([B,C,x],1),np.stack([x,C,y],1)]
            t=np.vstack(T);p=np.vstack(Ps);uv=np.vstack(Us);ar=np.linalg.norm(np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]),axis=1);return p,uv,t[ar>2e-8]
        full=on.all(1);part=on.any(1)&~full;keep=t[full];s=t[part];A,B,C=s.T;n=len(p);k=len(s)
        ab,bc,ca=(p[A]+p[B])/2,(p[B]+p[C])/2,(p[C]+p[A])/2;p=np.vstack([p,ab,bc,ca]);uv=np.vstack([uv,(uv[A]+uv[B])/2,(uv[B]+uv[C])/2,(uv[C]+uv[A])/2]);i=np.arange(k)+n;j=i+k;m=j+k
        t=np.vstack([keep]+[np.stack(q,1) for q in((A,i,m),(i,B,j),(m,j,C),(i,j,m))])
def smooth(p,t):
    w,ix=np.unique(np.round(p,4),axis=0,return_inverse=True);ix=ix.reshape(-1);N=np.zeros((len(w),3));fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
    for k in range(3):np.add.at(N,ix[t[:,k]],fn)
    N=N[ix];return N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-12)
def comps(p,t):
    w,ix=np.unique(np.round(p,4),axis=0,return_inverse=True);ix=ix.reshape(-1);f=ix[t];n=len(w);g=coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n));return connected_components(g,False)[1][f[:,0]]
def sub(p,uv,t):u=np.unique(t);r=np.zeros(len(p),int);r[u]=np.arange(len(u));return p[u],uv[u],r[t]
def borrow(p,uv,t,odd,good,flip):
    "give some triangles the cloth of others: the nearest ones, or the same place on the other side"
    cen=p[t].mean(1);k=np.array([-1.,1,1] if flip else [1.,1,1]);g=np.where(good)[0];o=np.where(odd)[0];j=g[cKDTree(cen[g]).query(cen[o]*k)[1]];P,U,T=[p],[uv],t.copy();n=len(p)
    for a,b in zip(o,j):
        q,w=p[t[b]],uv[t[b]];M=np.stack([q[1]-q[0],q[2]-q[0]],1);s=np.linalg.lstsq(M,(p[t[a]]*k-q[0]).T,rcond=None)[0].T;P.append(p[t[a]]);U.append((w[0]+s@np.stack([w[1]-w[0],w[2]-w[0]])).clip(0,1));T[a]=[n,n+1,n+2];n+=3
    print('  new cloth for',len(o));return np.vstack(P),np.vstack(U),np.vstack([T[odd],T[~odd]]) # the borrowed ones first, so that the real owner is painted over them
# ---- gather
G=[];neck=None;brow=[]
for m in P:
    nm=m['nm'];p=np.array(m['pos'],float).reshape(-1,3);uv=np.array(m['uv'],float).reshape(-1,2) if m['uv'] else np.zeros((len(p),2));uv=uv/65535 if uv.max()>2 else uv;t=np.array(m['ix']).reshape(-1,3);c=np.array(m['c'],float);im=image(m['src']) if m['src'] else None
    if nm=='brow':brow=(p,uv,t,im,c);continue
    if nm=='extra' and m['op']<.5:G.append(dict(nm='lens',p=p,uv=uv,t=t,c=c,im=None));continue
    if who in('Daniel','Nell','Theo'):
        cen=p[t].mean(1);sho=FAM['joints']['shoL'][1]
        if nm=='skin':print('  no skin for',((abs(cen[:,1]-sho)<.12)&(abs(cen[:,0])>.085)).sum());t=t[~((abs(cen[:,1]-sho)<.12)&(abs(cen[:,0])>.085))] # shoulders that no one sees, until an arm goes up
        elif nm=='suit':
            q=samp(im[...,:3],uv[t].mean(1))
            if who=='Nell':odd=(np.ptp(q,axis=1)<.16)&(cen[:,1]>1.05)&(cen[:,0]<-.12)&(cen[:,1]<1.4);p,uv,t=borrow(p,uv,t,odd,(cen[:,0]>.1)&(cen[:,1]>1.05)&(np.ptp(q,axis=1)>.16),True)
            else:red=(q[:,0]>.35)&(q[:,1]<.24);p,uv,t=borrow(p,uv,t,red&((abs(cen[:,0])>.1)|(cen[:,2]<.05)&(cen[:,1]<sho+.04)),~red&(cen[:,1]>.95)&(q.mean(1)>.06),False)
    if nm=='skin':
        k=comps(p,t);top=k[p[t].mean(1)[:,1].argmax()];h=k==top;hy=p[t[h]][...,1]
        if who!='Ruth':
            neck=float(hy.min());G.append(dict(nm='head',p=p,uv=uv,t=t[h],c=c,im=im));G.append(dict(nm='limb',p=p,uv=uv,t=t[~h],c=c,im=im))
        else:
            cy=p[t].mean(1);h=(cy[:,1]>1.3)&(abs(cy[:,0])<.12);G.append(dict(nm='head',p=p,uv=uv,t=t[h],c=c,im=im));G.append(dict(nm='limb',p=p,uv=uv,t=t[~h],c=c,im=im))
        continue
    if nm in('hair','cap','mask','lash'):
        if nm=='hair' and who=='Daniel':t=t[p[t].mean(1)[:,2]<.075] # the rest is under the cap
        if nm=='hair' and who=='Bennett':t=t[p[t][...,1].max(1)<1.838]
        p,uv,t=cut(p,uv,t,gaussian_filter(im[...,3],3) if nm in('cap','mask') else im[...,3],{'hair':0 if who in('Ruth','Nell') else 1,'cap':2,'mask':2,'lash':1}[nm])
    if nm=='arm':nm='limb'
    G.append(dict(nm=nm,p=p,uv=uv,t=t,c=c,im=im))
G=[g for g in G if len(g['t'])]
for g in G:g['p'],g['uv'],g['t']=sub(g['p'],g['uv'],g['t']);g['n']=smooth(g['p'],g['t'])
# carry the skin of the neck on below the collar, so no gap can show
def skirt(g):
    p,uv,t=g['p'],g['uv'],g['t'];w,ix=np.unique(np.round(p,4),axis=0,return_inverse=True);f=ix.reshape(-1)[t];cnt={}
    for q in range(len(t)):
        for k in range(3):a,b=f[q][k],f[q][(k+1)%3];cnt.setdefault((min(a,b),max(a,b)),[]).append((t[q][k],t[q][(k+1)%3]))
    top=p[:,1].min()+.07;e=[v[0] for v in cnt.values() if len(v)==1 and p[v[0][0]][1]<top and p[v[0][1]][1]<top]
    c=np.array([p[[x[0] for x in e]][:,0].mean(),0,p[[x[0] for x in e]][:,2].mean()]);n=len(p);P=[p];U=[uv];T=[t]
    for a,b in e:
        lo=[(p[q]-c)*[.8,1,.8]+c+[0,-.05,0] for q in(a,b)];P.append(np.array(lo));U.append(uv[[a,b]]);T.append(np.array([[b,a,n],[b,n,n+1]]));n+=2
    g['p'],g['uv'],g['t']=np.vstack(P),np.vstack(U),np.vstack(T);g['n']=smooth(g['p'],g['t'])
if neck:
    for g in G:
        if g['nm']=='head':skirt(g)
def hems(g,edge=14,inner=2):
    "smooth ragged collars and cuffs, and take a little noise off the cloth"
    p,t=g['p'],g['t'];w,ix=np.unique(np.round(p,4),axis=0,return_inverse=True);ix=ix.reshape(-1);f=ix[t];e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);e.sort(1);u,c=np.unique(e,axis=0,return_counts=True);n=len(w);b=u[c==1];on=np.zeros(n,bool);on[b]=True
    def avg(E,x):
        A=np.zeros((n,3));np.add.at(A,E[:,0],x[E[:,1]]);np.add.at(A,E[:,1],x[E[:,0]]);d=np.bincount(E.ravel(),minlength=n)[:,None];return np.where(d>0,A/np.maximum(d,1),x)
    x=w.copy()
    for i in range(edge):
        a=avg(b,x);x[on]+=(.5 if i%2==0 else -.38)*(a-x)[on]
        if i<inner*2:a=avg(u,x);x[~on]+=(.5 if i%2==0 else -.45)*(a-x)[~on]
        else:x[~on]+=0
    for _ in range(3):a=avg(b,x);x[on]+=.5*(a-x)[on]
    g['p']=x[ix];g['n']=smooth(g['p'],t)
for g in G:
    if g['nm'] in('scrub','suit','gown'):hems(g)
# ---- Ruth: the blouse comes down over the skirt, the skirt and the arms go on underneath, and the cloth has folds
def carry(g,pick,rings):
    "carry an open edge on, ring by ring"
    p,uv,t=g['p'],g['uv'],g['t'];w,ix=np.unique(np.round(p,4),axis=0,return_inverse=True);f=ix.reshape(-1)[t];cnt={}
    for q in range(len(t)):
        for k in range(3):a,b=f[q][k],f[q][(k+1)%3];cnt.setdefault((min(a,b),max(a,b)),[]).append((t[q][k],t[q][(k+1)%3]))
    e=np.array([v[0] for v in cnt.values() if len(v)==1]);e=e[pick(p[e].mean(1))];u=np.unique(e);old=np.arange(len(p));P,U,T=[p],[uv],[t];n=len(p)
    for fn in rings:
        new=old.copy();new[u]=np.arange(len(u))+n;n+=len(u);P.append(fn(p[u]));U.append(uv[u]);a,b=e.T;T+=[np.stack([old[b],old[a],new[a]],1),np.stack([old[b],new[a],new[b]],1)];old=new
    g['p'],g['uv'],g['t']=np.vstack(P),np.vstack(U),np.vstack(T);g['n']=smooth(g['p'],g['t']);print('  carried on',len(e),'edges')
def finer(g):
    "four triangles for each one, bulging the way the surface bends"
    p,uv,t,n=g['p'],g['uv'],g['t'],g['n'];u,ix=np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0,return_inverse=True);a,b=u.T;m=(p[a]+p[b])/2;off=lambda i:n[i]*((m-p[i])*n[i]).sum(1)[:,None]
    m=m-.375*(off(a)+off(b));A,B,C=ix.reshape(3,-1)+len(p);g['p']=np.vstack([p,m]);g['uv']=np.vstack([uv,(uv[a]+uv[b])/2]);g['t']=np.vstack([np.stack(q,1) for q in((t[:,0],A,C),(A,t[:,1],B),(C,B,t[:,2]),(A,B,C))]);g['n']=smooth(g['p'],g['t'])
def folds(g):
    r=np.random.default_rng(58);p=g['p'];x,y,z=p.T;st=lambda v,a,b:(lambda k:k*k*(3-2*k))(np.clip((v-a)/(b-a),0,1))
    def pleats(ang,ks,drift,sharp=3): # narrow valleys that wander, some deeper than others
        h=0
        for k in ks:q=k*ang+r.random()*6.28+drift*(y*r.uniform(-9,9)+np.sin(y*r.uniform(7,14)+r.random()*6)*.6);h=h+(.5+.5*np.cos(q))**sharp*np.clip(.55+.6*np.sin(ang*r.integers(1,4)+r.random()*6.28),0,1)*r.uniform(.7,1.2)
        return np.clip(h/len(ks)*2.4,0,1.15)
    th=np.arctan2(x,z-.045)
    arm=st(abs(x),.122,.152)*st(y,1.06,1.09);s=np.sign(x);d=np.zeros(len(p))
    # the blouse: gathered at the waist, hanging in folds from the points of the shoulders
    w=st(y,1.22,.92)*(1-arm);d+=.0105*w*pleats(th,(7,10,13,18),1.)
    qx,qy=abs(x)-.125,y-1.3;far=np.hypot(qx,qy);d+=.0075*(1-arm)*st(far,.03,.09)*st(far,.3,.16)*pleats(np.arctan2(qx,-qy)*2+s*1.3+(z>.04)*2.1,(3,5,7),.4,2)
    # the sleeves: slanting folds
    f=np.arctan2(z-.042,(abs(x)-.171)*s);d+=.007*arm*st(y,1.33,1.22)*np.maximum(pleats(f+y*13*s,(2,3),.5,4),pleats(f-y*21*s,(3,5),.6,4)*.8)
    # the skirt: long pleats, deeper towards the hem
    h=(.004+.009*st(y,.86,.3))*pleats(th,(8,11,14,19),.5,2)+.005*st(y,.6,.88)*pleats(th,(17,23,29),.3)
    d=np.where(g['low'],h-.004*st(y,.8,.3),d*np.where((y>1.26)&(abs(x)<.14),.25,1.));g['deep']=np.clip(np.where(g['low'],h/.013,d/.0095),0,1);g['p']=p-g['n']*d[:,None];g['n']=smooth(g['p'],g['t'])
if who=='Ruth':
    for g in G:
        if g['nm']=='limb':
            ring=lambda dy,k:(lambda q:np.stack([np.sign(q[:,0])*(.179+(abs(q[:,0])-.179)*k-dy*.09),q[:,1]+dy,.026+(q[:,2]-.026)*k+dy*.12],1))
            carry(g,lambda q:(abs(q[:,0])>.13)&(q[:,1]>1.)&(q[:,1]<1.2),[ring(.022,.86),ring(.075,.62)])
        if g['nm']=='gown':
            k=comps(g['p'],g['t']);low=k==k[g['p'][g['t']].mean(1)[:,1].argmin()];parts=[]
            for m,pick,rings in((~low,lambda q:q[:,1]<1.,[lambda q:np.stack([q[:,0]*1.012,q[:,1]-.02,.035+(q[:,2]-.035)*1.012],1),lambda q:np.stack([q[:,0]*1.03,q[:,1]-.042,.035+(q[:,2]-.035)*1.03],1)]),(low,lambda q:q[:,1]>.8,[lambda q:np.stack([q[:,0]*.96,q[:,1]+.03,.035+(q[:,2]-.035)*.96],1),lambda q:np.stack([q[:,0]*.85,q[:,1]+.08,.035+(q[:,2]-.035)*.85],1)])):
                p,uv,t=sub(g['p'],g['uv'],g['t'][m]);q=dict(p=p,uv=uv,t=t);q['n']=smooth(p,t);carry(q,pick,rings);finer(q);q['low']=np.full(len(q['p']),m is low);parts.append(q)
            a,b=parts;g.update(p=np.vstack([a['p'],b['p']]),uv=np.vstack([a['uv'],b['uv']]),t=np.vstack([a['t'],b['t']+len(a['p'])]),n=np.vstack([a['n'],b['n']]),low=np.r_[a['low'],b['low']]);folds(g);print('  gown',len(g['p']),len(g['t']))
# ---- soft shadowing where surfaces are close together
R=np.random.default_rng(1);pts=[]
for g in G:
    if g['nm'] in('cornea','lens','lash'):continue
    a,b,c=(g['p'][g['t'][:,k]] for k in range(3));ar=np.linalg.norm(np.cross(b-a,c-a),axis=1)/2;n=max(2000,int(ar.sum()*160000));i=R.choice(len(ar),n,p=ar/ar.sum());u=np.sqrt(R.random(n))[:,None];v=R.random(n)[:,None];pts.append(a[i]*(1-u)+b[i]*u*(1-v)+c[i]*u*v)
pts=np.vstack(pts+[g['p'] for g in G if g['nm'] not in('cornea','lens','lash')]);n=140;i=np.arange(n)+.5;ph=np.arccos(1-2*i/n);th=np.pi*(1+5**.5)*i;dirs=np.stack([np.cos(th)*np.sin(ph),np.cos(ph),np.sin(th)*np.sin(ph)],1)
al=np.vstack([g['p']+g['n']*.004 for g in G]);an=np.vstack([g['n'] for g in G]);vis=np.zeros(len(al));tot=np.zeros(len(al));C=.006
for d in dirs:
    u=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]);u/=np.linalg.norm(u);v=np.cross(d,u);x=lambda q:((q@np.stack([u,v],1)-lo)/C).astype(int)
    lo=(pts@np.stack([u,v],1)).min(0)-.02;q=x(pts);W=q.max(0)+4;Z=np.full(W[0]*W[1],-9.);np.maximum.at(Z,q[:,0]*W[1]+q[:,1],pts@d);w=np.maximum(0,an@d)*(1+.4*d[1]);a=x(al).clip(0,W-1);vis+=w*(al@d+.009>Z[a[:,0]*W[1]+a[:,1]]);tot+=w
ao=np.clip(vis/(tot+1e-9)*1.12,0,1);k=0
for g in G:
    w,ix=np.unique(np.round(g['p'],4),axis=0,return_inverse=True);ix=ix.reshape(-1);a=ao[k:k+len(g['p'])];k+=len(g['p']);s=np.bincount(ix,a)/np.bincount(ix);
    f=ix[g['t']] # spread a little so it stays smooth
    for _ in range(2):
        A=np.bincount(f.ravel(),s[f].mean(1).repeat(3),len(s));N=np.bincount(f.ravel(),minlength=len(s));s=np.where(N>0,A/np.maximum(N,1),s)
    g['ao']=s[ix]*(1-.5*g['deep']**1.3 if 'deep' in g else 1) # what lies in a fold is darker
# ---- the face gets a texture of its own, the neck another, and the inside of the mouth is not needed
def islands(uv,t):
    w,ix=np.unique(np.round(uv,5),axis=0,return_inverse=True);f=ix.reshape(-1)[t];n=len(w);g=coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n));return connected_components(g,False)[1][f[:,0]]
new=[]
for g in G:
    if g['nm']!='head':new.append(g);continue
    k=islands(g['uv'],g['t']);cen=g['p'][g['t']].mean(1);hy=g['p'][g['t']][...,1].max();nose=np.where((cen[:,1]<hy-.08)&(cen[:,1]>hy-.16),cen[:,2],-9).argmax();face=k==k[nose];seen=np.zeros(len(k),bool)
    for i in np.unique(k):
        a=g['ao'][g['t'][k==i]].mean();print('  island',(k==i).sum(),'open',round(a,2),'face' if i==k[nose] else '');seen|=(k==i)&(a>.18)
    for n,m in(('head',face),('neck',seen&~face)):
        if m.any():u=np.unique(g['t'][m]);r=np.zeros(len(g['p']),int);r[u]=np.arange(len(u));new.append(dict(g,nm=n,p=g['p'][u],uv=g['uv'][u],n=g['n'][u],ao=g['ao'][u],t=r[g['t'][m]]))
        if n=='neck' and m.any() and FAM: # the neck goes on a little way under the skin of the jaw, so that a turned head shows no gap
            q=new[-1];f=g['t'][face];T=cKDTree(q['p']);f=f[(T.query(g['p'][f].reshape(-1,3))[0].reshape(-1,3)).max(1)<.03];u=np.unique(f);r=np.zeros(len(g['p']),int);r[u]=np.arange(len(u))+len(q['p']);v=g['p'][u]-g['n'][u]*(.002+.3*T.query(g['p'][u])[0])[:,None]
            q.update(uv=np.vstack([q['uv'],q['uv'][T.query(v)[1]]]),n=np.vstack([q['n'],g['n'][u]]),ao=np.r_[q['ao'],g['ao'][u]],t=np.vstack([q['t'],r[f]]));q['p']=np.vstack([q['p'],v]);print('  neck goes on for',len(f))
G=new
HP=None
for g in G:
    if g['nm']=='hair':HP=g['p'][g['t']].mean(1);a=g['im'];m=a[...,3]>.6;HC=(s2l(a[...,:3][m])*g['c']).mean(0)*.8
# ---- textures
L=np.array([.12,.9,.42]);L/=np.linalg.norm(L)
def bake(g,size,nm=None,ns=1,skin=False,k=1):
    p,uv,t,n=g['p'],g['uv'],g['t'],g['n'];lo,hi=uv.min(0),uv.max(0);sp=(hi-lo).max()+1e-6;pad=4/size;q=(uv-lo)/sp*(1-2*pad)+pad;W=size;H=size
    if (hi-lo)[1]<sp*.5:H=size//2
    if (hi-lo)[0]<sp*.5:W=size//2
    q=q*size;I=np.full((H,W),-1);B=np.zeros((H,W,3))
    for i,(a,b,c) in enumerate(q[t]):
        x0,y0=np.maximum(np.floor(np.minimum(np.minimum(a,b),c)-.5).astype(int),0);x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+.5).astype(int);x1=min(x1,W);y1=min(y1,H);D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(D)<1e-9 or x1<=x0 or y1<=y0:continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5);v=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/D;w=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/D;e=1e-4+.02;m=(v>=-e)&(w>=-e)&(v+w<=1+e);S=I[y0:y1,x0:x1];S[m]=i;T=B[y0:y1,x0:x1];T[m]=np.stack([1-v-w,v,w],-1)[m]
    ok=I>=0;ti=t[I[ok]];b=B[ok][...,None];U=(uv[ti]*b).sum(1);N=(n[ti]*b).sum(1);N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9;pos=(p[ti]*b).sum(1);A=(g['ao'][ti]*b[...,0]).sum(1)
    col=np.tile(np.array(g['c']),(len(U),1)) if g['im'] is None else s2l(samp(g['im'][...,:3],U))*np.array(g['c'])
    if g['im'] is not None and g['nm']=='gown':a=samp(g['im'],U)[:,3:];col=col
    if nm is not None:
        a,b2,c=(p[ti[:,j]] for j in range(3));ua,ub,uc=(uv[ti[:,j]] for j in range(3));e1,e2=b2-a,c-a;d1,d2=ub-ua,uc-ua;r=(d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1])[:,None];r=np.where(abs(r)<1e-12,1e-12,r);T=(e1*d2[:,1:]-e2*d1[:,1:])/r;Bt=(e2*d1[:,:1]-e1*d2[:,:1])/r
        T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;Bt/=np.linalg.norm(Bt,axis=1,keepdims=True)+1e-9;x=samp(nm,U);w=T*x[:,:1]*ns+Bt*x[:,1:2]*ns+N*np.maximum(x[:,2:],.2);w/=np.linalg.norm(w,axis=1,keepdims=True);sh=1+k*((w@L)-(N@L));col=col*np.clip(sh,.35,1.6)[:,None]
    if skin and len(brow):
        bp,bu,bt,bi,bc=brow;r=R.random((60,3));r/=r.sum(1,keepdims=True);BP=np.einsum('kj,njd->nkd',r,bp[bt]).reshape(-1,3);BU=np.einsum('kj,njd->nkd',r,bu[bt]).reshape(-1,2);d,j=cKDTree(BP).query(pos,distance_upper_bound=.006);h=np.isfinite(d);X=samp(bi,BU[j[h]]);a=np.clip(X[:,3:]*1.1,0,1);col[h]=col[h]*(1-a)+s2l(X[:,:3])*bc*a
    if skin and HP is not None: # darker roots where the hair meets the skin
        d,_=cKDTree(HP).query(pos,distance_upper_bound=.02);a=np.clip(1.1-d/.007,0,.8)[:,None];col=col*(1-a)+HC*a
    out=np.zeros((H,W,3));out[ok]=col
    if not ok.all():j=distance_transform_edt(~ok,return_distances=False,return_indices=True);out=out[j[0],j[1]]
    if skin:lum=out.mean(2);hp=lum/(gaussian_filter(lum,3)+1e-5);out*=np.clip(hp,.6,1.5)[...,None]**.55
    shade=np.ones((H,W));shade[ok]=.3+.7*A;shade=shade if ok.all() else shade[j[0],j[1]]
    # shadowed skin turns warmer, as light goes through it
    out*=shade[...,None]**(np.array([.8,1.05,1.12]) if skin and src!='ruth' else 1)
    g['tuv']=np.stack([q[:,0]/W,1-q[:,1]/H],1);g['tex']=l2s(out)[::-1];return g
def plain(g,size,nm=None,k=.8):
    im=g['im'];a=im[...,3];rgb=s2l(im[...,:3])*np.array(g['c'])
    if nm is not None:x=np.asarray(Image.fromarray(((nm+1)*127.5).astype('u1')).resize(im.shape[1::-1]),float)/127.5-1;rgb=rgb*np.clip(.55+.6*x[...,2:3]+k*.4*x[...,1:2],.3,1.5)
    if a.min()<.9 and g['nm']!='gown':j=distance_transform_edt(a<.5,return_distances=False,return_indices=True);rgb=rgb[j[0],j[1]]
    g['tex']=np.asarray(Image.fromarray((l2s(rgb)*255).clip(0,255).astype('u1')).resize((size,size*im.shape[0]//im.shape[1]),Image.LANCZOS),float)/255;g['tuv']=np.stack([g['uv'][:,0],1-g['uv'][:,1]],1);g['vc']=1;return g
MAT=dict(cloth='Fabric',scrub='Fabric',suit='Fabric',gown='Fabric',cap='Fabric',mask='Fabric',shoe='Leather')
for g in G:
    n=g['nm']
    if n=='head':bake(g,768 if who=='Vane' else 1024,skin=True)
    elif n in('limb','neck'):bake(g,384 if who=='Vane' else 512,skin=True)
    elif n=='scrub':bake(g,640,nmap('scrubN'),1.5,k=1.1)
    elif n=='suit':bake(g,640,nmap('suitN'),1.4,k=1.1)
    elif n=='cloth':bake(g,384 if who=='SheetPillow' else 768,creases(),.5 if who=='SheetVane' else 1,k=1.15)
    elif n=='gown':plain(g,512)
    elif n=='hair':plain(g,512,nmap('hairN'))
    elif n in('cap','mask','eye','shoe'):plain(g,256)
# ---- pack
def zig():return sorted(range(64),key=lambda i:(i//8+i%8,(i//8 if (i//8+i%8)%2 else i%8)))
Z=zig();D=np.array([[np.sqrt((1 if u==0 else 2)/8)*np.cos((2*x+1)*u*np.pi/16) for x in range(8)] for u in range(8)])
YQ=np.array([16,11,10,16,24,40,51,61,12,12,14,19,26,58,60,55,14,13,16,24,40,57,69,56,14,17,22,29,51,87,80,62,18,22,37,56,68,109,103,77,24,35,55,64,81,104,113,92,49,64,78,87,103,121,120,101,72,92,95,98,112,100,103,99.]);CQ=np.full(64,99.);CQ[[0,1,2,3,8,9,10,11,16,17,18,24,25]]=[17,18,24,47,18,21,26,66,24,26,56,47,66]
def dct(ch,q):
    h,w=ch.shape;b=(ch-128).reshape(h//8,8,w//8,8).transpose(0,2,1,3).reshape(-1,8,8);c=np.einsum('ux,nxy,vy->nuv',D,b,D).reshape(-1,64);return np.clip(np.round(c/q),-127,127).astype('i1')[:,Z].T.tobytes()
def pic(a,qual):
    a=(a*255).clip(0,255);H,W=a.shape[:2];y=a@[.299,.587,.114];cb=128+(a[...,2]-y)*.564;cr=128+(a[...,0]-y)*.713;ds=lambda c:c.reshape(H//2,2,W//2,2).mean((1,3));f=(200-2*qual)/100;yq=np.maximum(np.round(YQ*f),9);cq=np.maximum(np.round(CQ*f),9)
    return dict(w=W,h=H,yq=[int(yq[i]) for i in Z],cq=[int(cq[i]) for i in Z]),dct(y,yq)+dct(ds(cb),cq)+dct(ds(cr),cq)
SEGS=None
if FAM and 'seg' in FAM:
    SEGS=FAM['seg'];sp_=np.vstack([np.array(m['pos']).reshape(-1,3) for m in P if m['nm']!='brow']);sw_=np.vstack([np.array(m['sw']).reshape(-1,len(SEGS)) for m in P if m['nm']!='brow']);ST=cKDTree(sp_)
elif who=='Ruth':SEGS=['torso','shL','shR']
def split(g):
    "which triangles belong to which moving piece. Neighbours share a band, so a bent joint shows no gap"
    if not SEGS:return[(None,g['t'])]
    if g['nm'] in('head','neck','hair','eye','cornea','lash','cap','mask'):return[('head' if g['nm']!='neck' else 'torso',g['t'])]
    if FAM:_,j=ST.query(g['p']+0);w=sw_[j][g['t']].mean(1)
    else:
        if g['nm']!='limb':return[('torso',g['t'])]
        c=g['p'][g['t']].mean(1);leg=np.clip((.52-c[:,1])/.08,0,1);w=np.stack([1-leg,leg*(c[:,0]>0),leg*(c[:,0]<=0)],1)
    if g['nm']=='shoe':w=w.copy();i,j=SEGS.index('ftL'),SEGS.index('ftR');side=g['p'][g['t']][...,0].mean(1)>0;w[:]=0;w[side,i]=1;w[~side,j]=1
    if g['nm']=='glove':side=g['p'][g['t']][...,0].mean(1)>0;w=w*0;w[side,SEGS.index('faL')]=1;w[~side,SEGS.index('faR')]=1
    o=[];I=SEGS.index
    if not FAM or g['nm'] in('shoe','glove'):
        for k,n in enumerate(SEGS):
            m=w[:,k]>=.13 if n!='head' else w[:,k]>.5
            if m.sum()>3:o.append((n,g['t'][m]))
        return o
    # every joint gets a piece in between that turns half as far, so a sleeve or a trouser leg bends instead of breaking
    got=np.zeros(len(w),bool);J=[(a+s,b if b=='torso' else b+s,c+s) for s in 'LR' for a,b,c in(('ua','torso','sp'),('fa','ua','el'),('th','torso','hp'),('sh','th','kn'),('ft','sh','an'))];keep={n:[] for n in SEGS}
    top=w.argsort(1)[:,::-1][:,:2]
    band={}
    for c,b,h in J:
        ic,ib=I(c),I(b);pair=((top[:,0]==ic)&(top[:,1]==ib))|((top[:,0]==ib)&(top[:,1]==ic));f=w[:,ic]/(w[:,ic]+w[:,ib]+1e-9);band[h]=pair&(f>.22)&(f<.78)
    for k,n in enumerate(SEGS):
        m=(w[:,k]>.62) if n!='head' else w[:,k]>.5;keep[n]=m
    keep['torso']|=~(np.any([m for m in keep.values()],0)|np.any(list(band.values()),0))
    for n,m in list(keep.items())+list(band.items()):
        if m.sum()>3:o.append((n,g['t'][m]))
    return o
blob=[];off=0;info=dict(parts=[],tex=[]);S3=3;share=who=='WardStanding'
if share:info['share']='Ward'
def put(b):
    global off
    o=off;blob.append(b);off+=len(b);return o
out=[];ex={}
for g in G: # same coloured bits become one mesh
    if g['nm'] in('extra','lens','glove'):
        key=(g['nm'],tuple(np.round(g['c'],3)),bool(neck and g['p'][:,1].mean()>neck));e=ex.get(key)
        if e:n=len(e['p']);e['p']=np.vstack([e['p'],g['p']]);e['n']=np.vstack([e['n'],g['n']]);e['uv']=np.vstack([e['uv'],g['uv']]);e['ao']=np.r_[e['ao'],g['ao']];e['t']=np.vstack([e['t'],g['t']+n]);continue
        ex[key]=g
    out.append(g)
prev=[]
for g in out:
    n=g['nm'];tid=0
    if 'tex' in g:d,b=pic(g['tex'],{'head':88,'neck':85,'eye':90}.get(n,80));d['at']=0 if share else put(b);d['len']=len(b);info['tex'].append(d);tid=len(info['tex'])
    chunks=[(sg,c) for sg,tt in split(g) for c in np.array_split(tt,-(-len(tt)//19000))]
    for sg,t in chunks:
        u=np.unique(t);r=np.zeros(len(g['p']),int);r[u]=np.arange(len(u));t=r[t];p=g['p'][u]*S3;nn=g['n'][u];uv=g['tuv'][u].clip(0,1) if tid else None;ao=.3+.7*g['ao'][u] if g.get('vc') or not tid else None
        lo,hi=p.min(0),p.max(0);mid=(lo+hi)/2;sp=np.maximum(hi-lo,1e-5);b=np.round((p-lo)/sp*65535).astype('<u2').T.tobytes();b+=np.round(nn*127).astype('i1').T.tobytes()
        if tid:b+=np.round(uv*65535).astype('<u2').T.tobytes()
        if ao is not None:b+=np.round(ao*255).astype('u1').tobytes()
        b+=t.astype('<u2').T.tobytes()
        pt=dict(name=n,nv=len(p),nt=len(t),lo=(lo-mid).tolist(),sp=sp.tolist(),mid=mid.tolist(),tex=tid,shade=ao is not None,at=put(b),mat=MAT.get(n,'SmoothPlastic'),head=bool(neck and g['p'][:,1].mean()>neck-.02))
        if sg:pt['seg']=sg;pt['head']=sg=='head'
        if not tid:pt['color']=[float(x) for x in l2s(np.array(g['c'])).clip(0,1)]
        if n in('cornea','lens'):pt['clear']=.9 if n=='cornea' else .86
        info['parts'].append(pt)
if neck:h=next(g for g in G if g['nm']=='neck');v=h['p'][h['p'][:,1]<neck+.03];info['neck']=[0,(neck+.03)*S3,float(v[:,2].mean())*S3]
if FAM and 'joints' in FAM:info['joints']={a:[float(x)*S3 for x in b] for a,b in FAM['joints'].items()}
elif who=='Ruth':info['joints']=dict(kneeL=[.1*S3,.5*S3,0.],kneeR=[-.1*S3,.5*S3,0.])
raw=b''.join(blob);z=zstandard.ZstdCompressor(level=19,write_content_size=True).compress(raw);b64=base64.b64encode(z).decode()
def lua(v):
    if isinstance(v,bool):return str(v).lower()
    if isinstance(v,float):return repr(round(v,6))
    if isinstance(v,int):return str(v)
    if isinstance(v,str):return '"'+v+'"'
    if isinstance(v,list):return '{'+','.join(map(lua,v))+'}'
    return '{'+','.join(k+'='+lua(x) for k,x in v.items())+'}'
ch=[b64[i:i+190000] for i in range(0,len(b64),190000)];info['chunks']=len(ch)
import glob,os
for f in glob.glob('mesh/'+who+'_*.luau'):os.remove(f)
for i,c in enumerate(ch):open(f'mesh/{who}_{i+1}.luau','w').write('return "'+c+'"\n')
open(f'mesh/{who}_Info.luau','w').write('-- Mesh and texture list for this person. The data is in the numbered modules next to it.\nreturn '+lua(info)+'\n')
for i,g in enumerate(out):
    if 'tex' in g:Image.fromarray((g['tex']*255).clip(0,255).astype('u1')).save(f'mesh/{who}_{g["nm"]}.png')
print(who,'raw',len(raw)//1024,'KB packed',len(b64)//1024,'KB',[(p['name'],p['nt']) for p in info['parts']],'neck',neck)

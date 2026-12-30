import numpy as np, json, base64, io, os, sys
from PIL import Image, ImageFilter, ImageEnhance
HERE=os.path.dirname(os.path.abspath(__file__))+'/';D=HERE+'downloads/HumanGenWeb/data/';OUT=os.environ.get('OUT',HERE+'../../the-last-examination/js/people/');os.makedirs(OUT,exist_ok=True)
nv,nr,nq=19158,14517,53512
raw=open(D+'mesh.bin','rb').read();o=0
B0=np.frombuffer(raw,'f4',nv*3,0).reshape(-1,3).astype(float);o=nv*12
RM=np.frombuffer(raw,'u4',nr,o);o+=nr*4;UV=np.frombuffer(raw,'f4',nr*2,o).reshape(-1,2);o+=nr*8;Q=np.frombuffer(raw,'u4',nq,o).reshape(-1,4)
G={};g=None
for l in open(HERE+'downloads/base.obj'):
    if l[:2]=='g ':g=l.split()[1]
    elif l[:2]=='f ':G.setdefault(g,[]).append([int(c.split('/')[0])-1 for c in l.split()[1:]])
rig=json.load(open(D+'rigs/default.json'))['bones'];w=np.fromfile(D+'rigs/default.bin','u1').reshape(-1,8)
names=[b['name'] for b in rig];par={b['name']:b['parent'] for b in rig}
keep=[n for n in names if n in('root','jaw','eye.L','eye.R','head') or n.split('.')[0].rstrip('0123456789-') in('spine','clavicle','neck','shoulder','upperarm','lowerarm','wrist','finger','pelvis','upperleg','lowerleg','foot')]
def anc(n):
    while n not in keep:n=par[n]
    return n
KI={n:i for i,n in enumerate(keep)};remap=np.array([KI[anc(n)] for n in names])
W=np.zeros((nv,len(keep)))
for k in range(4):np.add.at(W,(np.arange(nv),remap[w[:,k]]),w[:,k+4]/255)
W/=np.maximum(W.sum(1,keepdims=True),1e-6)
def tgt(n):
    b=open(D+'targets/'+n+'.bin','rb').read();c=np.frombuffer(b,'u4',1)[0];i=np.frombuffer(b,'u2',c,4);d=np.frombuffer(b,'i2',c*3,4+c*2).reshape(-1,3)/1000;r=np.zeros((nv,3));r[i]=d;return r
def human(sex,old,muscle,weight,height,det,tall=1,kid=0):
    V=B0.copy();ages=[('old',old),('young',1-old-kid),('child',kid)]
    M=[('averagemuscle',1-abs(muscle)),('maxmuscle' if muscle>0 else 'minmuscle',abs(muscle))];X=[('averageweight',1-abs(weight)),('maxweight' if weight>0 else 'minweight',abs(weight))]
    for a,fa in ages:
        if not fa:continue
        V+=fa*tgt(f'macrodetails/caucasian-{sex}-{a}')
        for m,fm in M:
            for x,fx in X:
                f=fa*fm*fx
                if f<=0:continue
                V+=f*tgt(f'macrodetails/universal-{sex}-{a}-{m}-{x}');V+=f*abs(height)*tgt(f'macrodetails/height/{sex}-{a}-{m}-{x}-'+('max' if height>0 else 'min')+'height')
                V+=f*.5*tgt(f'macrodetails/proportions/{sex}-{a}-{m}-{x}-idealproportions')
    for k,v in det.items():
        ns=[k.replace('*',s) for s in 'lr'] if '*' in k else [k]
        for n in ns:V+=v*tgt(n)
    return V
def normals(V,F):
    T=np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]]) if F.shape[1]==4 else F;n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);N=np.zeros_like(V)
    for k in range(3):np.add.at(N,T[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
LAST=[None]
class Man:
    def __init__(s,V):LAST[0]=s;s.V=V;s.parts=[];s.N=normals(V,RM[Q]);s.hide=np.zeros(nv,bool);s.blink=tgt('expression/units/caucasian/eye-left-closure')+tgt('expression/units/caucasian/eye-right-closure')
    def part(s,name,V,F,uv,W,map=None,N=None,morph=None):
        m=np.arange(len(V)) if map is None else np.asarray(map);F=np.asarray(F).reshape(-1,4)
        if N is None:N=normals(V,m[F])
        used=np.unique(F);r=np.zeros(len(m),int)-1;r[used]=np.arange(len(used));F=r[F];m=m[used];T=np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]])
        ww=W[m];si=np.argsort(-ww,1)[:,:4];sw=np.take_along_axis(ww,si,1);sw/=sw.sum(1,keepdims=True)
        s.parts.append(dict(name=name,p=V[m],n=N[m],uv=np.asarray(uv)[used] if uv is not None else np.zeros((len(m),2)),si=si,sw=sw,t=T,mo=None if morph is None else morph[m]))
    def proxy(s,path,name,grow=0,filt=None,morph=False):
        d=json.load(open(D+path+'.json'));f=np.array(d['fit'],float);I=f[:,:3].astype(int);w3=f[:,3:6]
        sc=np.array([abs(s.V[d['scale'][a][0],i]-s.V[d['scale'][a][1],i])/d['scale'][a][2] if a in d['scale'] else 1 for i,a in enumerate('xyz')])
        P=(s.V[I]*w3[:,:,None]).sum(1)+f[:,6:9]*sc;WW=(W[I]*w3[:,:,None]).sum(1).clip(0);mp=np.array(d['map']);F=np.array(d['quads']).reshape(-1,4);uv=np.array(d['uv']).reshape(-1,2)
        for a,b in np.array(d['hide']).reshape(-1,2).astype(int):s.hide[a:b+1]=True
        if name=='suit':
            q=mp[F];E=np.vstack([q[:,[0,1]],q[:,[1,2]],q[:,[2,3]],q[:,[3,0]]]);E=np.vstack([E,E[:,::-1]]);nk=s.V[rig[names.index('neck01')]['head']].mean(0);t=((P[:,1]-(nk[1]-1.1))/.5).clip(0,1)*(np.hypot(P[:,0],P[:,2]-nk[2])<1.3)
            for _ in range(5):
                a=np.zeros_like(P);c=np.zeros(len(P));np.add.at(a,E[:,0],P[E[:,1]]);np.add.at(c,E[:,0],1);k=c>0;P[k]+=.5*t[k,None]*(a[k]/c[k,None]-P[k])
            P[:,0]*=1+.05*t;P[:,2]=nk[2]+(P[:,2]-nk[2])*(1+.06*t)
        if grow:P=P+normals(P,mp[F])*grow
        if filt is not None:k=filt(P);F=F[k[mp[F]].all(1)]
        
        if name=='eye':
            c=(uv[F][:,:,0].min(1)>.85)&(uv[F][:,:,1].max(1)<.16);s.part('cornea',P,F[c],uv,WW,mp);F=F[~c]
        s.part(name,P,F,uv,WW,mp,morph=(s.blink[I]*w3[:,:,None]).sum(1) if morph else None);return P
    def shell(s,name,mask,off,smooth=0):
        F=RM[Q];F=F[mask[F].all(1)];P=s.V.copy()
        if smooth:
            E=np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]);E=np.vstack([E,E[:,::-1]])
            for _ in range(smooth):
                a=np.zeros_like(P);c=np.zeros(nv);np.add.at(a,E[:,0],P[E[:,1]]);np.add.at(c,E[:,0],1);k=c>0;P[k]=.5*P[k]+.5*a[k]/c[k,None]
        N=normals(P,F);k=np.unique(F);dv=((s.V[k]-P[k])*N[k]).sum(1).max() if smooth and 0 else 0
        s.part(name,P+N*off,F,None,W)
    def body(s,extra=None):
        h=s.hide if extra is None else s.hide|extra;F=RM[Q];k=~h[F].all(1);V=s.V.copy();vis=np.zeros(nv,bool);vis[np.unique(F[k])]=True;near=vis&s.hide
        E=np.vstack([F[k][:,[0,1]],F[k][:,[1,2]],F[k][:,[2,3]],F[k][:,[3,0]]]);E=np.vstack([E,E[:,::-1]])
        for d in(.13,.13,.12,.07,.03):
            q=near&(V==s.V).all(1);V[q]-=s.N[q]*d;near=near.copy();near[E[near[E[:,0]],1]]=True
        s.part('skin',V,Q[k],UV,W,RM,s.N,s.blink)
    def save(s,name,tex,cfg):
        y0=min(p['p'][:,1].min() for p in s.parts);J=[]
        for n in keep:
            h=rig[names.index(n)]['head'];q=s.V[h].mean(0) if len(h) else np.zeros(3);J.append(q)
        J=np.array(J);J[:,1]-=y0;blob=b'';H=[]
        for p in s.parts:
            P=p['p'].copy();P[:,1]-=y0;P*=.1;lo=P.min(0);hi=P.max(0);sp=np.maximum(hi-lo,1e-6);n=len(P);e=dict(name=p['name'],n=n,lo=[round(float(x),5) for x in lo],sp=[round(float(x),5) for x in sp],o=len(blob))
            u=p['uv'];blob+=np.round((P-lo)/sp*65535).astype('u2').tobytes()+np.round(p['n']*32767).astype('i2').tobytes()+np.round((u%1.00001)*65535).astype('u2').tobytes()+p['si'].astype('u1').tobytes()+np.round(p['sw']*255).astype('u1').tobytes()
            e['i']=len(blob);blob+=p['t'].astype('u2').tobytes();e['c']=p['t'].size;blob+=b'\0'*(-len(blob)%4)
            if p['mo'] is not None:
                ix=np.where(np.abs(p['mo']).sum(1)>1e-4)[0];e['mi']=len(blob);e['mc']=len(ix);blob+=ix.astype('u2').tobytes()+np.round(p['mo'][ix]*10000).astype('i2').tobytes();blob+=b'\0'*(-len(blob)%4)
            H.append(e);assert n<65536
        cfg['eye'][1]=round(cfg['eye'][1]-y0*.1,4)
        head=dict(bones=[[n,KI[anc(par[n])] if par[n] else -1]+[round(float(x)*.1,5) for x in J[i]] for i,n in enumerate(keep)],parts=H,cfg=cfg)
        T={}
        for k,(im,fmt,q) in tex.items():
            b=io.BytesIO();im.save(b,fmt,quality=q);T[k]=f'data:image/{fmt.lower()};base64,'+base64.b64encode(b.getvalue()).decode()
        js='(window.PEOPLE=window.PEOPLE||{}).'+name+'='+json.dumps(dict(head,tex=T,bin=base64.b64encode(blob).decode()),separators=(',',':'))+';\n';open(OUT+name+'.js','w').write(js);print(name,len(js)//1024,'KB',[(e['name'],e['n']) for e in H],'height',round((s.V[:13380,1].max()-y0)*.1,3))
def im(p,size,mode='RGB'):
    i=Image.open(D+p).convert(mode);i.thumbnail((size,size),Image.LANCZOS);return i
def tone(i,sat,bri,tint):
    i=ImageEnhance.Color(i).enhance(sat);a=np.asarray(i,float)*np.array(tint)*bri;return Image.fromarray(a.clip(0,255).astype('u1'))
def eye(c):i=im('textures/eye_'+c+'.png',512,'RGBA');b=Image.new('RGB',i.size,(205,200,195));b.paste(i,mask=i.split()[3]);return b
def wrinkle(base,size,amt,seed):
    r=np.random.default_rng(seed);h=np.zeros((size,size))
    for sx,sy,a in((60,22,1),(26,60,.8),(24,11,.5),(10,24,.35)):
        fx=np.fft.fftfreq(size)[None,:]*size;fy=np.fft.fftfreq(size)[:,None]*size;g=np.exp(-((fx*sx/size)**2+(fy*sy/size)**2)*2);n=np.fft.ifft2(np.fft.fft2(r.standard_normal((size,size)))*g).real;n/=n.std();h+=a*np.exp(-np.abs(n)*1.6)
    gx=(np.roll(h,1,1)-np.roll(h,-1,1))*amt;gy=(np.roll(h,1,0)-np.roll(h,-1,0))*amt
    n=np.dstack([gx,-gy,np.ones_like(h)])
    if base is not None:b=np.asarray(base.resize((size,size)),float)/127.5-1;n[:,:,:2]+=b[:,:,:2]/b[:,:,2:].clip(.3)
    n/=np.linalg.norm(n,axis=2,keepdims=True);return Image.fromarray(((n+1)*127.5).astype('u1'))
from PIL import ImageFilter
def gb(a,r):return np.asarray(Image.fromarray(a.astype('f4'),'F').filter(ImageFilter.GaussianBlur(r)),float) if 0 else fblur(a,r)
def fblur(a,r):
    h,w=a.shape;fx=np.fft.fftfreq(w)[None,:];fy=np.fft.fftfreq(h)[:,None];rx,ry=(r if isinstance(r,tuple) else (r,r));return np.fft.ifft2(np.fft.fft2(a)*np.exp(-2*np.pi**2*((fx*rx)**2+(fy*ry)**2))).real
def hairtex(path,size,col,streak=0,flat=1.,ncol=1.6,seed=2):
    a=np.asarray(im(path,size,'RGBA'),float);al=a[:,:,3]/255;l=a[:,:,:3].mean(2);w=al+1e-3
    lo=fblur(l*w,size/28)/fblur(w,size/28).clip(1e-3);hp=(l-lo)/(lo+22)
    if streak:
        q=np.random.default_rng(seed);n=np.zeros_like(l)
        for sx,k in((.7,1.),(1.6,.8),(4,.6)):m=fblur(q.standard_normal(l.shape),(sx,size/9));n+=k*m/m.std()
        hp=hp*.6+n/n.std()*streak
    hp=hp.clip(-.75,1.1);L=(1+hp)*(1-flat+flat*0+flat)
    rgb=(L[:,:,None]*np.array(col)).clip(0,255);h=fblur(hp,.5);gx=(np.roll(h,1,1)-np.roll(h,-1,1))*ncol;gy=(np.roll(h,1,0)-np.roll(h,-1,0))*ncol
    N=np.dstack([gx,-gy,np.ones_like(h)]);N/=np.linalg.norm(N,axis=2,keepdims=True)
    return Image.fromarray(np.dstack([rgb,al*255]).clip(0,255).astype('u1'),'RGBA'),Image.fromarray(((N+1)*127.5).astype('u1'))
def longhair(m,seed=5):
    p=m.parts[-1];T=p['t'].reshape(-1,3);q=p['p'];uv=p['uv'];r=np.random.default_rng(seed);A=uv[T];d=(A[:,1,0]-A[:,0,0])*(A[:,2,1]-A[:,0,1])-(A[:,2,0]-A[:,0,0])*(A[:,1,1]-A[:,0,1]);d=np.where(np.abs(d)<1e-12,1e-12,d);cen=q.mean(0)
    def at(x,y,tri):
        a=((A[:,1,0]-x)*(A[:,2,1]-y)-(A[:,2,0]-x)*(A[:,1,1]-y))/d;b=((A[:,2,0]-x)*(A[:,0,1]-y)-(A[:,0,0]-x)*(A[:,2,1]-y))/d;c=1-a-b;k=np.minimum(np.minimum(a,b),c);k=k+.02*(np.arange(len(k))==tri);i=k.argmax()
        if k[i]<-.02:return None
        w=np.array([a[i],b[i],c[i]]);t=T[i];return i,(q[t]*w[:,None]).sum(0),(p['n'][t]*w[:,None]).sum(0),t[w.argmax()]
    m.uvt=A;P=[];N=[];U=[];SI=[];SW=[];F=[];cnt=0;um=uv[:,0].max()*0+.60;tries=0
    while cnt<520 and tries<3000:
        tries+=1;x=r.uniform(.01,.60);y1=r.uniform(.55,.99);ln=r.uniform(.3,.9);pts=[];tri=-1
        for s_ in np.linspace(0,1,13):
            h=at(x,y1-ln*s_,tri)
            if h is None:
                if pts:break
                continue
            tri=h[0]
            if pts and np.linalg.norm(h[1]-pts[-1][0])>1.0:break
            pts.append((h[1],h[2],h[3],y1-ln*s_))
        if len(pts)<6:continue
        X=np.array([a[0] for a in pts]);Nn=np.array([a[1] for a in pts]);Nn/=np.linalg.norm(Nn,axis=1,keepdims=True)+1e-9;s_=np.linspace(0,1,len(X));D=np.gradient(X,axis=0);D/=np.linalg.norm(D,axis=1,keepdims=True)+1e-9;S=np.cross(D,Nn);S/=np.linalg.norm(S,axis=1,keepdims=True)+1e-9
        fly=r.random()<.22;off=.015+r.uniform(.0,.07)*np.sin(np.pi*s_.clip(0,1))+(r.uniform(.05,.22)*s_**2 if fly else 0);ph=r.uniform(0,6.3);wav=r.uniform(.02,.07 if not fly else .14)*np.sin(s_*r.uniform(3,8)+ph)*s_
        X=X+Nn*off[:,None]+S*wav[:,None];wd=(r.uniform(.012,.03) if fly else r.uniform(.05,.13))*(np.minimum(1,s_*3.5+.03)*np.minimum(1,(1-s_)*2.5+.06))
        b=sum(len(a) for a in P);c=len(X);P.append(np.stack([X-S*wd[:,None],X+S*wd[:,None]],1).reshape(-1,3));nn=np.stack([Nn-S*.35,Nn+S*.35],1).reshape(-1,3);N.append(nn/np.linalg.norm(nn,axis=1,keepdims=True));du=.012
        ux=.30*(x>.30)+.06+.16*((x*7.3)%1);U.append(np.stack([np.stack([np.full(c,ux-du),.80-.45*s_],1),np.stack([np.full(c,ux+du),.80-.45*s_],1)],1).reshape(-1,2));v=np.repeat([a[2] for a in pts],2);SI.append(p['si'][v]);SW.append(p['sw'][v])
        for i in range(c-1):F+=[[b+2*i,b+2*i+1,b+2*i+2],[b+2*i+1,b+2*i+3,b+2*i+2]]
        cnt+=1
    print('locks',cnt);n=len(q);p['t']=np.concatenate([T.ravel(),(np.array(F)+n).ravel()])
    for k,a in(('p',P),('n',N),('uv',U),('si',SI),('sw',SW)):p[k]=np.concatenate([p[k]]+a)
def hairline(h,m):
    """thin the hair out into separate strands where the mesh ends, so it has no cut edge"""
    from PIL import ImageDraw
    a=np.asarray(h).copy();H,W_=a.shape[:2];M=Image.new('L',(W_,H));g=ImageDraw.Draw(M)
    for t in m.uvt:g.polygon([(x*W_,(1-y)*H) for x,y in t],fill=255)
    M=np.asarray(M)>0;din=np.zeros((H,W_));e=M.copy()
    for i in range(30):
        din+=e;f=e.copy();f[1:]&=e[:-1];f[:-1]&=e[1:];f[:,1:]&=e[:,:-1];f[:,:-1]&=e[:,1:];e=f
    q=np.random.default_rng(9);n=fblur(q.standard_normal((H,W_)),(1.1,16));n=(n/n.std()*.5+.5).clip(0,1);yy=np.mgrid[0:H,0:W_][0]/H
    k=((din/9)*1.3+n*.6-.45).clip(0,1);k=np.where(yy<.45,k,1);al=a[:,:,3]*k;a[:,:,3]=al.astype('u1');return Image.fromarray(a,'RGBA')
def fithair(d,m,V,line,shells=(0,.035,.07),room=.05,squash=.75,front=9,fr=.04,cut=.2):
    """short haircut: tucked under whatever sits above line(P)=0, laid out in a few layers"""
    keeph=m.hide.copy();P=m.proxy('proxies/hair/'+d,'hair');m.hide=keeph;p=m.parts.pop();q=p['p'];sk=np.arange(13380);sk=sk[HW[:13380]>.6];nr=np.empty(len(q),int)
    for i in range(len(q)):nr[i]=sk[((V[sk]-q[i])**2).sum(1).argmin()]
    N=m.N[nr];dd=((q-V[nr])*N).sum(1);out=[];h=line(q);k=(1-(-h/.45).clip(0,1))
    for j,o in enumerate(shells):
        t=(dd*np.where(h<0,squash,1)).clip(.02)+o;lim=room+o*.2;t2=np.where(t>lim,t*(1-k)+lim*k,t);w=dict(p);w['p']=q+N*(t2-dd)[:,None];w['uv']=p['uv']+np.array([[0,0],[.004,-.006],[-.005,-.011]][j%3]);out.append(w)
    n=len(q);T=p['t'].reshape(-1,3);T=T[(h[T]<cut).all(1)&~((h[T]>-fr)&(q[T][:,:,2]>front)&(np.abs(q[T][:,:,0])<.5)).any(1)]
    c={a:np.concatenate([w[a] for w in out]) for a in('p','n','uv','si','sw')};c.update(name='hair',mo=None,t=np.concatenate([T+n*j for j in range(len(out))]).ravel());m.parts.append(c)
arms=[KI[n] for n in keep if n.startswith(('wrist','finger'))]
def hands(V):return W[:,arms].sum(1)>.55
HW=W[:,KI['head']]+W[:,KI['jaw']]+W[:,KI['eye.L']]+W[:,KI['eye.R']]
def medic(name,V,skin,eyec,brow,hair=None):
    m=Man(V);m.proxy('proxies/clothes/male_casualsuit02','scrub');m.proxy('proxies/clothes/shoes04','shoe')
    ey=V[rig[names.index('eye.L')]['head']].mean(0);top=V[:13380,1].max();fz=V[:13380][HW[:13380]>.9][:,2].max()
    b=np.zeros(nv,bool);b[:13380]=True;ear=np.abs(V[:,0])>.70
    sd=V[:,1]-(ey[1]+.52-(ey[2]-V[:,2])*.30)
    cap=b&(HW>.6)&(sd>-.35);m.shell('cap',cap,.075,3);c=m.parts[-1];q=c['p'];ang=np.arctan2(q[:,0],q[:,2]-ey[2]+.9);c['uv']=np.stack([ang/(2*np.pi)+.5,(.5+(q[:,1]-(ey[1]+.52-(ey[2]-q[:,2])*.30))*.22).clip(0,1)],1)
    if hair:fithair(hair[0],m,V,lambda q:q[:,1]-(ey[1]+.52-(ey[2]-q[:,2])*.30),room=.015,front=ey[2]-.35,fr=.3,cut=.17)
    f=V[:13380][HW[:13380]>.6];f=f[f[:,2]>ey[2]-1.5];nx,ny=33,25;X=np.linspace(-.74,.74,nx);Y=np.linspace(ey[1]-1.42,ey[1]-.20,ny);Z=np.zeros((ny,nx))
    for j,y in enumerate(Y):
        for i,x in enumerate(X):
            dd=np.hypot(f[:,0]-x,f[:,1]-y);k=dd<.17
            while not k.any():dd=dd-.05;k=dd<.17
            Z[j,i]=(f[k,2]).max()
    Z=(Z+Z[:,::-1])/2
    for _ in range(7):
        E=np.pad(Z,1,mode='edge');Z=np.maximum(.25*(E[:-2,1:-1]+E[2:,1:-1]+E[1:-1,:-2]+E[1:-1,2:]),Z-.03)
    P=np.stack([np.tile(X,(ny,1)),np.tile(Y[:,None],(1,nx)),Z+.05],2).reshape(-1,3);r=np.arange(nx*ny).reshape(ny,nx);F=np.stack([r[:-1,:-1],r[:-1,1:],r[1:,1:],r[1:,:-1]],2).reshape(-1,4);uu,vv=np.meshgrid(np.linspace(0,1,nx),np.linspace(0,1,ny));WW=np.zeros((nx*ny,len(keep)));WW[:,KI['head']]=1
    m.part('mask',P,F,np.stack([uu.ravel(),vv.ravel()],1),WW);H=hands(V);H[13380:]=False;m.shell('glove',H,.018)
    m.body(H);m.proxy('eye','eye');m.proxy('proxies/eyebrows/'+brow,'brow');m.proxy('proxies/eyelashes/eyelashes01','lash',morph=True)
    X={}
    if hair:a,b=hairtex('proxies/hair/'+hair[0]+'.webp',1024,hair[1]);X={'hair':(a,'WEBP',80),'hairN':(b,'JPEG',80)}
    m.save(name,{**X,'skin':(skin,'JPEG',80),'eye':(eye(eyec),'JPEG',80),'brow':(im('proxies/eyebrows/'+brow+'.webp',256,'RGBA'),'WEBP',80),'lash':(im('proxies/eyelashes/eyelashes01.webp',256,'RGBA'),'WEBP',80),'scrubN':(wrinkle(im('proxies/clothes/male_casualsuit02_normal.webp',1024),1024,.62,3),'JPEG',80),'shoe':(im('proxies/clothes/shoes04.webp',512),'JPEG',75)},{'eye':[round(float(x)*.1,4) for x in ey]})
FX='expression/units/caucasian/'
if __name__=='__main__':
    who=sys.argv[1:] or['ward','daniel','bennett','ruth']
    if 'ward' in who:medic('ward',human('male',.72,-.1,-.12,.12,{'nose/nose-hump-incr':.5,'nose/nose-scale-vert-incr':.3,'cheek/*-cheek-volume-decr':.55,'eyes/*-eye-bag-incr':.5,'head/head-rectangular':.35,FX+'eyebrows-left-down':.25,FX+'eyebrows-right-down':.25,'eyes/*-eye-eyefold-down':.3}),tone(im('skins/old_caucasian_male.jpg',2048),.62,.8,(1,.985,.96)),'grey','eyebrow009')
    if 'daniel' in who:medic('daniel',human('male',0,0,-.1,.2,{'head/head-oval':.4,'nose/nose-scale-horiz-decr':.2}),tone(im('skins/young_caucasian_male.jpg',1024),.62,.82,(1,.985,.96)),'brown','eyebrow012',('short02',(44,31,23)))
    if 'bennett' in who:
        V=human('male',.42,.25,.3,.25,{'head/head-square':.5,'chin/chin-width-incr':.5,'nose/nose-width3-incr':.5,'nose/nose-volume-incr':.3,'eyes/*-eye-bag-incr':.3,'neck/neck-double-incr':.3,'mouth/mouth-scale-vert-decr':.3,FX+'eyebrows-left-inner-up':.3,FX+'eyebrows-right-inner-up':.3})
        m=Man(V);nk=V[rig[names.index('neck01')]['head']].mean(0);NW=W[:,[KI['neck01'],KI['neck02'],KI['neck03'],KI['spine01'],KI['spine02']]].sum(1);t=((nk[1]+1.3-V[:,1])/.8).clip(0,1)*NW.clip(0,1)*.13
        m.proxy('proxies/clothes/male_elegantsuit01','suit');m.proxy('proxies/clothes/shoes04','shoe');V=V.copy();V[:,0]*=1-t;V[:,2]=nk[2]+(V[:,2]-nk[2])*(1-t);m.V=V;m.body();m.proxy('eye','eye');m.proxy('proxies/eyebrows/eyebrow004','brow');m.proxy('proxies/eyelashes/eyelashes01','lash',morph=True);ey=V[rig[names.index('eye.L')]['head']].mean(0)
        fithair('short02',m,V,lambda q:q[:,1]-(ey[1]+.34+(q[:,2]-ey[2]+.7)*.05),room=.03,front=ey[2]-.35);ha,hb=hairtex('proxies/hair/short02.webp',1024,(84,76,68))
        s=np.asarray(im('proxies/clothes/male_elegantsuit01.webp',2048),float);l=s.mean(2,keepdims=True);dark=l<120;s=np.where(dark,l*np.array([.5,.56,.72])+np.array([2,3,6]),l*np.array([.17,.2,.27]));suit=Image.fromarray(s.clip(0,255).astype('u1'));suit.thumbnail((1024,1024))
        m.save('bennett',{'hair':(ha,'WEBP',80),'hairN':(hb,'JPEG',80),'skin':(tone(im('skins/middleage_caucasian_male.jpg',2048),.64,.8,(1,.98,.955)),'JPEG',80),'eye':(eye('brownlight'),'JPEG',80),'brow':(im('proxies/eyebrows/eyebrow004.webp',256,'RGBA'),'WEBP',80),'lash':(im('proxies/eyelashes/eyelashes01.webp',256,'RGBA'),'WEBP',80),'suit':(suit,'JPEG',82),'suitN':(wrinkle(None,1024,.45,8),'JPEG',75),'shoe':(im('proxies/clothes/shoes04.webp',512),'JPEG',75)},{'eye':[round(float(x)*.1,4) for x in ey]})
    if 'ruth' in who:
        V=human('female',.08,-.25,-.35,0,{'cheek/*-cheek-volume-decr':.6,'eyes/*-eye-bag-incr':.6,'head/head-oval':.4,'mouth/mouth-angles-down':.4,'measure/x':0} if 0 else {'cheek/*-cheek-volume-decr':.6,'eyes/*-eye-bag-incr':.6,'head/head-oval':.4,'mouth/mouth-angles-down':.4})
        m=Man(V);m.proxy('proxies/hair/long01','hair');longhair(m)
        TI=np.array(G['helper-tights']);SK=np.array(G['helper-skirt']);arm=W[:,[KI[n] for n in keep if n.startswith(('lowerarm','wrist','finger'))]].sum(1);ny=V[rig[names.index('neck01')]['head']].mean(0)[1];wy=V[np.unique(SK),1].max()
        ok=(V[:,1]>wy-1.5)&(V[:,1]<ny-.05)&(arm<.35);F=np.vstack([TI[ok[TI].all(1)],SK]);P=V.copy();E=np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]);E=np.vstack([E,E[:,::-1]])
        for _ in range(26):
            a=np.zeros_like(P);c=np.zeros(nv);np.add.at(a,E[:,0],P[E[:,1]]);np.add.at(c,E[:,0],1);k=c>0;P[k]=.6*P[k]+.4*a[k]/c[k,None]
        N=normals(P,F);sk=np.zeros(nv,bool);sk[np.unique(SK)]=True;P+=N*np.where(sk,.12,.26)[:,None];t=((wy-P[:,1])/(wy+7)).clip(0,1);ang=np.arctan2(P[:,2]-.3,P[:,0]);P[:,1]-=sk*t*.35;fold=1+sk*t*(.07*np.sin(ang*11)+.05*np.sin(ang*5+1)-.1);P[:,0]*=fold;P[:,2]=.3+(P[:,2]-.3)*fold
        uv=np.stack([(ang/np.pi*.5+.5)%1,((P[:,1]+8)/16).clip(0,1)],1);m.part('gown',P,F,uv,W)
        hid=np.zeros(nv,bool);hid[:13380]=((V[:13380,1]<ny-float(os.environ.get('NECK','.8')))|((np.abs(V[:13380,0])>.95)&(V[:13380,1]<ny+.1)&('NECK' not in os.environ)))&(V[:13380,1]>-5.6)&(arm[:13380]<.28);m.body(hid);al=W[:,[KI[n] for n in keep if n.endswith('.L') and n.startswith(('lowerarm','wrist','finger'))]].sum(1)>.5;al[13380:]=False;F=RM[Q];m.part('arm',V,Q[al[F].all(1)],UV,W,RM,m.N,m.blink);m.proxy('eye','eye');m.proxy('proxies/eyebrows/eyebrow001','brow');m.proxy('proxies/eyelashes/eyelashes02','lash',morph=True);ey=V[rig[names.index('eye.L')]['head']].mean(0)
        h,hn=hairtex('proxies/hair/long01.webp',1024,(30,25,23),streak=.33);h=hairline(h,m)
        m.save('ruth',{'skin':(tone(im('skins/young_caucasian_female.jpg',2048),.42,.8,(.96,1,1.01)),'JPEG',82),'eye':(eye('ice'),'JPEG',80),'brow':(im('proxies/eyebrows/eyebrow001.webp',256,'RGBA'),'WEBP',80),'lash':(im('proxies/eyelashes/eyelashes02.webp',256,'RGBA'),'WEBP',80),'hair':(h,'WEBP',84),'hairN':(hn,'JPEG',82)},{'eye':[round(float(x)*.1,4) for x in ey]})

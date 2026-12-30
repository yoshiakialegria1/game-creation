import json,numpy as np,base64,io,struct,sys
from PIL import Image
import fast_simplification as fs
P=json.load(open('people.json'));W=json.load(open('world.json'))
s2l=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4);l2s=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,0,1)**(1/2.4)-.055)
cache={}
def load(src):
    if src not in cache:cache[src]=Image.open(io.BytesIO(base64.b64decode(src.split(',')[1]))).convert('RGBA')
    return cache[src]
def tint(img,c):
    a=np.asarray(img,float)/255;a=a.copy();a[:,:,:3]=l2s(np.clip(s2l(a[:,:,:3])*np.array(c),0,1));return a
def cut(p,uv,t,al,lv):
    "split triangles and keep only those the texture shows"
    for _ in range(lv):
        A,B,C=t.T;n=len(p);ab=(p[A]+p[B])/2;bc=(p[B]+p[C])/2;ca=(p[C]+p[A])/2;k=len(t);p=np.vstack([p,ab,bc,ca]);uv=np.vstack([uv,(uv[A]+uv[B])/2,(uv[B]+uv[C])/2,(uv[C]+uv[A])/2]);i=np.arange(k)+n;j=i+k;l=j+k
        t=np.vstack([np.stack(q,1) for q in((A,i,l),(i,B,j),(l,j,C),(i,j,l))])
    c=uv[t].mean(1);H,Wd=al.shape;a=al[((1-c[:,1])*(H-1)).astype(int).clip(0,H-1),(c[:,0]*(Wd-1)).astype(int).clip(0,Wd-1)];return p,uv,t[a>.42]
def parts(who):
    out=[]
    for m in P[who]:
        if m['nm'] in('lash','cornea') or m['op']<.5:continue
        p=np.array(m['pos']).reshape(-1,3);uv=np.array(m['uv']).reshape(-1,2) if m['uv'] else np.zeros((len(p),2));uv=uv/65535 if uv.max()>2 else uv;t=np.array(m['ix']).reshape(-1,3)
        tex=tint(load(m['src']),m['c']) if m['src'] else None
        if tex is not None and m['nm'] in('hair','brow','cap','mask'):
            if m['nm']=='hair' and who=='Ruth':
                p,uv,t=cut(p,uv,t,tex[:,:,3],1 if len(t)<9000 else 0)
            else:p,uv,t=cut(p,uv,t,tex[:,:,3],{'brow':2,'hair':1}.get(m['nm'],1))
        if m['nm'] in('skin','arm','eye') and len(t)==0:continue
        out.append((m['nm'],p,uv,t,tex,l2s(np.array(m['c'])).clip(0,1)))
    return out
def weld(p,t):
    k=np.round(p,4);u,i=np.unique(k,axis=0,return_inverse=True);t=i.reshape(-1)[t];t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])];return u,t
def sample(q,p,uv,t,tex,c):
    if tex is None:return np.tile(c,(len(q),1))
    cen=p[t].mean(1);o=[]
    H,Wd=tex.shape[:2]
    for x in q:
        k=((cen-x)**2).sum(1).argsort()[:6];u=uv[t[k]].mean(1);o.append(np.median(tex[((1-u[:,1]%1)*(H-1)).astype(int),((u[:,0]%1)*(Wd-1)).astype(int),:3],0))
    return np.array(o)
def dec(p,t,n):
    if len(t)<=n:return p,t
    a,b=fs.simplify(p.astype('f4'),t.astype('i4'),target_count=int(n),agg=4);return a.astype(float),b
low={};B=1
def build(who):
    global B
    B={'Ward':.8,'WardStanding':.62,'Bennett':.75,'Daniel':.6,'Ruth':.55}.get(who,1)
    res=[]
    for nm,p,uv,t,tex,c in parts(who):
        q,f=weld(p,t);zone=[(f,None)]
        if nm=='skin':
            cy=q[f].mean(1);fy=1.0 if who=='Hand' else (q[:,1].max()-.27);head=cy[:,1]>fy;zone=[(f[cy[:,1]>fy-.05],760*B),(f[cy[:,1]<=fy],{'Ruth':420}.get(who,240)*B)]
        else:zone=[(f,B*{'suit':900,'scrub':700,'gown':420,'shoe':90,'cap':90,'mask':110,'glove':420,'eye':90,'brow':60,'arm':420}.get(nm,260 if nm=='hair' else 160))]
        if nm=='hair' and who=='Ruth':
            e=p[t];ln=np.linalg.norm(e[:,0]-e[:,1],axis=1);zone=[(f,900*B)]
        for g,n in zone:
            if not len(g):continue
            u=np.unique(g);r=np.zeros(len(q),int);r[u]=np.arange(len(u));a,b=dec(q[u],r[g],n)
            if not len(b):continue
            if nm in('suit','scrub'):
                lo=a[:,1].min();a[a[:,1]<lo+.03,1]-=.045
            col=sample(a[b].mean(1),p,uv,t,tex,c)
            if nm in('suit','scrub','gown','mask','cap','glove'):col=col*.8
            if nm=='shoe':col=np.minimum(col,.13)
            for tri,k in zip(a[b],col):res.append([round(float(x),4) for x in tri.ravel()]+[round(float(x),3) for x in k])
    low[who]=res;print(who,len(res))
def glb(who):
    bufs=b'';acc=[];bv=[];mesh=[];nodes=[];mats=[];imgs=[];texs=[];tid={}
    def add(a,ct,ty,tg=None):
        nonlocal bufs
        bufs+=b'\0'*(-len(bufs)%4);v=dict(buffer=0,byteOffset=len(bufs),byteLength=a.nbytes)
        if tg:v['target']=tg
        bv.append(v);bufs+=a.tobytes();d=dict(bufferView=len(bv)-1,componentType=ct,count=len(a) if ty!='SCALAR' else a.size,type=ty)
        if ty=='VEC3':d['min']=a.min(0).tolist();d['max']=a.max(0).tolist()
        acc.append(d);return len(acc)-1
    L=[]
    for nm,p,uv,t,tex,c in parts(who):
        for q in np.array_split(t,-(-len(t)//9000)):L.append((nm,p,uv,q,tex,c))
    cu=np.array([[x,y,z] for x in(-1,1) for y in(-1,1) for z in(-1,1)])*.01;ct=np.array([[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]])
    for n,o in(('MarkOrigin',(0,0,0)),('MarkFront',(0,0,.5)),('MarkTop',(0,.5,0))):L.append((n,cu+np.array(o),np.zeros((8,2)),ct,None,np.array([.5,.5,.5])))
    cnt={}
    for nm,p,uv,t,tex,c in L:
        cnt[nm]=cnt.get(nm,0)+1;name=nm+(str(cnt[nm]) if cnt[nm]>1 else '')
        u=np.unique(t);r=np.zeros(len(p),int);r[u]=np.arange(len(u));p=p[u];uv=uv[u];t=r[t];fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);
        w,ix=np.unique(np.round(p,4),axis=0,return_inverse=True);ix=ix.reshape(-1);N=np.zeros((len(w),3))
        for k in range(3):np.add.at(N,ix[t[:,k]],fn)
        N=N[ix];N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12;N[np.linalg.norm(N,axis=1)<.5]=[0,1,0]
        m=dict(name=who+'_'+name,doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.7))
        if tex is not None:
            key=nm
            if key not in tid:
                i=Image.fromarray((tex[:,:,:3]*255).round().astype('u1'));i.thumbnail((1024,1024));b=io.BytesIO();i.save(b,'PNG' if nm in('mask','cap') else 'JPEG',quality=88);d=b.getvalue();bufs+=b'\0'*(-len(bufs)%4);bv.append(dict(buffer=0,byteOffset=len(bufs),byteLength=len(d)));bufs+=d;imgs.append(dict(bufferView=len(bv)-1,mimeType='image/png' if nm in('mask','cap') else 'image/jpeg'));texs.append(dict(source=len(imgs)-1,sampler=0));tid[key]=len(texs)-1
            m['pbrMetallicRoughness']['baseColorTexture']=dict(index=tid[key])
        else:m['pbrMetallicRoughness']['baseColorFactor']=s2l(c).tolist()+[1]
        mats.append(m);uv2=np.stack([uv[:,0],1-uv[:,1]],1)
        mesh.append(dict(name=name,primitives=[dict(attributes=dict(POSITION=add(p.astype('<f4'),5126,'VEC3',34962),NORMAL=add(N.astype('<f4'),5126,'VEC3',34962),TEXCOORD_0=add(uv2.astype('<f4'),5126,'VEC2',34962)),indices=add(t.astype('<u4').ravel(),5125,'SCALAR',34963),material=len(mats)-1)]));nodes.append(dict(name=name,mesh=len(mesh)-1))
    nodes.append(dict(name=who,children=list(range(len(nodes)))));bufs+=b'\0'*(-len(bufs)%4)
    j=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[len(nodes)-1])],nodes=nodes,meshes=mesh,materials=mats,accessors=acc,bufferViews=bv,buffers=[dict(byteLength=len(bufs))],samplers=[dict(magFilter=9729,minFilter=9987)])
    if imgs:j['images']=imgs;j['textures']=texs
    js=json.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4);open('glb/'+who+'.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(bufs))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bufs),0x004E4942)+bufs);print(who,'glb',(len(js)+len(bufs))//1024,'KB max tris',max(len(a[3]) for a in L))
who=sys.argv[1];build(who);'noglb' in sys.argv or glb(who);json.dump(low[who],open('low_'+who+'.json','w'))

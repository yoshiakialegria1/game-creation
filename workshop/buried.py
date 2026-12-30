# is any place for a small thing inside something else? python3 buried.py py.json
import json,re,sys,numpy as np
D=json.load(open(sys.argv[1]));s=open('../the-last-examination-roblox/source/Layout.luau').read();i=s.find('MOVES = {');j=s.find('LOW =');M=s[i:j]
places=[]
for kind in('tags','batt','throw'):
    a=M.find('["%s"]={'%kind);depth=0;k=a+len('["%s"]='%kind);e=k
    while True:
        c=M[e];depth+=c=='{';depth-=c=='}';e+=1
        if depth==0:break
    for q in re.findall(r'\{"(\w)",(-?[\d.]+),(-?[\d.]+),(-?[\d.]+),(-?[\d.]+)\}',M[k:e]):places.append((kind,q[0])+tuple(float(v) for v in q[1:]))
print(len(places),'places')
B=[]
for t,x,y,z,cf,col,mat,tr,tx in D['p']:
    if max(x,y,z)/3<.13 or tr>.95:continue
    B.append((t,np.array([x,y,z])/3,np.array(cf[:3])/3,np.array(cf[3:]).reshape(3,3)))
S=np.array([b[1] for b in B]);C=np.array([b[2] for b in B]);R=np.array([b[3] for b in B])
H=dict(tags=.012,batt=.03,throw=.12)
for kind,room,x,y,z,ry in places:
    pts=np.array([[x+a,y+h,z+b] for h in(.02 if kind!='tags' else .006,H[kind]) for a,b in((0,0),(.03,0),(-.03,0),(0,.03),(0,-.03))]);bad=[]
    d=pts[:,None]-C[None];L=np.einsum('pbi,bij->pbj',d,R);inside=(np.abs(L)<S[None]/2-.002).all(2)
    for b in np.where(inside.any(0))[0]:
        if S[b].max()>3 and S[b].min()>1.5:continue # an invisible box or a whole room
        bad.append((B[b][0],[round(float(v),2) for v in S[b]],[round(float(v),2) for v in C[b]],int(inside[:,b].sum())))
    if bad:print(kind,room,x,y,z,bad[:4])
# and the cloths
for id_,cf,c,tr in D['m']:
    m=D['ml'][id_-1]
    V=np.array(m['P']).reshape(-1,3)/3@np.array(cf[3:]).reshape(3,3).T+np.array(cf[:3])/3;lo,hi=V.min(0),V.max(0)
    for kind,room,x,y,z,ry in places:
        if lo[0]<x<hi[0] and lo[2]<z<hi[2] and lo[1]-.05<y<hi[1]+.05:
            k=np.hypot(V[:,0]-x,V[:,2]-z)<.05
            if k.any():print('cloth or person over',kind,room,x,y,z,'height there',V[k][:,1].max().round(3))

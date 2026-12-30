# does anything hang in the air? floating.py dump.json
import json,sys,numpy as np
D=json.load(open(sys.argv[1]));C=[];H=[];N=[]
for p in D['p']:
    c=np.array(p[4][:3])/3;R=np.array(p[4][3:]).reshape(3,3);s=np.array(p[1:4])/6
    C.append(c);H.append(np.abs(R)@s);N.append((p[0],[round(v/3,3) for v in p[1:4]],c.round(3).tolist(),[round(v,2) for v in p[5]],p[6]))
for m in D['m']:
    P=np.array(D['ml'][m[0]-1]['P']).reshape(-1,3)@np.array(m[1][3:]).reshape(3,3).T+np.array(m[1][:3]);lo,hi=P.min(0)/3,P.max(0)/3;C.append((lo+hi)/2);H.append((hi-lo)/2);N.append(None)
C=np.array(C);H=np.array(H);n=len(C);from_=0;out=[]
# groups of things that touch each other; a group that touches no wall, floor or ceiling hangs in the air
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
I=[];J=[]
for i in range(n):
    k=np.where((np.abs(C-C[i])<=H+H[i]+.012).all(1))[0];I+= [i]*len(k);J+=k.tolist()
lab=connected_components(coo_matrix((np.ones(len(I)),(I,J)),(n,n)),False)[1]
size=np.bincount(lab);big=np.array([H[lab==g].max() for g in range(lab.max()+1)])
print('groups',len(size));seen={}
for g in np.argsort(-size):
    if big[g]>1.2:continue
    q=np.where(lab==g)[0];o=np.where(lab!=g)[0];best=9
    for i in q:
        d=np.maximum(np.abs(C[o]-C[i])-H[o]-H[i],0);r=np.sqrt((d**2).sum(1));k=r.argmin()
        if r[k]<best:best=r[k];who=o[k];me=i
    if best<.03:continue
    print('gap %.3f'%best,len(q),'things',C[me].round(2).tolist(),N[me] and (N[me][1],N[me][3],N[me][4]),'| nearest',N[who] and (N[who][1],N[who][2],N[who][4]))

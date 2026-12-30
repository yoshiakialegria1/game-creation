# keep only what is near some places: python3 near.py in.json out.json r x z [x z ...]
import json,sys
D=json.load(open(sys.argv[1]));r=float(sys.argv[3])*3;v=[float(a)*3 for a in sys.argv[4:]];Q=list(zip(v[::2],v[1::2]))
def near(cf,size=0): return any(abs(cf[0]-x)<r+size/2 and abs(cf[2]-z)<r+size/2 for x,z in Q)
D['p']=[p for p in D['p'] if near(p[4],max(p[1:4]) if max(p[1:4])<120 else 60)]
D['d']=[p for p in D['d'] if near(p[4],max(p[1:4]))]
D['l']=[l for l in D['l'] if near([l[1],0,l[3]],6)]
ml=[];new={};mm=[]
for m in D['m']:
    if not near(m[1],3):continue
    if m[0] not in new:ml.append(D['ml'][m[0]-1]);new[m[0]]=len(ml)
    mm.append([new[m[0]]]+m[1:])
D['m'],D['ml']=mm,ml
json.dump(D,open(sys.argv[2],'w'));print({k:len(x) for k,x in D.items()})

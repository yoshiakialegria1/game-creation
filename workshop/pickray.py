# what does a pixel show? pickray.py q.json dumpdir ex ey ez tx ty tz fov px py [px py ...]  (pixels inside an 840x560 view)
import json,sys,numpy as np
D=json.load(open(sys.argv[1]));dd=sys.argv[2];a=[float(x) for x in sys.argv[3:]];eye=np.array(a[:3])*3;at=np.array(a[3:6])*3;fov=a[6];Q=a[7:]
f=at-eye;f/=np.linalg.norm(f);r=np.cross(f,[0,1,0]);r/=np.linalg.norm(r);u=np.cross(r,f);h=np.tan(np.radians(fov/2));asp=1.5
for px,py in zip(Q[::2],Q[1::2]):
    d=f+r*((px+.5)/840*2-1)*h*asp+u*(1-(py+.5)/560*2)*h;best=[]
    for i,(id_,cf,c,tr) in enumerate(D['m']):
        m=D['ml'][id_-1];L=np.array(m['P']).reshape(-1,3);P=L@np.array(cf[3:]).reshape(3,3).T+np.array(cf[:3]);A,B,C=P[0::3],P[1::3],P[2::3];e1,e2=B-A,C-A;q=np.cross(d,e2);det=(e1*q).sum(1);det=np.where(abs(det)<1e-12,1e-12,det);s=eye-A;v=(s*q).sum(1)/det;w=np.cross(s,e1);z=(w@d)/det;t=(e2*w).sum(1)/det;k=(v>=0)&(z>=0)&(v+z<=1)&(t>0)
        for j in np.where(k)[0]:
            U=np.array(m['U']).reshape(-1,2)[j*3:j*3+3] if m.get('U') else None;col=None
            if U is not None and m.get('tex'):
                uv=U[0]*(1-v[j]-z[j])+U[1]*v[j]+U[2]*z[j];im=np.frombuffer(open(f"{dd}/t{m['tex']}.raw",'rb').read(),np.uint8).reshape(m['h'],m['w'],4);col=im[int(uv[1]*(m['h']-1)),int(uv[0]*(m['w']-1)),:3].tolist()
            best.append((round(float(t[j]),3),i,m.get('tex'),len(A),col,(L[j*3:j*3+3].mean(0)/3).round(3).tolist()))
    best.sort(key=lambda x:x[0]);print(px,py);[print('   ',b) for b in best[:4]]

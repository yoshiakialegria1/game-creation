import numpy as np,base64,io
from PIL import Image,ImageFilter
import os;S=os.path.dirname(os.path.abspath(__file__))+'/';W,H=960,660
def L(n):
    a=np.asarray(Image.open(S+'ph_'+n+'.png').convert('RGB'),float);g=a.mean(2,keepdims=True);return g+(a-g)*.55
def blur(m,r):return np.asarray(Image.fromarray((m*255).clip(0,255).astype('u1')).filter(ImageFilter.GaussianBlur(r)),float)/255
yy,xx=np.mgrid[0:H,0:W]
m=blur((xx>480)*1.,14)[...,None];f0,f1,f2=L('face0'),L('face1'),L('face2')
P={'face':f0*(1-m)+f1*m,'face_b':((f2/255)**1.18*255)*.96}
h=L('hand')
arm=blur((h.mean(2)>92)*1.,1.2)
for x,y,rx,ry,k in[(262,247,22,9,.55),(292,246,8,13,.45),(345,250,7,13,.4),(238,328,20,9,.5),(276,328,8,12,.42),(330,322,7,13,.35)]:
    q=np.exp(-(((xx-x)/rx)**2+((yy-y)/ry)**2)*1.1)*k*arm;h=h*(1-q[...,None])+np.array([18,20,34])*q[...,None]
P['hand']=h
w=L('wrist')[:,::-1];arm=blur((w.mean(2)>95)*1.,1.5)
def band(cx,wd):return np.exp(-(((xx-(cx+26*(1-((yy-330)/85.)**2).clip(0,1)))/wd)**2))
r=np.random.default_rng(1);n=blur((r.random((H,W))),5);n=(n-n.min())/(n.max()-n.min())
a=(band(528,7)+band(584,7))*arm*(.45+.5*n)*.62;b=(band(537,4)+band(593,4))*arm*.12
P['wrist']=w*(1-a[...,None])+np.array([82,52,50])*a[...,None]+b[...,None]*60
s=((xx-(520+26*(1-((yy-330)/85.)**2).clip(0,1)))/74.);inb=(s>0)&(s<1);col=np.where(np.abs(s-.5)>.40,.55,1.)*(.75+.5*n);sh=(w.mean(2)/190).clip(.15,1.1);strap=np.array([74,48,34])*(sh*col)[...,None]*1.25
mm=blur((inb&(arm>.4))*1.,.8)[...,None];w2=w*(1-mm)+strap*mm;drop=blur((s>-.12)&(s<1.14)&(arm>.4)&~inb,3)[...,None];w2=w2*(1-.45*drop*(1-mm))
bx,by=560,322;fr=((np.abs(xx-bx)<34)&(np.abs(yy-by)<30)&~((np.abs(xx-bx)<25)&(np.abs(yy-by)<21)))|((np.abs(yy-by)<3)&(np.abs(xx-bx)<32));fm=blur(fr*1.,.9)[...,None];met=(150+60*np.sin((xx+yy)*.09))[...,None]*np.array([.95,.97,1]);w2=w2*(1-fm)+met*fm
P['wrist_b']=w2*.93
f=L('feet');lum=f.mean(2)
u=(xx/W-.5);v=(yy/H-.5);A=np.stack([np.ones_like(u),u,v,u*u,v*v,u*v,u**4,v**4,u*u*v*v],2)
free=np.ones((H,W),bool);free[90:480,90:870]=False
fit=np.dstack([(A@np.linalg.lstsq(A[free],f[:,:,i][free],rcond=None)[0]) for i in range(3)])
fit+=r.normal(0,2.2,(H,W,1))
fg=((lum>fit.mean(2)+22)&(yy>90)&(yy<480));fg[:,262:702]=False
def largest(m):
    m=m.copy();best=None
    while m.any():
        q=np.zeros_like(m);i=np.argwhere(m)[0];q[tuple(i)]=1
        while 1:
            e=q.copy();e[1:]|=q[:-1];e[:-1]|=q[1:];e[:,1:]|=q[:,:-1];e[:,:-1]|=q[:,1:];e&=m
            if (e==q).all():break
            q=e
        if best is None or q.sum()>best.sum():best=q
        m&=~q
    return best
for a_,b_ in((0,262),(702,W)):fg[:,a_:b_]=largest(fg[:,a_:b_])
fm=blur(fg*1.,1.1)[...,None]
out=fit.copy()
for x0,x1,dx in((90,262,130),(702,870,-130)):
    out[:,x0+dx:x1+dx]=out[:,x0+dx:x1+dx]*(1-fm[:,x0:x1])+f[:,x0:x1]*fm[:,x0:x1]
P['feet']=out
c=L('chest')
def line(p0,p1,p2,wd):
    m=np.zeros((H,W))
    for t in np.linspace(0,1,260):
        x=(1-t)**2*p0[0]+2*t*(1-t)*p1[0]+t*t*p2[0];y=(1-t)**2*p0[1]+2*t*(1-t)*p1[1]+t*t*p2[1];m=np.maximum(m,np.exp(-(((xx-x)/wd)**2+((yy-y)/wd)**2)))
    return m
sk=[((205,345),(350,370),(480,455)),((755,345),(610,370),(480,455)),((480,455),(480,500),(481,560))]
wide=np.maximum.reduce([line(*q,8) for q in sk]);thin=np.maximum.reduce([line(*q,3.2) for q in sk]);tick=.6+.4*np.sin(xx*.35)
c=c*(1-(.34*wide)[...,None])+np.array([92,58,54])*(.34*wide)[...,None];c+=((thin*tick)*46)[...,None];P['chest']=c
o={}
for k_,v in P.items():
    i=Image.fromarray(v.clip(0,255).astype('u1')).resize((900,619),Image.LANCZOS);b=io.BytesIO();i.save(b,'JPEG',quality=82);o[k_]='data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode();i.save(S+'pf_'+k_+'.png')
import json;open(S+'../../the-last-examination/js/people/photos.js','w').write('window.PHOTOS='+json.dumps(o)+';\n');print(sum(map(len,o.values()))//1024,'KB')

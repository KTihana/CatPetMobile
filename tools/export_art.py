"""Runs the original modelling recipes and writes assets/meshes.bin + assets/meshes.json + assets/items.json.
Needs only numpy.   python tools/export_art.py"""
import sys,os,json,math,struct
H=os.path.dirname(os.path.abspath(__file__));os.chdir(os.path.join(H,'..'));sys.path[:0]=[H+'/stub',H+'/art_src']
import numpy as np
import palette as P,toon,catrig as C,poses,coats
from catrig import V
blob=bytearray();index={}
RAMP=['ink']+P.NAMES
def put(a,t):
    global blob
    o=len(blob);blob+=np.asarray(a,t).tobytes();return o
# ---------------------------------------------------------------- props
def res(sz):
    m=max(sz) if hasattr(sz,'__len__') else sz
    return (8,6) if m<.045 else (12,8) if m<.12 else (18,12) if m<.45 else (28,18)
def s_(self,c,p,sz,r=(0,0,0)):return self.add(toon.ball(*res(sz)),c,p,sz,r)
toon.T.s=s_
def add(s,vf,c,p=(0,0,0),sz=(1,1,1),r=(0,0,0),smooth=True):
    v,f=vf;sz=(sz,)*3 if not hasattr(sz,'__len__') else sz;v=v*np.array(sz,float);a,b,g=[math.radians(q) for q in r]
    Rx=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]);Ry=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]);Rz=np.array([[math.cos(g),-math.sin(g),0],[math.sin(g),math.cos(g),0],[0,0,1]])
    v=v@(Rz@Ry@Rx).T+np.array(p,float);s.v.append(v);s.f+=[tuple(i+s.n for i in q) for q in f]
    i=1 if c=='out' else 254 if c=='hold' else P.IDX[c.split(':')[0]]
    s.c+=[i]*len(f);s.sm+=[smooth]*len(f);s.n+=len(v);s.parts=getattr(s,'parts',[])+[len(f)];return s
toon.T.add=add
import wear,world3
from world import R
def tri(q):
    q=list(dict.fromkeys(q));return [(q[0],q[i],q[i+1]) for i in range(1,len(q)-1)]
def ear_clip(pts,q):     # flat outlines can be concave
    pts=[np.array(p) for p in pts];idx=list(range(len(q)));n=len(q)
    nr=sum(np.cross(pts[i],pts[(i+1)%n]) for i in range(n));nr=nr/(np.linalg.norm(nr)+1e-12);out=[];g=0
    while len(idx)>3 and g<999:
        g+=1;ok=False
        for k in range(len(idx)):
            a,b,c=idx[k-1],idx[k],idx[(k+1)%len(idx)];A,B,D=pts[a],pts[b],pts[c]
            if np.dot(np.cross(B-A,D-B),nr)<=1e-10:continue
            if any(all(np.dot(np.cross(Y-X,pts[j]-X),nr)>=-1e-10 for X,Y in((A,B),(B,D),(D,A))) for j in idx if j not in(a,b,c)):continue
            out.append((q[a],q[b],q[c]));idx.pop(k);ok=True;break
        if not ok:break
    if len(idx)>=3:out+=[(q[idx[0]],q[idx[i]],q[idx[i+1]]) for i in range(1,len(idx)-1)]
    return out
def prop(t):
    v=np.concatenate(t.v);X=[];N=[];S=[];U=[];I=[];fi=0
    parts=t.parts if sum(t.parts)==len(t.f) else None
    if parts is None:     # helmets append their shell by hand: rebuild the part list from vertex ranges
        parts=[];cur=0;ends=np.cumsum([len(a) for a in t.v]);k=0
        for e in ends:
            j=cur
            while j<len(t.f) and t.f[j][0]<e:j+=1
            parts.append(j-cur);cur=j
    for cnt in parts:
        F=t.f[fi:fi+cnt];Cc=t.c[fi:fi+cnt];sm=t.sm[fi] if cnt else True;fi+=cnt
        T=[];K=[]
        for q,c in zip(F,Cc):
            qq=list(dict.fromkeys(q));w=tri(qq) if len(qq)<=4 else ear_clip([v[i] for i in qq],qq)
            T+=w;K+=[c]*len(w)
        if not T:continue
        T=np.array(T);K=np.array(K);p=v[T];vol=np.einsum('ij,ij->i',p[:,0],np.cross(p[:,1],p[:,2])).sum()
        cen=p.mean((0,1));vol=np.einsum('ij,ij->i',p[:,0]-cen,np.cross(p[:,1]-cen,p[:,2]-cen)).sum()
        if vol<0:T=T[:,::-1];p=v[T]
        fn=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        key=np.round(v,5);_,inv=np.unique(key,axis=0,return_inverse=True);inv=inv.reshape(-1)
        sn=np.zeros((inv.max()+1,3))
        nf=fn/(np.linalg.norm(fn,axis=1)[:,None]+1e-12) if not sm else fn
        for k in range(3):np.add.at(sn,inv[T[:,k]],nf)
        sn/=np.linalg.norm(sn,axis=1)[:,None]+1e-12
        keep=K!=254;T=T[keep];K=K[keep];fn=fn[keep]
        if len(T)==0:continue
        ramp=np.where(K==1,0,1+(K-2)//3)
        if sm:
            kk=T.astype(np.int64)*100+ramp[:,None];u,ii=np.unique(kk.reshape(-1),return_inverse=True);vi=u//100;rr=u%100
            b=sum(len(x) for x in X);X.append(v[vi]);N.append(sn[inv[vi]]);S.append(sn[inv[vi]]);U.append(rr);I.append(ii.reshape(-1)+b)
        else:
            b=sum(len(x) for x in X);X.append(v[T.reshape(-1)]);N.append(np.repeat(fn/(np.linalg.norm(fn,axis=1)[:,None]+1e-12),3,0));S.append(sn[inv[T.reshape(-1)]]);U.append(np.repeat(ramp,3));I.append(np.arange(len(T)*3)+b)
    g=lambda a:np.concatenate(a)[:,[0,2,1]]*np.array([1,1,-1])
    return g(X),g(N),g(S),np.concatenate(U),np.concatenate(I).reshape(-1,3)[:,[0,2,1]].reshape(-1)
def write_prop(id,t):
    X,N,S,U,I=prop(t);uv=np.stack([U,np.zeros(len(U))],1)
    index[id]=dict(n=len(X),i=len(I),pos=put(X,'<f4'),nrm=put(N,'<f4'),sn=put(S,'<f4'),uv=put(uv,'<f4'),idx=put(I,'<i4'),lo=X.min(0).round(4).tolist(),hi=X.max(0).round(4).tolist())
    return len(X)
items=[];tot=0
ex=[]
n=lambda id,name,kind,price,theme,**k:dict(id=id,name=name,cat=kind,price=price,theme=theme,**k)
for a,b,c,d in[('stripe','Candy Stripes',0,'comfy'),('heart','Heart Paper',60,'cutesy'),('night','Starry Night',120,'space'),('leaf','Leafy Mint',80,'plants'),('ging','Blue Gingham',70,'comfy'),('bat','Batty Plum',90,'spooky'),('grid','Maths Grid',80,'nerdy'),('lilac','Dreamy Lilac',90,'cutesy'),('snow','Snowy Red',90,'seasonal'),('brick','Cosy Brick',100,'study'),('paint','Paint Drops',80,'art')]:ex.append(n('wall_'+a,b,'wall',c,d))
for a,b,c,d in[('wood','Oak Floor',0,'comfy'),('check','Pink Checks',80,'cutesy'),('tile','Mint Tiles',70,'plants'),('carpet','Lilac Carpet',90,'comfy'),('stone','Castle Stone',90,'spooky'),('dark','Dark Oak',80,'study'),('grass','Indoor Meadow',120,'plants'),('space','Star Deck',160,'space')]:ex.append(n('floor_'+a,b,'floor',c,d))
for a,b,c,d in[('pink','Pink Curtains',40,'cutesy'),('mint','Mint Curtains',40,'plants'),('navy','Night Curtains',60,'space'),('red','Theatre Curtains',70,'art'),('plum','Haunted Drapes',60,'spooky')]:ex.append(n('cur_'+a,b,'curtain',c,d))
for a,b,c,d in[('warm','Warm Fairy Lights',50,'comfy'),('rain','Rainbow Lights',80,'cutesy'),('star','Star Garland',100,'space'),('pump','Pumpkin Lights',80,'seasonal'),('leafy','Leaf Garland',70,'plants')]:ex.append(n('light_'+a,b,'lights',c,d))
items+=ex
for w in R:
    tot+=write_prop(w['id'],w['fn']())
    if w['cat'] in('rug','poster','shelf','bed','furn','plant','hang','trinket','food','bowl','toy','fish'):
        it={k:w[k] for k in('id','name','cat','price','theme','val','rar','top') if k in w};it.setdefault('theme','comfy');it.setdefault('price',0);items.append(it)
for w in wear.W:
    it=dict(id=w['id'],name=w['name'],cat=w['slot'],price=w['price'],theme=w['theme'])
    if w['fn']:tot+=write_prop(w['id'],w['fn']())
    else:it['outfit']=w['outfit']
    items.append(it)
print('props',len(index),'verts',tot)
# ---------------------------------------------------------------- cats: one skinned mesh per age and build
NB,NL,NT=9,7,11            # bones along the body, each leg, the tail
G=np.array([[0,1,0],[0,0,1],[1,0,0]],float)    # cat space (x ahead, y left, z up) -> game space
def frames(Cn,up):
    T=np.gradient(Cn,axis=0);T/=np.linalg.norm(T,axis=1)[:,None]+1e-9;u=np.array(up,float);out=[]
    for i in range(len(Cn)):
        s=np.cross(u,T[i]);l=np.linalg.norm(s);s=s/l if l>1e-4 else V(0,1,0);w=np.cross(T[i],s);u=.5*u+.5*w;u/=np.linalg.norm(u)
        out.append((np.stack([-s,T[i],w],1),Cn[i]))
    return out
def cat(stage,var):
    S=C.STAGES[stage];pose=poses.stand(S);fl=var=='fluff';r=S['r'];lr=S['lr'];X=[];F=[];Q=[];B=[];W=[];bones=[];orient=[]
    def add(v,f,q,b,w):
        o=sum(len(a) for a in X);f=np.array([t for a in f for t in tri(a)]);p=v[f];c=p.mean((0,1))
        X.append(v);Q.append(q);B.append(b);W.append(w);return f+o,o
    def orientc(f,o,v):
        p=v[f-o];c=p.mean((0,1));vol=np.einsum('ij,ij->i',p[:,0]-c,np.cross(p[:,1]-c,p[:,2]-c)).sum()
        F.append(f if vol>0 else f[:,::-1])
    def chain(part,Cf,R,k,up,fn,bn,b0,un,umap):   # rings follow the nearest two bones
        v,f,_=C.tube(Cf,R,k,up=up,fn=fn);n=len(Cf);q=[];bb=[];ww=[]
        for i in range(n):
            t=i/(n-1);x=umap(t)*(bn-1);j=min(int(x),bn-2);g=x-j
            for m in range(k):a=2*math.pi*m/k;q.append((part,un(t),math.cos(a),math.sin(a)));bb.append((b0+j,b0+j+1,0,0));ww.append((1-g,g,0,0))
        for e,bi in((0,b0),(1,b0+bn-1)):q.append((part,un(e),1,0));bb.append((bi,0,0,0));ww.append((1,0,0,0))
        ff,o=add(v,f,np.array(q),np.array(bb),np.array(ww));orientc(ff,o,v)
    idt=lambda t:t
    sp=pose['spine'];Cf=C.spline(sp,40);prof=[]
    for t in np.linspace(0,1,40):
        e=math.sin(math.pi*min(1,max(0,t*.90+.05)))**.42;prof.append(r*e*(1.05-.10*math.sin(t*math.pi) if stage!='adult' else 1.06)*(1-.13*t))
    fur=(lambda u,a:1.10+.075*(abs(math.sin(a*5+u*9))**2+abs(math.sin(u*22+a*2))**3)) if fl else None
    v,f,_=C.tube(Cf,prof,2)
    # body uses sx=.92: bake it by scaling the side axis through a custom profile
    def fb(u,a):return (fur(u,a) if fur else 1)*1/math.sqrt(math.cos(a)**2+(math.sin(a)/.92)**2)
    chain(0,Cf,prof,32,V(0,0,1),fb,NB,0,idt,idt);bones+=frames(C.spline(sp,NB),V(0,0,1))
    hip,ch=np.array(sp[0],float),np.array(sp[-1],float);w=r*.60;side=pose['side'];fw=pose['fw']
    for i,k in enumerate(('fl','fr','hl','hr')):
        sgn=1 if k[1]=='l' else -1;hind=k[0]=='h';o=(hip if hind else ch)+side*sgn*w*(1.05 if hind else .82)+V(0,0,-r*.30)
        paw=np.array(pose[k],float);ank=paw+V(0,0,.05)-fw*(.03 if not hind else .06);l=S['leg']
        if hind:kn=C.bend(o,ank,l*.62,l*.66,fw*1.0+side*sgn*.25);n=20;R=np.interp(np.linspace(0,1,n),[0,.33,.6,1],[lr*2.0,lr*1.75,lr*1.02,lr*1.0])
        else:kn=C.bend(o,ank,l*.60,l*.60,-fw+V(0,0,-.2));n=20;R=np.interp(np.linspace(0,1,n),[0,.35,.7,1],[lr*1.45,lr*1.18,lr*1.0,lr*1.0])
        if fl:R=R*1.13
        pts=[o,kn,ank,paw];b0=len(bones);chain(1+i,C.spline(pts,n),R,18,V(0,0,1),None,NL,b0,idt,idt);bones+=frames(C.spline(pts,NL),V(0,0,1))
        bv,bf=C.ball(20,14);bv=bv*V(lr*1.42,lr*1.22,lr*.88)*(1.08 if fl else 1)
        c=paw+fw*lr*.35;bones.append((G.T@np.eye(3)@G,c));v=bv+c
        ff,oo=add(v,bf,np.array([(5,q[0]/(lr*1.5),q[1]/(lr*1.3),q[2]/lr) for q in bv]),np.array([(len(bones)-1,0,0,0)]*len(v)),np.array([(1,0,0,0)]*len(v)));orientc(ff,oo,v)
    tp=pose['tail'];n=36;Ct=C.spline(tp,n);t=np.linspace(0,1,n);tr=S['tr']
    if var=='flame':R=tr*(1.05+2.1*np.sin(np.clip(t*1.12-.10,0,1)*math.pi)**1.4)*(1-.80*t**4)
    elif fl:R=tr*(1.3+1.6*np.sin(np.clip(t*.95,0,1)*math.pi)**.8)
    else:R=tr*(1.08+.18*t)*np.where(t>.95,.88,1)
    m=6;d=np.array(Ct[0])-hip;Cr=np.concatenate([hip+d*np.linspace(.15,1,m,endpoint=False)[:,None],Ct]);Rr=np.concatenate([np.full(m,R[0]*1.08),R]);nn=n+m
    fn=(lambda u,a:1+.42*max(0,u-.25)*math.sin(a*3+u*11)) if var=='flame' else (lambda u,a:1+.13*abs(math.sin(a*4+u*20))) if fl else None
    def um(q):
        i=q*(nn-1)
        return (i/m)*(1/(NT-1)) if i<m else (1+(i-m)/(n-1)*(NT-2))/(NT-1)
    b0=len(bones);chain(6,Cr,Rr,20,V(.1,.9,.3),fn,NT,b0,lambda q:max(0,(q*(nn-1)-m)/(n-1)),um)
    bones+=frames(np.concatenate([[hip+d*.15],C.spline(tp,NT-1)]),V(.1,.9,.3))
    h=S['head'];Hh=np.array(pose['head'],float);M=np.eye(3);bv,bf=C.ball(72,48);x,y,zz=bv.T
    cheek=np.exp(-((zz+.28)/.34)**2);sq=np.sign(y)*np.abs(y)**.88;Pp=np.stack([x*.90,sq*(1.10+.12*cheek),zz*.90],1)
    Pp[:,0]+=np.where(x>0,.10*np.exp(-(y/.32)**2-((zz+.30)/.24)**2),0)
    if fl:k=np.abs(np.sin(np.arctan2(y,zz)*7))**2;edge=np.clip(1-np.abs(x)*1.5,0,1);Pp[:,1:]*=(1+.13*k*edge)[:,None]
    hb=len(bones);bones.append((np.eye(3)@G.T,Hh));v=Pp*h+Hh
    ff,o=add(v,bf,np.concatenate([np.full((len(bv),1),7.),bv],1),np.array([(hb,0,0,0)]*len(v)),np.array([(1,0,0,0)]*len(v)));orientc(ff,o,v)
    e=S['ear']
    for sgn in(1,-1):
        fold=var=='fold';n=13;m=13;hw=e*.78;top=e*(1.22 if var=='flame' else 1.0);bone=len(bones);bones.append((G.T.copy(),Hh+V(-.02*h,sgn*.60*h,.60*h)))
        bx=bones[-1][1]
        for face in(0,1):
            pts=[];q=[]
            for i in range(n):
                t=i/(n-1);wv=hw*(1-t**1.25)*(1 if face==0 else .62);hh=top*t*(1 if face==0 else .80)
                if var=='flame':wv*=1+.22*math.sin(t*9+sgn)
                for j in range(m):
                    s=j/(m-1)*2-1;xx=(-.62*e*(1-s*s)*(1-t)**.8-.03) if face==0 else (.03*e+.02-.05*(1-s*s));p=V(xx+.012,wv*s,hh)
                    if fold and t>.34:dd=hh-top*.34;p=V(xx+.05+dd*.86,wv*s,top*.34-dd*.52)
                    pts.append(p);q.append((8+face,t,s,sgn))
            f=[]
            for i in range(n-1):
                for j in range(m-1):b=i*m+j;f.append((b,b+1,b+m+1,b+m))
            v=np.array(pts)+bx;ff,o=add(v,f,np.array(q),np.array([(bone,0,0,0)]*len(v)),np.array([(1,0,0,0)]*len(v)))
            p=v[ff-o];nx=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]).sum(0)[0];F.append(ff if (nx>0)==(face==1) else ff[:,::-1])
    X=np.concatenate(X);Q=np.concatenate(Q);B=np.concatenate(B);W=np.concatenate(W);F=np.concatenate(F);p=X[F]
    ar=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1);F=F[ar>1e-10];p=X[F];fn_=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]);N=np.zeros_like(X)
    for k in range(3):np.add.at(N,F[:,k],fn_)
    # ball poles repeat their vertices: share one normal there
    _,inv=np.unique(np.round(np.concatenate([X,Q[:,:1]],1),5),axis=0,return_inverse=True);inv=inv.reshape(-1);sn=np.zeros((inv.max()+1,3));np.add.at(sn,inv,N);N=sn[inv];N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
    inv_b=[]
    for A,c in bones:     # inverse of the rest transform, as 3 basis columns + origin in game space
        Ag=G@A;cg=G@c;Ai=np.linalg.inv(Ag);inv_b+=Ai.T.reshape(-1).tolist()+(-Ai@cg).tolist()
    index[f'cat_{stage}_{var}']=dict(n=len(X),i=len(F)*3,pos=put(X@G.T,'<f4'),nrm=put(N@G.T,'<f4'),cu=put(Q,'<f4'),bone=put(B,'<i4'),wt=put(W,'<f4'),idx=put(F[:,[0,2,1]].reshape(-1),'<i4'),bones=len(bones),inv=put(inv_b,'<f4'))
    return len(X),len(bones)
for st in C.STAGES:
    for var in('std','fold','fluff','flame'):r=cat(st,var)
print('cats: verts, bones',r)
open('assets/meshes.bin','wb').write(blob);json.dump(index,open('assets/meshes.json','w'),separators=(',',':'))
ramps={'ink':['%02x%02x%02x'%P.OUT]*3};ramps['ink']=['6b4a7a','2e1a3c','2e1a3c'];ramps.update({k:list(v) for k,v in P.RAMPS.items()})
cats=[]
for c in coats.CATS:
    co=c['coat'];cats.append(dict(id=c['id'],name=c['name'],var=c['var'],eye=c['eye'],nose=c['nose'],neck=c['neck'],zones=[co['m'][i] for i in range(16)],stripe=co['stripe'],star=co['star']))
json.dump(dict(ramps=ramps,order=RAMP,cats=cats,stages={k:v for k,v in C.STAGES.items()},items=items),open('assets/data.json','w'),indent=0)
print('MB',round(len(blob)/1e6,1),'items',len(items))

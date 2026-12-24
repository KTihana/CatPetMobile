"""Procedural cat rig. Runs inside Blender. Produces geometry for a pose; no skin weights,
every part is swept along splines so the spine and tail really flex."""
import numpy as np, math
V=lambda *a: np.array(a,float)
Z=dict(base=0,muzzle=2,chest=3,sock=4,patchA=5,patchB=6,tailtip=7,ear=8,earin=9,nose=10,mark=11,tailmid=14,eartip=15)
STRIPE,STAR=16,32
TOR=[0,16,32,5,21,37,6,22,38,3];SLV=[0,16,32,5,21,37]
def garment(q,u):   # torso pixels carry coat + outfit band, so clothes follow every pose
    if u<.20 or q not in TOR:return q
    return (48 if int(u*11)%2 else 58)+TOR.index(q)
STAGES={
 'kitten':dict(L=.46,leg=.21,r=.235,head=.41,ear=.25,lr=.085,tail=.55,tr=.062,neck=.10,eye=1.12),
 'teen'  :dict(L=.74,leg=.40,r=.215,head=.41,ear=.31,lr=.078,tail=.95,tr=.058,neck=.16,eye=1.0),
 'adult' :dict(L=.80,leg=.34,r=.285,head=.41,ear=.27,lr=.098,tail=.92,tr=.074,neck=.13,eye=1.0)}
def rot(yaw=0,pitch=0,roll=0):
    cy,sy,cp,sp,cr,sr=math.cos(yaw),math.sin(yaw),math.cos(pitch),math.sin(pitch),math.cos(roll),math.sin(roll)
    Rz=np.array([[cy,-sy,0],[sy,cy,0],[0,0,1]]);Ry=np.array([[cp,0,-sp],[0,1,0],[sp,0,cp]]);Rx=np.array([[1,0,0],[0,cr,-sr],[0,sr,cr]])
    return Rz@Ry@Rx     # pitch>0 looks up
def spline(P,n):
    P=[np.asarray(p,float) for p in P]; P=[2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; m=len(P)-3; out=[]
    for t in np.linspace(0,m,n):
        i=min(int(t),m-1);u=t-i;a,b,c,d=P[i:i+4]
        out.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return np.array(out)
def tube(C,R,k=20,up=V(0,0,1),sx=1.0,fn=None):
    """swept tube; returns verts, faces, per-face (u,ang). ang 0 = up, pi = down"""
    n=len(C);T=np.gradient(C,axis=0);T/=np.linalg.norm(T,axis=1)[:,None]+1e-9
    vs=[];u=np.array(up,float)
    for i in range(n):
        s=np.cross(u,T[i]);l=np.linalg.norm(s)
        s=s/l if l>1e-4 else V(0,1,0)
        w=np.cross(T[i],s);u=.5*u+.5*w;u/=np.linalg.norm(u)
        for j in range(k):
            a=2*math.pi*j/k;r=R[i]*(fn(i/(n-1),a) if fn else 1)
            vs.append(C[i]+r*(math.cos(a)*w+sx*math.sin(a)*s))
    c0=len(vs);vs.append(C[0]-T[0]*R[0]*.6);vs.append(C[-1]+T[-1]*R[-1]*.6)
    F=[];P=[]
    for i in range(n-1):
        for j in range(k):
            F.append((i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j));P.append(((i+.5)/(n-1),2*math.pi*(j+.5)/k))
    for j in range(k):
        F.append((c0,(j+1)%k,j,j));P.append((0,2*math.pi*(j+.5)/k))
        F.append((c0+1,(n-1)*k+j,(n-1)*k+(j+1)%k,(n-1)*k+(j+1)%k));P.append((1,2*math.pi*(j+.5)/k))
    return np.array(vs),F,P
def ball(nu=28,nv=20):
    vs=[];F=[]
    for i in range(nv+1):
        th=math.pi*i/nv
        for j in range(nu):
            ph=2*math.pi*j/nu;vs.append((math.sin(th)*math.cos(ph),math.sin(th)*math.sin(ph),math.cos(th)))
    for i in range(nv):
        for j in range(nu): F.append((i*nu+j,(i+1)*nu+j,(i+1)*nu+(j+1)%nu,i*nu+(j+1)%nu))
    return np.array(vs),F
class Build:
    def __init__(s): s.v=[];s.f=[];s.z=[];s.n=0
    def add(s,v,f,z):
        s.v.append(v);s.f+= [tuple(i+s.n for i in q) for q in f];s.z+=list(z);s.n+=len(v)
def star(a,b,seed,d): # sparse deterministic dots
    h=math.sin(a*12.9898*seed+b*78.233+seed*3.1)*43758.5453;return (h-math.floor(h))<d
def bend(a,b,l1,l2,d):
    """two-bone IK: joint position bent towards d"""
    ab=b-a;L=np.linalg.norm(ab);L2=min(L,(l1+l2)*.999);x=(l1*l1-l2*l2+L2*L2)/(2*L2+1e-9);h=math.sqrt(max(l1*l1-x*x,0))
    t=ab/(L+1e-9);d=d-t*np.dot(d,t);d/=np.linalg.norm(d)+1e-9
    return a+t*x+d*h
def build(pose,stage,var):
    S=STAGES[stage];B=Build();fl=var=='fluff';r=S['r']
    # torso
    sp=pose['spine'];C=spline(sp,26);prof=[]
    for t in np.linspace(0,1,26):
        e=math.sin(math.pi*min(1,max(0,t*.90+.05)))**.42
        prof.append(r*e*(1.05-.10*math.sin(t*math.pi) if stage!='adult' else 1.06)*(1-.13*t)*pose.get('fat',1))
    fur=(lambda u,a:1.10+.075*(abs(math.sin(a*5+u*9))**2+abs(math.sin(u*22+a*2))**3)) if fl else None
    v,f,p=tube(C,prof,28,sx=.92,fn=fur);z=[]
    for u,a in p:
        A=min(a,2*math.pi-a);left=a<math.pi
        q=0
        if A>2.05-.45*max(0,u-.6)*2.5: q=Z['chest']
        elif left and .50<u<.86 and A<1.75: q=Z['patchA']
        elif (u<.33 and A<1.5+.3*math.sin(u*20)) : q=Z['patchB']
        elif not left and .55<u<.80 and A<1.5: q=Z['patchA']
        ov=0
        if q!=Z['chest']:
            if A<1.75-.35*math.sin(u*31) and math.sin(u*31+A*.8)>.45: ov=STRIPE
            elif star(round(u*17),round(a*4),1.7,.10): ov=STAR
        z.append(garment(q+ov,u))
    B.add(v,f,z)
    # legs
    hip,ch=np.array(sp[0],float),np.array(sp[-1],float);lr=S['lr'];w=r*.60
    side=pose.get('side',V(0,1,0));fw=pose.get('fw',V(1,0,0))
    for i,k in enumerate(('fl','fr','hl','hr')):
        if pose.get('hide') and k in pose['hide']: continue
        sgn=1 if k[1]=='l' else -1;hind=k[0]=='h';o=(hip if hind else ch)+side*sgn*w*(1.05 if hind else .82)+V(0,0,-r*.30)
        paw=np.array(pose[k],float);ank=paw+V(0,0,.05)-fw*(.03 if not hind else .06)
        if hind:
            l=S['leg'];kn=bend(o,ank,l*.62,l*.66,fw*1.0+side*sgn*.25);C=spline([o,kn,ank,paw],16)
            R=np.interp(np.linspace(0,1,16),[0,.33,.6,1],[lr*2.0,lr*1.75,lr*1.02,lr*1.0])
        else:
            l=S['leg'];kn=bend(o,ank,l*.60,l*.60,-fw+V(0,0,-.2));C=spline([o,kn,ank,paw],16)
            R=np.interp(np.linspace(0,1,16),[0,.35,.7,1],[lr*1.45,lr*1.18,lr*1.0,lr*1.0])
        if fl:R=R*1.13
        v,f,p=tube(C,R,16);z=[]
        for u,a in p:
            q=Z['sock'] if u>.72 else (Z['patchA'] if k=='fl' and u<.5 else Z['patchB'] if k in('hr','hl') and u<.45 else 0)
            q+=(STRIPE if u<=.72 and math.sin(u*26)>.5 else STAR if u<=.7 and star(round(u*9),round(a*3),2.3+i,.10) else 0);z.append(68+SLV.index(q) if (not hind and u<.60 and q in SLV) else q)
        B.add(v,f,z)
        bv,bf=ball(16,10);bv=bv*V(lr*1.42,lr*1.22,lr*.88)*(1.08 if fl else 1);yaw=math.atan2(fw[1],fw[0])+pose.get('pawyaw',0)*sgn
        B.add(bv@rot(yaw,pose.get(k+'p',0)).T+paw+fw*lr*.35,bf,[Z['sock']]*len(bf))
    # tail
    tp=pose['tail'];n=30;C=spline(tp,n);t=np.linspace(0,1,n);tr=S['tr']
    if var=='flame': R=tr*(1.05+2.1*np.sin(np.clip(t*1.12-.10,0,1)*math.pi)**1.4)*(1-.80*t**4)
    elif fl: R=tr*(1.3+1.6*np.sin(np.clip(t*.95,0,1)*math.pi)**.8)
    else: R=tr*(1.08+.18*t)*np.where(t>.93,.88,1)
    m=7;C=np.concatenate([np.array(hip,float)+(np.array(C[0])-hip)*np.linspace(.15,1,m,endpoint=False)[:,None],C]);R=np.concatenate([np.full(m,R[0]*1.08),R])   # root the tail inside the hips
    ph=pose.get('phase',0)*2*math.pi
    fn=(lambda u,a:1+.42*max(0,u-.25)*math.sin(a*3+ph+u*11)) if var=='flame' else (lambda u,a:1+.13*abs(math.sin(a*4+u*20))) if fl else None
    v,f,p=tube(C,R,18,up=V(.1,.9,.3),fn=fn);z=[]
    for u,a in p:
        u=max(0,(u*(n+m-1)-m)/(n-1))
        q=Z['tailtip'] if u>.70+.05*math.sin(a*3) else Z['tailmid'] if u>.38+.06*math.sin(a*3+1) else Z['patchB']
        z.append(q+(STRIPE if math.sin(u*30)>.35 else STAR if star(round(u*12),round(a*3),4.1,.12) else 0))
    B.add(v,f,z)
    # head
    h=S['head'];H=np.array(pose['head'],float);M=rot(*pose.get('hrot',(0,0,0)));bv,bf=ball(56,40)
    D=bv.copy();x,y,zz=D[:,0],D[:,1],D[:,2]
    cheek=np.exp(-((zz+.28)/.34)**2);sq=np.sign(y)*np.abs(y)**.88
    P=np.stack([x*.90,sq*(1.10+.12*cheek),zz*.90],1)
    P[:,0]+=np.where(x>0,.10*np.exp(-(y/.32)**2-((zz+.30)/.24)**2),0)      # muzzle
    if fl:
        k=np.abs(np.sin(np.arctan2(y,zz)*7))**2;edge=np.clip(1-np.abs(x)*1.5,0,1);P[:,1:]*=(1+.13*k*edge)[:,None]
    P*=h;z=[]
    for q in bf:
        c=bv[list(q)].mean(0);cx,cy,cz=c;u=0
        mz=((cy/.50)**2+((cz+.42)/.34)**2)<1 and cx>.2
        blaze=cx>.3 and cz>-.25 and abs(cy)<.13-.10*cz and cz<.62
        if mz:u=Z['muzzle']
        elif cy>.10 and cz>-.22 and (cx>-.3):u=Z['patchA']
        elif cy<-.22 and cz>.08:u=Z['patchB']
        if var!='fluff' and not mz and cx>.35 and .36<cz<.80 and ((cy/.24)**2+((cz-.57)/.21)**2)<1 and (((cy-.13)/.21)**2+((cz-.64)/.19)**2)>1:u=Z['mark']
        ov=0
        if not mz and u!=Z['mark']:
            if cz>.44 and cx>.05 and (abs(cy)<.065 or .20<abs(cy)<.33):ov=STRIPE
            elif abs(cy)>.72 and -.42<cz<.25 and math.sin(cz*17)>.35:ov=STRIPE
            elif cx<-.1 and math.sin(cz*13)>.5:ov=STRIPE
            elif star(round(cy*7),round(cz*7),7.7,.07) :ov=STAR
        if u==0 and blaze:u=1
        z.append(u+ov)
    B.add(P@M.T+H,bf,z)
    # ears
    e=S['ear'];er=pose.get('ears',(0,0))
    for sgn,ea in((1,er[0]),(-1,er[1])):
        fold=var=='fold';bx=V(-.02*h,sgn*.60*h,.60*h);out=sgn*.36
        n=9;hw=e*.78;top=e*(1.22 if var=='flame' else 1.0);pts=[];zs=[]
        for face in(0,1):   # outer shell + inner
            for i in range(n):
                t=i/(n-1);wv=hw*(1-t**1.25)*(1 if face==0 else .62);hh=top*t*(1 if face==0 else .80)
                if var=='flame':wv*=1+.22*math.sin(t*9+ph+sgn)
                for j in range(9):
                    s=j/8*2-1;xx=-.10*e*(1-s*s)-.02
                    xx=(-.62*e*(1-s*s)*(1-t)**.8-.03) if face==0 else (.03*e+.02-.05*(1-s*s))
                    q=V(xx+.012,wv*s,hh)
                    if fold and t>.34:
                        d=hh-top*.34;q=V(xx+.05+d*.86,wv*s,top*.34-d*.52)
                    R=rot(0,ea*.8-.04,0)@rot(sgn*.30+ea*.3,0,-out+ea*sgn*-.25);pts.append(M@(R@q+bx)+H)
        F=[];zz=[]
        for face in(0,1):
            for i in range(n-1):
                for j in range(8):
                    b=face*81+i*9+j;F.append((b,b+1,b+10,b+9))
                    if fold: zz.append(Z['ear'] if (i>2 or face==0) else Z['earin'])
                    else: zz.append(Z['earin'] if face else (Z['eartip'] if i>=5 else Z['ear']))
        zz=[(Z['patchA'] if (q==Z['ear'] and sgn>0 and False) else q) for q in zz]
        B.add(np.array(pts),F,zz)
    # anchors in world space
    g=lambda *a:M@(V(*a)*h)+H
    neckp=ch+V(0,0,r*.45)+fw*r*.55
    A=dict(eyeL=g(.80,.45,-.06),eyeR=g(.80,-.45,-.06),nose=g(1.0,0,-.27),crown=g(0,0,.88),head=H,chin=g(.55,0,-.80),
           neck=.5*(g(.35,0,-.86)+neckp),back=C0(sp,.62,r),rump=C0(sp,.2,r),paw=np.array(pose['fr'],float),fwd=g(2,0,0),upv=g(0,0,1.9))
    return np.concatenate(B.v),B.f,B.z,A
def C0(sp,t,r):
    C=spline(sp,21);return C[int(t*20)]+V(0,0,r*.85)

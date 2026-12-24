import numpy as np, math
from catrig import V,STAGES
pi=math.pi;S1=lambda t:math.sin(2*pi*t);C1=lambda t:math.cos(2*pi*t)
def sm(t):t=max(0,min(1,t));return t*t*(3-2*t)
def tail(S,base,th,curl,sway=0,L=1.0,n=6,lag=None):
    p=np.array(base,float);out=[p.copy()];seg=S['tail']*L/n
    for i in range(n):
        c=curl[i] if hasattr(curl,'__len__') else curl
        th+=c;p=p+seg*V(math.cos(th),0,math.sin(th));w=(i+1)/n
        y=sway*w*w*S['tail'];q=p.copy();q[1]+=y;out.append(q)
    return out
def lerp(a,b,t):
    o={}
    for k in a:
        x,y=a[k],b.get(k,a[k])
        if k in('hide',):o[k]=x if t<.5 else y;continue
        if isinstance(x,(list,)) and hasattr(x[0],'__len__'):o[k]=[np.asarray(p)*(1-t)+np.asarray(q)*t for p,q in zip(x,y)]
        else:o[k]=np.asarray(x,float)*(1-t)+np.asarray(y,float)*t
    for k in('fat','phase','pawyaw'):
        if k in o:o[k]=float(o[k])
    return o
def stand(S,hz=0,cz=0,ext=0,arch=0,headup=0,hy=0,pitch=0,tth=2.2,tc=-.22,sway=0,ears=(0,0),roll=0):
    L,l,r=S['L'],S['leg'],S['r'];z=l+r*.42;h=S['head']
    hip=V(-L/2-ext/2,0,z+hz);ch=V(L/2+ext/2,0,z+cz+.02)
    sp=[hip,hip*.67+ch*.33+V(0,0,arch),hip*.33+ch*.67+V(0,0,arch),ch];w=r*.56
    return dict(spine=sp,fl=V(L/2+.0,w,.05),fr=V(L/2+.03,-w,.05),hl=V(-L/2-.02,w*1.1,.05),hr=V(-L/2+.02,-w*1.1,.05),flp=0.,frp=0.,hlp=0.,hrp=0.,
      head=ch+V(r*.55+h*.35,0,r*.55+h*.62+S['neck']*.6+headup),hrot=(hy,pitch,roll),tail=tail(S,hip+V(-r*.75,0,r*.35),tth,tc,sway),ears=ears,fat=1.,phase=0.,side=V(0,1,0),fw=V(1,0,0),pawyaw=0.)
def sit(S,br=0,hy=-.10,pitch=0,roll=0,sway=0,ears=(0,0),lean=0,tup=0):
    L,l,r=S['L'],S['leg'],S['r'];h=S['head'];bl=L*.80
    hip=V(-.12,0,r*.82);ch=V(.12+lean,0,r*.72+bl*.62+br*.012)
    sp=[hip,V(-.13,0,r*.8+bl*.24),V(-.02+lean*.5,0,r*.76+bl*.46+br*.008),ch];w=r*.50
    b=hip+V(-r*.45,0,-r*.45)
    n=6;T=[b]
    for i in range(1,n+1):      # tail wraps round to the viewer's side, tip lifting
        a=pi*.97-i/n*(2.15+sway*.35);R=r*1.25+S['tail']*.10
        T.append(V(hip[0]+math.cos(a)*R*1.0,-math.sin(a)*R*1.18,S['tr']*1.05+max(0,i-3)*(.035+.05*tup+.035*sway)))
    return dict(spine=sp,fl=V(.36+lean*.3,w*.72,.05),fr=V(.38+lean*.3,-w*.72,.05),hl=V(.13,r*1.02,.05),hr=V(.13,-r*1.02,.05),flp=0.,frp=0.,hlp=0.,hrp=0.,
      head=ch+V(.10+h*.12,0,h*.70+S['neck']*.35+br*.006),hrot=(hy,pitch,roll),tail=T,ears=ears,fat=1.12+br*.014,phase=0.,side=V(0,1,0),fw=V(1,0,0),pawyaw=.18)
def loaf(S,br=0,hy=0,sway=0,ears=(0,0),pitch=0,roll=0,low=0):
    L,r,h=S['L'],S['r'],S['head'];w=r*.5
    hip=V(-L*.36,0,r*.98);ch=V(L*.34,0,r*1.0+br*.012)
    p=dict(spine=[hip,V(-L*.12,0,r*1.12+br*.016),V(L*.12,0,r*1.12+br*.016),ch],fl=V(L*.42,w*.7,.06),fr=V(L*.42,-w*.7,.06),hl=V(-L*.12,r*.95,.05),hr=V(-L*.12,-r*.95,.05),flp=0.,frp=0.,hlp=0.,hrp=0.,
      head=ch+V(r*.55+h*.22,0,h*.62+r*.25-low+br*.008),hrot=(hy,pitch,roll),ears=ears,fat=1.18+br*.012,phase=0.,side=V(0,1,0),fw=V(1,0,0),pawyaw=0.)
    T=[hip+V(-r*.7,0,-r*.5)];R=r*1.35
    for i in range(1,7):
        a=pi*.95-i/6*1.75;T.append(V(hip[0]+.08+math.cos(a)*R*1.15,-math.sin(a)*R,S['tr']*1.05+max(0,i-4)*(.03+.05*sway)))
    p['tail']=T;return p
def curl(S,br=0,ears=(0,0)):
    r,h=S['r'],S['head'];R=S['L']*.46+.03;z=r*.92+br*.012
    A=lambda a,k=1,zz=z:V(math.cos(a)*R*k*1.25,math.sin(a)*R*k,zz)
    sp=[A(2.75),A(1.95),A(1.05),A(.25)]
    p=dict(spine=sp,fl=V(.30,-.24,.07),fr=V(.12,-.34,.07),hl=V(-.30,-.26,.07),hr=V(-.16,-.36,.07),flp=0.,frp=0.,hlp=0.,hrp=0.,
     head=V(R*1.02,-.20-h*.18,h*.74+br*.006),hrot=(-1.25,-.18,.30),ears=ears,fat=1.16+br*.016,phase=0.,side=V(0,-1,0),fw=V(0,-1,0),pawyaw=0.)
    p['tail']=[V(-R*1.25,.0,S['tr']*1.2),V(-R*1.35,-.22,S['tr']*1.2),V(-R*1.0,-.42,S['tr']*1.2),V(-R*.55,-.54,S['tr']*1.2),V(-R*.10,-.58,S['tr']*1.2),V(R*.25,-.60,S['tr']*1.2),V(R*.5,-.60,S['tr']*1.2)]
    return p
def gait(S,t,starts,durs,a,lift,off=(0,0,0,0)):
    out={}
    for k,s,d,o in zip(('hl','hr','fl','fr'),starts,durs,off):
        u=(t-s)%1.0;hind=k[0]=='h';x0=(-S['L']/2 if hind else S['L']/2)+o;y=S['r']*.5*(1 if k[1]=='l' else -1);A=a[0 if hind else 1]
        if u<d:x=A-2*A*u/d;z=0;p=0
        else:
            q=(u-d)/(1-d);x=-A*math.cos(pi*sm(q));z=math.sin(pi*q)**.9*lift[0 if hind else 1];p=-1.1*math.sin(pi*min(1,q*1.25))*(1 if q<.8 else 0)
        out[k]=V(x0+x,y,.05+z);out[k+'p']=float(p)
    return out
def run(S,t):
    L,l,r=S['L'],S['leg'],S['r'];ext=C1(t-.34);D=run_stride(S)
    p=stand(S,ext=.16*L*ext,arch=.13*L*max(0,-ext)-.03*ext,hz=.05*S1(t+.10)+.05*C1(2*(t-.34)),cz=.05*S1(t-.40)+.05*C1(2*(t-.34)),
        pitch=.10*S1(t-.1)-.02,tth=pi-.45+.35*S1(t-.18),ears=(.55+.25*S1(t-.2),.55+.25*S1(t-.27)))
    p['tail']=tail(S,p['spine'][0]+V(-r*.75,0,r*.3),pi-.35+.45*S1(t-.10),[.30*S1(t-.20-i*.09) for i in range(6)],0)
    p['spine']=[q+V(0,0,-.02) for q in p['spine']];h=S['head']
    p['head']=p['spine'][3]+V(r*.75+h*.42,0,h*.40+r*.45-.03*ext)
    p.update(gait(S,t,(.98,.05,.44,.53),(.24,.24,.22,.22),(D*.12,D*.11),(l*.55,l*.6),(.10*L+.06*L*-ext,.10*L-.06*L*ext,.03,.06)))
    p['phase']=t;return p
def run_stride(S):return (S['leg']*1.9+S['L']*.9)*1.45
def walk_stride(S):return S['leg']*1.7+.12
def walk(S,t,hy=0):
    D=walk_stride(S);l=S['leg'];p=stand(S,hz=.012*C1(2*t),cz=.012*C1(2*t+.5),pitch=.03*S1(2*t),tth=pi*.60+.1*S1(t),tc=-.05+.05*S1(t-.2),sway=.18*S1(t),hy=hy,ears=(.05*S1(2*t),.05*S1(2*t+.2)))
    p['tail']=tail(S,p['spine'][0]+V(-S['r']*.7,0,S['r']*.35),pi*.66,[-.04+.13*S1(t-i*.10)+(.12 if i>3 else 0) for i in range(6)],.16*S1(t))
    p.update(gait(S,t,(0,.5,.25,.75),(.62,)*4,(D*.31,D*.31),(l*.24,l*.28)));p['phase']=t;return p
def air(S,k):    # 0 crouch 1 launch 2 rise 3 apex 4 fall 5 reach
    L,l,r,h=S['L'],S['leg'],S['r'],S['head'];p=stand(S)
    tiltv=[.0,.30,.24,.02,-.22,-.30][k];ext=[-.08,.10,.14,.02,.05,.10][k];z=[-.12,.02,.04,.04,.03,0][k]
    c=stand(S,ext=ext*L,arch=[.05,-.02,-.02,.06,.02,-.02][k])
    ca,sa=math.cos(tiltv),math.sin(tiltv);mid=l+r*.42
    R=lambda q:V(q[0]*ca-(q[2]-mid)*sa,q[1],q[0]*sa+(q[2]-mid)*ca+mid+z)
    c['spine']=[R(q) for q in c['spine']];c['head']=c['spine'][3]+V(r*.6+h*.40,0,h*.50+r*.45);c['hrot']=(0,tiltv*.55,0)
    H,F=c['spine'][0],c['spine'][3];y=r*.5
    fx=[(.02,-l*.75),(.24,-l*.50),(.32,-l*.30),(.22,-l*.42),(.26,-l*.72),(.18,-l*.95)][k];hx=[(.10,-l*.8),(-.30,-l*1.02),(-.34,-l*.75),(.02,-l*.55),(-.08,-l*.5),(-.10,-l*.45)][k]
    c['fl']=F+V(fx[0]+.04,y,fx[1]-.05);c['fr']=F+V(fx[0]-.04,-y,fx[1]);c['hl']=H+V(hx[0]-.03,y,hx[1]);c['hr']=H+V(hx[0]+.05,-y,hx[1]-.03)
    for q in('fl','fr','hl','hr'):c[q][2]=max(c[q][2],.05)
    pp=[0,-.4,-.9,-.5,-.2,.2][k];c['hlp']=c['hrp']=float(pp);c['flp']=c['frp']=[0,-.3,-.2,-.5,.1,.25][k]*1.
    c['tail']=tail(S,H+V(-r*.7,0,r*.3),pi+[-.7,.35,.25,-.35,-.8,-.9][k],[[.1,-.2,-.12,.10,.16,.14][k]]*6);c['ears']=[(.1,.1),(.6,.6),(.6,.6),(.1,.1),(-.1,-.1),(.2,.2)][k];return c
def skid(S,j):
    p=stand(S,hz=-.13,cz=-.02,ext=-.05,arch=.02,pitch=.12,tth=pi*.55,tc=-.12+.08*j,ears=(.4,.4));l=S['leg']
    p['fl']=p['fl']+V(.20,0,0);p['fr']=p['fr']+V(.26,0,0);p['hl']=p['hl']+V(.28,0,0);p['hr']=p['hr']+V(.34,0,0);p['flp']=p['frp']=.45;return p
def tumble(S,a):
    r,h=S['r'],S['head'];c=V(0,0,r+h*.55);R=S['L']*.30+.02
    f=lambda ang,k=1.:c+V(math.cos(a+ang)*R*k,0,math.sin(a+ang)*R*k)
    p=stand(S);p['spine']=[f(2.6),f(1.75),f(.95),f(.15)];p['head']=f(-.75,1.35);p['hrot']=(0,a-1.1,0);y=r*.6
    p['fl']=f(-1.5,1.0)+V(0,y,0);p['fr']=f(-1.6,1.1)+V(0,-y,0);p['hl']=f(-2.6,1.25)+V(0,y,0);p['hr']=f(-2.5,1.35)+V(0,-y,0)
    p['tail']=[f(2.8+i*.17,1.25+i*.16) for i in range(7)];p['ears']=(.5,.5);p['fw']=V(math.cos(a-1.2),0,math.sin(a-1.2));return p
def tw(t,c,w):return math.exp(-((t-c)/w)**2)
def anims(st):
    S=STAGES[st];r,l,h,L=S['r'],S['leg'],S['head'],S['L'];N=lambda n:[i/n for i in range(n)];A={}
    kit=st=='kitten'
    big=lambda n,f,ms,yaw=-66,loop=1:A.__setitem__(n,dict(big=1,frames=f,ms=ms,yaw=yaw,loop=loop))
    sml=lambda n,f,ms,yaw=-31,loop=1:A.__setitem__(n,dict(big=0,frames=f,ms=ms,yaw=yaw,loop=loop))
    base=sit(S)
    big('sit',[sit(S,br=S1(t),sway=.5*S1(t-.15),ears=(.0,.55*tw(t,.62,.06)),roll=.025*S1(t),hy=.05*S1(t)) for t in N(8)],190)
    big('look',[sit(S,br=S1(t),hy=.62*sm(t*3 if t<.5 else (1-t)*3),pitch=.10,sway=.4*S1(t),ears=(.2*S1(t),0)) for t in N(8)],150,loop=0)
    big('happy',[sit(S,br=S1(t),roll=.22*S1(t),pitch=.16+.05*C1(t),lean=.03*S1(t),sway=S1(t),tup=1,ears=(.25,.25)) for t in N(8)],120)
    gp=[]
    for t in N(6):
        p=sit(S,br=0,hy=-.45,pitch=-.34+.10*S1(t),roll=-.12,sway=.3*S1(t));H=p['head']
        p['fr']=H+V(h*.78,-h*.52,-h*(.62-.20*S1(t)));p['frp']=1.0;gp.append(p)
    big('groom',gp,130)
    st0,st1=stand(S),stand(S,cz=-l*.78,hz=.06,ext=.10,headup=-.02,pitch=.10,tth=pi*.55,tc=.08,ears=(.4,.4));
    for q in('fl','fr'):st1[q]=st1[q]+V(l*.95,0,0)
    big('stretch',[lerp(st0,st1,sm(x)) for x in(.0,.35,.75,1,1.0,.98,.6,.2)],150,yaw=-38,loop=0)
    big('loaf',[loaf(S,br=S1(t),sway=S1(t),ears=(.5*tw(t,.4,.08),0),hy=.04*S1(t)) for t in N(6)],260,yaw=-56)
    big('sleep',[curl(S,br=S1(t),ears=(.4*tw(t,.7,.08),0)) for t in N(6)],330,yaw=0)
    kn=[]
    for t in N(6):
        p=loaf(S,br=S1(2*t),sway=S1(t),pitch=-.10,roll=.06*S1(t));f=V(L*.40+h*.35,0,0)
        p['fl']=f+V(.02,r*.45,.06+.13*max(0,S1(t)));p['fr']=f+V(.02,-r*.45,.06+.13*max(0,-S1(t)));p['spine'][3]=p['spine'][3]+V(0,0,.05);p['head']=p['head']+V(0,0,.07+.02*S1(2*t));kn.append(p)
    big('knead',kn,140,yaw=-52)
    cr=stand(S,hz=.02,cz=-l*.55,ext=-.06,headup=-.03,tth=pi*.62,tc=.05);cr2=stand(S,hz=.05,cz=-l*.58,ext=-.06,headup=-.05,tth=pi*.5,tc=.12)
    big('pounce',[lerp(base,cr,.6),cr,cr2,cr,air(S,1),air(S,3),air(S,5),lerp(stand(S,cz=-.08,hz=-.05),base,.3)],95,yaw=-40,loop=0)
    ea=[]
    for t in N(6):
        p=stand(S,cz=-l*.50,hz=-.01,pitch=-.42+.10*S1(2*t),headup=-h*.62-.02*S1(2*t),tth=pi*.60,tc=-.05+.10*S1(t),sway=.2*S1(t));p['head']=p['head']+V(.05,0,0);ea.append(p)
    big('eat',ea,110,yaw=-36)
    bt=[]
    for t in N(8):
        p=sit(S,lean=.05*S1(t),pitch=.16,hy=-.12*S1(t),sway=S1(t),ears=(-.1,-.1));k=max(0,S1(t))
        p['fr']=p['spine'][3]+V(.20+.22*k,-r*.6,-.08+.34*k);p['frp']=.6*k;bt.append(p)
    big('bat',bt,85)
    big('grump',[sit(S,br=S1(t),sway=1.2*S1(t),ears=(.75,.75+.2*tw(t,.5,.1)),hy=.10*S1(t)) for t in N(6)],210,yaw=118)
    sc=[]
    for t in N(4):
        p=loaf(S,low=h*.34,ears=(1.0,1.0),pitch=-.05,sway=.2*S1(t));p['fat']=1.05;p['head']=p['head']+V(0,.010*S1(2*t),0);sc.append(p)
    big('scared',sc,90,yaw=-60)
    ty=[]
    for t in N(6):
        p=sit(S,lean=.05,pitch=-.16+.03*S1(2*t),sway=.5*S1(t),br=S1(t));H=p['spine'][3]
        p['fl']=H+V(.27,r*.45,-.10+.05*S1(2*t));p['fr']=H+V(.27,-r*.45,-.10-.05*S1(2*t));ty.append(p)
    big('desk',ty,140,yaw=-62)
    big('walkbig',[walk(S,t) for t in N(8)],95,yaw=-34)
    big('totwo',[lerp(base,st0,sm(x)) for x in(.25,.5,.8)],90,yaw=-52,loop=0)
    big('toloaf',[lerp(base,loaf(S),sm(x)) for x in(.3,.6,.85)],110,yaw=-60,loop=0)
    f=lambda x,y,ks,ya,yb:([lerp(x,y,sm(k)) for k in ks],[ya+(yb-ya)*sm(k) for k in ks])
    def tr(n,x,y,ks,ya,yb,ms=95):
        q,w=f(x,y,ks,ya,yb);big(n,q,ms,yaw=ya,loop=0);A[n]['yaws']=w
    tr('tosleep',loaf(S),curl(S),(.25,.5,.75),-56,0,130);tr('toeat',st0,ea[0],(.35,.7),-38,-36);tr('toturn',base,sit(S,ears=(.75,.75)),(.2,.4,.6,.8),-66,118,85);tr('togroom',base,gp[0],(.4,.75),-66,-66)
    # small
    sml('run',[run(S,t) for t in N(10)],45);sml('walk',[walk(S,t) for t in N(8)],85)
    sml('jump',[air(S,0),air(S,1),air(S,2),air(S,3)],60,loop=0);sml('fall',[air(S,4),air(S,5)],80)
    ld=stand(S,hz=-.03,cz=-l*.45,pitch=-.06,tth=pi*.6,ears=(.5,.5));sml('land',[ld,lerp(ld,stand(S),.55)],55,loop=0)
    sml('skid',[skid(S,0),skid(S,1)],80);sml('tumble',[tumble(S,-2*pi*t) for t in N(6)],70)
    sml('ssit',[sit(S,br=S1(t),sway=S1(t),ears=(0,.5*tw(t,.5,.1))) for t in N(4)],260,yaw=-50);sml('ssleep',[curl(S,br=S1(t)) for t in N(2)],600,yaw=0)
    sml('splay',[lerp(base,bt[2],x) for x in(0,.5,1,.5)],110,yaw=-40);sml('sback',[sit(S,sway=S1(t)) for t in N(4)],200,yaw=112)
    return A

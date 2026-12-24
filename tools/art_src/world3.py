import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from world2 import *
from world2 import _r,add
# --- town, 1 unit = 60 px
h=add('town',60,10)
def win(t,x,z,w=.30,hh=.34,y=-.52,c='glow',f='white'):t.b(f,(x,y,z),(w+.10,.05,hh+.10));t.b(c,(x,y-.03,z),(w,.04,hh));t.b(f,(x,y-.05,z),(.03,.03,hh));t.b(f,(x,y-.05,z),(w,.03,.03))
def door(t,x,c,y=-.52,w=.38,hh=.72):t.b('white',(x,y,hh/2),(w+.10,.05,hh+.08));t.b(c,(x,y-.03,hh/2),(w,.05,hh));t.b('sky',(x,y-.06,hh*.68),(w*.6,.03,hh*.36));t.s('gold',(x+w*.34,y-.08,hh*.40),.03)
def awn(t,z,w,a,b,n=8,x=0,y=-.66):[t.b(a if i%2 else b,(x-w/2+w*(i+.5)/n,y,z),(w/n,.34,.06),(32,0,0)) for i in range(n)]
def house(t,wall,roof,w=1.9,hh=1.5):t.b(wall,(0,0,hh/2),(w,1.0,hh));t.po(roof,(0,0,hh),[(-w/2-.16,-.04),(w/2+.16,-.04),(w/2-.22,.66),(-w/2+.22,.66)],1.16);t.b('grey',(0,0,.05),(w+.06,1.06,.10))
def sign(t,z,c,fn,w=.9):t.rb(c,(0,-.60,z),(w,.10,.34));fn(t,z)
def flowers(t,x,z,y=-.62,n=4):t.b('wood',(x,y,z),(.44,.14,.12));[t.s(('rose','yellow','lilac','white')[i%4],(x-.15+.10*i,y-.04,z+.11),.065) for i in range(n)]
h('t_furn',lambda t:(house(t,'mint','teal'),door(t,.0,'wood'),win(t,-.62,.55,.44,.46),win(t,.62,.55,.44,.46),awn(t,1.02,1.84,'teal','white'),sign(t,1.36,'cream',lambda t,z:(t.rb('rose',(0,-.67,z-.02),(.26,.06,.12)),t.rb('rose',(0,-.67,z+.06),(.22,.06,.12)))),win(t,-.5,1.80,.24,.26,-.50),win(t,.5,1.80,.24,.26,-.50),flowers(t,-.62,.22),flowers(t,.62,.22)),'Furniture')
h('t_bout',lambda t:(house(t,'pink','plum'),door(t,-.55,'plum'),win(t,.36,.60,.90,.60),awn(t,1.06,1.84,'rose','white'),t.po('plum',(.16,-.60,.44),[(-.10,0),(.10,0),(.05,.22),(.10,.34),(-.10,.34),(-.05,.22)],.05),t.po('blue',(.52,-.60,.44),[(-.14,0),(.14,0),(.06,.20),(.08,.32),(-.08,.32),(-.06,.20)],.05),sign(t,1.38,'white',lambda t,z:([t.s('rose',(q*.11,-.67,z),(.10,.04,.07),(0,-q*20,0)) for q in(-1,1)],t.s('red',(0,-.70,z),.04))),win(t,0,1.80,.40,.26,-.50),flowers(t,.36,.22)),'Boutique')
h('t_snack',lambda t:(house(t,'cream','orange'),door(t,.58,'red'),win(t,-.34,.60,.90,.60),awn(t,1.06,1.84,'orange','cream'),[t.s(c,(x,-.60,.46),.09) for x,c in((-.62,'red'),(-.40,'gold'),(-.18,'pink'))],sign(t,1.38,'sky',lambda t,z:(t.s('gold',(.03,-.67,z),(.16,.04,.09)),t.po('gold',(-.12,-.67,z),[(.02,0),(-.09,.08),(-.09,-.08)],.04))),t.cy('brown',(.60,.2,2.20),.10,.40),win(t,-.3,1.80,.30,.26,-.50)),'Snacks & Toys')
h('t_home',lambda t:(house(t,'white','red',1.6,1.25),door(t,-.38,'green'),win(t,.38,.62,.42,.42),t.s('sky',(0,-.58,1.60),(.16,.05,.16)),t.b('brown',(.52,.2,2.0),(.18,.18,.44)),flowers(t,.38,.32),t.po('gold',(-.38,-.62,.98),heart(.10),.04)),'Home')
h('t_tower',lambda t:(t.b('lilac',(0,0,1.35),(.92,.86,2.7)),t.b('purple',(0,0,.12),(1.06,1.0,.24)),t.b('white',(0,0,2.72),(1.08,1.0,.12)),t.co('purple',(0,0,3.20),.74,.92,(0,0,45)),t.s('gold',(0,0,3.70),.08),t.cy('gold',(0,-.46,2.24),.34,.06,(90,0,0)),t.cy('white',(0,-.49,2.24),.28,.05,(90,0,0)),t.b('out',(0,-.53,2.32),(.03,.02,.18)),t.b('out',(.07,-.53,2.24),(.14,.02,.03)),door(t,0,'purple',-.50),win(t,0,1.30,.22,.34,-.44)),'Clock Tower')
h('t_alley',lambda t:([t.b('rust',(q*.62,0,.95),(.50,.9,1.9)) for q in(-1,1)],[t.b('tan',(q*.62+dx,-.46,z),(.14,.03,.06)) for q in(-1,1) for dx,z in((-.10,.3),(.08,.55),(-.06,.95),(.10,1.35),(-.10,1.65))],t.b('night',(0,.3,.9),(.76,.1,1.8)),t.b('white',(0,-.46,1.72),(1.0,.06,.32)),t.po('red',(-.24,-.51,1.72),[(-.1,-.08),(.12,0),(-.1,.08)],.04),t.po('red',(0,-.51,1.72),[(-.1,-.08),(.12,0),(-.1,.08)],.04),t.po('red',(.24,-.51,1.72),[(-.1,-.08),(.12,0),(-.1,.08)],.04),t.la('steel',(.30,-.30,0),[(.13,0),(.16,.36)])),'Zoomies Alley')
h('t_park',lambda t:([t.b('cream',(q*.80,0,.60),(.22,.24,1.2)) for q in(-1,1)],[t.s('green',(q*.80,0,1.32),.22) for q in(-1,1)],t.tu('forest',[(-.80,0,1.24),(-.45,0,1.62),(0,0,1.76),(.45,0,1.62),(.80,0,1.24)],.09),[t.s(c,(x,-.10,z),.08) for x,z,c in((-.45,1.62,'pink'),(0,1.78,'white'),(.45,1.62,'pink'),(-.22,1.72,'yellow'),(.22,1.72,'lilac'))],[t.b('forest',(-.55+.18*k,0,.34),(.05,.06,.62)) for k in range(2)],[t.b('forest',(.37+.18*k,0,.34),(.05,.06,.62)) for k in range(2)]),'Laser Park')
h('t_pier',lambda t:(t.b('tan',(0,0,.32),(2.0,.9,.10)),[t.cy('brown',(x,yy,.12),.06,.5) for x in(-.8,0,.8) for yy in(-.36,.36)],t.b('sky',(-.45,.05,.80),(.80,.6,.86)),t.po('blue',(-.45,.05,1.22),[(-.52,0),(.52,0),(0,.42)],.72),door(t,-.45,'white',-.27,.30,.60) if False else t.b('white',(-.45,-.27,.68),(.30,.05,.60)),t.tu('wood',[(.36,-.1,.38),(.92,-.1,1.30)],.03),t.tu('white',[(.92,-.1,1.30),(.96,-.1,.62)],.008),t.la('red',(.44,-.2,.36),[(.10,0),(.13,.20)])),'Pier')
p=add('tprop',60,10)
p('tree1',lambda t:(t.cy('brown',(0,0,.35),.09,.70),t.s('green',(0,0,1.10),(.52,.4,.46)),t.s('green',(-.28,-.05,.86),(.32,.28,.28)),t.s('lime',(.18,-.2,1.24),(.30,.2,.24))));p('tree2',lambda t:(t.cy('brown',(0,0,.35),.08,.70),t.s('pink',(0,0,1.06),(.50,.4,.42)),t.s('pink',(.26,-.05,.84),(.30,.26,.26)),t.s('white',(-.16,-.24,1.20),(.24,.16,.18))))
p('lamp_post',lambda t:(t.cy('navy',(0,0,.06),.12,.12),t.cy('navy',(0,0,.70),.04,1.3),t.b('glow',(0,0,1.46),(.18,.18,.24)),t.co('navy',(0,0,1.66),.18,.18)));p('bench',lambda t:([t.b('wood',(0,-.1*k,.28),(.84,.08,.05)) for k in range(3)],[t.b('wood',(0,.12,.44+.11*k),(.84,.04,.08)) for k in range(2)],[t.b('navy',(q*.34,-.05,.13),(.06,.24,.28)) for q in(-1,1)]))
p('bush',lambda t:(t.s('green',(-.18,0,.18),(.26,.2,.2)),t.s('green',(.16,0,.20),(.28,.2,.24)),[t.s('rose',(x,-.2,z),.04) for x,z in((-.2,.24),(.08,.30),(.26,.18))]));p('fence',lambda t:([t.po('white',(-.4+.2*k,0,0),[(-.05,0),(.05,0),(.05,.36),(0,.44),(-.05,.36)],.05) for k in range(5)],[t.b('white',(0,.03,z),(1.0,.03,.05)) for z in(.13,.28)]))
p('mailbox',lambda t:(t.cy('grey',(0,0,.22),.04,.44),t.rb('red',(0,0,.54),(.30,.24,.26)),t.b('white',(0,-.12,.56),(.16,.03,.03))));p('snowcat',lambda t:(t.s('white',(0,0,.24),.26),t.s('white',(0,0,.60),.20),[t.co('white',(q*.12,0,.82),.07,.16) for q in(-1,1)],[t.s('out',(q*.07,-.18,.62),.022) for q in(-1,1)],t.to('red',(0,0,.44),.17,.04)))
# --- shopkeepers, 1 unit = 100 px (bust behind the counter)
k=add('keeper',100,6)
def head(t,c,m='white'):t.s(c,(0,0,.62),(.30,.25,.27));t.s(m,(0,-.20,.54),(.13,.08,.09));t.s('out',(0,-.28,.58),(.035,.02,.025));[t.s('out',(q*.12,-.225,.65),(.028,.02,.042)) for q in(-1,1)];[t.s('pink',(q*.19,-.19,.55),(.045,.02,.028)) for q in(-1,1)]
k('kp_bear',lambda t:(t.s('brown',(0,.05,.16),(.36,.26,.34)),t.s('mint',(0,-.10,.14),(.27,.18,.28)),head(t,'brown','cream'),[t.s('brown',(q*.22,.0,.86),(.10,.07,.10)) for q in(-1,1)],t.tu('gold',[(.14,-.12,.90),(.26,-.05,.98)],.02)),'Bruno')
k('kp_bun',lambda t:(t.s('white',(0,.05,.16),(.30,.24,.34)),t.s('rose',(0,-.06,.14),(.29,.22,.28)),head(t,'white','white'),[(t.s('white',(q*.12,.02,1.06),(.075,.06,.26),(0,q*8,0)),t.s('pink',(q*.125,-.03,1.06),(.035,.03,.18),(0,q*8,0))) for q in(-1,1)],t.s('rose',(-.07,-.2,.36),(.07,.04,.05)),t.s('rose',(.07,-.2,.36),(.07,.04,.05))),'Clover')
k('kp_fox',lambda t:(t.s('orange',(0,.05,.16),(.30,.24,.34)),t.s('cream',(0,-.09,.16),(.26,.18,.28)),head(t,'orange','white'),[(t.co('orange',(q*.20,.0,.92),.11,.26,(0,q*14,0)),t.co('choc',(q*.225,.0,1.01),.05,.11,(0,q*14,0))) for q in(-1,1)],t.la('white',(0,0,.86),[(.12,0),(.15,.12),(.05,.17)])),'Pepper')
k('counter',lambda t:(t.b('wood',(0,0,.25),(2.5,.40,.46)),t.b('cream',(0,-.04,.50),(2.6,.52,.07)),[t.b('tan',(x,-.21,.24),(.52,.03,.34)) for x in(-.9,-.3,.3,.9)]))
k('rack',lambda t:(t.b('dkwood',(0,.06,.62),(.92,.20,1.24)),[t.b('choc',(0,-.04,z),(.82,.04,.32)) for z in(.24,.62,1.0)]))
q=add('paw',100,8)
q('paw',lambda t:(t.tu('orange',[(-1.1,0,-.06),(-.6,0,.0),(0,0,.0)],[.20,.22]),[t.to('rust',(x,0,-.02),.205,.03,(0,90,0)) for x in(-.75,-.52)],t.s('cream',(.10,0,.0),(.32,.26,.27)),[t.s('cream',(.36,-.05,z),(.13,.14,.10)) for z in(-.16,.0,.16)]))
q('pawclaw',lambda t:(t.tu('orange',[(-1.1,0,-.06),(-.6,0,.04),(0,0,.08)],[.20,.22]),[t.to('rust',(x,0,.0),.205,.03,(0,90,0)) for x in(-.75,-.52)],t.s('cream',(.10,0,.08),(.32,.26,.27)),[(t.s('cream',(.38,-.05,z+.08),(.14,.14,.10)),t.co('white',(.54,-.08,z+.05),.035,.16,(0,100,0))) for z in(-.17,.0,.17)]))
SEASONS={}
def bounds(t,yaw,el,ppu):
    v=np.concatenate(t.v);a=math.radians(yaw);x=v[:,0]*math.cos(a)-v[:,1]*math.sin(a);y=v[:,0]*math.sin(a)+v[:,1]*math.cos(a);e=math.radians(el);z=v[:,2]*math.cos(e)+y*math.sin(e);return x.min(),x.max(),z.min(),z.max()
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:];out=os.path.abspath(a[0]);k0=float(a[1]);only=a[2].split(',') if len(a)>2 else None;os.makedirs(out,exist_ok=True);setup();meta=[]
    for w in R:
        m={q:x for q,x in w.items() if q!='fn'};t=w['fn']();s=w['ppu']*(max(k0,.75) if w['cat']=='icon' else k0);x0,x1,z0,z1=bounds(t,w['yaw'],w['el'],s);W=int(math.ceil((x1-x0)*s/2)+4)*2;H=int(math.ceil((z1-z0)*s/2)+4)*2;cx=round((x0+x1)/2*s)/s;cu=round((z0+z1)/2*s)/s
        e=math.radians(w['el']);m['ox']=round(W/2-cx*s);m['oy']=round(H/2+cu*s)
        if not only or w['cat'] in only or w['id'] in only:render(t,os.path.join(out,w['id']+'.png'),s,W,H,cx,cu/math.cos(e),w['el'],w['yaw'])
        meta.append(m)
    json.dump(meta,open(os.path.join(out,'meta.json'),'w'));print('WORLD',len(meta))

"""All wearables. Head space: origin = head centre, 1 unit = head radius, face looks towards -y."""
import sys,os,json,math,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon import *
W=[]
def item(id,name,slot,price,theme,**k):
    def d(f):W.append(dict(id=id,name=name,slot=slot,price=price,theme=theme,fn=f,**k));return f
    return d
HOLD='hold'
def T0(ears=True,big=1.0):
    t=T();t.s(HOLD,(0,0,-.02),(1.14*big,.90*big,.90*big));
    if ears:
        for s in(-1,1):t.co(HOLD,(s*.70,0,.95),.36,.62,(0,s*18,0))
    return t
def shell(t,fn,size=(1.34,1.12,1.14),c=(0,0,.02)):
    v,f=ball(72,50);sz=np.array(size);base=t.n;t.v.append(v*sz+np.array(c));t.f+=[tuple(i+base for i in q) for q in f]
    for q in f:
        m=v[list(q)].mean(0);col=fn(*m);t.c.append(254 if col==HOLD else P.IDX[col]);t.sm.append(True)
    t.n+=len(v)
def catears(t,c,inn):
    for s in(-1,1):t.co(c,(s*.76,.05,1.12),.44,.86,(0,s*20,0));t.po(inn,(s*.76,-.24,1.10),[(-.22,-.26),(.22,-.26),(0,.28)],.12,(-14,s*20,0))
def helmet(col,ear,inn,visor='sky'):
    t=T()
    def f(x,y,z):
        if y<-.18 and -.62<z<.40 and abs(x)<.90 :
            return HOLD
        if y<-.10 and .40<=z<.52 and abs(x)<.92:return visor
        return col(x,y,z)
    shell(t,f);catears(t,ear,inn);return t
@item('helm_senna','Bumblebee Racer','head',420,'racing')
def _():return helmet(lambda x,y,z:'black' if .30<abs(x)<.52 and z>.45 else 'gold' if z<-.55 else 'yellow','yellow','black')
@item('helm_schumi','Ladybird Racer','head',420,'racing')
def _():
    t=helmet(lambda x,y,z:'black' if abs(x)<.07 and z>.5 or z<-.66 else 'coral','coral','black')
    for x,y in((-.62,.1),(.62,.1),(-.55,-.35),(.55,-.35)):t.s('black',(x,y,.98 if abs(y)<.2 else .92),(.17,.17,.12))
    return t
@item('helm_max','Comet Racer','head',420,'racing')
def _():
    t=helmet(lambda x,y,z:'purple' if z<-.55 else 'lilac' if x+z*.6>.75 else 'navy','navy','lilac')
    t.po('yellow',(0,-.52,1.06),star(5,.34),.10,(-42,0,0));return t
@item('helm_charles','Strawberry Racer','head',420,'racing')
def _():return helmet(lambda x,y,z:'green' if z>.86 else 'white' if z<-.58 else 'rose','rose','green')
@item('helm_kimi','Minty Racer','head',420,'racing')
def _():return helmet(lambda x,y,z:'teal' if abs(x)>.78 or z<-.62 else 'white' if .52<z<.64 else 'mint','mint','teal')
@item('leaf','Big Leaf','head',60,'forest')
def _():
    t=T0(False);t.po('green',(0,-.1,1.28),[(0,.95),(.55,.62),(.95,.10),(1.05,-.35),(.60,-.52),(0,-.44),(-.60,-.52),(-1.05,-.35),(-.95,.10),(-.55,.62)],.12,(-40,0,0),1.25);t.tu('forest',[(0,-.55,1.05),(0,.0,1.36),(0,.5,1.62),(.1,.75,2.0)],.05);
    for s in(-1,1):t.tu('forest',[(0,-.05,1.38),(s*.6,-.15,1.24)],.03)
    return t
@item('sprout','Little Sprout','head',25,'forest')
def _():
    t=T0();t.tu('green',[(0,0,.85),(.02,0,1.2),(0,0,1.42)],.05)
    for s in(-1,1):t.s('lime',(s*.26,0,1.52),(.28,.12,.13),(0,-s*28,0))
    return t
@item('flower','Daisy','head',30,'forest')
def _():
    t=T0()
    for i in range(7):a=2*math.pi*i/7;t.s('white',(.55+math.cos(a)*.22,-.52,.80+math.sin(a)*.22),(.14,.07,.14))
    t.s('yellow',(.55,-.58,.80),(.13,.09,.13));return t
@item('tophat','Gentleman Hat','head',150,'fancy')
def _():
    t=T0();t.cy('black',(0,0,.92),.74,.10,(-6,0,0));t.cy('black',(0,.02,1.38),.46,.90,(-6,0,0),.54);t.cy('red',(0,0,1.08),.49,.18,(-6,0,0),.50);return t
@item('crown','Tiny Crown','head',380,'fancy')
def _():
    t=T0();t.cy('gold',(0,0,.98),.40,.22)
    for i in range(6):a=math.pi/3*i+.5;t.co('gold',(math.cos(a)*.35,math.sin(a)*.35,1.22),.13,.32);t.s('rose' if i%2 else 'sky',(math.cos(a)*.38,math.sin(a)*.38,.98),.08)
    return t
@item('witch','Witch Hat','head',140,'spooky')
def _():
    t=T0();t.cy('plum',(0,0,.86),.98,.09,(-4,0,0));t.la('plum',(0,0,1.0),[(.56,-.12),(.44,.25),(.26,.65),(.10,.98)]);t.co('plum',(.16,0,2.06),.14,.40,(0,55,0));t.cy('orange',(0,0,1.02),.56,.16,(0,0,0),.52);t.b('gold',(0,-.54,1.02),(.20,.06,.20));return t
@item('frog','Frog Hood','head',130,'animals')
def _():
    t=T();shell(t,lambda x,y,z:HOLD if y<-.20 and (x/.86)**2+((z+.12)/.62)**2<1 else 'green',(1.30,1.06,1.10))
    for s in(-1,1):t.s('green',(s*.66,-.1,1.12),.36);t.s('white',(s*.66,-.36,1.16),(.24,.14,.24));t.s('out',(s*.64,-.48,1.16),(.12,.06,.14))
    for s in(-1,1):t.s('pink',(s*.95,-.62,.42),(.12,.06,.08))
    return t
@item('mushroom','Mushroom Cap','head',110,'forest')
def _():
    t=T0(False);t.la('red',(0,0,.80),[(1.14,-.10),(1.20,.10),(1.02,.46),(.62,.76),(.15,.90)]);t.la('cream',(0,0,.72),[(.9,-.06),(1.10,.02)])
    for x,y,z,r in((-.55,-.80,1.18,.20),(.35,-.86,1.26,.24),(.92,-.42,1.12,.17),(-.1,-.45,1.58,.18),(-.95,-.20,1.10,.15)):t.s('white',(x,y,z),(r,r*.7,r))
    return t
@item('headphones','Lo-fi Headphones','head',160,'study')
def _():
    t=T0();t.tu('lilac',[(-1.16,0,.0),(-1.10,0,.62),(-.62,0,1.12),(0,0,1.26),(.62,0,1.12),(1.10,0,.62),(1.16,0,.0)],.10)
    for s in(-1,1):t.cy('pink',(s*1.18,0,-.02),.36,.26,(0,90,0));t.cy('white',(s*1.32,0,-.02),.20,.10,(0,90,0))
    return t
@item('pirate','Pirate Hat','head',130,'adventure')
def _():
    t=T0();t.po('black',(0,-.22,1.18),[(-1.10,-.18),(-.90,.18),(-.42,.52),(0,.62),(.42,.52),(.90,.18),(1.10,-.18),(.5,-.30),(-.5,-.30)],.34,(-10,0,0));t.s('white',(0,-.44,1.24),(.17,.06,.15));t.b('white',(0,-.44,1.08),(.17,.06,.08))
    for s in(-1,1):t.s('out',(s*.065,-.50,1.24),(.045,.03,.05))
    return t
@item('wizard','Star Wizard Hat','head',170,'space')
def _():
    t=T0();t.cy('blue',(0,0,.88),.86,.10);t.la('blue',(0,0,1.0),[(.56,-.10),(.40,.40),(.22,.85),(.04,1.30)])
    for x,z,r in((-.22,1.18,.13),(.18,1.45,.11),(-.04,1.80,.09)):t.po('yellow',(x,-.50+.26*(z-1.1),z),star(5,r),.10,(-15,0,0))
    return t
@item('strawberry','Strawberry Cap','head',100,'sweet')
def _():
    t=T0(False);t.la('red',(0,0,.72),[(1.10,-.10),(1.14,.12),(.96,.50),(.60,.80),(.12,.96)])
    for i in range(7):a=2*math.pi*i/7;t.s('green',(math.cos(a)*.34,math.sin(a)*.34,1.62),(.34,.13,.07),(0,0,math.degrees(a)))
    t.tu('green',[(0,0,1.65),(.06,0,1.95)],.06)
    for x,z in((-.6,1.05),(-.15,.95),(.35,1.10),(.75,.92),(.05,1.35),(-.92,.84)):t.s('yellow',(x,-.96+.62*(z-.8)+.24*abs(x),z),(.05,.05,.09))
    return t
@item('astro','Astronaut Helmet','head',300,'space')
def _():
    t=T();shell(t,lambda x,y,z:HOLD if y<-.10 and (x/.94)**2+((z+.06)/.74)**2<1 else ('gold' if y<-.05 and (x/1.02)**2+((z+.06)/.84)**2<1 else 'white'),(1.42,1.16,1.24));catears(t,'white','sky');t.cy('red',(1.34,0,0),.22,.2,(0,90,0));t.cy('red',(-1.34,0,0),.22,.2,(0,90,0));return t
@item('beanie','Cosy Beanie','head',70,'comfy')
def _():
    t=T0();t.la('lilac',(0,0,.80),[(.72,0),(.66,.30),(.42,.56),(.05,.66)]);t.to('white',(0,0,.80),.70,.13);t.s('white',(0,0,1.55),.20);return t
@item('beanie_mint','Mint Bobble Hat','head',70,'comfy')
def _():
    t=T0();t.la('mint',(0,0,.80),[(.72,0),(.66,.30),(.42,.56),(.05,.66)]);t.to('teal',(0,0,.80),.70,.13);t.s('pink',(0,0,1.55),.20);return t
@item('beret','Artist Beret','head',90,'art')
def _():
    t=T0();t.s('rose',(.18,0,1.02),(.82,.66,.22),(0,12,0));t.cy('plum',(0,0,.86),.52,.12);t.tu('rose',[(.2,0,1.2),(.22,0,1.38)],.05);return t
@item('santa','Winter Hat','head',90,'seasonal')
def _():
    t=T0();t.la('red',(0,0,.90),[(.66,0),(.50,.40),(.28,.75)]);t.co('red',(.38,0,1.72),.30,.80,(0,78,0));t.s('white',(.82,0,1.60),.19);t.to('white',(0,0,.88),.64,.15);return t
@item('pumpkin','Pumpkin Hat','head',90,'seasonal')
def _():
    t=T0()
    for i in range(8):a=2*math.pi*i/8;t.s('orange',(math.cos(a)*.34,math.sin(a)*.34,1.14),(.34,.34,.36))
    t.tu('green',[(0,0,1.40),(.05,0,1.64),(.18,0,1.76)],.08);return t
@item('bunny','Bunny Ears','head',80,'seasonal')
def _():
    t=T0();t.tu('white',[(-.95,0,.45),(-.5,0,.98),(0,0,1.06),(.5,0,.98),(.95,0,.45)],.07)
    for s in(-1,1):t.s('white',(s*.28,0,1.66),(.19,.12,.62),(0,s*8,0));t.s('pink',(s*.29,-.10,1.64),(.09,.06,.44),(0,s*8,0))
    return t
@item('chef','Chef Hat','head',90,'sweet')
def _():
    t=T0();t.cy('white',(0,0,1.06),.46,.40)
    for i in range(6):a=math.pi/3*i;t.s('white',(math.cos(a)*.34,math.sin(a)*.34,1.44),.32)
    return t
@item('grad','Scholar Cap','head',120,'study')
def _():
    t=T0();t.cy('navy',(0,0,.98),.50,.26);t.b('navy',(0,0,1.16),(1.36,1.36,.08),(0,0,45));t.tu('gold',[(0,0,1.22),(.55,-.55,1.20),(.62,-.62,.86)],.04);t.co('gold',(.62,-.62,.74),.09,.24);return t
@item('halo','Star Halo','head',320,'dream')
def _():
    t=T0();t.to('gold',(0,0,1.52),.52,.07,(-14,0,0))
    for i in range(3):a=2.1*i+.9;t.po('glow',(math.cos(a)*.52,math.sin(a)*.52,1.56),star(5,.17),.08)
    return t
@item('bow_head','Ribbon Bow','head',35,'cutesy')
def _():
    t=T0();bow(t,'pink','rose',(-.55,-.35,.90),.42);return t
def bow(t,c,k,p,r,ang=0):
    x,y,z=p
    for s in(-1,1):t.s(c,(x+s*r*.72,y,z+.04*r),(r*.66,r*.28,r*.48),(0,-s*22,0))
    t.s(k,(x,y-r*.16,z),(r*.24,r*.24,r*.27))
@item('glasses','Round Glasses','face',60,'nerdy')
def _():
    t=T0(False)
    for s in(-1,1):t.to('gold',(s*.46,-.96,-.06),.36,.055,(90,0,s*18))
    t.tu('gold',[(-.12,-1.06,-.02),(.12,-1.06,-.02)],.045);return t
@item('shades','Cool Shades','face',80,'cool')
def _():
    t=T0(False)
    for s in(-1,1):t.po('black',(s*.46,-1.0,-.06),[(-.36,.20),(.36,.20),(.30,-.16),(.10,-.26),(-.20,-.24),(-.34,-.06)],.10,(0,0,s*18));t.b('sky',(s*.46-.14,-1.08,.04),(.16,.04,.06),(0,-30,s*18))
    t.b('black',(0,-1.08,.08),(.24,.08,.07));return t
@item('hearts','Heart Glasses','face',90,'cutesy')
def _():
    t=T0(False)
    for s in(-1,1):
        t.po('rose',(s*.46,-1.0,-.06),heart(.42),.10,(0,0,s*18));t.po(HOLD,(s*.46,-1.07,-.05),heart(.27),.10,(0,0,s*18))
    t.b('rose',(0,-1.08,.04),(.24,.08,.07));return t
@item('goggles','Steam Goggles','face',180,'steampunk')
def _():
    t=T0(False);t.tu('brown',[(-1.16,.0,.40),(-.6,-.86,.44),(0,-1.02,.46),(.6,-.86,.44),(1.16,.0,.40)],.08)
    for s in(-1,1):t.cy('gold',(s*.36,-.98,.50),.31,.22,(78,0,s*14));t.cy('teal',(s*.36,-1.10,.52),.21,.10,(78,0,s*14))
    return t
@item('monocle','Monocle','face',90,'fancy')
def _():
    t=T0(False);t.to('gold',(.46,-.96,-.06),.36,.055,(90,0,18));t.tu('gold',[(.78,-.84,-.16),(.92,-.74,-.55),(.80,-.72,-.86)],.03);return t
@item('eyepatch','Eye Patch','face',50,'adventure')
def _():
    t=T0(False);t.s('black',(-.46,-.92,-.06),(.34,.14,.36));t.tu('black',[(-1.12,-.1,.10),(-.46,-.94,.22),(.3,-.92,.50),(.95,-.2,.62)],.045);return t
@item('blushies','Star Cheeks','face',40,'dream')
def _():
    t=T0(False)
    for s in(-1,1):t.po('yellow',(s*.80,-.80,-.38),star(5,.17),.06,(0,0,s*38))
    return t
@item('moustache','Fine Moustache','face',55,'fancy')
def _():
    t=T0(False)
    for s in(-1,1):t.s('choc',(s*.20,-1.12,-.44),(.25,.09,.11),(0,s*18,0));t.s('choc',(s*.44,-1.05,-.38),(.12,.07,.08),(0,-s*35,0))
    return t
def neck(t,c,z=-.92,r=.60):t.to(c,(0,.02,z),r,.12,(-8,0,0))
@item('bandana_green','Green Bandana','neck',30,'comfy')
def _():
    t=T0(False);neck(t,'green');t.po('green',(0,-.62,-1.12),[(-.62,.22),(.62,.22),(0,-.48)],.12,(-14,0,0));t.s('lime',(0,-.72,-1.10),(.07,.04,.07));t.s('lime',(-.24,-.70,-1.00),(.06,.04,.06));t.s('lime',(.24,-.70,-1.00),(.06,.04,.06));return t
@item('collar_red_bell','Red Collar & Bell','neck',30,'cutesy')
def _():t=T0(False);neck(t,'red');t.s('gold',(0,-.74,-1.10),.19);t.s('out',(0,-.92,-1.13),(.05,.03,.05));return t
@item('collar_bell','Silver Bell Collar','neck',30,'spooky')
def _():t=T0(False);neck(t,'purple');t.s('gold',(0,-.74,-1.10),.20);t.s('out',(0,-.92,-1.13),(.05,.03,.05));return t
@item('bow_red','Red Bow Tie','neck',35,'fancy')
def _():t=T0(False);neck(t,'white',r=.56);bow(t,'red','rose',(0,-.74,-1.04),.44);return t
@item('bow_blue','Blue Bow','neck',35,'cutesy')
def _():t=T0(False);neck(t,'sky',r=.56);bow(t,'blue','sky',(0,-.74,-1.04),.46);return t
@item('bow_gold','Golden Bow Tie','neck',60,'fancy')
def _():t=T0(False);neck(t,'white',r=.56);bow(t,'gold','yellow',(0,-.74,-1.04),.44);return t
@item('scarf','Woolly Scarf','neck',70,'comfy')
def _():
    t=T0(False);t.to('coral',(0,0,-.92),.62,.19,(-8,0,0))
    for i,c in enumerate(('coral','white','coral','white')):t.rb(c,(.38,-.70,-1.12-.17*i),(.32,.20,.19),(0,-6,0))
    return t
@item('pearls','Pearl Necklace','neck',140,'fancy')
def _():
    t=T0(False)
    for i in range(11):a=math.radians(-70+14*i);t.s('white',(math.sin(a)*.66,-math.cos(a)*.66,-.98-.14*math.cos(a)),.11)
    return t
@item('medal','Gold Medal','neck',200,'racing')
def _():t=T0(False);t.tu('blue',[(-.5,-.42,-.86),(0,-.74,-1.18),(.5,-.42,-.86)],.08);t.cy('gold',(0,-.80,-1.34),.24,.09,(90,0,0));t.po('yellow',(0,-.87,-1.34),star(5,.13),.05);return t
@item('camera','Tiny Camera','neck',120,'art')
def _():t=T0(False);t.tu('choc',[(-.5,-.42,-.84),(0,-.70,-1.02),(.5,-.42,-.84)],.05);t.rb('mint',(0,-.80,-1.22),(.54,.24,.36));t.cy('black',(0,-.96,-1.22),.13,.12,(90,0,0));t.cy('sky',(0,-1.03,-1.22),.07,.06,(90,0,0));return t
# back items: origin = back anchor, 1 unit = head radius, forward -y
def wing(t,c,tip,pts,s,n=4):
    pass
def feathers(t,c,c2):
    for s in(-1,1):
        for i,(L,a) in enumerate(((1.00,58),(.95,34),(.80,10),(.60,-14))):
            x=s*(.22+math.cos(math.radians(a))*L*.55);z=.12+math.sin(math.radians(a))*L*.60;t.s(c if i%2==0 else c2,(x,.30+.03*i,z),(L*.60,.10,.20),(0,-s*a if s>0 else a,0))
        t.s(c,(s*.30,.24,.16),(.26,.12,.24))
@item('wings_angel','Angel Wings','back',350,'dream')
def _():t=T();feathers(t,'white','cream');return t
def batw(t,c,c2):
    for s in(-1,1):
        t.po(c,(s*.12,.30,.10),[(s*x,z) for x,z in((0,.05),(.35,.62),(1.18,.92),(1.10,.40),(1.22,.06),(.86,.12),(.72,-.24),(.46,.02),(.22,-.26))],.09);t.tu(c2,[(s*.14,.24,.16),(s*.48,.22,.74),(s*1.28,.22,1.02)],.05);t.tu(c2,[(s*.46,.22,.70),(s*.82,.22,-.10)],.035)
@item('wings_bat','Bat Wings','back',300,'spooky')
def _():t=T();batw(t,'purple','plum');return t
@item('wings_dragon','Dragon Wings','back',380,'adventure')
def _():t=T();batw(t,'coral','red');return t
@item('wings_fly','Butterfly Wings','back',320,'forest')
def _():
    t=T()
    for s in(-1,1):t.s('sky',(s*.70,.3,.52),(.58,.07,.46),(0,-s*35,0));t.s('lilac',(s*.56,.28,-.14),(.42,.07,.32),(0,s*30,0));t.s('white',(s*.78,.2,.58),(.20,.05,.16),(0,-s*35,0));t.s('pink',(s*.60,.19,-.14),(.14,.05,.12))
    return t
@item('wings_bee','Bee Wings','back',240,'cutesy')
def _():
    t=T()
    for s in(-1,1):t.s('white',(s*.56,.3,.50),(.52,.07,.24),(0,-s*42,0));t.s('sky',(s*.52,.28,.12),(.38,.07,.17),(0,-s*8,0))
    return t
@item('backpack','School Backpack','back',110,'study')
def _():t=T();t.rb('blue',(0,.32,.10),(.86,.50,.98));t.rb('sky',(0,.60,-.08),(.62,.18,.44));t.s('gold',(0,.70,.06),.07);return t
@item('jetpack','Jetpack','back',400,'space')
def _():
    t=T()
    for s in(-1,1):t.la('grey',(s*.30,.34,.10),[(.20,-.50),(.25,-.3),(.25,.35),(.14,.58),(.02,.70)]);t.co('orange',(s*.30,.34,-.62),.17,.40,(180,0,0));t.cy('red',(s*.30,.34,.22),.262,.14)
    return t
@item('cape','Hero Cape','back',160,'adventure')
def _():t=T();t.po('red',(0,.32,-.15),[(-.42,.52),(.42,.52),(.78,-.70),(.40,-.60),(0,-.76),(-.40,-.60),(-.78,-.70)],.10);return t
@item('shellpack','Snail Shell','back',220,'forest')
def _():t=T();t.s('peach',(0,.40,.18),(.62,.46,.62));t.to('coral',(0,.80,.18),.34,.07,(90,0,0));t.to('coral',(0,.86,.18),.14,.06,(90,0,0));return t
# body outfits recolour torso bands and sleeves: (band A, band B, sleeves)
for id,name,price,theme,o in(
 ('sailor','Sailor Shirt',120,'adventure',('white','blue','white')),('hoodie','Pink Hoodie',130,'comfy',('pink','pink','pink')),
 ('space_suit','Space Suit',360,'space',('white','grey','white')),('bee_suit','Bee Suit',150,'cutesy',('yellow','black',None)),
 ('berry_suit','Strawberry Suit',150,'sweet',('red','rose','green')),('frog_suit','Frog Pyjamas',160,'animals',('green','green','green')),
 ('wizard_robe','Wizard Robe',210,'space',('blue','navy','blue')),('knit','Woolly Jumper',140,'comfy',('mint','white','mint')),
 ('skeleton','Skeleton Suit',150,'spooky',('black','white','black')),('race_suit','Racing Suit',260,'racing',('red','white','red')),
 ('tux','Evening Jacket',240,'fancy',('navy','navy','navy')),('overalls','Garden Dungarees',130,'forest',('blue','blue',None))):
    W.append(dict(id=id,name=name,slot='body',price=price,theme=theme,outfit=o,fn=None))
VIEWS=[('A',24,11),('S',56,9),('B',208,11)]
def proj(p,yaw,el,s,W0,H0,cz):
    a=math.radians(yaw);x=p[0]*math.cos(a)-p[1]*math.sin(a);y=p[0]*math.sin(a)+p[1]*math.cos(a);e=math.radians(el);return [round(W0/2+x*s,2),round(H0/2-((p[2]-cz)*math.cos(e)+y*math.sin(e))*s,2)]
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:];out=os.path.abspath(a[0]);big,small=float(a[1])*.41,float(a[2])*.41;os.makedirs(out,exist_ok=True);setup();meta=[]
    for w in W:
        m={k:v for k,v in w.items() if k!='fn'};m['views']={}
        if w['fn']:
            t=w['fn']();cz=.0 if w['slot']=='back' else .35
            anc={'head':(0,0,.88),'face':(0,-.80,-.06),'neck':(0,-.55,-.80),'back':(0,0,0)}[w['slot']]
            for sn,s in(('b',big),('s',small)):
                for vn,yaw,el in VIEWS:
                    W0=int(s*4.4/2)*2;H0=int(s*4.4/2)*2;fn=f"{w['id']}_{sn}{vn}";render(t,os.path.join(out,fn+'.png'),s,W0,H0,0,cz,el,yaw);m['views'][sn+vn]=proj(anc,yaw,el,s,W0,H0,cz)
        meta.append(m)
    json.dump(meta,open(os.path.join(out,'meta.json'),'w'));print('WEAR',len(meta))

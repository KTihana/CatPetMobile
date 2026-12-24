"""Room items, props, buildings, food, fish, icons. Origin = ground centre unless hung (then top centre)."""
import sys,os,math,json,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from toon import *
import toon
R=[]
def item(id,name,cat,ppu,el=14,yaw=0,**k):
    def d(f):R.append(dict(id=id,name=name,cat=cat,ppu=ppu,el=el,yaw=yaw,fn=f,**k));return f
    return d
def kit(t,x,y,z,r,c,ear=None,face=True,ek='cat',belly='white'):   # little plush animal
    t.s(c,(x,y,z+r*.75),(r*.80,r*.7,r*.80));t.s(belly,(x,y-r*.42,z+r*.66),(r*.48,r*.36,r*.5));h=z+r*2.0;t.s(c,(x,y,h),(r*1.08,r*.9,r*.92))
    for s in(-1,1):
        if ek=='cat':t.co(ear or c,(x+s*r*.66,y,h+r*.92),r*.36,r*.7,(0,s*18,0))
        elif ek=='bear':t.s(ear or c,(x+s*r*.76,y,h+r*.72),(r*.36,r*.24,r*.36))
        elif ek=='bun':t.s(ear or c,(x+s*r*.38,y,h+r*1.5),(r*.24,r*.18,r*.85),(0,s*10,0))
        elif ek=='frog':t.s(c,(x+s*r*.56,y-r*.1,h+r*.84),r*.36);t.s('white',(x+s*r*.56,y-r*.36,h+r*.90),r*.2);t.s('out',(x+s*r*.56,y-r*.52,h+r*.90),r*.11)
        t.s(c,(x+s*r*.72,y-r*.45,z+r*.95),r*.28);t.s(c,(x+s*r*.55,y-r*.62,z+r*.22),(r*.34,r*.42,r*.26))
        if face and ek!='frog':t.s('out',(x+s*r*.40,y-r*.84,h+r*.02),(r*.12,r*.08,r*.16))
    if face:t.s('pink' if ek!='bear' else 'choc',(x,y-r*.96,h-r*.22),(r*.12,r*.08,r*.09))
def pot(t,c,r=.18,h=.26,z=0,x=0):t.la(c,(x,0,z),[(r*.72,0),(r,h*.86),(r*1.14,h*.86),(r*1.14,h),(r*.9,h)]);t.cy('brown',(x,0,z+h*.98),r*.92,.02)
def leaf(t,c,p,L,w,a,tw=0,fl=.35):t.s(c,(p[0]+math.sin(math.radians(a))*L/2,p[1],p[2]+math.cos(math.radians(a))*L/2),(w,w*fl,L/2),(0,a,0))
B='room'
# --- rugs (flat, seen on the floor)
def rug(id,name,price,theme,f):R.append(dict(id=id,name=name,cat='rug',ppu=100,el=26,yaw=0,fn=f,price=price,theme=theme))
def _r(fn):
    def g():t=T();fn(t);return t
    return g
rug('rug_round','Cream Fluff Rug',60,'comfy',_r(lambda t:(t.cy('lilac',(0,0,.02),.86,.05),t.cy('cream',(0,0,.045),.74,.05))))
rug('rug_heart','Heart Rug',90,'cutesy',_r(lambda t:(t.po('rose',(0,0,.02),heart(.92),.05,(-90,0,0)),t.po('pink',(0,0,.055),heart(.70),.05,(-90,0,0)))))
rug('rug_moon','Moon Rug',120,'space',_r(lambda t:(t.cy('navy',(0,0,.02),.86,.05),t.po('glow',(-.12,.02,.055),crescent(.50),.05,(-90,0,0)),t.po('yellow',(.44,.14,.055),star(5,.18),.05,(-90,0,0)),t.po('yellow',(.36,-.36,.055),star(5,.12),.05,(-90,0,0)))))
rug('rug_leaf','Leaf Rug',90,'plants',_r(lambda t:(t.po('green',(0,0,.02),[(0,.8),(.5,.55),(.92,.05),(.6,-.4),(0,-.62),(-.6,-.4),(-.92,.05),(-.5,.55)],.05,(-90,0,0)),t.b('forest',(0,-.05,.055),(.06,1.2,.03)))))
rug('rug_web','Cobweb Rug',100,'spooky',_r(lambda t:(t.cy('plum',(0,0,.02),.86,.05),[t.to('lilac',(0,0,.05),q,.022) for q in(.3,.54,.76)],[t.b('lilac',(0,0,.05),(1.6,.04,.03),(0,0,a)) for a in(0,45,90,135)])))
rug('rug_paw','Paw Rug',110,'cutesy',_r(lambda t:(t.cy('mint',(0,0,.02),.86,.05),t.s('white',(0,-.18,.05),(.32,.26,.03)),[t.s('white',(x,y,.05),(.13,.16,.03)) for x,y in((-.40,.12),(-.15,.34),(.15,.34),(.40,.12))])))
rug('rug_snow','Snowflake Rug',100,'seasonal',_r(lambda t:(t.cy('blue',(0,0,.02),.86,.05),[t.b('white',(0,0,.055),(1.2,.08,.03),(0,0,a)) for a in(0,60,120)],t.cy('white',(0,0,.055),.18,.04))))
# --- posters / wall pictures
def poster(id,name,price,theme,bg,fn,fr='wood'):
    def g():
        t=T();t.b(fr,(0,.05,-.30),(.52,.06,.62));t.b(bg,(0,.0,-.30),(.44,.06,.54));fn(t);return t
    R.append(dict(id=id,name=name,cat='poster',ppu=100,el=0,yaw=0,fn=g,price=price,theme=theme,hang=1))
poster('post_cat','Cat Portrait',50,'cutesy','sky',lambda t:kit(t,0,-.08,-.52,.12,'orange'))
poster('post_moon','Moon Print',60,'space','night',lambda t:(t.po('glow',(-.02,-.05,-.28),crescent(.15),.04),t.po('yellow',(.13,-.05,-.18),star(5,.05),.04),t.po('yellow',(-.12,-.05,-.46),star(5,.04),.04)),'gold')
poster('post_abc','Alphabet Chart',45,'study','cream',lambda t:[t.b(c,(x,-.05,z),(.08,.03,.08)) for x,z,c in((-.13,-.14,'red'),(0,-.14,'blue'),(.13,-.14,'green'),(-.13,-.28,'gold'),(0,-.28,'purple'),(.13,-.28,'teal'),(-.13,-.42,'blue'),(0,-.42,'rose'),(.13,-.42,'orange'))])
poster('post_art','Abstract Canvas',80,'art','white',lambda t:(t.s('rose',(-.08,-.05,-.20),(.11,.03,.11)),t.b('sky',(.07,-.05,-.34),(.18,.03,.2),(0,30,0)),t.s('yellow',(.10,-.08,-.16),(.06,.03,.06)),t.tu('plum',[(-.17,-.08,-.48),(-.05,-.08,-.38),(.05,-.08,-.48),(.17,-.08,-.40)],.014)))
poster('post_ghost','Ghost Print',55,'spooky','purple',lambda t:(t.la('white',(0,-.08,-.46),[(.13,0),(.13,.18),(.09,.28),(.01,.32)]),t.s('out',(-.045,-.21,-.24),(.02,.02,.03)),t.s('out',(.045,-.21,-.24),(.02,.02,.03))),'black')
poster('post_robot','Robot Blueprint',70,'nerdy','blue',lambda t:(t.b('white',(0,-.05,-.20),(.18,.03,.14)),t.b('white',(0,-.05,-.38),(.24,.03,.18)),t.s('sky',(-.045,-.08,-.20),.025),t.s('sky',(.045,-.08,-.20),.025),t.b('gold',(0,-.05,-.10),(.02,.03,.08))))
poster('post_flower','Pressed Flowers',50,'plants','cream',lambda t:[(t.tu('green',[(x,-.05,-.52),(x*1.1,-.05,z)],.012),t.s(c,(x*1.1,-.08,z),.05)) for x,z,c in((-.12,-.26,'pink'),(0,-.16,'lilac'),(.12,-.28,'yellow'))],'white')
# --- wall shelves
def shelf(id,name,price,theme,fn,c='wood'):
    def g():
        t=T();t.b(c,(0,.0,-.40),(.80,.22,.05));[t.b(c,(s*.30,.04,-.47),(.05,.14,.10)) for s in(-1,1)];fn(t);return t
    R.append(dict(id=id,name=name,cat='shelf',ppu=100,el=10,yaw=0,fn=g,price=price,theme=theme,hang=1))
def books(t,x,z,cols,h=.22,y=0):
    for i,c in enumerate(cols):t.b(c,(x+i*.058,y,z+h/2+(.02 if i%2 else 0)),(.05,.16,h+(.04 if i%2 else 0)))
shelf('shelf_books','Book Shelf',90,'study',lambda t:(books(t,-.34,-.375,['red','blue','gold','mint','plum']),pot(t,'pink',.07,.10,-.375,.20),[leaf(t,'green',(.20,0,-.28),.16,.035,a) for a in(-40,0,40)]))
shelf('shelf_crystal','Crystal Shelf',130,'dream',lambda t:[(t.co(c,(x,0,-.375+h/2),.06,h,(0,a,0))) for x,c,h,a in((-.28,'lilac',.26,-6),(-.18,'pink',.18,10),(.0,'sky',.30,0),(.12,'mint',.18,14),(.28,'purple',.24,-4))],'dkwood')
shelf('shelf_paint','Paint Shelf',90,'art',lambda t:[(t.cy(c,(x,0,-.31),.055,.13),t.cy('white',(x,0,-.235),.058,.025)) for x,c in((-.30,'red'),(-.17,'yellow'),(-.04,'green'),(.09,'sky'))]+[t.tu(c,[(.26,0,-.36),(.26+d,0,-.10)],.014) for c,d in(('wood',-.05),('gold',.0),('brown',.06))]+[t.cy('white',(.26,0,-.32),.06,.12)])
shelf('shelf_potion','Potion Shelf',110,'spooky',lambda t:[(t.s(c,(x,0,-.30),.075),t.cy('white',(x,0,-.21),.028,.07),t.cy('brown',(x,0,-.165),.032,.03)) for x,c in((-.27,'lime'),(-.09,'purple'),(.09,'rose'))]+[t.s('white',(.28,0,-.30),(.075,.07,.07)),t.s('out',(.255,-.07,-.30),.018),t.s('out',(.305,-.07,-.30),.018)],'dkwood')
shelf('shelf_games','Retro Games',140,'nerdy',lambda t:(t.rb('grey',(-.20,0,-.29),(.26,.16,.18)),t.b('mint',(-.20,-.085,-.27),(.16,.02,.10)),t.rb('red',(.08,0,-.32),(.16,.10,.12)),t.s('yellow',(.10,-.06,-.31),.02),books(t,.22,-.375,['blue','lime','coral'],.18)))
shelf('shelf_shell','Sea Shelf',90,'seasonal',lambda t:(t.s('peach',(-.24,0,-.30),(.11,.08,.08)),t.po('coral',(0,-.02,-.27),star(5,.12),.05),t.la('white',(.24,0,-.375),[(.05,0),(.09,.10),(.03,.20)])))
# --- beds
def bed(id,name,price,theme,fn):R.append(dict(id=id,name=name,cat='bed',ppu=100,el=22,yaw=0,fn=_r(fn),price=price,theme=theme))
bed('bed_basket','Wicker Basket',0,'comfy',lambda t:(t.to('tan',(0,0,.12),.40,.12),t.to('wood',(0,0,.22),.42,.07),t.s('cream',(0,0,.14),(.36,.36,.08))))
bed('bed_donut','Donut Bed',120,'comfy',lambda t:(t.to('pink',(0,0,.14),.40,.16),t.s('white',(0,0,.10),(.30,.30,.08)),[t.s(c,(math.cos(a)*.40,math.sin(a)*.40,.30),(.035,.02,.015),(0,0,a*57)) for a,c in zip(np.linspace(0,6.28,12),['mint','yellow','sky','white']*3)]))
bed('bed_tent','Star Tent',260,'space',lambda t:(t.po('navy',(-.02,.25,0),[(-.52,0),(.52,0),(.0,.98)],.04),t.po('blue',(-.25,-.02,0),[(-.27,0),(.08,0),(.25,.94)],.05,(0,0,10)),t.po('blue',(.25,-.02,0),[(.27,0),(-.08,0),(-.25,.94)],.05,(0,0,-10)),t.po('yellow',(0,-.06,1.02),star(5,.11),.05),t.s('cream',(0,.02,.05),(.42,.25,.08)),[t.po('yellow',(x,-.09,z),star(5,.05),.03) for x,z in((-.28,.22),(.30,.30),(-.17,.55),(.16,.62))]))
bed('bed_canopy','Princess Bed',420,'cutesy',lambda t:(t.rb('white',(0,.05,.20),(.98,.56,.26)),t.rb('pink',(0,-.02,.34),(.92,.52,.14)),t.s('white',(-.28,.05,.44),(.17,.13,.08)),t.b('white',(0,.32,.52),(1.0,.05,.62)),t.po('rose',(0,.26,.60),heart(.13),.05),[t.cy('white',(s*.48,.28,.62),.03,1.0) for s in(-1,1)],t.b('pink',(0,.22,1.14),(1.08,.18,.12)),[t.po('pink',(s*.44,.14,.62),[(-.09,.48),(.09,.48),(.02*-s,0),(.13*s,-.40),(-.09,-.40)],.04) for s in(-1,1)]))
bed('bed_coffin','Vampurr Coffin',280,'spooky',lambda t:(t.po('black',(0,.12,.0),[(-.28,0),(.28,0),(.42,.66),(.24,.98),(-.24,.98),(-.42,.66)],.18),t.po('red',(0,.01,.06),[(-.22,0),(.22,0),(.34,.58),(.19,.86),(-.19,.86),(-.34,.58)],.06),t.s('rose',(0,-.05,.10),(.28,.12,.09))))
bed('bed_leaf','Forest Nest',200,'plants',lambda t:([t.s('forest' if i%2 else 'green',(math.cos(a)*.40,math.sin(a)*.34,.12),(.20,.12,.10),(0,0,a*57)) for i,a in enumerate(np.linspace(0,6.28,13)[:-1])],t.s('lime',(0,0,.10),(.36,.30,.08)),t.s('red',(.44,-.1,.30),(.12,.12,.08)),t.cy('white',(.44,-.1,.20),.04,.16)))
bed('bed_sleigh','Winter Sleigh Bed',300,'seasonal',lambda t:(t.rb('red',(0,0,.28),(.86,.46,.26)),t.s('white',(0,0,.42),(.40,.20,.07)),[t.tu('gold',[(-.48,y,.06),(.36,y,.06),(.54,y,.16),(.50,y,.34)],.03) for y in(-.2,.2)],t.tu('red',[(-.42,.0,.34),(-.52,0,.58),(-.42,0,.68)],.06)))
# --- furniture (stands at the back right; top height ~.62 so a trinket fits)
def furn(id,name,price,theme,fn,top=.62,yaw=-10):R.append(dict(id=id,name=name,cat='furn',ppu=100,el=16,yaw=yaw,fn=_r(fn),price=price,theme=theme,top=top))
def drawers(t,c,k,n=3,w=.70,h=.60):
    t.b(c,(0,0,h/2+.04),(w,.36,h));t.b(c,(0,-.01,h+.05),(w+.06,.42,.05))
    for i in range(n):z=.04+h*(i+.5)/n;t.b(k,(0,-.19,z),(w-.10,.04,h/n-.05));[t.s('gold',(s*.14,-.23,z),.028) for s in(-1,1)]
furn('dresser','Cream Dresser',140,'comfy',lambda t:drawers(t,'cream','white'))
furn('dresser_pink','Rose Dresser',180,'cutesy',lambda t:(drawers(t,'pink','white'),[t.po('rose',(0,-.22,.04+.6*(i+.5)/3),heart(.05),.03) for i in range(3)]))
furn('desk_study','Study Desk',220,'study',lambda t:(t.b('wood',(0,0,.60),(.92,.42,.06)),t.b('wood',(-.32,0,.30),(.22,.36,.56)),[t.b('cream',(-.32,-.19,z),(.17,.03,.14)) for z in(.16,.32,.48)],t.b('wood',(.40,0,.30),(.06,.36,.56))))
furn('bookcase','Big Bookcase',260,'nerdy',lambda t:(t.b('dkwood',(0,.06,.62),(.74,.26,1.22)),[t.b('choc',(0,-.07,z),(.64,.04,.32)) for z in(.24,.62,1.0)],books(t,-.27,.09,['red','gold','blue','mint','purple','coral','teal','cream','green'],.24,-.09),books(t,-.27,.47,['sky','plum','orange','lime','rose'],.22,-.09),t.s('blue',(.18,-.10,.58),.09),books(t,-.05,.85,['yellow','red','navy','green','pink'],.22,-.09),t.cy('gold',(-.20,-.10,.93),.05,.14)),1.23)
furn('telescope','Telescope',300,'space',lambda t:([t.tu('wood',[(0,0,.56),(x,y,0)],.028) for x,y in((-.26,-.12),(.26,-.12),(0,.25))],t.cy('navy',(.04,0,.72),.09,.62,(0,62,0)),t.cy('gold',(.31,0,.86),.115,.08,(0,62,0)),t.cy('gold',(-.25,0,.565),.06,.10,(0,62,0)),t.s('gold',(0,0,.60),.06)),0)
furn('easel','Artist Easel',170,'art',lambda t:([t.tu('wood',[(x*.25,.05,1.1),(x,-.02,0)],.025) for x in(-.30,.30)],t.tu('wood',[(0,.08,1.05),(0,.35,0)],.025),t.b('white',(0,-.05,.66),(.58,.04,.50)),t.s('sky',(-.10,-.08,.74),(.14,.02,.08)),t.s('green',(.06,-.08,.52),(.22,.02,.09)),t.s('yellow',(.17,-.08,.80),(.05,.02,.05)),t.b('wood',(0,-.07,.38),(.62,.10,.04))),0)
furn('cauldron','Bubbling Cauldron',190,'spooky',lambda t:(t.s('black',(0,0,.32),(.36,.34,.32)),t.to('black',(0,0,.54),.29,.05),t.s('lime',(0,0,.54),(.27,.25,.05)),[t.s('lime',(x,y,z),r) for x,y,z,r in((-.1,-.05,.62,.06),(.10,0,.66,.08),(.02,.05,.60,.05))],[t.cy('black',(x,-.15,.04),.04,.10) for x in(-.2,.2)]),0)
furn('cattree','Cat Tree',240,'comfy',lambda t:(t.cy('lilac',(0,0,.04),.36,.07),t.cy('cream',(-.10,0,.36),.06,.60),t.cy('lilac',(-.06,0,.66),.26,.08),t.cy('cream',(.10,0,.90),.05,.44),t.cy('pink',(.08,0,1.12),.22,.08),t.tu('white',[(.26,-.05,1.10),(.28,-.08,.86)],.008),t.s('rose',(.28,-.08,.82),.05)),1.16)
furn('fireplace','Cosy Fireplace',380,'seasonal',lambda t:(t.b('white',(0,.05,.36),(.86,.28,.70)),t.b('grey',(0,-.08,.28),(.54,.06,.46)),t.b('black',(0,-.10,.26),(.46,.06,.42)),t.co('orange',(-.06,-.16,.22),.12,.30),t.co('yellow',(.06,-.18,.18),.08,.22),t.cy('brown',(0,-.18,.07),.05,.36,(0,90,0)),t.b('white',(0,.0,.74),(1.0,.36,.07)),[(t.b('red' if s<0 else 'green',(s*.27,-.17,.60),(.10,.05,.16)),t.b('white',(s*.27,-.17,.69),(.12,.06,.04))) for s in(-1,1)]),.78)
furn('gamer_pc','Pixel Gaming Desk',320,'nerdy',lambda t:(t.b('black',(0,0,.52),(.94,.42,.06)),[t.b('black',(s*.42,0,.25),(.06,.36,.50)) for s in(-1,1)],t.b('steel',(-.04,.02,.80),(.50,.05,.34)),t.b('sky',(-.04,-.02,.80),(.43,.03,.27)),t.s('green',(-.12,-.05,.74),(.09,.01,.05)),t.s('yellow',(.06,-.05,.86),.035),t.b('steel',(-.04,.02,.58),(.10,.08,.12)),t.b('grey',(-.05,-.13,.56),(.34,.10,.03)),t.b('purple',(.36,.0,.70),(.16,.30,.32)),t.cy('pink',(.36,-.16,.72),.05,.02,(90,0,0))),0)
# --- plants
def plant(id,name,price,fn,theme='plants',hang=0):R.append(dict(id=id,name=name,cat='hang' if hang else 'plant',ppu=100,el=14,yaw=0,fn=_r(fn),price=price,theme=theme,hang=hang))
plant('pl_monstera','Monstera',90,lambda t:(pot(t,'cream',.18,.26),[(t.tu('green',[(0,0,.24),(math.sin(math.radians(a))*L*.6,-.02,.24+math.cos(math.radians(a))*L*.6)],.014),t.po('forest' if i%2 else 'green',(math.sin(math.radians(a))*L*.6,-.04-.03*i,.24+math.cos(math.radians(a))*L*.6),[(-.02,0),(-.15,-.02),(-.12,.06),(-.19,.08),(-.13,.15),(-.15,.21),(0,.31),(.15,.21),(.13,.15),(.19,.08),(.12,.06),(.15,-.02),(.02,0)],.02,(0,a,0))) for i,(a,L) in enumerate(((-58,.40),(-25,.62),(8,.74),(36,.58),(66,.40)))]))
plant('pl_cactus','Round Cactus',35,lambda t:(pot(t,'coral',.15,.20),t.s('green',(0,0,.34),(.16,.16,.18)),t.s('green',(.17,0,.38),(.06,.06,.09)),t.s('pink',(0,-.03,.53),.05),[t.s('white',(x,-.155,z),.012) for x,z in((-.06,.36),(.05,.30),(.0,.42),(-.02,.27),(.08,.40))]))
plant('pl_snake','Snake Plant',50,lambda t:(pot(t,'lilac',.16,.24),[leaf(t,'forest' if i%2 else 'green',(x,-.02*i,.2),L,.045,a) for i,(x,L,a) in enumerate(((-.08,.52,-12),(-.03,.70,-4),(.04,.60,6),(.09,.44,15),(0,.40,-20)))]))
plant('pl_fern','Boston Fern',60,lambda t:(pot(t,'wood',.16,.22),[[leaf(t,'lime' if (i+k)%2 else 'green',(math.sin(math.radians(a))*.09*k,-.01*k,.24+math.cos(math.radians(a))*.09*k-.012*k*k),.15,.03,a+s*52) for k in range(1,5) for s in(-1,1)] for i,a in enumerate((-78,-48,-16,16,48,78))]))
plant('pl_bonsai','Little Bonsai',140,lambda t:(t.b('blue',(0,0,.08),(.42,.24,.14)),t.tu('brown',[(0,0,.14),(-.08,0,.30),(.06,0,.42),(.0,0,.56)],[.05,.025]),t.tu('brown',[(.04,0,.40),(.18,0,.46)],.022),t.s('green',(-.04,0,.64),(.22,.16,.11)),t.s('forest',(.22,-.02,.52),(.15,.12,.08)),t.s('green',(-.20,-.03,.44),(.13,.10,.07))))
plant('pl_sunflower','Sunflower',55,lambda t:(pot(t,'sky',.15,.22),t.tu('green',[(0,0,.2),(.02,0,.6),(0,0,.84)],.02),leaf(t,'green',(0,0,.42),.20,.05,62),leaf(t,'green',(0,0,.36),.20,.05,-62),[t.s('yellow',(math.cos(a)*.14,-.05,.88+math.sin(a)*.14),(.08,.03,.045),(0,-math.degrees(a),0)) for a in np.linspace(0,6.28,12)[:-1]],t.s('brown',(0,-.07,.88),(.10,.04,.10))))
plant('pl_lavender','Lavender',45,lambda t:(pot(t,'white',.15,.20),[(t.tu('green',[(x*.3,0,.18),(x,0,h)],.010),[t.s('purple' if k%2 else 'lilac',(x+(.012 if k%2 else -.012),0,h+k*.04),(.035,.03,.032)) for k in range(5)]) for x,h in((-.16,.36),(-.08,.46),(.0,.52),(.09,.45),(.17,.35))]))
plant('pl_bamboo','Lucky Bamboo',50,lambda t:(t.la('mint',(0,0,0),[(.12,0),(.15,.10),(.12,.20)]),[(t.cy('lime',(x,0,.18+h/2),.032,h),t.to('green',(x,0,.18+h*.5),.034,.008),leaf(t,'green',(x,0,.16+h),.18,.035,40),leaf(t,'green',(x,0,.16+h),.16,.035,-35)) for x,h in((-.07,.44),(.0,.58),(.07,.34))]))
plant('pl_venus','Snappy Flytrap',95,lambda t:(pot(t,'purple',.15,.20),[(t.tu('lime',[(0,0,.2),(x*.6,0,z*.7),(x,0,z)],.014),t.s('lime',(x,-.02,z+.055),(.11,.08,.05),(0,-14,0)),t.s('rose',(x,-.05,z+.02),(.09,.07,.03)),t.s('lime',(x,-.02,z-.015),(.11,.08,.045),(0,14,0))) for x,z in((-.16,.44),(.15,.36),(.02,.60))]),'spooky')
plant('pl_tulip','Tulip Pot',45,lambda t:(pot(t,'yellow',.15,.22),[(t.tu('green',[(x*.4,0,.2),(x,0,z)],.013),t.la(c,(x,0,z),[(.02,0),(.065,.06),(.05,.14),(.02,.16)])) for x,z,c in((-.13,.44,'rose'),(.0,.56,'pink'),(.13,.46,'red'))],leaf(t,'green',(0,-.05,.2),.28,.04,-35),leaf(t,'green',(0,-.05,.2),.28,.04,35)))
plant('pl_moon','Moon Orchid',170,lambda t:(pot(t,'navy',.14,.20),t.tu('forest',[(0,0,.2),(-.04,0,.55),(.12,0,.80),(.28,0,.76)],.014),[[t.s('white' if k else 'glow',(x+math.cos(a)*.05,-.03,z+math.sin(a)*.05),(.045,.02,.045)) for k,a in enumerate(np.linspace(0,6.28,6)[:-1])]+[t.s('purple',(x,-.05,z),.022)] for x,z in((.0,.68),(.12,.80),(.26,.76))],leaf(t,'green',(0,-.04,.2),.26,.06,70),leaf(t,'green',(0,-.04,.2),.26,.06,-70)),'space')
plant('pl_xmas','Tiny Pine',110,lambda t:(pot(t,'red',.14,.18),[t.co('forest',(0,0,z),r,.30) for z,r in((.34,.28),(.52,.22),(.68,.16))],t.po('yellow',(0,-.02,.88),star(5,.08),.04),[t.s(c,(x,-.17+.1*(z-.3),z),.03) for x,z,c in((-.12,.30,'red'),(.10,.34,'sky'),(-.04,.48,'gold'),(.09,.56,'pink'),(-.03,.66,'red'))]),'seasonal')
def hangpot(t,c,z=-.52):t.la(c,(0,0,z),[(.06,0),(.15,.08),(.17,.18),(.14,.18)]);[t.tu('cream',[(0,0,0),(x,y,z+.17)],.008) for x,y in((-.15,0),(.15,0),(0,-.15))]
plant('pl_ivy','Trailing Ivy',70,lambda t:(hangpot(t,'white'),[[leaf(t,'green' if (i+k)%2 else 'forest',(x+.05*math.sin(k*1.6+i),-.10,-.34-.085*k),.10,.045,110 if k%2 else -110) for k in range(n)] for i,(x,n) in enumerate(((-.16,5),(-.08,7),(.02,4),(.10,8),(.18,5)))]),hang=1)
plant('pl_pearls','String of Pearls',80,lambda t:(hangpot(t,'pink'),[[t.s('lime',(x+.012*math.sin(k*2.),-.10,-.36-.052*k),.026) for k in range(n)] for x,n in((-.15,6),(-.09,10),(-.03,8),(.04,11),(.10,7),(.16,9))]),hang=1)
plant('pl_star','Star Vine',120,lambda t:(hangpot(t,'navy'),[[t.tu('forest',[(x,-.08,-.34),(x*1.2,-.1,-.34-.09*n)],.010)]+[t.po('yellow',(x*(1+.2*k/n),-.13,-.40-.09*k),star(5,.045),.02) for k in range(n)] for x,n in((-.15,3),(-.05,5),(.06,4),(.16,6))]),'space',1)
# --- plushies and trinkets
def toy(id,name,price,theme,fn):R.append(dict(id=id,name=name,cat='trinket',ppu=100,el=12,yaw=0,fn=_r(fn),price=price,theme=theme))
toy('plush_bear','Teddy Bear',60,'cutesy',lambda t:(kit(t,0,0,0,.15,'tan','tan',ek='bear',belly='cream'),t.s('rose',(-.05,-.14,.20),(.05,.03,.035)),t.s('rose',(.05,-.14,.20),(.05,.03,.035))))
toy('plush_bun','Bunny Plush',60,'cutesy',lambda t:kit(t,0,0,0,.14,'pink',ek='bun'))
toy('plush_frog','Froggy Plush',60,'comfy',lambda t:kit(t,0,0,0,.15,'green',ek='frog',belly='lime'))
toy('plush_bat','Bat Plush',70,'spooky',lambda t:(kit(t,0,0,.02,.14,'purple',ek='cat',belly='lilac'),[t.po('plum',(s*.10,.03,.14),[(0,.05),(s*.18,.16),(s*.26,.02),(s*.17,.02),(s*.10,-.08)],.03) for s in(-1,1)]))
toy('plush_alien','Alien Plush',80,'space',lambda t:(kit(t,0,0,0,.14,'mint',face=False,ek='none',belly='teal'),[t.s('out',(s*.065,-.12,.29),(.045,.02,.06),(0,s*22,0)) for s in(-1,1)],[(t.tu('mint',[(s*.05,0,.38),(s*.10,0,.50)],.012),t.s('yellow',(s*.10,0,.52),.03)) for s in(-1,1)]))
toy('globe','Globe',90,'study',lambda t:(t.cy('wood',(0,0,.02),.12,.04),t.cy('gold',(0,0,.08),.02,.10),t.s('blue',(0,0,.27),.16),t.s('green',(-.05,-.12,.31),(.07,.05,.06)),t.s('green',(.07,-.13,.22),(.05,.04,.06)),t.to('gold',(0,0,.27),.18,.012,(90,0,20))))
toy('lavalamp','Lava Lamp',110,'nerdy',lambda t:(t.la('steel',(0,0,0),[(.11,0),(.07,.10)]),t.la('purple',(0,0,.10),[(.075,0),(.10,.12),(.05,.32)]),t.s('rose',(0,-.07,.20),(.045,.03,.05)),t.s('rose',(.015,-.05,.32),.03),t.la('steel',(0,0,.42),[(.05,0),(.03,.06)])))
toy('moonlamp','Moon Lamp',130,'space',lambda t:(t.cy('wood',(0,0,.03),.13,.05),t.s('glow',(0,0,.22),.17),t.s('yellow',(-.06,-.145,.26),(.04,.02,.035)),t.s('yellow',(.06,-.15,.18),(.03,.02,.025))))
toy('jack','Jack-o-Lantern',70,'seasonal',lambda t:([t.s('orange',(math.cos(a)*.08,math.sin(a)*.08,.14),(.12,.12,.14)) for a in np.linspace(0,6.28,9)[:-1]],t.tu('green',[(0,0,.26),(.03,0,.34)],.025),[t.po('glow',(s*.075,-.20,.17),[(-.04,0),(.04,0),(0,.06)],.02) for s in(-1,1)],t.po('glow',(0,-.20,.09),[(-.09,.03),(-.05,.0),(0,.02),(.05,0),(.09,.03),(.05,-.04),(-.05,-.04)],.02)))
toy('snowglobe','Snow Globe',120,'seasonal',lambda t:(t.la('red',(0,0,0),[(.15,0),(.12,.08)]),t.s('sky',(0,0,.22),.16),t.co('forest',(0,-.10,.21),.07,.16),t.s('white',(0,-.06,.13),(.12,.10,.04)),[t.s('white',(x,-.15,z),.012) for x,z in((-.07,.28),(.06,.31),(.09,.20),(-.10,.19))]))
toy('trophy','Champion Cup',150,'racing',lambda t:(t.b('dkwood',(0,0,.04),(.18,.14,.08)),t.cy('gold',(0,0,.12),.03,.10),t.la('gold',(0,0,.16),[(.04,0),(.11,.10),(.12,.20)]),[t.to('gold',(s*.13,0,.27),.055,.014,(90,0,0)) for s in(-1,1)],t.po('yellow',(0,-.11,.27),star(5,.05),.03)))
toy('typewriter','Typewriter',140,'art',lambda t:(t.rb('teal',(0,0,.09),(.40,.30,.16)),t.b('white',(0,.05,.27),(.24,.02,.22)),t.cy('black',(0,.05,.18),.035,.42,(0,90,0)),[t.s('cream',(-.12+.06*i,-.14-.0*j,.10+.035*j),.018) for i in range(5) for j in range(2)]))
toy('succulent','Desk Succulent',30,'plants',lambda t:(pot(t,'white',.09,.11),[leaf(t,'mint' if i%2 else 'teal',(0,-.02*(i%2),.11),.13,.035,a) for i,a in enumerate((-70,-40,-12,12,40,70))]))

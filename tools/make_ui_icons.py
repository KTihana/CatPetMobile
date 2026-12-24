"""Flat drawn icons that have no 3D model: microphone, phone, arrows and so on, plus the star words."""
import os,re,sys,json
from PIL import Image, ImageDraw, ImageFilter
S=768; INK=(46,26,60,255); W=30
def new(): return Image.new('L',(S,S),0)
def finish(name,layers):
    """layers: [(mask,colour)] painted in order over one shared ink contour."""
    all_=new()
    for m,_ in layers: all_.paste(255,(0,0),m)
    fat=all_.filter(ImageFilter.GaussianBlur(W/2)).point(lambda v:255 if v>14 else 0)
    im=Image.new('RGBA',(S,S),(46,26,60,0)); im.paste(INK,(0,0),fat)
    for m,c in layers: im.paste(tuple(int(c[i:i+2],16) for i in (0,2,4))+(255,),(0,0),m)
    im.resize((192,192),Image.LANCZOS).save('assets/icons/%s.png'%name)
def sh(f):
    m=new(); f(ImageDraw.Draw(m)); return m
os.makedirs('assets/icons',exist_ok=True)
finish('ic_mic',[(sh(lambda d:(d.arc((210,200,558,560),0,180,255,46),d.rectangle((362,550,406,650),255),d.rounded_rectangle((264,632,504,680),24,255))),'aca6c4'),(sh(lambda d:d.rounded_rectangle((280,90,488,480),104,255)),'f7a3c4'),(sh(lambda d:d.rounded_rectangle((318,140,356,330),19,255)),'ffe1ec')])
finish('ic_shake',[(sh(lambda d:d.rounded_rectangle((254,110,514,658),44,255)),'8cccf8'),(sh(lambda d:d.rounded_rectangle((290,170,478,570),14,255)),'fff7fa'),(sh(lambda d:(d.arc((60,240,260,528),110,250,255,40),d.arc((508,240,708,528),-70,70,255,40))),'f58f3c')])
finish('ic_tilt',[(sh(lambda d:d.polygon([(250,120),(560,190),(500,640),(190,570)],255)),'8cccf8'),(sh(lambda d:d.polygon([(286,190),(516,242),(470,560),(240,508)],255)),'fff7fa'),(sh(lambda d:(d.polygon([(40,360),(170,270),(170,450)],255),d.polygon([(728,400),(600,310),(600,490)],255))),'f58f3c')])
finish('ic_pause',[(sh(lambda d:(d.rounded_rectangle((210,170,340,600),36,255),d.rounded_rectangle((428,170,558,600),36,255))),'fff7fa')])
finish('ic_go',[(sh(lambda d:d.polygon([(230,130),(620,384),(230,638)],255)),'8cdebe')])
finish('ic_close',[(sh(lambda d:(d.line((200,200,568,568),255,110),d.line((568,200,200,568),255,110))),'dd3f4c')])
finish('ic_ok',[(sh(lambda d:d.line((150,400,320,570,620,210),255,110,'curve')),'5fce9c')])
finish('ic_turn',[(sh(lambda d:(d.arc((150,150,618,618),-40,230,255,84),d.polygon([(520,60),(690,250),(440,300)],255))),'ffce54')])
finish('ic_more',[(sh(lambda d:[d.ellipse((x,314,x+140,454),255) for x in (110,314,518)]),'cdb0f6')])
finish('ic_mail',[(sh(lambda d:d.rounded_rectangle((90,190,678,590),40,255)),'fff4dc'),(sh(lambda d:d.line((110,215,384,420,658,215),255,30,'curve')),'d85486'),(sh(lambda d:d.ellipse((330,370,438,478),255)),'dd3f4c')])
finish('ic_left',[(sh(lambda d:d.polygon([(520,130),(170,384),(520,638)],255)),'fff7fa')])
finish('ic_right',[(sh(lambda d:d.polygon([(248,130),(598,384),(248,638)],255)),'fff7fa')])
finish('ic_blow',[(sh(lambda d:(d.line((100,300,500,300),255,56),d.arc((420,130,590,328),-90,90,255,56),d.line((100,430,600,430),255,56),d.arc((520,402,690,600),-90,90,255,56),d.line((180,560,400,560),255,56))),'8cccf8')])
finish('ic_photo',[(sh(lambda d:(d.rounded_rectangle((90,220,678,610),60,255),d.rounded_rectangle((280,150,488,260),36,255))),'cdb0f6'),(sh(lambda d:d.ellipse((264,290,504,530),255)),'fff7fa'),(sh(lambda d:d.ellipse((310,336,458,484),255)),'3f7be0'),(sh(lambda d:d.ellipse((340,360,390,410),255)),'fff7fa'),(sh(lambda d:d.ellipse((580,270,628,318),255)),'ffce54')])
# rare cats' words, from the original pixel letters
src=open('../CatPet/tools/tiles.py',encoding='utf8').read(); G=eval(src[src.index('GLAG={')+5:src.index('}',src.index('GLAG={'))+1])
words=[]
for ln in open('../CatPet/art/data/glagolitic.txt',encoding='utf8'):
    if ln.startswith('#') or '|' not in ln: continue
    g,h,e=[x.strip() for x in ln.split('|')]; L=[G[c] for c in g.split()]
    w=sum(len(r[0])+1 for r in L)-1; im=Image.new('RGBA',(w*16,112),(255,255,255,0)); d=ImageDraw.Draw(im); x=0
    for r in L:
        for j,row in enumerate(r):
            for i,c in enumerate(row):
                if c=='#': d.rectangle(((x+i)*16,j*16,(x+i)*16+15,j*16+15),INK)
        x+=len(r[0])+1
    im.save('assets/icons/word_%d.png'%len(words)); words.append([h,e])
json.dump(words,open('assets/words.json','w',encoding='utf8'),ensure_ascii=False); print(len(words),'words')
finish('bubble',[(sh(lambda d:(d.ellipse((70,60,698,600),255),d.polygon([(250,540),(200,720),(400,580)],255))),'fff7fa')])

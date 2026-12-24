import sys
from PIL import Image
f=sys.argv[2:]; h=int(sys.argv[1]); I=[Image.open('evidence/_%s.png'%n).convert('RGB') for n in f]; I=[i.resize((i.width*h//i.height,h)) for i in I]
o=Image.new('RGB',(sum(i.width+6 for i in I),h)); x=0
for i in I: o.paste(i,(x,0)); x+=i.width+6
o.save('evidence/_m.png')

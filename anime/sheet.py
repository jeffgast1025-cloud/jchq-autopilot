"""Numbered contact sheets of scene thumbs. usage: sheet.py <index.json> <thumbdir> <outprefix> [from] [to]"""
import sys,json
from PIL import Image,ImageDraw,ImageFont
d=json.load(open(sys.argv[1]));td=sys.argv[2];pre=sys.argv[3]
a=int(sys.argv[4]) if len(sys.argv)>4 else 0;b=int(sys.argv[5]) if len(sys.argv)>5 else len(d['scenes'])
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
ids=list(range(a,b));per=48;cols=8
for p in range(0,len(ids),per):
    ch=ids[p:p+per];rows=(len(ch)+cols-1)//cols
    im=Image.new('RGB',(cols*256,rows*144),'black');dr=ImageDraw.Draw(im)
    for k,i in enumerate(ch):
        try:t=Image.open(f'{td}/{i:04d}.jpg')
        except:continue
        x,y=(k%cols)*256,(k//cols)*144;im.paste(t,(x,y));sc=d['scenes'][i]
        lab=f"{i} {sc['s']:.0f}s {sc['e']-sc['s']:.1f}";dr.rectangle([x,y,x+150,y+22],fill='black');dr.text((x+3,y+1),lab,fill='yellow',font=f)
    im.save(f'{pre}_{p//per:02d}.jpg',quality=80)
print('ok')

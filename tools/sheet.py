import json,sys
from PIL import Image,ImageDraw
d,start,n,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
r=json.load(open(d))[start:start+n]
cols=8;cw,ch=150,190
rows=(len(r)+cols-1)//cols
sh=Image.new('RGB',(cols*cw,rows*ch),'white');dr=ImageDraw.Draw(sh)
for i,x in enumerate(r):
    im=Image.open(f"ex/{x['dir']}/{x['file']}");im.thumbnail((cw-8,ch-44))
    X,Y=(i%cols)*cw,(i//cols)*ch
    sh.paste(im,(X+5,Y+3));dr.text((X+5,Y+ch-34),' | '.join(x['lines'])[:24],fill='black');dr.text((X+5,Y+ch-20),f"{x['file'][1:-4]}",fill='gray')
sh.save(out)

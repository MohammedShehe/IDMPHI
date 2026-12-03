import re,sys,json,subprocess,os
from PIL import Image
import numpy as np

DPI=170
S=DPI/72.0

def blocks(pdf,page):
    html=subprocess.run(['pdftotext','-bbox-layout','-f',str(page),'-l',str(page),pdf,'-'],capture_output=True,text=True).stdout
    out=[]
    for b in re.finditer(r'<block xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</block>',html,re.S):
        x0,y0,x1,y1=[float(v) for v in b.groups()[:4]]
        lines=[]
        for l in re.finditer(r'<line xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</line>',b.group(5),re.S):
            ws=re.findall(r'>([^<]*)</word>',l.group(5))
            lines.append(' '.join(w.replace('&amp;','&') for w in ws).strip())
        out.append(dict(x0=x0,y0=y0,x1=x1,y1=y1,lines=[l for l in lines if l]))
    return out

def run(pdf,book,pages,outdir):
    os.makedirs(outdir,exist_ok=True)
    res=[]
    for p in pages:
        subprocess.run(['pdftoppm','-r',str(DPI),'-png','-f',str(p),'-l',str(p),'-singlefile',pdf,f'/tmp/pg_{book}_{p}'],check=True)
        im=Image.open(f'/tmp/pg_{book}_{p}.png').convert('RGB')
        arr=np.array(im)
        W,H=im.size
        bl=[b for b in blocks(pdf,p) if b['lines'] and b['y1']<812 and b['y0']>60 and not (re.fullmatch(r'\d{1,2}',b['lines'][0]) and (b['x0']<40 or b['x0']>540))]
        # label candidates: short blocks (<=3 lines, <=6 words per line)
        labs=[b for b in bl if len(b['lines'])<=3 and all(len(l.split())<=5 for l in b['lines']) and (b['x1']-b['x0'])<190]
        # filter headline-like: very wide font? skip
        labs.sort(key=lambda b:(round(b['y0']/30),b['x0']))
        # distance in pt
        for i,b in enumerate(labs):
            cx=(b['x0']+b['x1'])/2
            same=[o for o in labs if o is not b and abs(o['y0']-b['y0'])<20]
            dists=[abs((o['x0']+o['x1'])/2-cx) for o in same]
            pitch=min(dists) if dists else 140
            half=min(max(pitch/2,55),95)
            above=[o for o in labs if o['y1']<b['y0']-30 and abs((o['x0']+o['x1'])/2-cx)<pitch*0.9+30]
            top=max([o['y1'] for o in above],default=0)
            # also heading blocks above
            hd=[o for o in bl if o['y1']<b['y0']-30 and o not in labs]
            top=max([top]+[o['y1'] for o in hd if o['y1']<b['y0']-60 and (o['x0']<cx<o['x1']+20)],default=top)
            top=max(top,45)
            box=(int((cx-half)*S),int(top*S),int((cx+half)*S),int((b['y0']-2)*S))
            box=(max(0,box[0]),max(0,box[1]),min(W,box[2]),min(H,box[3]))
            if box[2]-box[0]<40 or box[3]-box[1]<60: continue
            crop=arr[box[1]:box[3],box[0]:box[2]]
            mask=(crop.min(axis=2)<225)
            orange=(crop[:,:,0]>225)&(crop[:,:,1]>100)&(crop[:,:,1]<165)&(crop[:,:,2]<70)
            mask=mask&~orange
            def best_run(counts,gap):
                idx=np.where(counts>1)[0]
                if len(idx)==0: return None
                runs=[];st=idx[0];pv=idx[0]
                for v in idx[1:]:
                    if v-pv>gap: runs.append((st,pv));st=v
                    pv=v
                runs.append((st,pv))
                return max(runs,key=lambda r:counts[r[0]:r[1]+1].sum())
            rr=best_run(mask.sum(axis=1),8)
            if rr is None: continue
            mask2=mask.copy(); mask2[:rr[0]]=False; mask2[rr[1]+1:]=False
            cc=best_run(mask2.sum(axis=0),34)
            if cc is None: continue
            r0,r1=rr; c0,c1=cc
            if r1-r0<110 or c1-c0<60: continue
            m=8
            c=im.crop((box[0]+max(0,c0-m),box[1]+max(0,r0-m),box[0]+min(crop.shape[1],c1+m),box[1]+min(crop.shape[0],r1+m)))
            name=f'b{book}_p{p:02d}_{i:02d}.png'
            c.save(os.path.join(outdir,name))
            res.append(dict(file=name,book=book,page=p,lines=b['lines'],w=c.size[0],h=c.size[1],clip=bool(c0<=1 or c1>=crop.shape[1]-2)))
    return res

if __name__=='__main__':
    pdf,book,p0,p1,outdir=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
    r=run(pdf,book,range(p0,p1+1),outdir)
    json.dump(r,open(os.path.join(outdir,'raw.json'),'w'),ensure_ascii=False,indent=1)
    print(len(r))

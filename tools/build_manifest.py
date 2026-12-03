import json,re,os,numpy as np
from PIL import Image
cands=[]
for b in ('b1','b2'):
    for x in json.load(open(f'ex/{b}/raw.json')):
        x['dir']=b; cands.append(x)
out=[]
for x in cands:
    L=x['lines']; sw=L[0].strip(); en=' '.join(L[1:]).strip()
    m=re.match(r'^([\d,\.]+)\s*=\s*(.+)$',sw)
    kind='word'
    if m:
        en=m.group(1); sw=m.group(2).strip(); kind='number'
    if len(sw.split())>4 or len(sw)<1: continue
    im=Image.open(f"ex/{x['dir']}/{x['file']}").convert('RGB')
    a=np.array(im); ink=(a.min(axis=2)<225).mean()
    sat=((a.max(axis=2).astype(int)-a.min(axis=2))>60).mean()
    ar=x['w']/x['h']
    x.update(sw=sw,en=en,kind=kind,ink=round(float(ink),3),sat=round(float(sat),3),ar=round(ar,2))
    org=float(((a[:,:,0]>225)&(a[:,:,1]>100)&(a[:,:,1]<165)&(a[:,:,2]<70)).mean())
    x['org']=round(org,3)
    isletter=(len(sw)==1 and x['book']=='1' and x['page'] in (18,19))
    if not isletter and (org>0.01 or (x.get('clip') and ar<0.5)): continue
    if ink>0.55 or ar>1.45 or ar<0.35: continue
    if len(sw)==1 and not sw.isalpha(): continue
    out.append(x)
json.dump(out,open('ex/cand.json','w'),ensure_ascii=False,indent=1)
print(len(cands),len(out))

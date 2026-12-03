import json,re,os,unicodedata
from PIL import Image
APP='app/PanassRecoveryApp/PanassRecoveryApp'
out=f'{APP}/assets/signs'
os.makedirs(out,exist_ok=True)
for f in os.listdir(out): os.remove(os.path.join(out,f))
sel=json.load(open('ex/sel.json'))
def slug(s):
    s=unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()
    return re.sub(r'[^a-z0-9]+','_',s).strip('_')
items=[];seen=set()
for x in sel:
    sw=x['sw'].rstrip('?.! ').strip()
    kind='letter' if len(sw)==1 else x['kind']
    sid=('letter_' if kind=='letter' else 'sign_')+slug(sw)
    if sid in seen: continue
    seen.add(sid)
    im=Image.open(f"ex/{x['dir']}/{x['file']}").convert('RGB')
    im.thumbnail((440,440),Image.LANCZOS)
    im.save(f'{out}/{sid}.webp','WEBP',quality=84,method=6)
    en=[e.strip() for e in re.split(r'[/,]',x['en']) if e.strip()] if kind!='number' else []
    item=dict(id=sid,sw=sw.upper() if kind=='letter' else sw,en=en,kind=kind,file=f'assets/signs/{sid}.webp',source=f"Book {x['book']}, p. {x['page']}")
    if kind=='number': item['value']=x['en'].replace(',','')
    items.append(item)
json.dump(dict(version=1,credit='Tanzanian Sign Language Books 1 & 2, Deaf Child Worldwide',signs=items),open(f'{out}/signs.json','w'),ensure_ascii=False,indent=1)
tot=sum(os.path.getsize(f'{out}/{f}') for f in os.listdir(out))
print(len(items),tot/1e6,'MB')

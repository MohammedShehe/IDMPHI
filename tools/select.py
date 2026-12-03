import json,re,collections
c=json.load(open('ex/cand.json'))
EXCL={'uke','uume','titi','ngono','shahawa','kubaka','baka','matiti','bikira','shoga','kuvunja ungo','umwa','oga','mkeka','papai','pakiti','rafiki yangu ni paulo','mfuko','habari ya usiku','habari ya mchana','maumivu','maumivu 1','maumivu 2','harisha','mwizi','kitukuu','mpenzi','stawi','amka aje'}
groups=collections.OrderedDict()
letters={}
for x in c:
    sw=x['sw'].strip().rstrip('.').strip()
    low=sw.lower()
    if low in EXCL: continue
    if len(sw)==1:
        if x['page'] in (18,19) and x['book']=='1': letters[sw.upper()]=x
        continue
    if x['sw'].endswith('.') : continue
    if re.search(r'\d',sw) and x['kind']!='number': continue
    groups.setdefault(low,[]).append(x)
sel=[]
for low,xs in groups.items():
    xs=sorted(xs,key=lambda x:(0 if x['en'] else 1, abs(x['ar']-0.85)))
    sel.append(xs[0])
for k in sorted(letters): sel.append(letters[k])
json.dump(sel,open('ex/sel.json','w'),ensure_ascii=False,indent=1)
print(len(sel),len(letters))

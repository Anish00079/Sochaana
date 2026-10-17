"""Add reviewed Commons photographs from the saved research catalogue."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
C=ROOT/'backend/content'
read=lambda p:json.loads(p.read_text(encoding='utf-8'))
candidates=read(ROOT/'tmp/photo-candidates.json')
photos=read(C/'photos.json')
selections=[
 ('everest',2,'everest-sunset','Sunset over Mount Everest'),
 ('everest',1,'everest-glacier','Everest, Nuptse and the Khumbu Glacier'),
 ('patan',1,'patan-evening','Evening at Patan Durbar Square'),
 ('bhaktapur',0,'bisket-festival','Bisket Jatra celebrations at Nyatapola Temple'),
 ('changu',0,'changu-garuda','Changu Narayan Temple'),
 ('changu',1,'changu-bell','A bell at Changu Narayan'),
 ('nuwakot',1,'nuwakot-tower','The seven-storey palace at Nuwakot'),
 ('narayanhiti',0,'narayanhiti-garden','Narayanhiti Palace and grounds'),
 ('lumbini',0,'lumbini-garden','Maya Devi Temple and sacred grounds, Lumbini'),
 ('boudha',3,'boudha-dusk','Boudhanath Stupa at dusk'),
 ('sinja',1,'sinja-winter','Sinja Valley in winter'),
 ('janakpur',4,'janakpur-courtyard','Janaki Mandir, Janakpur'),
]
new=read(C/'adventure-photos.json') if (C/'adventure-photos.json').exists() else []
for topic,index,pid,caption in selections:
 p=dict(candidates[topic][index])
 assert p['license'] in ['CC BY 4.0','CC BY-SA 4.0','CC BY-SA 3.0','CC BY 2.0','CC BY-SA 2.0','Public domain']
 existing=next((x for x in photos if x['source']==p['source']),None)
 if existing and existing['id']!=pid:continue
 p.update(id=pid,path='/media/photos/'+pid+'.jpg',caption=caption,fit='contain' if p['height']>p['width']*1.25 else 'cover',
          changes='Resized and JPEG-compressed; site photographs may be cropped by the app layout.')
 if existing:existing.update(p)
 else:photos.append(p)
 prior=next((x for x in new if x['photo']['id']==pid),None)
 if prior:prior.update(topic=topic,photo=p)
 else:new.append(dict(topic=topic,photo=p))
(C/'adventure-photos.json').write_text(json.dumps(new,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
(C/'photos.json').write_text(json.dumps(photos,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(len(new),'new pictures;',len(photos),'total')

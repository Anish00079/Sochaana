"""Fetch pinned Wikipedia revision excerpts and Commons metadata for editorial review.
No remote content is executed. Published facts are curated separately in topic-notes.json.
"""
import json,time,urllib.request,urllib.parse,re,html
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
CACHE=ROOT/'tmp/wiki-cache';CACHE.mkdir(parents=True,exist_ok=True)
UA='NepalQuest/0.4 (educational Nepal history app; source and license attribution)'
def request(host,params):
 url=f'https://{host}/w/api.php?'+urllib.parse.urlencode(dict(action='query',format='json',formatversion=2,**params))
 for attempt in range(5):
  try:
   with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':UA}),timeout=60) as res:return json.load(res)
  except Exception:
   if attempt==4:raise
   time.sleep(5*(attempt+1))
def clean(s):return html.unescape(re.sub('<[^>]+>','',s)).strip()
topics=json.loads((ROOT/'backend/content/topic-catalog.json').read_text(encoding='utf8'))
for t in topics:
 cache=CACHE/(t['id']+'.json')
 if cache.exists():continue
 data=request('en.wikipedia.org',{'titles':t['title'],'redirects':1,'prop':'extracts|pageimages|revisions|info','exintro':1,'explaintext':1,'exchars':4500,'piprop':'name','pilicense':'free','rvprop':'ids|timestamp','inprop':'url'})
 p=data['query']['pages'][0]
 if p.get('missing'):print('MISSING',t['id'],t['title'],flush=True);continue
 row=dict(id=t['id'],title=p['title'],url=p['fullurl'],revision=p['revisions'][0]['revid'],retrieved='2026-09-20',extract=p.get('extract',''),imageTitle=p.get('pageimage'))
 if row['imageTitle']:
  result=request('commons.wikimedia.org',{'titles':'File:'+row['imageTitle'],'prop':'imageinfo','iiprop':'url|extmetadata|size','iiurlwidth':800})
  info=result['query']['pages'][0].get('imageinfo',[{}])[0];meta=info.get('extmetadata',{})
  val=lambda key:clean(meta.get(key,{}).get('value',''))
  license=val('LicenseShortName')
  if license in ['CC BY-SA 4.0','CC BY-SA 3.0','CC BY-SA 2.5','CC BY-SA 2.0','CC BY 4.0','CC BY 3.0','CC BY 2.5','CC BY 2.0','CC0','Public domain']:
   row['photo']=dict(id='wiki-'+t['id'],title='File:'+row['imageTitle'],url=info.get('thumburl',info['url']),original=info['url'],source=info['descriptionurl'],author=val('Artist') or 'Unknown photographer',license=license,licenseUrl=val('LicenseUrl') or info['descriptionurl']+'#Licensing',description=val('ImageDescription'),width=info['width'],height=info['height'],caption=p['title'],path='/media/photos/wiki-'+t['id']+'.jpg',changes='Resized and JPEG-compressed; may be cropped to fit the screen. The image retains its stated license.')
 cache.write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
 print(t['id'],len(row['extract']),'PHOTO' if 'photo' in row else 'no free lead photo',flush=True)
 time.sleep(1)
rows=[json.loads((CACHE/(t['id']+'.json')).read_text(encoding='utf8')) for t in topics if (CACHE/(t['id']+'.json')).exists()]
(ROOT/'backend/content/wikipedia-sources.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf8')

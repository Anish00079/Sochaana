"""Publish the explorer's source-linked world milestones and archival maps."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
bank = json.loads((ROOT/'backend/content/world-history.json').read_text(encoding='utf-8'))
events = []
for date, slug, title in [('1215 AD','charter','Magna Carta'),
                         ('Around 1455 AD','printing','Gutenberg printing'),
                         ('1945 AD','surrender','Germany’s surrender'),
                         ('1969 AD','apollo','Apollo 11')]:
    questions = [q for q in bank if q['id'].startswith('world-'+slug+'-')]
    q = next((q for q in questions if q['id'].endswith('-year') or q['id'].endswith('-date')), questions[0])
    events.append(dict(id=slug,date=date,title=title,text=q['explanation'],
                       source=q['source'],questions=[q['id'] for q in questions]))

maps = [dict(id='nepal-valley',region='nepal',title='Kathmandu Valley, 1802–1803 AD',
    date='1802–1803 AD',path='/media/photos/history-map-nepal.jpg',
    caption='Map of Kathmandu Valley and its surroundings by Charles Crawford.',
    note='An archival view of the valley. Historical spellings and boundaries reflect the map’s own time.',
    author='Charles Crawford; scan shared by Zulufive',license='Public domain',
    source='https://commons.wikimedia.org/wiki/File:Nepaul_valley_map_1802.jpg',
    licenseUrl='https://commons.wikimedia.org/wiki/File:Nepaul_valley_map_1802.jpg#Licensing',
    url='https://upload.wikimedia.org/wikipedia/commons/5/56/Nepaul_valley_map_1802.jpg'),
    dict(id='korean-world',region='world',title='Korea in a historical atlas',
    date='19th century AD',path='/media/photos/history-map-world.jpg',
    caption='Map of Korea from Ch’ŏnha chido (Atlas of the world), a 19th-century copy of a traditional Korean atlas.',
    note='Examine how mountains, rivers and place names were drawn by hand. Historical maps record the geographic knowledge and perspective of their makers.',
    author='Unidentified atlas maker; Library of Congress / World Digital Library',
    license='Public domain',licenseUrl='https://creativecommons.org/publicdomain/mark/1.0/',
    source='https://commons.wikimedia.org/wiki/File:Atlas_of_the_World_WDL2686.jpg',
    url='https://upload.wikimedia.org/wikipedia/commons/d/d4/Atlas_of_the_World_WDL2686.jpg')]
for m in maps:
    m['changes'] = 'Resized and JPEG-compressed. Displayed without cropping.'
data = dict(worldTimeline=events,maps=maps)
for folder in ['backend/content','mobile/assets']:
    (ROOT/folder/'history-explorer.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

if '--fetch' in __import__('sys').argv:
    import io
    import shutil
    import urllib.request
    from PIL import Image
    for m in maps:
        request = urllib.request.Request(m['url'],headers={'User-Agent':'SochaaNaa educational history explorer'})
        image = Image.open(io.BytesIO(urllib.request.urlopen(request,timeout=30).read())).convert('RGB')
        image.thumbnail((3000,3000))
        target = ROOT/'backend'/m['path'].lstrip('/')
        image.save(target,quality=92)
        shutil.copy2(target,ROOT/'mobile/assets/photos'/target.name)
        print(m['id'],image.size)
print('Published explorer milestones and two archival maps.')

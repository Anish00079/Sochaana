from pathlib import Path
import json,math
ROOT=Path(__file__).resolve().parents[2]
from history_reading import publish as publish_coverage, LESSONS as coverage_lessons
publish_coverage(ROOT)
from chronicle_reading import publish as publish_chronicle, LESSONS as chronicle_lessons
publish_chronicle(ROOT)
from focus_reading import publish as publish_focus, LESSONS as focus_lessons
publish_focus(ROOT)
r=lambda name:json.loads((ROOT/'backend/content'/name).read_text(encoding='utf-8'))
l=r('learning-library.json')
new={
'id':'licchavi-evidence','path':'history','title':'The Licchavi period: reading a kingdom in stone','subtitle':'Meet Manadeva and ask what inscriptions can tell us about power and society.','image':'/media/photos/changu-garuda.jpg','chapters':['history-02','atlas-evidence'],
'goals':['Place the Licchavi period before the Malla kingdoms','Explain what an inscription reveals and what it leaves unsaid'],
'intro':'The Licchavi period brings us into a past with surviving written evidence. In the Kathmandu Valley, inscriptions record rulers, religious gifts and arrangements involving land. They offer more secure starting points than a perfectly ordered list of ancient kings, while still leaving many lives outside the record.',
'sections':[
{'title':'A ruler and a surviving inscription','paragraphs':['Manadeva is associated with the fifth-century inscription at Changu Narayan. The temple complex is now one of the Kathmandu Valley World Heritage monument zones. The inscription connects a named ruler with a particular place and a written act of remembrance.','A dated inscription is an anchor, not a complete biography. When reading it, ask who arranged for these words to be carved and who was expected to see them. A ruler’s account of generosity or achievement also presents an image of legitimate power.'],'sources':['valley','history']},
{'title':'A society beyond the royal name','paragraphs':['Religious monuments required labour, materials and support. Looking at an inscription alongside its setting invites questions about donors, artisans and communities as well as kings. The valley’s Buddhist and Hindu traditions developed alongside one another over many centuries.','Do not assume that every surviving building at an old site belongs to its earliest recorded period. Timber can be replaced, roofs repaired and sculptures moved. Distinguish the history of a sacred place from the age of the particular structure you can see today.'],'sources':['valley']},
{'title':'Follow the evidence into the next period','paragraphs':['The Licchavi and Malla periods are different parts of a long history. They should not be compressed into one royal family or treated as the history of every community within Nepal’s present borders. Evidence from the Kathmandu Valley has its own geographical limits.','Compare this lesson with the Malla cities lesson. In each case, identify a place, an object or inscription, and the question it helps answer. Also name one thing you cannot establish from that evidence alone. This method matters more than treating a monument as proof of every later story told about it.'],'sources':['history','valley']}],
'glossary':[{'term':'Licchavi','meaning':'A ruling dynasty associated with early historical inscriptions in the Kathmandu Valley.'},{'term':'Patronage','meaning':'Support provided to people, buildings or religious institutions.'}],
'takeaways':['Inscriptions connect names, places and acts of remembrance.','Royal records tell us about power but do not represent every person.','A site and its surviving buildings can have different dates.'],
'reflection':'Imagine that only one inscription from your town survived. Whose activities would it describe, and whose everyday work might be missing?',
'note':'Dates here use BCE/CE. Early dynastic boundaries and the interpretation of records require care.','sourceIds':['valley','history']}
new['wordCount']=sum(len(str(v).split()) for v in [new['intro'],*[p for s in new['sections'] for p in s['paragraphs']],*new['takeaways'],new['reflection']]);new['minutes']=math.ceil(new['wordCount']/180)
if not any(x['id']==new['id'] for x in l['lessons']):l['lessons'].insert(2,new)
routes=[
('history','Nepal through time','Follow the evidence from early sites to the modern republic.',[
('Early evidence','reading-the-past'),('Lumbini','lumbini'),('Licchavi period','licchavi-evidence'),('Malla kingdoms','malla-cities'),('Regional kingdoms','regional-kingdoms'),('Unification','gorkha-unification'),('Changing power','rana-democracy'),('Modern Nepal','peace-republic'),('Trade and towns','towns-exchange'),('Diplomatic connections','diplomatic-connections')]),
('mythology','Sacred stories & living traditions','Explore stories as traditions and see how communities keep them alive.',[
('A sacred landscape','swayambhu-stories'),('Gods and sacred waters','shiva-vishnu'),('Sita and Mithila','sita-mithila'),('Compassion and protection','compassion-protection')]),
('culture','People, craft & celebration','Connect festivals, languages, objects and food with everyday life.',[
('Festivals in the city','festival-city'),('Languages and memory','languages-voices'),('Makers and monuments','craft-and-art'),('Food and seasons','food-and-seasons')]),
('land','Land, water & heritage','Follow the connections between landscapes and the people who care for them.',[
('Mountains and rain','mountains-and-rain'),('Rivers and communities','rivers-connections'),('Habitats and wildlife','wild-nepal'),('Caring for heritage','heritage-care')])]
routes[0][3].extend((lesson['title'], lesson['id']) for lesson in coverage_lessons)
routes[0][3].extend((lesson['title'], lesson['id']) for lesson in chronicle_lessons)
for route in routes:
 route[3].extend((lesson['title'],lesson['id']) for lesson in focus_lessons if lesson['path']==route[0])
journey={'version':1,'routes':[{'id':i,'title':t,'summary':s,'steps':[{'title':a,'lesson':b} for a,b in steps]} for i,t,s,steps in routes],
'places':[
{'id':'lumbini','name':'Lumbini','lat':27.47,'lon':83.28,'lesson':'lumbini','detail':'Pillar inscription, archaeology and Buddhist pilgrimage.','source':'https://whc.unesco.org/en/list/666/'},
{'id':'kathmandu','name':'Kathmandu Valley','lat':27.70,'lon':85.32,'lesson':'malla-cities','detail':'Cities, sacred sites and the material record of several periods.','source':'https://whc.unesco.org/en/list/121/'},
{'id':'gorkha','name':'Gorkha','lat':28.00,'lon':84.63,'lesson':'gorkha-unification','detail':'A hill kingdom connected with eighteenth-century state expansion.','source':'https://trade.ntb.gov.np/know-nepal/nepals-history/'},
{'id':'sinja','name':'Sinja','lat':29.35,'lon':81.98,'lesson':'regional-kingdoms','detail':'Archaeological remains associated with the Khasa kingdom.','source':'https://whc.unesco.org/en/tentativelists/5263/'},
{'id':'lo','name':'Lo Manthang','lat':29.18,'lon':83.96,'lesson':'regional-kingdoms','detail':'A walled settlement connected with trans-Himalayan exchange.','source':'https://whc.unesco.org/en/tentativelists/5256/'},
{'id':'tansen','name':'Tansen','lat':27.87,'lon':83.55,'lesson':'towns-exchange','detail':'A hill town linked with trade, craft and movement.','source':'https://whc.unesco.org/en/tentativelists/5262/'},
{'id':'janakpur','name':'Janakpur','lat':26.73,'lon':85.93,'lesson':'sita-mithila','detail':'A centre of Mithila culture and traditions associated with Sita.','source':'https://ntb.gov.np/en/janakpur-and-vivah-panchami'}],
'contexts':{},'timeline':r('history-atlas.json')['timeline']}
for item in l['lessons']:
 kind='Religious tradition' if item['path']=='mythology' else 'Documented history' if item['path']=='history' else 'Living culture' if item['path']=='culture' else 'Landscape & heritage'
 journey['contexts'][item['id']]={'kind':kind,'note':('Sacred narratives are presented as traditions. They are not archaeological proof of the events they describe.' if kind=='Religious tradition' else 'Sources support the background; interpretation and reflection invite you to examine what the evidence can establish.'),'people':[],'places':[]}
updates={
'reading-the-past':('Early evidence',['Ashoka'],['Changu Narayan','Lumbini']),
'lumbini':('Third century BCE inscription; earlier archaeological layers',['Gautama Buddha','Ashoka'],['Lumbini']),
'licchavi-evidence':('Fifth-century inscription',['Manadeva'],['Changu Narayan']),
'malla-cities':('Medieval and early modern valley',['Malla rulers','Newar artisans'],['Kathmandu','Patan','Bhaktapur']),
'regional-kingdoms':('Medieval regional kingdoms',['Khasa communities','Loba communities'],['Sinja','Lo Manthang']),
'gorkha-unification':('Eighteenth century',['Prithvi Narayan Shah'],['Gorkha','Kathmandu Valley']),
'rana-democracy':('1846–1951 Rana rule; later political transitions',['Rana prime ministers','Political movements'],['Kathmandu']),
'peace-republic':('2006 peace agreement · 2008 republic · 2015 constitution',['Constituent Assembly','Nepali citizens'],['Nepal']),
'sita-mithila':('An epic tradition with many retellings',['Sita','Janaka','Rama'],['Janakpur','Mithila']),
'swayambhu-stories':('A sacred account of the valley',['Manjushri'],['Swayambhu','Kathmandu Valley'])}
for id,(period,people,places) in updates.items():journey['contexts'][id].update(period=period,people=people,places=places)
journey['contexts']['reading-the-past']['kind']='Evidence & interpretation'
journey['contexts']['lumbini']['note']='The pillar, archaeological layers and religious traditions answer different questions. Archaeological interpretation should be distinguished from certainty about an individual life event.'
journey['contexts']['gorkha-unification']['note']='State expansion is documented history. Its consequences and the meaning of unification are interpreted from different regional and community perspectives.'
journey['annotations']={
 'lumbini':[
  {'title':'Temple enclosure','text':'The white enclosure is a visible building at the site. A photograph of its exterior cannot reveal all the archaeological layers beneath it.','rect':[0.20,0.12,0.65,0.40]},
  {'title':'Pillar beside the temple','text':'Notice the tall stone pillar to the left. Read the lesson and its sources to understand why inscriptions matter; the wording cannot be read from this photograph.','rect':[0.115,0.31,0.035,0.17]},
  {'title':'Pond and steps','text':'The foreground includes a pond and stepped edges. Compare the use of water and open space here with the courtyard in the Patan photograph.','rect':[0.02,0.55,0.96,0.41]}],
 'malla-cities':[
  {'title':'Tiered roofs','text':'The roofs on the left step outward in layers. Look at the relationship between roof, supporting timber and the open space around the building.','rect':[0.06,0.25,0.14,0.38]},
  {'title':'Different architectural forms','text':'The taller structure right of centre has a different silhouette from the tiered roofs. A shared square can contain several architectural forms.','rect':[0.63,0.19,0.15,0.46]},
  {'title':'A lived-in square','text':'People and open paving occupy the foreground. The monument is part of a city where people gather, move and carry out everyday activities.','rect':[0.02,0.65,0.94,0.30]}]
}
# Broader reading links are curated per chapter; quiz IDs and grading stay unchanged.
chapter_lessons={}
for item in l['lessons']:
 for chapter in item['chapters']:chapter_lessons.setdefault(chapter,item['id'])
for lesson_id,ids in {
 'reading-the-past':['dynasty-gopala','dynasty-mahispala','dynasty-kirat','history-20','history-40','history-42','trail-early'],
 'licchavi-evidence':['discovery-early','dynasty-thakuri'],
 'malla-cities':['dynasty-malla-kathmandu','discovery-malla','trail-kingdoms','atlas-settlements'],
 'regional-kingdoms':['dynasty-karnata'],
 'gorkha-unification':['history-05','history-06','history-27'],
 'rana-democracy':['dynasty-shah-monarchy','history-19','history-23','discovery-rana','discovery-monarchy','discovery-democracy','trail-royal'],
 'peace-republic':['history-13','history-14','history-25','history-29','history-35','history-43','discovery-peace','discovery-republic','trail-republic'],
 'diplomatic-connections':['history-16','history-30'],
 'languages-voices':['history-21','history-41'],
}.items():
 for chapter in ids:chapter_lessons.setdefault(chapter,lesson_id)
chapter_lessons.update({'history':'reading-the-past','geography':'mountains-and-rain','culture':'craft-and-art','science':'mountains-and-rain','traditions':'festival-city','nature':'wild-nepal','languages':'languages-voices','arts':'craft-and-art','food':'food-and-seasons','civics':'peace-republic','people':'rana-democracy'})
journey['chapterLessons']=chapter_lessons
for name,data in [('learning-library.json',l),('journeys.json',journey)]:
 for folder in ['backend/content','mobile/assets']:(ROOT/folder/name).write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Published',len(l['lessons']),'lessons and',len(routes),'ordered paths.')

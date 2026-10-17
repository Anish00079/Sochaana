"""Publish the separate world collection and history navigation. No Nepal IDs change."""
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
def read(name):
    return json.loads((ROOT/'backend/content'/name).read_text(encoding='utf-8'))
def publish(name, data):
    for folder in ['backend/content', 'mobile/assets']:
        (ROOT/folder/name).write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

chapters = read('chapters.json')
def ids(field, value):
    return [c['id'] for c in chapters if c.get(field) == value]

rows = [
 ('ancient-history','🏛️','Ancient History','lumbini','Early Nepal: archaeology, inscriptions and origin traditions.', ids('eraId','ancient')),
 ('medieval-history','⚔️','Medieval History','atlas-lo','Medieval kingdoms, trading towns and charters.', ids('eraId','medieval')),
 ('world-history','🌍','World History','world-apollo','An introduction to world events, printing and exploration. AD dates only.', []),
 ('nepal-history','🇳🇵','Nepal History','patan-evening','Nepal’s own history, from early evidence to the republic.', []),
 ('kings-empires','👑','Kings & Empires','gorkha','Rulers, dynasties and the growth of kingdoms.', ids('theme','Regional kingdoms')+['history-04','history-07','dynasty-shah-monarchy']),
 ('historical-places','🗺️','Historical Places','changu','Read the past through monuments and historic settlements.', ['history-22','history-36','atlas-settlements','atlas-heritage','coverage-early-terai','coverage-farwest','coverage-himalayan']),
 ('important-events','📜','Important Events','wiki-democracy','Political turning points, agreements and landmark achievements.', ['history-08','history-10','history-11','history-12','coverage-peace-federalism']),
 ('historical-personalities','👤','Historical Personalities','wiki-prithvi','People whose lives shaped history.', ['history-19','history-21','history-23','history-41']),
 ('inventions-discoveries','🔬','Inventions & Discoveries','world-apollo','Printing technology and the first crewed Moon landing.', []),
 ('wars-battles','🪖','Wars & Battles','nuwakot-tower','Military campaigns, conflict and surrender.', ['history-05','history-27']),
 ('art-culture','🎨','Art & Culture','patan-evening','Architecture, craftsmanship and the history of books.', ['history-22','trail-kingdoms','coverage-mithila','focus-arts']),
]
known = {c['id'] for c in chapters}
topics = [dict(id=id, emoji=emoji, name=name, photo=photo, description=desc,
               chapters=[c for c in selection if c in known])
          for id,emoji,name,photo,desc,selection in rows]
publish('history-categories.json', topics)

# Original concise questions and notes; linked institutional sources reviewed 25 September 2026.
packs = [
 ('apollo','Apollo 11','NASA','https://www.nasa.gov/mission/apollo-11/',
  ['inventions-discoveries','important-events','historical-personalities'], '''
year|In which year did Apollo 11 land people on the Moon?|1969 AD|1959 AD|1979 AD|1989 AD|Apollo 11 brought astronauts to the lunar surface in 1969 AD.
first|Who first stepped onto the Moon during Apollo 11?|Neil Armstrong|Michael Collins|Yuri Gagarin|John Glenn|Armstrong stepped onto the Moon first; Aldrin followed him.
pilot|Who piloted Apollo 11’s command module?|Michael Collins|Buzz Aldrin|Alan Shepard|Yuri Gagarin|Collins flew the command module while Armstrong and Aldrin visited the surface.
return|When did Apollo 11 splash down on Earth?|24 July 1969 AD|16 July 1969 AD|20 July 1969 AD|24 August 1969 AD|The crew returned to Earth on 24 July 1969 AD, eight days after launch.
'''),
 ('charter','Magna Carta','UK Parliament','https://www.parliament.uk/about/living-heritage/evolutionofparliament/originsofparliament/birthofparliament/overview/magnacarta/',
  ['medieval-history','important-events','kings-empires'], '''
year|When was Magna Carta first issued?|1215 AD|1066 AD|1455 AD|1688 AD|Magna Carta emerged from an English political crisis in June 1215 AD.
place|Where was the first Magna Carta issued?|Runnymede|York|Canterbury|Dover|Runnymede, beside the Thames, was the setting for the original charter.
principle|Which principle did Magna Carta help express?|Royal power was subject to law|Kings could ignore all law|Every adult could vote|Monarchy was abolished|The charter placed constraints on royal authority, without creating universal voting rights.
seal|How were medieval charters such as Magna Carta authenticated?|With a wax seal|With a printed barcode|With a photograph|With a postage stamp|Wax seals authenticated medieval charters as formal records of an action.
'''),
 ('printing','The Gutenberg Bible','Library of Congress','https://www.loc.gov/exhibits/bibles/the-gutenberg-bible.html',
  ['inventions-discoveries','art-culture'], '''
printer|Who produced the Gutenberg Bible?|Johann Gutenberg|Isaac Newton|Galileo Galilei|James Watt|Gutenberg’s workshop produced this landmark of European printing.
city|In which city was the Gutenberg Bible printed?|Mainz|Venice|Paris|London|The Bible was printed in Mainz, in present-day Germany.
year|Around which year was the Gutenberg Bible completed?|1455 AD|1215 AD|1605 AD|1755 AD|The Library of Congress dates its probable completion to late 1455 AD.
type|Which technology was used to print the Gutenberg Bible?|Movable metal type|Photocopying|Laser printing|Digital typesetting|Reusable metal letters helped transform European book production; earlier printing existed in Asia.
'''),
 ('surrender','Surrender of Germany','US National Archives','https://www.archives.gov/milestone-documents/surrender-of-germany',
  ['wars-battles','important-events'], '''
date|When was Germany’s Reims surrender signed?|7 May 1945 AD|8 May 1944 AD|7 June 1945 AD|2 September 1945 AD|The Reims document was signed on 7 May 1945 AD.
place|In which French city was that surrender signed?|Reims|Lyon|Marseille|Bordeaux|The signing took place at Allied headquarters in Reims.
signer|Who signed at Reims for the German High Command?|Alfred Jodl|Dwight Eisenhower|Charles de Gaulle|Walter Bedell Smith|Jodl signed for Germany; Allied representatives also attended.
berlin|Which city hosted a further German surrender signing on 8 May 1945 AD?|Berlin|Vienna|Rome|Prague|A further instrument was signed in Berlin after the Reims agreement.
'''),
]
questions = []
for slug,title,publisher,url,tags,data in packs:
    for line in data.strip().splitlines():
        uid,prompt,answer,b,c,d,note = line.split('|')
        qid = f'world-{slug}-{uid}'
        choices = [answer,b,c,d]
        random.Random(qid).shuffle(choices)
        questions.append(dict(id=qid,category='world-history',region='world',calendar='AD',
          historyTopics=tags,prompt=prompt,choices=choices,correct=choices.index(answer),
          explanation=note,lesson=prompt+'\n\n'+note,source=url,kind='history',difficulty=1,
          image='/media/photos/world-apollo.jpg' if slug=='apollo' else None,
          alt='Buzz Aldrin on the Moon during Apollo 11, 1969 AD' if slug=='apollo' else None,
          credit='NASA / Neil Armstrong · Public domain' if slug=='apollo' else None,
          revealImageAfterAnswer=True,
          facts=[dict(text=note,title=title,publisher=publisher,url=url,
            attribution='SochaaNaa! editorial notes',sourceNote='Dates use AD. Source reviewed 25 September 2026.')] ))
publish('world-history.json', questions)
publish('world-history-photos.json', [dict(
    id='world-apollo',title='Apollo 11: Buzz Aldrin on the Moon',
    caption='Buzz Aldrin on the Moon, photographed by Neil Armstrong, 1969 AD',
    author='NASA / Neil Armstrong',license='Public domain',
    licenseUrl='https://www.nasa.gov/nasa-brand-center/images-and-media/',
    source='https://www.nasa.gov/mission/apollo-11/',
    url='https://images-assets.nasa.gov/image/as11-40-5903/as11-40-5903~large.jpg',
    path='/media/photos/world-apollo.jpg',
    changes='Resized and JPEG-compressed. Category cards crop to fit; tap to view the image and credit.')])
print(f'Published {len(topics)} history categories and {len(questions)} separate World History questions.')

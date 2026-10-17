"""Original quiz wording from reviewed, cited facts; no Britannica text reproduced."""
import json, random

TRAILS = [
 ('early', 'Ancient clues', 'Read the traces left by early Nepal', 'Chronicles & inscriptions', [
 ('gopala','A historian studying the Gopal Raj Vamshavali encounters which script?','Bhujimol|Devanagari only|Latin|Arabic'),
 ('gopala','Which language pair appears in the Gopal Raj Vamshavali?','Classical Newar and Sanskrit|Nepali and English|Tibetan and Persian|Maithili and French'),
 ('gopala','The surviving Gopal Raj Vamshavali belongs to which century?','Fourteenth|Fourth|Eighth|Nineteenth'),
 ('mahispala','What kind of record helps trace the traditional early royal lines?','A royal chronicle|An airport register|A modern census|A railway timetable'),
 ('licchavi','Which evidence can give historians a dated record from Licchavi Nepal?','Inscriptions|Modern travel brochures|Radio broadcasts|Newspaper photographs'),
 ('amshuvarma','Amshuverma gained great authority during which period?','Early seventh century|Early second century|Late twelfth century|Late eighteenth century'),
 ('amshuvarma','Which royal figure remained important during Amshuverma’s rise?','Shivadeva I|Pratap Malla|Ram Shah|Tribhuvan'),
 ('kirat','Living Kirati communities connect Nepal with which wider region?','The eastern Himalayas|The Arabian Peninsula|The Mediterranean|The Andes'),
 ('karnata','Karnata history links Simraungadh with which cultural region?','Mithila|Malabar|Kashmir|Konkan'),
 ('khas','Which western valley was a capital of the Khasa Malla kingdom?','Sinja|Kathmandu|Pokhara|Banepa'),
 ]),
 ('kingdoms', 'Art & kingdoms', 'Meet poets, builders and royal reformers', 'Medieval & early modern Nepal', [
 ('malla','What is the Sanskrit meaning of the royal name Malla?','Wrestler|Navigator|Gardener|Astronomer'),
 ('malla','Newar cities prospered along trade routes linking which two neighbours?','India and Tibet|Japan and Korea|Persia and Arabia|Thailand and Vietnam'),
 ('pratap-malla','Besides ruling Kathmandu, Pratap Malla practised which art?','Poetry|Photography|Cinema|Radio drama'),
 ('bhupatindra','Bhupatindra Malla composed plays in which language?','Maithili|French|Japanese|Persian'),
 ('ranjit-malla','Ranajit Malla’s literary work included which form?','Plays|Film screenplays|Radio serials|Newspaper editorials'),
 ('khas','How were the Khasa Mallas related politically to the Valley’s Malla rulers?','They ruled a separate kingdom|They shared one capital at Sinja|They were one municipal council|They jointly ruled from Patan'),
 ('ram-shah','Standardising what helped Ram Shah organise commerce in Gorkha?','Weights and measures|Railway gauges|Airport codes|Radio frequencies'),
 ('calendar','Which calendar can be studied on old Newar coins and inscriptions?','Nepal Sambat|The French Republican calendar|The Maya calendar|The Ethiopian calendar'),
 ('calendar','Nepal Sambat remains especially important in which community’s festivals?','Newar|Maori|Sami|Inuit'),
 ('patan','Patan’s royal square lies at the centre of which present-day city?','Lalitpur|Janakpur|Biratnagar|Dharan'),
 ]),
 ('royal', 'Power & change', 'Follow the rise of a kingdom and its rulers', 'Gorkha, Shah & Rana history', [
 ('prithvi','Before his unification campaigns, Prithvi Narayan Shah ruled which kingdom?','Gorkha|Mustang|Jumla|Palpa'),
 ('prithvi','Which city became the royal capital after the Valley joined Prithvi Narayan Shah’s kingdom?','Kathmandu|Gorkha|Pokhara|Birgunj'),
 ('bhimsen','The title Mukhtiyar is closely associated with which powerful statesman?','Bhimsen Thapa|B.P. Koirala|Bhupatindra Malla|Ram Baran Yadav'),
 ('anglo-war','Which company fought Nepal in the war of 1814–1816?','British East India Company|Dutch East India Company|French East India Company|Hudson’s Bay Company'),
 ('anglo-war','Which settlement ended the Anglo-Nepalese War?','Treaty of Sugauli|Treaty of Versailles|Treaty of Tordesillas|Treaty of Nanking'),
 ('jung','Bir Narsingh Kunwar later became known by which name?','Jung Bahadur Rana|Bhimsen Thapa|Amar Singh Thapa|Dev Shamsher Rana'),
 ('chandra','Which Rana premier held office through both 1901 and 1929?','Chandra Shamsher|Bir Shamsher|Dev Shamsher|Padma Shamsher'),
 ('dev','What distinguishes Dev Shamsher’s time as prime minister?','It lasted only 114 days|It lasted forty years|He served after 2008|He was elected president'),
 ('juddha','Which premier faced the task of rebuilding after the 1934 earthquake?','Juddha Shamsher|Mohan Shamsher|Jung Bahadur|Dev Shamsher'),
 ('gyanendra','Which king’s two reigns included a brief childhood reign in 1950–1951?','Gyanendra|Birendra|Mahendra|Prithvi Narayan Shah'),
 ]),
 ('republic', 'Road to a republic', 'Discover how Nepal’s political system changed', 'Democracy & federal Nepal', [
 ('democracy','Saat Saalko Kranti refers to which Bikram Sambat year?','2007 BS|1907 BS|2047 BS|2072 BS'),
 ('movement','Which groups joined forces during the 1990 democracy movement?','Nepali Congress and left-wing groups|Only the royal household|Only foreign armies|Only the Rana family'),
 ('panchayat','Under Panchayat rule, authority was concentrated in which institution?','The monarchy|An elected presidency|A colonial governor|A European parliament'),
 ('bp-koirala','Which description captures B.P. Koirala’s work beyond government?','He was a novelist|He was an astronaut|He was a film animator|He was an Olympic swimmer'),
 ('civil-war','The Comprehensive Peace Accord marked which transition in 2006?','From armed conflict to a negotiated political process|From a republic to Rana rule|From monarchy to colonial rule|From federalism to foreign administration'),
 ('constitution','Which document did the Constitution of 2015 replace?','Interim Constitution of 2007|Government of Nepal Act of 1948|Treaty of Sugauli|Constitution of India'),
 ('constitution','How many parts organise the Constitution of Nepal, 2015?','35|15|25|45'),
 ('constitution','The Constitution of Nepal, 2015 contains how many articles?','308|208|408|508'),
 ('constitution','How many schedules accompany the Constitution of Nepal, 2015?','Nine|Five|Seven|Eleven'),
 ('parliament','Which pair forms Nepal’s federal legislature under the 2015 Constitution?','House of Representatives and National Assembly|Supreme Court and High Court|Cabinet and Army Council|Election Commission and provincial governors'),
 ]),
]

def expand(root, chapters, questions):
 c=root/'backend/content'
 notes={n['id']:n for n in json.loads((c/'topic-notes.json').read_text(encoding='utf-8'))}
 sources={s['id']:s for s in json.loads((c/'wikipedia-sources.json').read_text(encoding='utf-8'))}
 extra=[]
 for key,name,description,era,rows in TRAILS:
  cid='trail-'+key
  chapters.append(dict(id=cid,name=name,description=description,era=era,parent_id='history',group='trails',order=len(chapters),questionCount=len(rows)))
  for i,(topic,prompt,choices) in enumerate(rows,1):
   opts=choices.split('|');answer=opts[0];random.Random(f'{key}-{i}').shuffle(opts)
   note=notes[topic];source=sources[note['sourceId']]
   extra.append(dict(id=f'np-trail-{key}-{i:02}',category=cid,prompt=prompt,choices=opts,correct=opts.index(answer),
    explanation=answer+'.',lesson=prompt+'\n\n'+answer+'.',source=source['url'],kind='history',curatedTopic=topic,
    image='',alt='',credit=''))
 (c/'history-trail-questions.json').write_text(json.dumps(extra,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 return questions+extra

"""Adapt new PDF entries without changing previously published answer indexes."""
import json,random,re

HELD={
477:'Prime-minister term counts depend on how the interim term is counted; rewrite with explicit dates.',
480:'The supplied Oli term count omits the term beginning in 2024.',
490:'The regional first is ambiguous about birthplace, family origin and identity.',
511:'The supplied 1901 construction date conflicts with other accounts of Singha Durbar.',
545:'Attribution of the first Gurkha regiments needs a specific regiment and commissioning record.',
564:'Integration and rehabilitation had different completion milestones in 2012 and 2013.',
583:'The 2002 inheritance reform included conditions; the unqualified equal-rights claim is misleading.',
589:'Email service and full commercial internet access began at different times.',
597:'Four development regions were introduced before a fifth; the source conflates these stages.',
640:'The date of the Pradhan Nyayalaya requires distinguishing earlier courts from later reforms.',
643:'The source conflates early election bodies with the later constitutional Election Commission.',
644:'The anti-corruption commission and its predecessors have different establishment dates.',
692:'More than one party can be in opposition; the question lacks a clear dated definition.',
731:'The Dharahara claim needs to identify the original tower and distinguish rebuilding dates.',
}
SECTIONS=[
(462,495,'history-23','Prime ministers through time','Governments from 1951 to 2026','people'),
(496,512,'dynasty-shah-monarchy',None,None,None),
(513,528,'history-25','Parties & political leaders','Political movements, elections and ideas','civics'),
(529,544,'history-15',None,None,None),
(545,555,'history-27','Gurkhas & military history','Service, campaigns and peacekeeping','history'),
(556,566,'history-11',None,None,None),
(567,584,'history-29','Society & social reform','Reformers, inclusion and historical changes in law','civics'),
(585,595,'history-30','Infrastructure & aviation','Banks, power stations, communications and airports','civics'),
(596,611,'history-31','Provinces, districts & census','How Nepal is organised and counted','geography'),
(612,620,'history-17',None,None,None),
(621,631,'history-18',None,None,None),
(632,639,'history-34','Disasters & resilience','Earthquakes, floods and the pandemic timeline','history'),
(640,648,'history-35','Institutions of Nepal','Courts, commissions and public service','civics'),
(649,660,'history-36','Archaeology & living heritage','Lumbini discoveries and historic places','history'),
(661,667,'history-07',None,None,None),
(668,682,'history-12',None,None,None),
(683,694,'history-13',None,None,None),
(695,736,'history-40','True or false?','Quick challenges that clear up common mix-ups','history'),
(737,764,'history-41','Who am I?','Meet Nepal’s historical personalities through clues','people'),
(765,773,'history-42','Historians & visitors','The people who recorded Nepal’s past','people'),
(774,782,'history-43','The republic: offices & firsts','Presidents, vice presidents and changing institutions','civics'),
(783,790,'history-08',None,None,None),
(791,799,'history-45','Calendars & national days','Bikram Sambat, commemorations and dates','traditions'),
]
PROMPTS={
478:'How many prime-ministerial terms had Sher Bahadur Deuba begun by July 2021?',
479:'How many prime-ministerial terms had Pushpa Kamal Dahal begun by December 2022?',
485:'Who was prime minister for most of the 2015–2016 border-supply disruption?',
491:'How old was Balen Shah when he took office as prime minister on 27 March 2026?',
500:'Approximately how old was Tribhuvan when he became king in 1911?',
501:'In which year was Tribhuvan restored to the throne after the revolution that ended Rana rule?',
510:'Which palace commissioned by Chandra Shamsher later became Nepal’s main government complex?',
537:'In which month and year did the prolonged 2015–2016 disruption at the Nepal–India border end?',
576:'Under the 2015 Constitution, at least what fraction of each party’s elected federal parliamentary membership must be women?',
584:'In which year was Nepal’s first Children’s Act enacted?',
598:'How many districts did Nepal have before the federal reorganisation increased the number to 77?',
599:'Which former district was divided into Nawalpur and Parasi during federal restructuring?',
608:'Which place was designated Sudurpashchim’s permanent provincial capital in 2018?',
612:'Which of these works is a play by Balkrishna Sama?',
617:'Who wrote the short-story collection Doshi Chasma?',
619:'Who wrote Sirishko Phool?',
631:'Who achieved the first winter ascent of K2 on 16 January 2021?',
668:'Was the 1948 Government of Nepal Act put into effect?',
675:'Under the 2015 Constitution, how many seats are there across the seven provincial assemblies?',
690:'How many seats does Nepal’s House of Representatives have under the 2015 Constitution?',
698:'True or false: Rana rule lasted approximately 104 years.',
703:'True or false: Nepal’s 2015 Constitution was promulgated on 20 September 2015.',
754:'According to Tibetan tradition, I married King Songtsen Gampo. Who am I?',
779:'For approximately how many years did Bidya Devi Bhandari serve as president, from October 2015 to March 2023?',
}
OVERRIDES={576:'One-third',668:'No'}
CUSTOM={
529:'Rs 1,000 a year|Rs 50,000 a year|Rs 100,000 a year',787:'January|March|November',
502:'London, United Kingdom|New Delhi, India|Paris, France',503:'Kathmandu|Pokhara|Janakpur',504:'Harrow School|Rugby School|Doon School',
507:'Sri 3|Mukhtiyar|Bada Kaji',508:'Singha Durbar|Hanuman Dhoka|Rani Mahal',510:'Narayanhiti Palace|Rani Mahal|Gorkha Durbar',
513:'Nepali Congress and RPP|UML and Maoist Centre|RSP and Nepal Sadbhavana Party',
514:'Nepali Congress|Nepal Sadbhavana Party|Rastriya Swatantra Party',515:'Rastriya Prajatantra Party|Nepali Congress|CPN-UML',
520:'The partyless Panchayat system|Direct royal government|A hereditary premiership',
521:'CPN-UML|Maoist Centre|Rastriya Prajatantra Party',522:'Nepali Congress|Maoist Centre|Rastriya Prajatantra Party',
523:'Nepali Congress and RPP|RSP and Nepal Sadbhavana Party|RPP and CPN (Marxist)',524:'CPN-UML|Maoist Centre|Rastriya Prajatantra Party',
525:'Nepal Sadbhavana Party|Rastriya Prajatantra Party|CPN-UML',531:'Gurkha veterans|Bhutanese royal guards|Mughal cavalry',
534:'Mechi and Koshi|Pokhara and Gorkha|Janakpur and Lumbini',
543:'The Treaty of Sugauli|The 1856 Treaty of Thapathali|The 1923 Nepal–Britain Treaty',
544:'The Treaty of Sugauli|The 1950 Nepal–India Treaty|The Mahakali Treaty',
549:'The Korean War|The First World War|The Crimean War',551:'Liberty, equality, fraternity|Peace through commerce|Unity through knowledge',
552:'Congo|Haiti|Cambodia',553:'World War II|The Korean War|The Falklands War',554:'The First World War|The Second World War|The Falklands War',
565:'The Election Commission|The Public Service Commission|The National Planning Commission',566:'January|August|December',
575:'The National Planning Commission|The Supreme Court|The Election Commission',576:'One-quarter|One-half|Two-thirds',
579:'A classless socialist legal order|A system of elected tribal councils|A British colonial penal code',580:'Sherpa|Newar|Thakali',
595:'Buddha Air|Nepal Airlines|Tara Air',599:'Chitwan|Kaski|Morang',600:'Humla|Mugu|Mustang',601:'Kathmandu|Lalitpur|Morang',
602:'Dharan|Itahari|Damak',603:'Birgunj|Rajbiraj|Kalaiya',604:'Kathmandu|Bharatpur|Dhulikhel',605:'Gorkha|Baglung|Besisahar',
606:'Butwal|Nepalgunj|Tansen',607:'Jumla|Dailekh|Dolpa',608:'Dhangadhi|Mahendranagar|Dipayal',
612:'Muna Madan|Sirishko Phool|Doshi Chasma',614:'Aama|Maitighar|Kumari',615:'Satya Harishchandra|Maitighar|Kumari',
620:'The sonnet|The haiku|The ghazal',623:'Edmund Hillary and Tenzing Norgay|Maurice Herzog and Louis Lachenal|Reinhold Messner and Peter Habeler',
629:'Makalu|Dhaulagiri|Manaslu',630:'Annapurna I|Manaslu|Dhaulagiri',631:'A British team in 1953|An Italian team in 1954|A Polish team in 1980',
639:'The 1934 Nepal–Bihar earthquake|The 1988 Udayapur earthquake|The 2023 Jajarkot earthquake',
647:'Election Commission|National Planning Commission|Supreme Court',648:'Public Service Commission|Supreme Court|Nepal Rastra Bank',
655:'Yala|Khwopa|Pokhara',656:'Yen|Khwopa|Janakpur',657:'Yen|Yala|Gorkha',658:'Manjushri|Vishwamitra|Valmiki',
662:'King of all Nepal|Governor of Tibet|Maharaja of Kathmandu and Patan',664:'Pokhara|Janakpur|Biratnagar',667:'Falgun 7|Poush 27|Ashwin 3',
680:'A hereditary absolute monarchy|A colonial federation|A military confederation',681:'The 1948 Government of Nepal Act|The 1951 Interim Government Act|The 1990 Constitution',682:'January|August|December',
783:'Nepal Praja Parishad|The Gurkha Contingent|The Royal Bodyguard',791:'Ashwin|Magh|Chaitra',792:'Baisakh|Shrawan|Poush',
}
PEOPLE=['Prithvi Narayan Shah','Jung Bahadur Rana','Bhimsen Thapa','B.P. Koirala','Girija Prasad Koirala','Krishna Prasad Bhattarai','Sher Bahadur Deuba','K.P. Sharma Oli','Pushpa Kamal Dahal (Prachanda)','Sushil Koirala','Sushila Karki','Balendra (Balen) Shah','Man Mohan Adhikari','Tanka Prasad Acharya','Surya Bahadur Thapa','Tulsi Giri','Lokendra Bahadur Chand','Tribhuvan','Mahendra','Birendra','Gyanendra','Ram Baran Yadav','Bidya Devi Bhandari','Ram Chandra Paudel','Bhanubhakta Acharya','Laxmi Prasad Devkota','Araniko','Pratap Malla','Bhupatindra Malla']
WORDS=['One','Two','Three','Four','Five','Six','Seven','Eight','Nine','Ten']
def normalized(s):return re.sub(r'[^a-z0-9]','',re.sub(r'\([^)]*\)|\b(?:King|Dr|Sir|General|Colonel)\b','',s,flags=re.I)).lower()
def options(row):
 n=row['number'];a=OVERRIDES.get(n,row['answer']);prompt=PROMPTS.get(n,row['text'])
 if 695<=n<=736:return ['True','False'],0 if a.startswith('True') else 1
 if n==668:return ['Yes','No'],1
 if n in CUSTOM:choices=[a]+CUSTOM[n].split('|')
 elif re.search(r'\d',a) and not prompt.startswith(('Who','Which')):
  # Change the year rather than the day in full dates; retain all labels and units.
  years=re.findall(r'\b\d{4}\b',a)
  if years:
   choices=[a]+[re.sub(r'\b\d{4}\b',lambda m:str(int(m[0])+d),a) for d in [-5,3,10]]
  else:
   number=int(re.search(r'\d[\d,]*',a)[0].replace(',',''));deltas=[2,4,7] if number<15 else [-5,3,10]
   choices=[a]+[re.sub(r'\d[\d,]*',lambda m:str(int(m[0].replace(',',''))+d),a) for d in deltas]
 elif re.match(r'^(?:About )?(one|two|three|four|five|six|seven|eight|nine|ten)\b',a,re.I):
  value=re.match(r'^(?:About )?(one|two|three|four|five|six|seven|eight|nine|ten)\b',a,re.I)[1].title();pool=[x for x in WORDS if x!=value]
  choices=[a]+random.Random(n).sample(pool,3)
 elif re.search(r'\d',a) and re.fullmatch(r'[\d ,./-]+(?: CE| BCE| BS)?',a):
  choices=[a]+[re.sub(r'\d+',lambda m:str(int(m[0])+d),a) for d in [-5,3,10]]
 else:
  # Remaining entries are people. Curated exceptions above cover places and institutions.
  assert prompt.startswith(('Who','Which','I ','According')) or n==661, (n,prompt,a)
  key=normalized(a)
  pool=[p for p in PEOPLE if normalized(p)!=key and normalized(p) not in key and key not in normalized(p)]
  choices=[a]+random.Random(n).sample(pool,3)
 random.Random(4000+n).shuffle(choices)
 assert len(set(choices))==4,(n,choices)
 return choices,choices.index(a)

def expand(root,chapters,questions):
 raw=json.loads((root/'backend/content/expanded-source.json').read_text(encoding='utf8'))
 added=[]
 for first,last,cid,name,description,parent in SECTIONS:
  if name:chapters.append(dict(id=cid,name=name,description=description,parent_id=parent,group='topics',order=len(chapters),image='/media/photos/kathmandu.jpg'))
 for row in raw[461:]:
  n=row['number']
  if n in HELD:continue
  section=next(s for s in SECTIONS if s[0]<=n<=s[1]);cid=section[2]
  if n in [510,512,661,662,663,664,665,666]:cid='history-07'
  choices,correct=options(row)
  explanation='Answer: '+row['answer'].rstrip('.')+'.'
  if n==576:explanation='At least one-third of each party’s elected members across the two houses must be women; 33% is only an approximation.'
  if n==706:explanation='False. The Shah rulers of Gorkha trace their line to Dravya Shah in 1559; Prithvi Narayan Shah later unified Nepal. Jung Bahadur founded Rana rule.'
  if n==754:explanation='Traditional account: Bhrikuti is linked to Songtsen Gampo in Tibetan tradition; details of her biography are debated.'
  q=dict(id=f'np-expanded-{n:03}',category=cid,prompt=PROMPTS.get(n,row['text']),choices=choices,correct=correct,explanation=explanation,
   source=f'History of Nepal Question Bank — Expanded Edition, Q{n}, p. {row["page"]}; answer key p. {row["answerPage"]}',
   kind='belief' if n in [658,754] else 'history',sourceQuestion=n,sourcePage=row['page'],answerPage=row['answerPage'],sourceEdition='expanded',
   image='/media/photos/kathmandu.jpg',alt='Kathmandu heritage context',credit='',lesson=PROMPTS.get(n,row['text'])+'\n\n'+explanation)
  added.append(q)
 questions.extend(added)
 (root/'backend/content/expanded-questions.json').write_text(json.dumps(added,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
 (root/'backend/content/expanded-review-needed.json').write_text(json.dumps([dict(number=n,reason=r) for n,r in HELD.items()],ensure_ascii=False,indent=2)+'\n',encoding='utf8')
 return questions

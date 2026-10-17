"""A dated, bilingual chronological course; additive question IDs and answers."""
import json
import random
from pathlib import Path
from history_coverage import SOURCES as COVERAGE_SOURCES
from history_atlas import ERAS

REVIEWED = '2026-09-22'
TRANSLATIONS, CHAPTERS, QUESTIONS, PERIODS = {}, [], [], []
SOURCES = {**COVERAGE_SOURCES,
 'origins': ('Nepal: origin traditions and political history', 'Nepal Tourism Board', 'https://trade.ntb.gov.np/know-nepal/nepals-history/'),
 'valley': ('Kathmandu Valley', 'UNESCO World Heritage Centre', 'https://whc.unesco.org/en/list/121/'),
 'lake-tradition': ('Kathmandu Valley: the Manjushri tradition', 'Nepal Tourism Board', 'https://ntb.gov.np/kathmandu-valley'),
 'early-shrine': ('Earlier shrines discovered at Lumbini', 'UNESCO', 'https://www.unesco.org/en/articles/earliest-buddhist-shrines-south-asia-discovered-lumbini-buddhas-birthplace-nepal'),
 'uk': ('Nepal–United Kingdom relations', 'Ministry of Foreign Affairs, Nepal', 'https://mofa.gov.np/content/1011/nepal-united-kingdom-relations/'),
 'treaty': ('Two hundred years of Nepal–Britain relations', 'British Embassy Kathmandu', 'https://www.gov.uk/government/speeches/two-hundred-years-of-nepal-britain-relations-a-way-forward'),
 'parliament': ('Parliamentary history', 'National Assembly, Nepal', 'https://na.parliament.gov.np/np/parliament-history'),
 'accounts': ('History of the Public Accounts Committee', 'House of Representatives, Nepal', 'https://hr.parliament.gov.np/en/committees/Public-Accounts-Committee'),
 'un-entry': ('Nepal and the United Nations', 'Ministry of Foreign Affairs, Nepal', 'https://mofa.gov.np/content/772/nepal-us-relations/'),
 'presidency': ('History and background of the presidency', 'Office of the President, Nepal', 'https://president.gov.np/history-background/'),
 'vote-2022': ('Observation of the 2022 federal and provincial elections', 'Asian Network for Free Elections', 'https://anfrel.org/anfrel-interim-statement-2022-nepalese-federal-and-provincial-elections/'),
 'president-2023': ('Ramchandra Paudel: official biography', 'Office of the President, Nepal', 'https://president.gov.np/personal-details-of-right-honuarable-president-mr-ramchandra-paudel/'),
 'federal-vote': ('Statement on the 2017 elections', 'United Nations Secretary-General', 'https://www.un.org/sg/en/content/sg/statements/2017-12-08/statement-attributable-the-spokesman-for-the-secretary-general-nepal'),
 'karki-2025': ('Constitution Day address, 19 September 2025', 'Prime Minister of Nepal / UNDP', 'https://www.undp.org/nepal/speeches/address-right-honourable-prime-minister-mrs-sushila-karki-occasion-constitution-day-and-national-day-bs-2082-19-september-2025'),
 'election-2026': ('Online platforms in the 2026 House election: final report', 'UNDP', 'https://www.undp.org/sites/g/files/zskgke326/files/2026-05/final-consolidated-report-2026.04.08bb.pdf'),
 'shah-2026': ('Congratulations on Balendra Shah taking office, 27 March 2026', 'Ministry of Foreign Affairs, Japan', 'https://www.mofa.go.jp/s_sa/sw/np/pageite_000001_00003.html'),
 'floods-2026': ('Nepal flood response appeal, 4 September 2026', 'United Nations in Nepal', 'https://nepal.un.org/en/322156-nepal-floods-un-and-partners-launch-496-million-emergency-appeal'),
 'ldc': ('Nepal graduation status', 'United Nations LDC Portal', 'https://www.un.org/ldcportal/node/819'),
 'heritage-2026': ('Kathmandu Valley heritage preservation gains ground', 'UNESCO', 'https://www.unesco.org/en/articles/kathmandu-valley-heritage-preservation-gains-ground'),
}

def t(pair):
    en, ne = pair.split('|', 1)
    TRANSLATIONS[en] = ne
    return en

def period(slug, title, dates, era, image, summary, notes):
    cid='chronicle-'+slug
    name=t(title)
    PERIODS.append(dict(id=cid,title=name,period=t(dates),summary=t(summary),lesson=cid,chapter=cid,
        notes=[dict(date=t(date),text=t(text),sourceId='chronicle-'+source) for date,text,source in notes]))
    CHAPTERS.append(dict(id=cid,name=name,parent_id='history',description=PERIODS[-1]['summary'],
        eraId=era,era=next(e['period'] for e in ERAS if e['id']==era),
        theme='Democracy & society' if era=='modern' else 'Evidence & archaeology' if era=='ancient' else 'Power & diplomacy',
        image='/media/photos/'+image+'.jpg',group='chronicle',questionCount=5))

def q(slug, source, prompt, choices, explanation, surprise, kind='history'):
    cid=CHAPTERS[-1]['id']; uid='np-'+cid+'-'+slug
    options=[t(c) for c in choices.split(';')]; correct=options[0]
    random.Random(uid).shuffle(options)
    prompt,explanation,surprise=t(prompt),t(explanation),t(surprise)
    title,publisher,url=SOURCES[source]
    QUESTIONS.append(dict(id=uid,category=cid,prompt=prompt,choices=options,correct=options.index(correct),
        explanation=explanation,source=url,lesson=prompt+'\n\n'+explanation,kind=kind,image=None,alt=None,credit=None,
        facts=[dict(text=explanation,surprise=surprise,title=title,publisher=publisher,url=url,
        attribution='SochaaNaa! original learning notes',sourceNote='Reviewed 22 September 2026. Dates are CE unless marked BCE or BS. Recent events are dated snapshots, not live updates.')]))

period('origins','Beginnings: stories, settlements and inscriptions|सुरुवात: कथा, बस्ती र अभिलेख',
 'Early traditions to the first millennium CE|प्रारम्भिक परम्परादेखि इस्वीको पहिलो सहस्राब्दीसम्म','ancient','lumbini',
 'Separate origin stories from evidence, then meet the earliest written records.|उत्पत्तिका कथा र प्रमाण छुट्याउँदै प्रारम्भिक लिखित अभिलेख चिन्नुहोस्।',[
 ('Origin traditions|उत्पत्तिका परम्परा','Gopala, Mahishapala and Kirat accounts belong to early traditions; a precise royal chronology is uncertain.|गोपाल, महिषपाल र किरातका विवरण प्रारम्भिक परम्परामा पर्छन्; राजाहरूको ठ्याक्कै कालक्रम अनिश्चित छ।','origins'),
 ('Around 1300 BCE|करिब इसापूर्व १३००','UNESCO reported village remains near Lumbini dating to around 1300 BCE.|युनेस्कोले लुम्बिनीनजिक करिब इसापूर्व १३०० का गाउँका अवशेष भेटिएको बतायो।','early-shrine'),
 ('Before Ashoka|अशोकभन्दा पहिले','Excavations at Lumbini identified an early timber shrine beneath later structures.|लुम्बिनीको उत्खननमा पछिका संरचनामुनि प्रारम्भिक काठको पवित्र संरचना पहिचान गरियो।','early-shrine'),
 ('Third century BCE|इसापूर्व तेस्रो शताब्दी','Ashoka’s pillar at Lumbini records an imperial visit and a sacred place.|लुम्बिनीको अशोक स्तम्भले सम्राटको भ्रमण र पवित्र स्थलको अभिलेख राख्छ।','lumbini'),
 ('Fifth century CE|इस्वी पाँचौँ शताब्दी','Changu Narayan connects the Licchavi period with surviving inscriptions.|चाँगुनारायणले लिच्छवि काललाई बाँचेका अभिलेखसँग जोड्छ।','valley')])
q('story','lake-tradition','How should the story of Manjushri opening the Kathmandu Valley be presented?|मञ्जुश्रीले काठमाडौं उपत्यका खोलेको कथालाई कसरी प्रस्तुत गर्नुपर्छ?',
 'As a sacred origin tradition|पवित्र उत्पत्ति परम्पराका रूपमा;As a dated engineering report|मिति भएको इन्जिनियरिङ प्रतिवेदनका रूपमा;As a modern census finding|आधुनिक जनगणनाको निष्कर्षका रूपमा;As a treaty signed in 1816|सन् १८१६ मा भएको सन्धिका रूपमा',
 'The tourism board explicitly presents the Manjushri account as a legend. Its cultural meaning is different from archaeological proof.|पर्यटन बोर्डले मञ्जुश्रीको विवरणलाई स्पष्ट रूपमा किंवदन्ती भन्छ। यसको सांस्कृतिक अर्थ पुरातात्त्विक प्रमाणभन्दा फरक छ।',
 'The story places the opening at Chobar, connecting a remembered narrative with a real place in the valley.|कथाले निकास चोभारमा भएको भन्छ र सम्झिएको कथालाई उपत्यकाको वास्तविक ठाउँसँग जोड्छ।','belief')
q('layers','early-shrine','What does an older timber shrine beneath later brick structures at Lumbini show?|लुम्बिनीमा पछिका इँटाका संरचनामुनि पुरानो काठको पवित्र संरचना भेटिनुले के देखाउँछ?',
 'Several phases of activity at the same site|एउटै स्थलमा गतिविधिका धेरै चरण;All buildings were built at once|सबै भवन एकैपटक बनेका थिए;The site was never used for worship|त्यहाँ कहिल्यै पूजा भएको थिएन;The modern border was already fixed|आधुनिक सीमा पहिल्यै निश्चित थियो',
 'Archaeological layers reveal changes at one location over time. A later building can cover earlier activity without erasing every trace.|पुरातात्त्विक तहले समयसँगै एउटै ठाउँमा भएको परिवर्तन देखाउँछन्। पछिको भवनले अघिल्लो गतिविधिको सबै चिह्न नमेटाई ढाक्न सक्छ।',
 'Researchers can study soil and postholes as well as impressive monuments; small traces can change a site’s timeline.|अनुसन्धानकर्ताले ठूला स्मारकसँगै माटो र खम्बाका खाल्डा पनि अध्ययन गर्छन्; साना चिह्नले स्थलको कालक्रम बदल्न सक्छन्।')
q('pillar','lumbini','Which type of evidence connects Ashoka with an ancient visit to Lumbini?|कुन प्रकारको प्रमाणले अशोकलाई लुम्बिनीको प्राचीन भ्रमणसँग जोड्छ?',
 'An inscription on a stone pillar|ढुङ्गाको स्तम्भमा रहेको अभिलेख;A Rana-era newspaper|राणाकालीन अखबार;A 2015 electoral roll|सन् २०१५ को मतदाता नामावली;An airline timetable|वायुसेवाको समयतालिका',
 'The surviving pillar inscription is material and written evidence. It helps distinguish a documented visit from later retellings.|बाँचेको स्तम्भ अभिलेख भौतिक र लिखित प्रमाण हो। यसले अभिलेखित भ्रमणलाई पछिका कथनबाट छुट्याउन मद्दत गर्छ।',
 'Lumbini contains remains of monasteries and stupas from different centuries, not only a single pillar.|लुम्बिनीमा एउटै स्तम्भ मात्र नभई विभिन्न शताब्दीका विहार र स्तूपका अवशेष छन्।')
q('chronology','origins','Why should very precise dates for early Gopala rulers be treated cautiously?|प्रारम्भिक गोपाल शासकका अत्यन्त ठ्याक्कै मितिलाई किन सावधानीसाथ लिनुपर्छ?',
 'Early dynastic traditions are not a complete dated archive|प्रारम्भिक वंशपरम्परा मितिसहितको पूर्ण अभिलेखागार होइनन्;Every old story is a census|हरेक पुरानो कथा जनगणना हो;All sources use the same calendar|सबै स्रोतले एउटै पात्रो प्रयोग गर्छन्;The valley had no remembered traditions|उपत्यकामा सम्झिएका परम्परा थिएनन्',
 'Traditional king lists are valuable cultural records, but they do not establish a secure date for every reign without supporting evidence.|परम्परागत राजसूची मूल्यवान् सांस्कृतिक अभिलेख हुन्, तर थप प्रमाणबिना हरेक शासनको निश्चित मिति स्थापित गर्दैनन्।',
 'The name Nepal has been used in changing political and geographical settings; an ancient valley account is not automatically a history of every modern district.|नेपाल नाम बदलिँदो राजनीतिक र भौगोलिक सन्दर्भमा प्रयोग भएको छ; उपत्यकाको प्राचीन विवरण स्वतः सबै आधुनिक जिल्लाको इतिहास हुँदैन।')
q('changu','valley','What makes Changu Narayan useful when studying early recorded history?|प्रारम्भिक अभिलेखित इतिहास पढ्दा चाँगुनारायण किन उपयोगी छ?',
 'Its inscriptions and surviving heritage|त्यहाँका अभिलेख र बाँचेको सम्पदा;Its records of the 2026 election only|सन् २०२६ को चुनावका अभिलेख मात्र;Its role as the first central bank|पहिलो केन्द्रीय बैंकको भूमिका;Its aircraft collection|विमान सङ्ग्रह',
 'Changu Narayan is part of the Kathmandu Valley heritage property. Written evidence and its setting offer different clues about the past.|चाँगुनारायण काठमाडौं उपत्यकाको सम्पदा क्षेत्रको भाग हो। लिखित प्रमाण र त्यसको परिवेशले अतीतबारे फरक सङ्केत दिन्छन्।',
 'The Kathmandu Valley World Heritage property comprises seven monument zones, so one inscription belongs to a wider heritage landscape.|काठमाडौं उपत्यकाको विश्व सम्पदामा सात स्मारक क्षेत्र छन्; त्यसैले एउटा अभिलेख ठूलो सम्पदा भू-दृश्यको भाग हो।')

period('kingdoms','Many kingdoms, connected communities|धेरै राज्य, जोडिएका समुदाय',
 'Medieval centuries to the 1700s|मध्यकालीन शताब्दीदेखि सन् १७०० को दशकसम्म','medieval','atlas-lo',
 'Follow valley cities, western kingdoms and Himalayan exchange together.|उपत्यकाका सहर, पश्चिमका राज्य र हिमाली आदानप्रदानलाई सँगै पछ्याउनुहोस्।',[
 ('12th–14th centuries|बाह्रौँ–चौधौँ शताब्दी','Sinja was a capital of the Khasa kingdom in western Nepal.|सिञ्जा पश्चिम नेपालको खस राज्यको राजधानी थियो।','sinja'),
 ('Malla period|मल्ल काल','Kathmandu, Patan and Bhaktapur developed as distinct centres of power and craft.|काठमाडौं, पाटन र भक्तपुर शक्ति र शिल्पका अलग केन्द्र बने।','valley'),
 ('15th century|पन्ध्रौँ शताब्दी','Lo Manthang developed along a Himalayan trade corridor.|लोमान्थाङ हिमाली व्यापार मार्गसँगै विकसित भयो।','lo'),
 ('Regional perspective|क्षेत्रीय दृष्टिकोण','Today’s provincial boundaries should not be projected onto medieval kingdoms.|आजका प्रादेशिक सीमा मध्यकालीन राज्यमा जस्ताको तस्तै लागू गर्नु हुँदैन।','sinja')])
q('parallel','sinja','Which statement helps place Sinja in Nepal’s wider history?|कुन कथनले सिञ्जालाई नेपालको व्यापक इतिहासमा राख्न मद्दत गर्छ?',
 'Western kingdoms had histories alongside the valley kingdoms|उपत्यकाका राज्यसँगै पश्चिमका राज्यको आफ्नै इतिहास थियो;All political life was confined to Kathmandu|सबै राजनीतिक जीवन काठमाडौंमै सीमित थियो;Sinja was founded after federalism|सिञ्जा सङ्घीयतापछि स्थापना भयो;Medieval capitals had no settlements|मध्यकालीन राजधानीमा बस्ती थिएनन्',
 'The Sinja remains document an important western centre. A national history must compare regions rather than use one valley as the whole story.|सिञ्जाका अवशेषले महत्त्वपूर्ण पश्चिमी केन्द्र देखाउँछन्। राष्ट्रिय इतिहासमा एउटै उपत्यकालाई सम्पूर्ण कथा नमानी क्षेत्रहरू तुलना गर्नुपर्छ।',
 'Excavations at Sinja revealed settlement features including water conduits, offering clues about daily life beyond royal names.|सिञ्जाको उत्खननमा पानीका नालीसहित बस्तीका संरचना भेटिए, जसले राजाका नामबाहेक दैनिक जीवनका सङ्केत दिन्छन्।')
q('cities','valley','Which group belongs together when studying the Malla cities of the Kathmandu Valley?|काठमाडौं उपत्यकाका मल्ल सहर पढ्दा कुन समूह मिल्छ?',
 'Kathmandu, Patan and Bhaktapur|काठमाडौं, पाटन र भक्तपुर;Dharan, Biratnagar and Jhapa|धरान, विराटनगर र झापा;Jumla, Humla and Dolpa|जुम्ला, हुम्ला र डोल्पा;Birgunj, Janakpur and Rajbiraj|वीरगञ्ज, जनकपुर र राजविराज',
 'The three royal city centres preserve major palace squares and religious monuments associated with the valley’s urban history.|तीन राजकीय सहरका केन्द्रमा उपत्यकाको सहरी इतिहाससँग जोडिएका प्रमुख दरबार क्षेत्र र धार्मिक स्मारक सुरक्षित छन्।',
 'Palace squares also contain temples and public spaces, so they reveal religious and civic life as well as kingship.|दरबार क्षेत्रमा मन्दिर र सार्वजनिक ठाउँ पनि हुन्छन्; त्यसैले तिनले राजसत्तासँगै धार्मिक र नागरिक जीवन देखाउँछन्।')
q('mustang','lo','Why does a trade-route map help explain Lo Manthang’s importance?|व्यापार मार्गको नक्साले लोमान्थाङको महत्त्व बुझाउन किन मद्दत गर्छ?',
 'It connects a walled settlement with movement across the Himalaya|यसले पर्खालले घेरिएको बस्तीलाई हिमालपारिको आवागमनसँग जोड्छ;It proves the city was an ocean port|यसले सहर समुद्री बन्दरगाह भएको प्रमाणित गर्छ;It dates every house to the same year|यसले सबै घर एउटै वर्षका भएको बताउँछ;It replaces all archaeological research|यसले सबै पुरातात्त्विक अनुसन्धानको स्थान लिन्छ',
 'Lo Manthang’s setting near a trans-Himalayan corridor helps explain exchange and settlement. Geography provides context alongside monuments.|हिमालपारि जाने मार्गनजिकको लोमान्थाङको अवस्थाले आदानप्रदान र बस्ती बुझाउँछ। भूगोलले स्मारकसँगै सन्दर्भ दिन्छ।',
 'A city wall, palace and monasteries survive together at Lo Manthang, linking defence, authority and religious life.|लोमान्थाङमा सहरको पर्खाल, दरबार र गुम्बा सँगै बाँचेका छन्, जसले सुरक्षा, सत्ता र धार्मिक जीवन जोड्छन्।')
q('craft','tansen','What does studying Tansen alongside royal capitals add to history?|राजकीय राजधानीसँगै तानसेन पढ्दा इतिहासमा के थपिन्छ?',
 'The role of trade, craft and town life|व्यापार, शिल्प र नगर जीवनको भूमिका;Proof that only kings shaped society|राजाले मात्र समाज बनाएको प्रमाण;A record of every ancient election|हरेक प्राचीन चुनावको अभिलेख;A claim that all towns are equally old|सबै नगर उत्तिकै पुराना भएको दाबी',
 'Tansen’s heritage description connects its townscape with trade and craftsmanship. Economic and social activities also shape historical change.|तानसेनको सम्पदा विवरणले नगरको स्वरूपलाई व्यापार र शिल्पसँग जोड्छ। आर्थिक र सामाजिक गतिविधिले पनि ऐतिहासिक परिवर्तन ल्याउँछन्।',
 'A town’s street pattern and houses can be historical evidence, even when they are less famous than a palace.|नगरको सडक ढाँचा र घर पनि दरबारभन्दा कम प्रसिद्ध भए तापनि ऐतिहासिक प्रमाण हुन सक्छन्।')
q('listing','lo','What should a learner avoid concluding from Lo Manthang’s UNESCO Tentative List entry?|लोमान्थाङको युनेस्को सम्भावित सूचीको विवरणबाट विद्यार्थीले कुन निष्कर्ष निकाल्नु हुँदैन?',
 'That tentative listing already means World Heritage inscription|सम्भावित सूचीमा हुनु नै विश्व सम्पदामा सूचीकृत हुनु हो;That the place has cultural significance|त्यो ठाउँको सांस्कृतिक महत्त्व छ;That its nomination can be studied|त्यसको प्रस्ताव अध्ययन गर्न सकिन्छ;That its history involves settlement|त्यसको इतिहास बस्तीसँग जोडिन्छ',
 'A tentative entry is a proposal submitted by a state. It is different from a final decision to inscribe a property on the World Heritage List.|सम्भावित सूचीको विवरण राज्यले बुझाएको प्रस्ताव हो। यो विश्व सम्पदा सूचीमा राख्ने अन्तिम निर्णयभन्दा फरक छ।',
 'Reading a heritage source means checking its status as well as its description: proposal, evaluation and inscription are different steps.|सम्पदाको स्रोत पढ्दा विवरणसँगै स्थिति पनि जाँच्नुपर्छ: प्रस्ताव, मूल्याङ्कन र सूचीकरण फरक चरण हुन्।')

period('state','State formation, diplomacy and Rana rule|राज्य निर्माण, कूटनीति र राणा शासन',
 '1700s–1951|सन् १७०० को दशक–१९५१','unification','gorkha',
 'Connect Gorkha expansion, changing borders, hereditary power and new institutions.|गोरखा विस्तार, बदलिएका सीमा, वंशानुगत सत्ता र नयाँ संस्था जोड्नुहोस्।',[
 ('1768–1769|सन् १७६८–१७६९','Gorkha’s conquest of the valley was a major stage in the formation of the modern state.|उपत्यकामाथिको गोरखाको विजय आधुनिक राज्य निर्माणको प्रमुख चरण थियो।','origins'),
 ('1816|सन् १८१६','The Sugauli settlement followed war with the East India Company.|इस्ट इन्डिया कम्पनीसँगको युद्धपछि सुगौली सम्झौता भयो।','treaty'),
 ('1846–1951|सन् १८४६–१९५१','Rana prime ministers held hereditary power while Shah kings remained monarchs.|शाह राजा रहँदा राणा प्रधानमन्त्रीहरूले वंशानुगत सत्ता चलाए।','origins'),
 ('1923|सन् १९२३','The friendship treaty with Britain formally recognised Nepal’s independence.|बेलायतसँगको मैत्री सन्धिले नेपालको स्वतन्त्रता औपचारिक रूपमा स्वीकार गर्‍यो।','treaty')])
q('sequence','uk','Which came later: Gorkha’s valley conquests or formal Nepal–UK diplomatic relations?|गोरखाको उपत्यका विजय र नेपाल–बेलायत औपचारिक कूटनीतिक सम्बन्धमध्ये कुन पछि भयो?',
 'Formal Nepal–UK diplomatic relations|नेपाल–बेलायत औपचारिक कूटनीतिक सम्बन्ध;Gorkha’s valley conquests|गोरखाको उपत्यका विजय;Both occurred in the same year|दुवै एउटै वर्षमा भए;Neither occurred before 2008|दुवै सन् २००८ अघि भएनन्',
 'Formal relations began in 1816, after the eighteenth-century valley conquests. Compare the events as stages rather than a single founding date.|औपचारिक सम्बन्ध सन् १८१६ मा, अठारौँ शताब्दीको उपत्यका विजयपछि सुरु भयो। घटनालाई एउटै स्थापना मिति नभई चरणका रूपमा तुलना गर्नुहोस्।',
 'Nepal established its first overseas diplomatic mission in London in 1934, much later than the start of formal relations.|नेपालले पहिलो विदेशस्थित कूटनीतिक नियोग लन्डनमा सन् १९३४ मा स्थापना गर्‍यो, जुन औपचारिक सम्बन्ध सुरु भएको धेरै पछिको घटना हो।')
q('sugauli','treaty','The Sugauli settlement is best studied together with which earlier event?|सुगौली सम्झौतालाई कुन अघिल्लो घटनासँगै पढ्नु सबैभन्दा उपयुक्त हुन्छ?',
 'The Anglo-Nepalese War|अङ्ग्रेज–नेपाल युद्ध;The 1990 People’s Movement|सन् १९९० को जनआन्दोलन;The 2015 constitution|सन् २०१५ को संविधान;The 2026 House election|सन् २०२६ को प्रतिनिधिसभा चुनाव',
 'The settlement followed the Anglo-Nepalese War and shaped Nepal’s relations with the British. It belongs to nineteenth-century diplomacy.|सम्झौता अङ्ग्रेज–नेपाल युद्धपछि भयो र यसले बेलायतीसँगको सम्बन्धलाई आकार दियो। यो उन्नाइसौँ शताब्दीको कूटनीतिक घटना हो।',
 'A treaty’s signing and ratification can have different dates. This is why a careful timeline names the exact event.|सन्धिमा हस्ताक्षर र अनुमोदनका मिति फरक हुन सक्छन्। त्यसैले सावधानीपूर्वक बनाइएको कालक्रमले घटना स्पष्ट चिनाउँछ।')
q('rana','origins','During Rana rule, which distinction is essential?|राणा शासन पढ्दा कुन भिन्नता बुझ्नु आवश्यक छ?',
 'Shah kings remained, while Rana prime ministers controlled government|शाह राजा रहे, तर राणा प्रधानमन्त्रीले सरकार नियन्त्रण गरे;The presidency replaced the monarchy in 1846|सन् १८४६ मा राष्ट्रपतिले राजतन्त्रको स्थान लिए;Every prime minister was directly elected|हरेक प्रधानमन्त्री प्रत्यक्ष निर्वाचित थिए;The central bank chose the king|केन्द्रीय बैंकले राजा छान्थ्यो',
 'Hereditary Rana premiership and the Shah monarchy were different institutions. Holding the royal title did not mean controlling government.|वंशानुगत राणा प्रधानमन्त्री पद र शाह राजतन्त्र फरक संस्था थिए। राजाको उपाधि हुनु सरकार नियन्त्रण गर्नु बराबर थिएन।',
 'Following the title “king” alone can miss who actually exercised power; institutional history asks who made decisions.|“राजा” उपाधि मात्र पछ्याउँदा वास्तविक सत्ता कसले चलायो छुट्न सक्छ; संस्थागत इतिहासले निर्णय कसले गर्थ्यो भनी सोध्छ।')
q('recognition','treaty','What did the 1923 Nepal–Britain treaty recognise in writing?|सन् १९२३ को नेपाल–बेलायत सन्धिले लिखित रूपमा के स्वीकार गर्‍यो?',
 'Nepal’s independence|नेपालको स्वतन्त्रता;Nepal’s entry into the United Nations|संयुक्त राष्ट्रमा नेपालको प्रवेश;The end of the Shah monarchy|शाह राजतन्त्रको अन्त्य;The adoption of federal provinces|सङ्घीय प्रदेशको स्थापना',
 'The treaty explicitly recognised Nepal’s independence. It was a diplomatic milestone, not the creation of the later republic or federal system.|सन्धिले नेपालको स्वतन्त्रता स्पष्ट स्वीकार गर्‍यो। यो कूटनीतिक चरण थियो, पछिको गणतन्त्र वा सङ्घीय प्रणालीको स्थापना थिएन।',
 'Nepal and Britain’s formal relationship predates the 1923 treaty: relations had already begun in 1816.|नेपाल र बेलायतको औपचारिक सम्बन्ध सन् १९२३ को सन्धिभन्दा पुरानो हो: सम्बन्ध सन् १८१६ मै सुरु भएको थियो।')
q('institutions','college','What does Tri-Chandra’s establishment in 1918 help show about the Rana period?|सन् १९१८ मा त्रिचन्द्र स्थापना हुनुले राणा कालबारे के देखाउन मद्दत गर्छ?',
 'Educational institutions developed within a restrictive political system|सीमित राजनीतिक प्रणालीभित्र पनि शैक्षिक संस्था विकसित भए;Nepal had already become a republic|नेपाल गणतन्त्र भइसकेको थियो;Every person already had equal access to higher education|सबैको उच्च शिक्षामा समान पहुँच थियो;Tribhuvan University existed before the college|कलेजभन्दा पहिले त्रिभुवन विश्वविद्यालय थियो',
 'Institutional beginnings and equal public access are different questions. A college’s founding does not prove that everyone could attend.|संस्थाको सुरुवात र समान सार्वजनिक पहुँच फरक प्रश्न हुन्। कलेज स्थापना हुनुले सबैले पढ्न पाउँथे भन्ने प्रमाणित गर्दैन।',
 'Tri-Chandra College predates Tribhuvan University, founded in 1959; a college and a university are different institutional milestones.|त्रिचन्द्र कलेज सन् १९५९ मा स्थापित त्रिभुवन विश्वविद्यालयभन्दा पुरानो हो; कलेज र विश्वविद्यालय फरक संस्थागत चरण हुन्।')

period('democracy','Democracy, Panchayat and people’s movements|प्रजातन्त्र, पञ्चायत र जनआन्दोलन',
 '1951–2006|सन् १९५१–२००६','modern','wiki-democracy',
 'Trace elected government, royal rule, political movements and conflict.|निर्वाचित सरकार, राजाको शासन, राजनीतिक आन्दोलन र द्वन्द्वको क्रम बुझ्नुहोस्।',[
 ('1951 and 1959|सन् १९५१ र १९५९','Rana rule ended in 1951; the first elected parliamentary government followed in 1959.|सन् १९५१ मा राणा शासन अन्त्य भयो; सन् १९५९ मा पहिलो निर्वाचित संसदीय सरकार बन्यो।','origins'),
 ('1960–1990|सन् १९६०–१९९०','The 1960 royal takeover preceded the partyless Panchayat era.|सन् १९६० को शाही सत्ता ग्रहणपछि निर्दलीय पञ्चायत काल आयो।','parliament'),
 ('1990|सन् १९९०','The People’s Movement brought back multiparty politics under a constitutional monarchy.|जनआन्दोलनले संवैधानिक राजतन्त्रअन्तर्गत बहुदलीय राजनीति फर्कायो।','parliament'),
 ('1996–2006|सन् १९९६–२००६','Armed conflict and the 2006 movement preceded the peace agreement.|सशस्त्र द्वन्द्व र सन् २००६ को आन्दोलनपछि शान्ति सम्झौता भयो।','peace')])
q('parliament','accounts','Which example shows parliamentary oversight beginning with the 1959 elected House?|कुन उदाहरणले सन् १९५९ को निर्वाचित सदनसँगै संसदीय निगरानी सुरु भएको देखाउँछ?',
 'Provision for a Public Accounts Committee|सार्वजनिक लेखा समितिको व्यवस्था;Creation of UNMIN|अनमिनको स्थापना;Adoption of seven federal provinces|सात सङ्घीय प्रदेशको व्यवस्था;Declaration of the republic|गणतन्त्र घोषणा',
 'The House’s official account traces the Public Accounts Committee to 1959. Oversight concerns how public resources and decisions are examined.|सदनको आधिकारिक विवरणले सार्वजनिक लेखा समितिको सुरुवात सन् १९५९ मा राख्छ। निगरानीमा सार्वजनिक स्रोत र निर्णयको परीक्षण पर्छ।',
 'Parliamentary history includes committees and scrutiny of spending, not only elections and prime ministers.|संसदीय इतिहासमा चुनाव र प्रधानमन्त्री मात्र नभई समिति र खर्चको परीक्षण पनि पर्छ।')
q('takeover','parliament','What distinguishes the change in 1960 from the election of 1959?|सन् १९६० को परिवर्तन सन् १९५९ को चुनावभन्दा कसरी फरक थियो?',
 'The king dismissed the elected government and parliament|राजाले निर्वाचित सरकार र संसद् हटाए;The country joined the UN for the first time|देश पहिलोपटक संयुक्त राष्ट्रमा प्रवेश गर्‍यो;The Constituent Assembly declared a republic|संविधानसभाले गणतन्त्र घोषणा गर्‍यो;The first airline began operating|पहिलो वायुसेवा सुरु भयो',
 'The royal takeover ended the elected parliamentary government. The partyless Panchayat system belongs to the period that followed.|शाही सत्ता ग्रहणले निर्वाचित संसदीय सरकार अन्त्य गर्‍यो। त्यसपछि आएको कालमा निर्दलीय पञ्चायत प्रणाली पर्छ।',
 'The Nepali parliament’s historical account uses Bikram Sambat dates; comparing it with an English timeline requires checking the calendar.|नेपाली संसद्को ऐतिहासिक विवरणमा विक्रम संवत्का मिति छन्; अङ्ग्रेजी कालक्रमसँग तुलना गर्दा पात्रो जाँच्नुपर्छ।')
q('movement','parliament','Which statement correctly separates the 1990 and 2008 changes?|कुन कथनले सन् १९९० र २००८ का परिवर्तन सही छुट्याउँछ?',
 '1990 restored multiparty constitutional monarchy and 2008 declared a republic|सन् १९९० मा बहुदलीय संवैधानिक राजतन्त्र फर्कियो र सन् २००८ मा गणतन्त्र घोषणा भयो;Both changes abolished the monarchy|दुवै परिवर्तनले राजतन्त्र अन्त्य गरे;1990 introduced Rana rule|सन् १९९० मा राणा शासन सुरु भयो;2008 created the first Malla kingdom|सन् २००८ मा पहिलो मल्ल राज्य बन्यो',
 'Multiparty constitutional monarchy and a republic are different political arrangements. The movements and institutions should not be merged into one date.|बहुदलीय संवैधानिक राजतन्त्र र गणतन्त्र फरक राजनीतिक व्यवस्था हुन्। आन्दोलन र संस्थालाई एउटै मितिमा मिसाउनु हुँदैन।',
 'The 1990 constitutional arrangement included two parliamentary houses; changes in institutions can accompany changes in political rights.|सन् १९९० को संवैधानिक व्यवस्थामा संसद्का दुई सदन थिए; राजनीतिक अधिकारसँगै संस्थामा पनि परिवर्तन हुन सक्छ।')
q('un','un-entry','Which event places Nepal in a wider international story during the 1950s?|कुन घटनाले सन् १९५० को दशकमा नेपाललाई व्यापक अन्तर्राष्ट्रिय कथासँग जोड्छ?',
 'Admission to the United Nations in 1955|सन् १९५५ मा संयुक्त राष्ट्रको सदस्यता;The 1923 friendship treaty|सन् १९२३ को मैत्री सन्धि;The 2008 republic declaration|सन् २००८ को गणतन्त्र घोषणा;The 2015 constitution|सन् २०१५ को संविधान',
 'Nepal joined the United Nations on 14 December 1955. Diplomatic developments belong alongside domestic political changes in a timeline.|नेपाल १४ डिसेम्बर १९५५ मा संयुक्त राष्ट्रको सदस्य बन्यो। कालक्रममा कूटनीतिक विकासलाई आन्तरिक राजनीतिक परिवर्तनसँगै राख्नुपर्छ।',
 'Nepal established its permanent mission to the UN in New York in 1956, after admission the previous year.|अघिल्लो वर्ष सदस्यता पाएपछि नेपालले सन् १९५६ मा न्युयोर्कमा संयुक्त राष्ट्रका लागि स्थायी नियोग स्थापना गर्‍यो।')
q('peace-sequence','peace','Which sequence correctly places the 2006 peace agreement?|कुन क्रमले सन् २००६ को शान्ति सम्झौतालाई सही ठाउँमा राख्छ?',
 'Armed conflict, peace agreement, later constitutional transformation|सशस्त्र द्वन्द्व, शान्ति सम्झौता, पछिको संवैधानिक रूपान्तरण;Peace agreement, Rana rule, armed conflict|शान्ति सम्झौता, राणा शासन, सशस्त्र द्वन्द्व;Republic, Licchavi rule, peace agreement|गणतन्त्र, लिच्छवि शासन, शान्ति सम्झौता;2015 constitution, 1959 election, peace agreement|सन् २०१५ को संविधान, सन् १९५९ को चुनाव, शान्ति सम्झौता',
 'The November 2006 agreement followed the conflict. A peace agreement and the later writing of a new constitution are connected but distinct steps.|नोभेम्बर २००६ को सम्झौता द्वन्द्वपछि भयो। शान्ति सम्झौता र पछिको नयाँ संविधान लेखन जोडिएका तर फरक चरण हुन्।',
 'A peace agreement is a starting framework for a process; signing it does not instantly settle every question of justice or representation.|शान्ति सम्झौता प्रक्रियाको प्रारम्भिक आधार हो; हस्ताक्षर हुँदैमा न्याय वा प्रतिनिधित्वका सबै प्रश्न तुरुन्त समाधान हुँदैनन्।')

period('republic','Republic, constitution and federal Nepal|गणतन्त्र, संविधान र सङ्घीय नेपाल',
 '2006–2022|सन् २००६–२०२२','modern','wiki-constitution',
 'Connect the peace process with constitution writing and elected federal institutions.|शान्ति प्रक्रियालाई संविधान लेखन र निर्वाचित सङ्घीय संस्थासँग जोड्नुहोस्।',[
 ('2006–2008|सन् २००६–२००८','The peace agreement came before the elected Constituent Assembly declared a republic.|निर्वाचित संविधानसभाले गणतन्त्र घोषणा गर्नुअघि शान्ति सम्झौता भएको थियो।','republic'),
 ('20 September 2015|२० सेप्टेम्बर २०१५','The new constitution established the framework for federal democratic republican government.|नयाँ संविधानले सङ्घीय लोकतान्त्रिक गणतन्त्रात्मक शासनको आधार बनायो।','constitution'),
 ('2017|सन् २०१७','Local, provincial and federal elections put the new federal structure into practice.|स्थानीय, प्रादेशिक र सङ्घीय चुनावले नयाँ सङ्घीय संरचना कार्यान्वयनमा ल्याए।','federal-vote'),
 ('20 November 2022|२० नोभेम्बर २०२२','Federal and provincial elections renewed elected representation under the constitutional system.|सङ्घीय र प्रादेशिक चुनावले संवैधानिक प्रणालीअन्तर्गत निर्वाचित प्रतिनिधित्व नवीकरण गरे।','vote-2022'),
 ('Long-term rebuilding|दीर्घकालीन पुनर्निर्माण','Earthquake recovery and heritage conservation continued beyond the year of the 2015 disaster.|सन् २०१५ को भूकम्पपछि पुनर्निर्माण र सम्पदा संरक्षण पछिका वर्षसम्म जारी रहे।','heritage-2026')])
q('assembly-role','republic','Why does the Constituent Assembly belong in both constitutional and political history?|संविधानसभा संवैधानिक र राजनीतिक दुवै इतिहासमा किन पर्छ?',
 'It represented an elected body shaping the future state|यो भविष्यको राज्यको स्वरूप बनाउने निर्वाचित निकाय थियो;It was a hereditary palace council|यो वंशानुगत दरबार परिषद् थियो;It operated only as a bank|यो बैंकका रूपमा मात्र चल्थ्यो;It existed only in the Licchavi era|यो लिच्छवि कालमा मात्र थियो',
 'The elected Assembly declared a republic in 2008 and was central to constitution making. These roles connect representation with state transformation.|निर्वाचित सभाले सन् २००८ मा गणतन्त्र घोषणा गर्‍यो र संविधान निर्माणमा केन्द्रीय भूमिका खेल्यो। यसले प्रतिनिधित्व र राज्य रूपान्तरण जोड्छ।',
 'Declaring a republic and completing a constitution are separate milestones; Nepal’s new constitution followed in 2015.|गणतन्त्र घोषणा र संविधान पूरा गर्नु अलग चरण हुन्; नेपालको नयाँ संविधान सन् २०१५ मा आयो।')
q('three-levels','constitution-text','Which example reflects the federal structure set out in 2015?|कुन उदाहरणले सन् २०१५ मा तय भएको सङ्घीय संरचना देखाउँछ?',
 'Local, provincial and federal governments with assigned powers|तोकिएका अधिकारसहित स्थानीय, प्रदेश र सङ्घीय सरकार;One hereditary prime minister controlling all posts|सबै पद नियन्त्रण गर्ने एक वंशानुगत प्रधानमन्त्री;Seven independent countries|सात स्वतन्त्र देश;A return to medieval city kingdoms|मध्यकालीन नगर राज्यमा फिर्ती',
 'The constitution distributes government across three levels. Provinces are parts of one federal state, not separate sovereign countries.|संविधानले सरकारलाई तीन तहमा बाँड्छ। प्रदेश एउटै सङ्घीय राज्यका भाग हुन्, अलग सार्वभौम देश होइनन्।',
 'Reading a constitution involves its schedules as well as its articles: schedules set out lists of government powers.|संविधान पढ्दा धारासँगै अनुसूची पनि हेर्नुपर्छ: अनुसूचीमा सरकारी अधिकारका सूची हुन्छन्।')
q('elections','federal-vote','What made the 2017 elections significant after the 2015 Constitution?|सन् २०१५ को संविधानपछि सन् २०१७ का चुनाव किन महत्त्वपूर्ण थिए?',
 'They helped implement the new federal structure|तिनले नयाँ सङ्घीय संरचना कार्यान्वयनमा मद्दत गरे;They first introduced the Rana premiership|तिनले पहिलोपटक राणा प्रधानमन्त्री पद सुरु गरे;They ended the Licchavi dynasty|तिनले लिच्छवि वंश अन्त्य गरे;They founded the East India Company|तिनले इस्ट इन्डिया कम्पनी स्थापना गरे',
 'The UN described the elections as an important step in implementing the federal structure. A legal framework needs institutions and elected representatives.|संयुक्त राष्ट्रले चुनावलाई सङ्घीय संरचना कार्यान्वयनको महत्त्वपूर्ण चरण भन्यो। कानुनी आधारलाई संस्था र निर्वाचित प्रतिनिधि चाहिन्छन्।',
 'Constitution-making and elections answer different questions: the first sets rules, while elections choose representatives under them.|संविधान निर्माण र चुनावले फरक प्रश्नको उत्तर दिन्छन्: पहिलोले नियम बनाउँछ, चुनावले ती नियमअन्तर्गत प्रतिनिधि छान्छ।')
q('women','presidency','Which milestone is associated with Bidya Devi Bhandari in 2015?|सन् २०१५ मा विद्यादेवी भण्डारीसँग कुन महत्त्वपूर्ण घटना जोडिन्छ?',
 'Becoming Nepal’s first woman president|नेपालको पहिलो महिला राष्ट्रपति बन्नु;Becoming the first Rana prime minister|पहिलो राणा प्रधानमन्त्री बन्नु;Signing the Sugauli Treaty|सुगौली सन्धिमा हस्ताक्षर गर्नु;Founding the Licchavi dynasty|लिच्छवि वंश स्थापना गर्नु',
 'Bhandari became the second president of the republic and the first woman to hold the office. Presidency and premiership are different positions.|भण्डारी गणतन्त्रको दोस्रो राष्ट्रपति र उक्त पदमा पुग्ने पहिलो महिला बन्नुभयो। राष्ट्रपति र प्रधानमन्त्री फरक पद हुन्।',
 'The presidency began with the republic in 2008; it is a much newer institution than Nepal’s earlier monarchy.|राष्ट्रपति संस्था सन् २००८ को गणतन्त्रसँगै सुरु भयो; यो नेपालको पुरानो राजतन्त्रभन्दा धेरै नयाँ संस्था हो।')
q('recovery','heritage-2026','Why does a history of the 2015 earthquake continue into later years?|सन् २०१५ को भूकम्पको इतिहास पछिका वर्षसम्म किन फैलिन्छ?',
 'Rebuilding and conservation are continuing processes|पुनर्निर्माण र संरक्षण निरन्तर प्रक्रिया हुन्;All recovery ended on the day of the earthquake|भूकम्पकै दिन सबै पुनःस्थापना सकियो;Old monuments never require repairs|पुराना स्मारकलाई कहिल्यै मर्मत चाहिँदैन;Only the disaster date has historical meaning|विपद्को मितिको मात्र ऐतिहासिक अर्थ हुन्छ',
 'UNESCO reported continuing conservation coordination in 2026. Recovery includes communities, skills and decisions made long after the initial disaster.|युनेस्कोले सन् २०२६ मा पनि संरक्षण समन्वय जारी रहेको बतायो। पुनःस्थापनामा विपद्पछिका समुदाय, सीप र निर्णय पनि पर्छन्।',
 'A restored monument preserves heritage through new work, so its visible materials may have several different dates.|पुनःस्थापित स्मारकमा नयाँ कामबाट सम्पदा जोगाइन्छ; त्यसैले देखिने सामग्री विभिन्न मितिका हुन सक्छन्।')

period('today','Recent Nepal: a dated view of the present|हालको नेपाल: मितिसहित वर्तमानको झलक',
 '2023–22 September 2026|सन् २०२३–२२ सेप्टेम्बर २०२६','modern','wiki-parliament',
 'Read recent transitions, the 2026 election and current challenges with dated sources.|हालका परिवर्तन, सन् २०२६ को चुनाव र वर्तमान चुनौती मिति भएका स्रोतबाट पढ्नुहोस्।',[
 ('13 March 2023|१३ मार्च २०२३','Ramchandra Paudel took office as president.|रामचन्द्र पौडेलले राष्ट्रपति पद सम्हाल्नुभयो।','president-2023'),
 ('September 2025|सेप्टेम्बर २०२५','After youth-led protests, an interim government led by Sushila Karki prepared for an election.|युवाको नेतृत्वका प्रदर्शनपछि सुशीला कार्की नेतृत्वको अन्तरिम सरकारले चुनावको तयारी गर्‍यो।','karki-2025'),
 ('5 March 2026|५ मार्च २०२६','The House of Representatives election was held on 5 March.|५ मार्चमा प्रतिनिधिसभाको चुनाव भयो।','election-2026'),
 ('27 March 2026|२७ मार्च २०२६','Balendra Shah took office as prime minister on 27 March.|२७ मार्चमा बालेन्द्र शाहले प्रधानमन्त्री पद सम्हाल्नुभयो।','shah-2026'),
 ('4 September 2026|४ सेप्टेम्बर २०२६','The UN launched a flood response appeal supporting Nepal’s government-led relief effort.|संयुक्त राष्ट्रले नेपाल सरकारको नेतृत्वको राहत प्रयासलाई सघाउने बाढी प्रतिकार्य अपिल सुरु गर्‍यो।','floods-2026'),
 ('As of 22 September 2026|२२ सेप्टेम्बर २०२६ सम्म','The UN listed LDC graduation for 24 November 2026 as scheduled, not already completed.|संयुक्त राष्ट्रले २४ नोभेम्बर २०२६ को अतिकम विकसित मुलुकबाट स्तरोन्नतिलाई तय भएको, सम्पन्न नभइसकेको घटनाका रूपमा राखेको थियो।','ldc')])
q('president','president-2023','Who took office as Nepal’s president on 13 March 2023?|१३ मार्च २०२३ मा नेपालको राष्ट्रपति पद कसले सम्हाल्नुभयो?',
 'Ramchandra Paudel|रामचन्द्र पौडेल;Ram Baran Yadav|रामवरण यादव;Bidya Devi Bhandari|विद्यादेवी भण्डारी;Sushila Karki|सुशीला कार्की',
 'The president’s official biography records the start of Paudel’s presidency on 13 March 2023. A dated question remains clear when offices later change.|राष्ट्रपतिको आधिकारिक जीवनीमा पौडेलको कार्यकाल १३ मार्च २०२३ मा सुरु भएको छ। पद पछि बदलिँदा पनि मिति भएको प्रश्न स्पष्ट रहन्छ।',
 'A biography can record several public roles across one person’s life; an office and the date it was held must be read together.|जीवनीमा एउटै व्यक्तिका जीवनभरिका विभिन्न सार्वजनिक भूमिका हुन सक्छन्; पद र त्यसमा रहेको मिति सँगै पढ्नुपर्छ।')
q('interim','karki-2025','Who delivered Nepal’s Constitution Day address as interim prime minister on 19 September 2025?|१९ सेप्टेम्बर २०२५ मा अन्तरिम प्रधानमन्त्रीका रूपमा नेपालको संविधान दिवसको सम्बोधन कसले गर्नुभयो?',
 'Sushila Karki|सुशीला कार्की;Bidya Devi Bhandari|विद्यादेवी भण्डारी;Ramchandra Paudel|रामचन्द्र पौडेल;Manadeva|मानदेव',
 'The address published by UNDP is attributed to Prime Minister Sushila Karki and discusses preparations for the March 2026 House election.|युएनडीपीले प्रकाशित गरेको सम्बोधन प्रधानमन्त्री सुशीला कार्कीको हो र यसमा मार्च २०२६ को प्रतिनिधिसभा चुनावको तयारी उल्लेख छ।',
 'The same address labels 19 September 2025 as Constitution Day 2082 BS, showing two calendars describing one occasion.|त्यही सम्बोधनमा १९ सेप्टेम्बर २०२५ लाई २०८२ सालको संविधान दिवस भनिएको छ; दुई पात्रोले एउटै अवसर जनाउँछन्।')
q('poll','election-2026','According to UNDP’s final report, when was Nepal’s 2026 House of Representatives election held?|युएनडीपीको अन्तिम प्रतिवेदनअनुसार सन् २०२६ को नेपालको प्रतिनिधिसभा चुनाव कहिले भयो?',
 '5 March 2026|५ मार्च २०२६;27 March 2026|२७ मार्च २०२६;19 September 2025|१९ सेप्टेम्बर २०२५;24 November 2026|२४ नोभेम्बर २०२६',
 'The report records polling on 5 March 2026. The election date should be distinguished from the later date a prime minister took office.|प्रतिवेदनले ५ मार्च २०२६ मा मतदान भएको बताउँछ। चुनावको मिति र पछि प्रधानमन्त्रीले पद सम्हालेको मिति छुट्याउनुपर्छ।',
 'The 275-member House combines 165 constituency seats with 110 proportional-representation seats.|२७५ सदस्यीय प्रतिनिधिसभामा १६५ निर्वाचन क्षेत्रका र ११० समानुपातिक प्रतिनिधित्वका सिट छन्।')
q('premier','shah-2026','Whose assumption of Nepal’s premiership was officially congratulated on 27 March 2026?|२७ मार्च २०२६ मा नेपालको प्रधानमन्त्री पद सम्हालेकोमा आधिकारिक बधाई कसलाई दिइयो?',
 'Balendra Shah|बालेन्द्र शाह;Jung Bahadur Rana|जङ्गबहादुर राणा;Bishweshwar Prasad Koirala|विश्वेश्वरप्रसाद कोइराला;King Tribhuvan|राजा त्रिभुवन',
 'Japan’s foreign ministry published congratulations on Balendra Shah’s assumption of office on 27 March 2026, providing a dated diplomatic record.|जापानको परराष्ट्र मन्त्रालयले २७ मार्च २०२६ मा बालेन्द्र शाहले पद सम्हालेकोमा बधाई प्रकाशित गर्‍यो, जुन मितिसहितको कूटनीतिक अभिलेख हो।',
 'Diplomatic congratulations are also primary sources: they can help establish when a change of government was recognised.|कूटनीतिक बधाई पनि प्राथमिक स्रोत हुन्: तिनले सरकार परिवर्तन कहिले स्वीकार गरियो भन्ने स्थापित गर्न मद्दत गर्छन्।')
q('scheduled','ldc','As reviewed on 22 September 2026, how should Nepal’s LDC graduation on 24 November 2026 be described?|२२ सेप्टेम्बर २०२६ को समीक्षाअनुसार २४ नोभेम्बर २०२६ को नेपालको अतिकम विकसित मुलुकबाट स्तरोन्नतिलाई कसरी वर्णन गर्नुपर्छ?',
 'A scheduled future milestone|तय भएको भविष्यको महत्त्वपूर्ण चरण;An event already completed in 2025|सन् २०२५ मै पूरा भएको घटना;The date of the first Malla kingdom|पहिलो मल्ल राज्यको मिति;The 2026 polling day|सन् २०२६ को मतदान दिन',
 'The UN portal lists graduation as scheduled for 24 November 2026. That date is after this content’s review date, so it is not recorded as completed.|संयुक्त राष्ट्रको पोर्टलमा स्तरोन्नति २४ नोभेम्बर २०२६ का लागि तय छ। त्यो मिति यस सामग्रीको समीक्षा मितिपछि भएकाले सम्पन्न भएको लेखिएको छैन।',
 'A good timeline can contain plans, but it labels them clearly so that a target date is not mistaken for an accomplished event.|राम्रो कालक्रममा योजना पनि हुन सक्छ, तर लक्ष्य मितिलाई सम्पन्न घटना नठानियोस् भनेर स्पष्ट चिनाइन्छ।')

def write(path,value):
    path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def translations(root):
    catalog=json.loads((root/'backend/content/nepali-translations.json').read_text(encoding='utf-8'))
    for en,ne in TRANSLATIONS.items(): catalog['entries'].setdefault(en,ne)
    for folder in ['backend/content','mobile/assets']: write(root/folder/'nepali-translations.json',catalog)

def expand(root, chapters, questions):
    assert len(QUESTIONS)==30 and len(CHAPTERS)==6
    assert not ({q['id'] for q in QUESTIONS}&{q['id'] for q in questions})
    for q in QUESTIONS:
        assert len(set(q['choices']))==4 and len(q['explanation'])>60
    chapters.extend(CHAPTERS)
    write(root/'backend/content/chronicle-questions.json',QUESTIONS)
    write(root/'backend/content/chronicle-sources.json',{key:dict(title=v[0],publisher=v[1],url=v[2],checked=REVIEWED) for key,v in SOURCES.items()})
    translations(root)
    return questions+QUESTIONS

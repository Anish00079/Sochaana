"""Additive regional/social history catalogue. English and Nepali are authored together.
Stable question IDs and seeded choice order preserve device progress on regeneration.
"""
import json
import random
from collections import Counter

TRANSLATIONS = {}
CHAPTERS = []
QUESTIONS = []


def t(pair):
    en, ne = pair.split('|', 1)
    TRANSLATIONS[en] = ne
    return en


SOURCES = {
 'tilaurakot': ('Tilaurakot conservation and nomination planning', 'UNESCO', 'https://whc.unesco.org/document/185683'),
 'tilaurakot2025': ('Decision 47 COM 8B.19, 2025', 'UNESCO World Heritage Committee', 'https://whc.unesco.org/en/decisions/8953'),
 'ramagrama': ('Archaeological explorations at Ramagrama', 'UNESCO', 'https://www.unesco.org/en/articles/new-archaeological-explorations-ramagrama-begin'),
 'lumbini': ('Lumbini', 'UNESCO World Heritage Centre', 'https://whc.unesco.org/en/list/666/'),
 'janakpur': ('Janakpur', 'Nepal Tourism Board', 'https://ntb.gov.np/janakpur'),
 'janaki': ('Ram Janaki Temple: tentative-list submission', 'Department of Archaeology / UNESCO', 'https://whc.unesco.org/en/tentativelists/5261/'),
 'mithila': ('Mithila Art', 'Nepal Tourism Board', 'https://ntb.gov.np/mithila-art'),
 'vivah': ('Janakpur and Vivah Panchami', 'Nepal Tourism Board', 'https://ntb.gov.np/en/janakpur-and-vivah-panchami'),
 'dharan': ('Dharan: municipal introduction', 'Dharan Submetropolitan City', 'https://www.dharan.gov.np/ne/node?page_id=4996&qt-qtabs=1'),
 'dharan-markets': ('Dharan filming destination: historical background', 'Film Development Board, Nepal', 'https://www.film.gov.np/destination/36'),
 'dadeldhura': ('Dadeldhura district introduction', 'District Administration Office, Dadeldhura', 'https://daodadeldhura.moha.gov.np/index.php/page/district-information'),
 'ajaymeru': ('Ajayameru rural municipality introduction', 'Ajayameru Rural Municipality', 'https://ajayamerumun.gov.np/node/48'),
 'doti': ('Shaileshwari, Doti', 'Nepal Tourism Board', 'https://ntb.gov.np/shaileshwari--doti-'),
 'lo': ('Lo Manthang: tentative-list submission', 'Department of Archaeology / UNESCO', 'https://whc.unesco.org/en/tentativelists/5256/'),
 'sinja': ('Sinja Valley: tentative-list submission', 'Department of Archaeology / UNESCO', 'https://whc.unesco.org/en/tentativelists/5263/'),
 'tansen': ('Tansen: tentative-list submission', 'Department of Archaeology / UNESCO', 'https://whc.unesco.org/en/tentativelists/5262/'),
 'kamaiya': ('Fifty years of ILO in Nepal', 'International Labour Organization', 'https://www.ilo.org/sites/default/files/wcmsp5/groups/public/%40asia/%40ro-bangkok/%40ilo-kathmandu/documents/publication/wcms_539492.pdf'),
 'bonded': ('Hope and better prospects for a former bonded labourer', 'International Labour Organization', 'https://www.ilo.org/resource/article/hope-and-better-prospects-former-bonded-labourer-nepal'),
 'liberation': ('Bridge Project Phase II in Nepal', 'International Labour Organization', 'https://www.ilo.org/resource/news/ilo-launches-phase-ii-bridge-project-continue-its-support-addressing-forced'),
 'tu': ('About Tribhuvan University', 'Tribhuvan University', 'https://tu.edu.np/pages/about-us-2'),
 'college': ('History of higher education', 'Tribhuvan University Alumni Association', 'https://portal.tu.edu.np/publications/242/TUAANMagazineFinal3.42mb_2024_06_18_07_46_49.pdf'),
 'press': ('Gorkhapatra anniversary: founding records', 'Gorkhapatra Corporation', 'https://gorkhapatraonline.com/index.php/categories/gorkhapatra-123-anniversary'),
 'press-archive': ('Historic issues of Gorkhapatra', 'Gorkhapatra Corporation', 'https://www.gorkhapatraonline.com/categories/gorkhapatra-history'),
 'bank': ('Nepal Bank in brief', 'Nepal Bank Limited', 'https://www.nepalbank.com.np/introduction/nbl-in-brief'),
 'bank-history': ('Founding history of Nepal Bank', 'Nepal Bank Limited', 'https://www.nepalbank.com.np/history'),
 'nrb': ('About Nepal Rastra Bank', 'Nepal Rastra Bank', 'https://www.nrb.org.np/about/'),
 'constitution': ('Constitution of Nepal, 2015', 'Nepal Law Commission', 'https://lawcommission.gov.np/content/13437/'),
 'constitution-text': ('Constitution of Nepal: text', 'Comparative Constitutions Project', 'https://www.constituteproject.org/constitution/Nepal_2015'),
 'indigenous': ('Nepal ratifies Convention 169', 'International Labour Organization', 'https://www.ilo.org/resource/news/nepal-ratifies-ilo-convention-indigenous-and-tribal-peoples-rights'),
 'local-women': ('Nepal: women in local government', 'UN Women', 'https://localgov.unwomen.org/country/NPL'),
 'badi': ('Laxmi Badi and local leadership', 'UN Women', 'https://www.unwomen.org/en/news/stories/2021/3/what-leadership-looks-like-laxmi-badi'),
 'aviation': ('Aviation history in brief', 'Civil Aviation Authority of Nepal', 'https://caanepal.gov.np/storage/app/uploads/public/5c9/a1b/b87/5c9a1bb87104e976759641.pdf'),
 'airline': ('Corporate history', 'Nepal Airlines Corporation', 'https://www.nepalairlines.com.np/corporate-overview'),
 'caan': ('About CAAN', 'Civil Aviation Authority of Nepal', 'https://caanepal.gov.np/about/about-us'),
 'peace': ('Security Council welcomes the 2006 peace agreement', 'United Nations', 'https://press.un.org/en/2006/sc8883.doc.htm'),
 'unmin': ('Security Council Resolution 1740 (2007)', 'United Nations Security Council', 'https://digitallibrary.un.org/record/593436?ln=en'),
 'republic': ('Nepal statement at the General Assembly, 2008', 'United Nations', 'https://www.un.org/en/ga/63/generaldebate/nepal.shtml'),
}


def chapter(slug, name, era, theme, photo, regions):
    CHAPTERS.append(dict(id='coverage-'+slug, name=t(name), parent_id='history',
        description=t('Five sourced questions with explanations|व्याख्यासहित स्रोतमा आधारित पाँच प्रश्न'),
        eraId=era, era=next(e['period'] for e in __import__('history_atlas').ERAS if e['id']==era), theme=theme, group='coverage',
        image='/media/photos/'+photo+'.jpg' if photo else None, regions=regions, questionCount=5))


def q(uid, source, prompt, options, explanation, kind='history'):
    cid = CHAPTERS[-1]['id']
    qid = 'np-'+cid+'-'+uid
    options = [t(v) for v in options.split(';')]
    answer = options[0]
    random.Random(qid).shuffle(options)
    prompt, explanation = t(prompt), t(explanation)
    title, publisher, url = SOURCES[source]
    QUESTIONS.append(dict(id=qid, category=cid, prompt=prompt, choices=options,
        correct=options.index(answer), explanation=explanation,
        lesson=prompt+'\n\n'+explanation, source=url, kind=kind, difficulty=2,
        image=None, alt=None, credit=None, eraId=CHAPTERS[-1]['eraId'],
        theme=CHAPTERS[-1]['theme'], facts=[dict(text=explanation, title=title,
        publisher=publisher, url=url, attribution='SochaaNaa! original editorial notes',
        sourceNote='Checked 22 September 2026. Dates are CE unless marked BS or BCE. Traditions are labelled; tentative listing does not mean World Heritage inscription.')]))


chapter('early-terai','Early Terai: archaeology beyond one monument|प्राचीन तराई: एउटै स्मारकभन्दा परको पुरातत्त्व','ancient','Evidence & archaeology','lumbini',['Lumbini'])
q('planned','tilaurakot','What do fortifications and settlement remains at Tilaurakot help historians study?|तिलौराकोटका किल्ला र बस्तीका अवशेषले इतिहासकारलाई के अध्ययन गर्न मद्दत गर्छन्?',
 'Ancient urban organisation|प्राचीन नगर व्यवस्था;Rana cabinet appointments|राणा मन्त्रिमण्डलका नियुक्ति;Modern air routes|आधुनिक हवाई मार्ग;Federal election results|सङ्घीय निर्वाचन परिणाम',
 'The archaeological remains show a planned, fortified settlement; they provide evidence about how an ancient town was organised.|पुरातात्त्विक अवशेषले योजनाबद्ध र किल्लाले घेरिएको बस्ती देखाउँछन्। तिनले प्राचीन नगरको व्यवस्थाबारे प्रमाण दिन्छन्।')
q('deferred','tilaurakot2025','What did UNESCO decide about the Tilaurakot nomination in 2025?|सन् २०२५ मा युनेस्कोले तिलौराकोटको मनोनयनबारे के निर्णय गर्‍यो?',
 'Defer examination for further work|थप कामका लागि विचार स्थगित गर्ने;Inscribe it immediately|तुरुन्त सूचीमा राख्ने;Remove Lumbini from the List|लुम्बिनीलाई सूचीबाट हटाउने;Declare all excavations complete|सबै उत्खनन पूरा भएको घोषणा गर्ने',
 'The 2025 committee decision requested further investigation and stronger dating evidence; nomination and inscription are different stages.|सन् २०२५ को निर्णयले थप अनुसन्धान र बलियो काल निर्धारणको प्रमाण माग्यो। मनोनयन र सूचीकरण फरक चरण हुन्।')
q('survey','ramagrama','At Ramagrama, what did geophysical surveys reveal around the stupa?|रामग्राममा भूभौतिक सर्वेक्षणले स्तूप वरिपरि के देखायो?',
 'Buried structures of a larger complex|ठूलो परिसरका जमिनमुनिका संरचना;A Rana railway station|राणाकालीन रेल स्टेसन;A modern airport runway|आधुनिक विमानस्थलको धावनमार्ग;A seventeenth-century printing press|सत्रौँ शताब्दीको छापाखाना',
 'UNESCO reports a monastic complex and a brick-edged tank below ground, showing that the visible stupa is part of a wider site.|युनेस्कोले जमिनमुनि विहार परिसर र इँटाले घेरिएको पोखरी रहेको जनाएको छ। देखिने स्तूप फराकिलो स्थलको अंश हो।')
q('risk','ramagrama','Why map buried archaeology before building visitor facilities?|पर्यटक सुविधा बनाउनुअघि जमिनमुनिको पुरातत्त्वको नक्सा किन बनाउने?',
 'To protect remains from construction damage|निर्माणबाट अवशेष जोगाउन;To replace excavation records with legends|उत्खनन अभिलेखलाई कथाले बदल्न;To assign every object the same date|हरेक वस्तुको एउटै मिति तोक्न;To prove every tradition literally|हरेक परम्परालाई अक्षरशः प्रमाणित गर्न',
 'Ramagrama risk mapping identifies vulnerable remains so development can be planned without destroying irreplaceable historical evidence.|रामग्रामको जोखिम नक्साले संवेदनशील अवशेष पहिचान गर्छ। यसले अपूरणीय ऐतिहासिक प्रमाण नष्ट नगरी विकास योजना बनाउन सघाउँछ।')
q('pillar','lumbini','Which kind of evidence at Lumbini directly records an ancient royal visit?|लुम्बिनीमा कुन प्रमाणले प्राचीन राजकीय भ्रमण अभिलेखित गर्छ?',
 'The inscription on Ashoka’s pillar|अशोक स्तम्भको अभिलेख;A recent travel advertisement|हालको यात्रा विज्ञापन;A modern bus timetable|आधुनिक बसको समयतालिका;A contemporary hotel register|हालको होटल दर्ता पुस्तिका',
 'The pillar inscription records Ashoka’s visit. An inscription is material evidence, distinct from a later retelling of an event.|स्तम्भको अभिलेखले अशोकको भ्रमण उल्लेख गर्छ। अभिलेख भौतिक प्रमाण हो र पछिको पुनर्कथनभन्दा फरक हुन्छ।')

chapter('mithila','Mithila: places, art and memory|मिथिला: स्थल, कला र स्मृति','cross-era','Art & heritage','janakpur',['Madhesh'])
q('centre','janakpur','Which city is a major centre of Mithila culture in Nepal?|नेपालमा मिथिला संस्कृतिको प्रमुख केन्द्र कुन सहर हो?',
 'Janakpur|जनकपुर;Jumla|जुम्ला;Lo Manthang|लोमान्थाङ;Dipayal|दिपायल',
 'Janakpur connects Mithila cultural life with pilgrimage, artistic practice and the historical landscape of Nepal’s southern plains.|जनकपुरले मिथिलाको सांस्कृतिक जीवनलाई तीर्थयात्रा, कलात्मक अभ्यास र नेपालको दक्षिणी मैदानको ऐतिहासिक भू-दृश्यसँग जोड्छ।')
q('tradition','janaki','How should Sita’s association with Janakpur be presented in a history quiz?|इतिहास क्विजमा जनकपुरसँग सीताको सम्बन्धलाई कसरी प्रस्तुत गर्नुपर्छ?',
 'As a religious and literary tradition|धार्मिक र साहित्यिक परम्पराका रूपमा;As a dated modern census finding|मिति तोकिएको आधुनिक जनगणनाको नतिजाका रूपमा;As proof of a twentieth-century battle|बीसौँ शताब्दीको युद्धको प्रमाणका रूपमा;As a surviving royal birth certificate|सुरक्षित राजकीय जन्मदर्ताका रूपमा',
 'The Janaki Temple submission attributes the association to religious literature. Reverence and archaeological dating answer different questions.|जानकी मन्दिरको विवरणले यो सम्बन्ध धार्मिक साहित्यसँग जोड्छ। आस्था र पुरातात्त्विक काल निर्धारणले फरक प्रश्नको उत्तर दिन्छन्।','belief')
q('layers','janaki','Why distinguish a sacred site’s traditions from its present architecture?|पवित्र स्थलको परम्परा र हालको वास्तुकलालाई किन छुट्याउने?',
 'The surviving building may be much later|अहिलेको भवन धेरै पछिको हुन सक्छ;All buildings have the same age|सबै भवनको उमेर उस्तै हुन्छ;Tradition always dates every brick|परम्पराले हरेक इँटाको मिति तोक्छ;Repairs erase all cultural meaning|मर्मतले सबै सांस्कृतिक अर्थ मेटाउँछ',
 'The Janaki Temple description distinguishes older associations from later architecture; the age of a building is not the age of every story.|जानकी मन्दिरको विवरणले पुराना सम्बन्ध र पछिको वास्तुकला छुट्याउँछ। भवनको उमेर हरेक कथाको उमेर होइन।')
q('painting','mithila','Which practice is especially associated with Mithila visual heritage?|मिथिलाको दृश्य सम्पदासँग कुन अभ्यास विशेष रूपमा सम्बन्धित छ?',
 'Mithila painting|मिथिला चित्रकला;Tibetan block printing alone|तिब्बती काठे छपाइ मात्र;European oil portraiture alone|युरोपेली तेलचित्र मात्र;Industrial aircraft design|औद्योगिक विमान डिजाइन',
 'Mithila painting is part of the region’s living artistic heritage, bringing everyday life and cultural themes into visual expression.|मिथिला चित्रकला यस क्षेत्रको जीवन्त कलात्मक सम्पदा हो। यसले दैनिक जीवन र सांस्कृतिक विषयलाई दृश्य अभिव्यक्ति दिन्छ।')
q('festival','vivah','What does Vivah Panchami commemorate in the Janakpur tradition?|जनकपुरको परम्परामा विवाह पञ्चमीले के सम्झाउँछ?',
 'The marriage of Sita and Rama|सीता र रामको विवाह;The Sugauli Treaty|सुगौली सन्धि;The founding of Nepal Rastra Bank|नेपाल राष्ट्र बैंकको स्थापना;The 1959 election|सन् १९५९ को निर्वाचन',
 'Vivah Panchami celebrates Sita and Rama’s marriage in religious tradition; it is not a modern political anniversary.|विवाह पञ्चमीले धार्मिक परम्परामा सीता र रामको विवाह मनाउँछ। यो आधुनिक राजनीतिक वार्षिकोत्सव होइन।','belief')

chapter('east','Eastern hills: Vijayapur and Dharan|पूर्वी पहाड: विजयपुर र धरान','cross-era','Regional kingdoms','wiki-kirat',['Koshi'])
q('vijayapur','dharan','Dharan’s municipal account identifies which place as a former Kirat capital?|धरानको नगर परिचयले कुन स्थानलाई पहिलेको किरात राजधानी भन्छ?',
 'Vijayapur|विजयपुर;Hanuman Dhoka|हनुमानढोका;Sinja|सिँजा;Tansen|तानसेन',
 'The municipal introduction describes Vijayapur above Dharan as a former Kirat capital. This eastern history extends beyond valley dynasties.|नगर परिचयले धरानमाथिको विजयपुरलाई पहिलेको किरात राजधानी भन्छ। यो पूर्वी इतिहास उपत्यकाका वंशभन्दा व्यापक छ।')
q('district','dharan','Which district connects Dharan and Vijayapur’s historical landscape?|धरान र विजयपुरको ऐतिहासिक भू-दृश्य कुन जिल्लामा पर्छ?',
 'Sunsari|सुनसरी;Bara|बारा;Jumla|जुम्ला;Dadeldhura|डडेल्धुरा',
 'Dharan is in Sunsari in eastern Nepal. Locating historical centres helps prevent treating Kathmandu’s story as the whole country’s past.|धरान पूर्वी नेपालको सुनसरीमा पर्छ। ऐतिहासिक केन्द्रको स्थान बुझ्दा काठमाडौँको कथालाई मात्र देशको सम्पूर्ण अतीत मान्ने भूलबाट बचिन्छ।')
q('old-market','dharan-markets','Which ruler is associated with Dharan’s Chandra Nagar market in 1901?|सन् १९०१ मा धरानको चन्द्रनगर बजारसँग कुन शासक जोडिन्छन्?',
 'Chandra Shumsher|चन्द्र शमशेर;Pratap Malla|प्रताप मल्ल;Manadeva|मानदेव;Prithvi Narayan Shah|पृथ्वीनारायण शाह',
 'The Film Development Board’s historical account links Chandra Shumsher to Chandra Nagar, the old market, in 1901.|चलचित्र विकास बोर्डको ऐतिहासिक विवरणले सन् १९०१ को पुरानो बजार चन्द्रनगरलाई चन्द्र शमशेरसँग जोड्छ।')
q('new-market','dharan-markets','Which Dharan market development is dated to 1937 in the government account?|सरकारी विवरणमा धरानको कुन बजार विकास सन् १९३७ मा भएको भनिन्छ?',
 'Juddha Nagar|जुद्धनगर;Chandra Nagar’s initial founding|चन्द्रनगरको प्रारम्भिक स्थापना;A Licchavi palace|लिच्छवि दरबार;The medieval city of Lo|मध्यकालीन लो सहर',
 'The account dates Juddha Nagar, the new market, to 1937, distinguishing it from the earlier Chandra Nagar development.|विवरणले नयाँ बजार जुद्धनगरलाई सन् १९३७ मा राख्छ र यसलाई पहिलेको चन्द्रनगरको विकासभन्दा छुट्याउँछ।')
q('compare','dharan','When a local account combines sacred stories and inscriptions, what should a learner do?|स्थानीय विवरणमा धार्मिक कथा र अभिलेख मिसिँदा विद्यार्थीले के गर्नुपर्छ?',
 'Identify which claim each kind of evidence supports|कुन प्रमाणले कुन दाबी समर्थन गर्छ छुट्याउने;Treat every story as an exact date|हरेक कथालाई ठ्याक्कै मिति मान्ने;Discard every local source|सबै स्थानीय स्रोत त्याग्ने;Assume all sites belong to one dynasty|सबै स्थल एउटै वंशका ठान्ने',
 'Dharan’s introduction includes both sacred narratives and historical references. Comparing source types preserves meaning without inventing certainty.|धरानको परिचयमा धार्मिक कथा र ऐतिहासिक सन्दर्भ दुवै छन्। स्रोतका प्रकार तुलना गर्दा अनावश्यक निश्चितता नथपी अर्थ बुझ्न सकिन्छ।')

chapter('farwest','Far-western heritage: forts and communities|सुदूरपश्चिमको सम्पदा: किल्ला र समुदाय','cross-era','Regional kingdoms',None,['Sudurpashchim'])
q('forts','dadeldhura','Which pair of historical sites is identified in Dadeldhura’s district introduction?|डडेल्धुराको जिल्ला परिचयमा कुन ऐतिहासिक स्थलको जोडी उल्लेख छ?',
 'Ajaymerukot and Amargadhi Fort|अजयमेरुकोट र अमरगढी किल्ला;Nyatapola and Krishna Mandir|न्यातपोल र कृष्ण मन्दिर;Tilaurakot and Ramagrama|तिलौराकोट र रामग्राम;Lo Manthang and Muktinath|लोमान्थाङ र मुक्तिनाथ',
 'The district administration identifies Ajaymerukot and Amargadhi as important historical sites in Dadeldhura, anchoring a far-western heritage trail.|जिल्ला प्रशासनले अजयमेरुकोट र अमरगढीलाई डडेल्धुराका महत्त्वपूर्ण ऐतिहासिक स्थल भन्छ। यसले सुदूरपश्चिमको सम्पदा मार्ग चिनाउँछ।')
q('municipality','ajaymeru','Ajaymerukot is a heritage site in which rural municipality?|अजयमेरुकोट कुन गाउँपालिकाको सम्पदा स्थल हो?',
 'Ajayameru|अजयमेरु;Namkha|नाम्खा;Lo Ghekar Damodarkunda|लो घेकर दामोदरकुण्ड;Khumbu Pasanglhamu|खुम्बु पासाङल्हामु',
 'Ajayameru’s municipal introduction includes Ajaymerukot among its culturally significant places in Dadeldhura.|अजयमेरुको स्थानीय परिचयले अजयमेरुकोटलाई डडेल्धुराका सांस्कृतिक महत्त्व भएका स्थलमध्ये राख्छ।')
q('silgadhi','doti','Which Doti town is associated with the Shaileshwari temple complex?|शैलेश्वरी मन्दिर परिसर डोटीको कुन नगरसँग सम्बन्धित छ?',
 'Silgadhi|सिलगढी;Bhaktapur|भक्तपुर;Janakpur|जनकपुर;Bandipur|बन्दीपुर',
 'Nepal Tourism Board locates Shaileshwari at Silgadhi in Doti, illustrating the importance of western hill pilgrimage centres.|नेपाल पर्यटन बोर्डले शैलेश्वरीलाई डोटीको सिलगढीमा राख्छ। यसले पश्चिमी पहाडका तीर्थ केन्द्रको महत्त्व देखाउँछ।')
q('gaura','ajaymeru','Which festival appears in Ajayameru’s account of local cultural life?|अजयमेरुको स्थानीय सांस्कृतिक जीवनको विवरणमा कुन पर्व उल्लेख छ?',
 'Gaura|गौरा;Bisket Jatra only|बिस्केट जात्रा मात्र;Indra Jatra only|इन्द्रजात्रा मात्र;Yomari Punhi only|योमरी पुन्हि मात्र',
 'The municipality lists Gaura among locally observed festivals. Regional customs are part of history alongside forts and political institutions.|गाउँपालिकाले स्थानीय रूपमा मनाइने पर्वमा गौरा उल्लेख गर्छ। क्षेत्रीय रीतिरिवाज पनि किल्ला र राजनीतिक संस्थाजस्तै इतिहासका अंश हुन्।')
q('evidence','dadeldhura','What is a responsible next step after locating a historical fort in a district guide?|जिल्ला विवरणमा ऐतिहासिक किल्ला भेटेपछि जिम्मेवार अर्को कदम के हो?',
 'Check dated records before assigning a founder or year|संस्थापक वा वर्ष तोक्नुअघि मिति भएका अभिलेख जाँच्ने;Invent a precise founding year|ठ्याक्कै स्थापना वर्ष बनाउने;Assume every fort was built by one king|सबै किल्ला एउटै राजाले बनाएको ठान्ने;Use a modern photo as a birth record|आधुनिक तस्बिरलाई जन्म अभिलेख मान्ने',
 'A district guide establishes a site’s location and significance; exact chronology needs inscriptions, documents or archaeological investigation.|जिल्ला विवरणले स्थलको स्थान र महत्त्व बताउँछ। ठ्याक्कै कालक्रमका लागि अभिलेख, दस्तावेज वा पुरातात्त्विक अनुसन्धान चाहिन्छ।')

chapter('himalayan','Karnali and Himalayan exchange|कर्णाली र हिमाली आदानप्रदान','medieval','Trade & everyday life','atlas-lo',['Karnali','Gandaki'])
q('corridor','lo','Which river corridor is linked to Lo Manthang’s historic trade route?|लोमान्थाङको ऐतिहासिक व्यापार मार्ग कुन नदीको मार्गसँग जोडिन्छ?',
 'Kali Gandaki|कालीगण्डकी;Bagmati only|बागमती मात्र;Mechi only|मेची मात्र;Rapti only|राप्ती मात्र',
 'The Lo Manthang submission places the walled city on a trade route along the Kali Gandaki through the Himalayas.|लोमान्थाङको विवरणले पर्खालले घेरिएको सहरलाई हिमालय हुँदै जाने कालीगण्डकीको व्यापार मार्गमा राख्छ।')
q('structures','lo','What combination best reflects the historical functions of Lo Manthang?|कुन संयोजनले लोमान्थाङको ऐतिहासिक भूमिका राम्रोसँग देखाउँछ?',
 'Palace, monasteries and a trading settlement|दरबार, गुम्बा र व्यापारिक बस्ती;Only a modern airport|आधुनिक विमानस्थल मात्र;Only an industrial seaport|औद्योगिक समुद्री बन्दरगाह मात्र;Only a railway junction|रेल जङ्क्सन मात्र',
 'The walled settlement contains a palace and monasteries and stands on a trade corridor, combining political, religious and economic roles.|पर्खालभित्रको बस्तीमा दरबार र गुम्बा छन् र यो व्यापार मार्गमा पर्छ। यसमा राजनीतिक, धार्मिक र आर्थिक भूमिका जोडिन्छन्।')
q('sinja','sinja','Which regional kingdom’s capital is represented by the remains at Sinja?|सिँजाका अवशेष कुन क्षेत्रीय राज्यको राजधानीसँग सम्बन्धित छन्?',
 'The Khasa or Western Malla kingdom|खस वा पश्चिमी मल्ल राज्य;The Rana premiership|राणा प्रधानमन्त्री शासन;The Karnata capital in Bara|बाराको कर्णाट राजधानी;The Kathmandu Malla court alone|काठमाडौँको मल्ल दरबार मात्र',
 'The Sinja submission identifies remains of the Khasa capital, a reminder that medieval political centres also flourished in western Nepal.|सिँजाको विवरणले खस राजधानीका अवशेष चिनाउँछ। मध्यकालीन राजनीतिक केन्द्र पश्चिम नेपालमा पनि फस्टाएको यसले देखाउँछ।')
q('centuries','sinja','Which period does the Sinja submission associate with the influential Khasa kingdom?|सिँजाको विवरणले प्रभावशाली खस राज्यलाई कुन कालसँग जोड्छ?',
 'The twelfth to fourteenth centuries CE|इस्वी बाह्रौँदेखि चौधौँ शताब्दी;The twentieth century CE|इस्वी बीसौँ शताब्दी;The third millennium BCE|इसापूर्व तेस्रो सहस्राब्दी;Only the year 2015|सन् २०१५ मात्र',
 'The submitted description places the Khasa capital’s significance in the twelfth-to-fourteenth-century medieval setting, not in modern federal Nepal.|प्रस्तुत विवरणले खस राजधानीको महत्त्वलाई बाह्रौँदेखि चौधौँ शताब्दीको मध्यकालीन परिवेशमा राख्छ, आधुनिक सङ्घीय नेपालमा होइन।')
q('connected','tansen','Why study a trading town such as Tansen alongside royal capitals?|तानसेनजस्तो व्यापारिक नगरलाई राजकीय राजधानीसँगै किन अध्ययन गर्ने?',
 'Trade and craft also shaped regional history|व्यापार र शिल्पले पनि क्षेत्रीय इतिहास बनाए;Only palaces leave historical evidence|दरबारले मात्र ऐतिहासिक प्रमाण छोड्छन्;Markets had no connection with society|बजारको समाजसँग सम्बन्ध थिएन;Town history begins only with airports|नगरको इतिहास विमानस्थलपछि मात्र सुरु हुन्छ',
 'Tansen’s heritage account links its urban importance with exchange and craft, widening the study of history beyond changes of rulers.|तानसेनको सम्पदा विवरणले नगरको महत्त्वलाई आदानप्रदान र शिल्पसँग जोड्छ। यसले शासकको परिवर्तनभन्दा पर इतिहास बुझ्न सघाउँछ।')

chapter('labour','Land, labour and liberation|भूमि, श्रम र मुक्ति','modern','Democracy & society','wiki-democracy',['Lumbini','Sudurpashchim','Madhesh'])
q('abolition','kamaiya','In which year did Nepal announce the abolition of the Kamaiya system?|नेपालले कमैया प्रथा उन्मूलनको घोषणा कुन वर्ष गर्‍यो?',
 '2000 CE|सन् २०००;1951 CE|सन् १९५१;1990 CE|सन् १९९०;2015 CE|सन् २०१५',
 'The ILO records the landmark government decision in July 2000. The announcement and later rehabilitation are separate parts of the history.|आईएलओले ऐतिहासिक सरकारी निर्णय जुलाई २००० मा भएको उल्लेख गर्छ। घोषणा र त्यसपछिको पुनर्स्थापना इतिहासका अलग अंश हुन्।')
q('debt','bonded','What mechanism helped keep families trapped in Kamaiya and Haliya labour?|कमैया र हलिया श्रममा परिवार फसिरहन कुन प्रक्रियाले भूमिका खेल्थ्यो?',
 'Debt obligations to landlords|जमिनदारप्रतिको ऋण दायित्व;A freely chosen paid holiday|स्वेच्छाले रोजेको तलबसहितको बिदा;Universal land ownership|सबैको जग्गा स्वामित्व;Guaranteed equal wages|सुनिश्चित समान ज्याला',
 'The ILO describes debts and labour obligations that restricted families’ freedom. Such bonded labour is different from freely chosen employment.|आईएलओले परिवारको स्वतन्त्रता सीमित पार्ने ऋण र श्रम दायित्व वर्णन गर्छ। यस्तो बँधुवा श्रम स्वतन्त्र रूपमा रोजिएको रोजगारीभन्दा फरक हो।')
q('rehabilitation','bonded','Why did former bonded labourers still need support after legal liberation?|कानुनी मुक्तिपछि पनि पूर्व बँधुवा श्रमिकलाई सहयोग किन चाहियो?',
 'Land and livelihood insecurity could continue|भूमि र जीविकाको असुरक्षा बाँकी रहन सक्थ्यो;Every family automatically became wealthy|हरेक परिवार स्वतः धनी भयो;Education became unnecessary|शिक्षा अनावश्यक भयो;A declaration guaranteed every job|घोषणाले हरेक रोजगारी सुनिश्चित गर्‍यो',
 'The ILO documents continuing difficulties with land and employment, showing why a legal change alone does not complete social reform.|आईएलओले भूमि र रोजगारीका समस्या जारी रहेको देखाउँछ। कानुनको परिवर्तन मात्रले सामाजिक सुधार पूरा नहुने यसबाट बुझिन्छ।')
q('sequence','liberation','Which liberation came earlier in the ILO’s BS timeline: Kamaiya 2057 or Haliya 2065?|आईएलओको विक्रम संवत् कालक्रममा कमैया २०५७ र हलिया २०६५ मध्ये कुन मुक्ति पहिले भयो?',
 'Kamaiya liberation|कमैया मुक्ति;Haliya liberation|हलिया मुक्ति;Both occurred in the same year|दुवै एउटै वर्ष भए;Neither is recorded|कुनै पनि अभिलेखित छैन',
 'The ILO lists Kamaiya liberation in 2057 BS and Haliya liberation in 2065 BS. Comparing dates requires keeping the calendar consistent.|आईएलओले कमैया मुक्ति २०५७ र हलिया मुक्ति २०६५ विक्रम संवत् उल्लेख गर्छ। मिति तुलना गर्दा एउटै पात्रो प्रयोग गर्नुपर्छ।')
q('skills','liberation','Which support does the ILO describe for rebuilding former bonded labourers’ livelihoods?|पूर्व बँधुवा श्रमिकको जीविका पुनर्निर्माणमा आईएलओले कुन सहयोग उल्लेख गर्छ?',
 'Skills training and decent work opportunities|सीप तालिम र मर्यादित कामका अवसर;Restoring inherited labour debts|वंशानुगत श्रम ऋण पुनःस्थापना;Banning all paid work|सबै तलबयुक्त काममा प्रतिबन्ध;Removing access to education|शिक्षाको पहुँच हटाउने',
 'Training and access to decent work form part of rehabilitation efforts; social history includes people’s opportunities after a reform.|तालिम र मर्यादित कामको पहुँच पुनर्स्थापनाका अंश हुन्। सामाजिक इतिहासमा सुधारपछि मानिसले पाउने अवसर पनि पर्छन्।')

chapter('education','Schools, universities and the printed word|विद्यालय, विश्वविद्यालय र मुद्रित शब्द','cross-era','People & ideas','wiki-newspaper',['Bagmati','Nationwide'])
q('college','college','Which institution opened in 1918 as a milestone in Nepal’s higher education?|नेपालको उच्च शिक्षाको महत्त्वपूर्ण चरणका रूपमा सन् १९१८ मा कुन संस्था खुल्यो?',
 'Tri-Chandra College|त्रिचन्द्र कलेज;Tribhuvan University|त्रिभुवन विश्वविद्यालय;Nepal Rastra Bank|नेपाल राष्ट्र बैंक;The Constituent Assembly|संविधान सभा',
 'The university alumni history dates Tribhuvan-Chandra Intermediate College to 1918, before Nepal established its first university.|विश्वविद्यालयका पूर्वविद्यार्थीको इतिहासले त्रिभुवन-चन्द्र इन्टरमिडिएट कलेजलाई सन् १९१८ मा राख्छ, नेपालको पहिलो विश्वविद्यालयभन्दा पहिले।')
q('university','tu','Which year marks the establishment of Tribhuvan University?|त्रिभुवन विश्वविद्यालयको स्थापना कुन वर्ष भयो?',
 '1959 CE|सन् १९५९;1901 CE|सन् १९०१;1846 CE|सन् १८४६;2008 CE|सन् २००८',
 'Tribhuvan University gives 1959 as its founding year, an important institutional development in the period after Rana rule.|त्रिभुवन विश्वविद्यालयले आफ्नो स्थापना वर्ष सन् १९५९ उल्लेख गर्छ। यो राणा शासनपछिको महत्त्वपूर्ण संस्थागत विकास थियो।')
q('newspaper','press','Gorkhapatra began publication in which year CE?|गोरखापत्रको प्रकाशन कुन इस्वी वर्षमा सुरु भयो?',
 '1901|१९०१;1959|१९५९;1768|१७६८;2015|२०१५',
 'Gorkhapatra’s founding records place its first weekly publication in 1901, during Dev Shumsher’s premiership.|गोरखापत्रको स्थापना अभिलेखले देव शमशेरको प्रधानमन्त्रीकालमा सन् १९०१ मा यसको पहिलो साप्ताहिक प्रकाशन भएको देखाउँछ।')
q('order','college','Which came first: Tri-Chandra College in 1918 or Tribhuvan University in 1959?|त्रिचन्द्र कलेज सन् १९१८ र त्रिभुवन विश्वविद्यालय सन् १९५९ मध्ये कुन पहिले आयो?',
 'Tri-Chandra College|त्रिचन्द्र कलेज;Tribhuvan University|त्रिभुवन विश्वविद्यालय;Both began in the same year|दुवै एउटै वर्ष सुरु भए;Neither predates 2008|कुनै पनि सन् २००८ भन्दा पुरानो होइन',
 'The college preceded the university. Comparing institutions shows that higher education developed through several stages rather than one founding event.|कलेज विश्वविद्यालयभन्दा पहिले आयो। संस्थाको तुलना गर्दा उच्च शिक्षा एउटै स्थापनाबाट नभई धेरै चरणमा विकसित भएको देखिन्छ।')
q('archive','press-archive','What can a dated newspaper issue help a historian investigate?|मिति भएको समाचारपत्रको अङ्कले इतिहासकारलाई के अनुसन्धान गर्न मद्दत गर्छ?',
 'What was reported and how it was presented at that time|त्यसबेला के समाचार आयो र कसरी प्रस्तुत गरियो;Every unreported event with certainty|समाचार नआएका सबै घटना निश्चित रूपमा;The exact beliefs of every reader|हरेक पाठकको ठ्याक्कै विश्वास;Only the history of the printing machine|छाप्ने मेसिनको इतिहास मात्र',
 'An archived issue is evidence of published reporting. Its selection and framing should be compared with other records and missing voices.|पुरानो अङ्क प्रकाशित समाचारको प्रमाण हो। यसको छनोट र प्रस्तुतीकरणलाई अरू अभिलेख र छुटेका आवाजसँग तुलना गर्नुपर्छ।')

chapter('economy','Money, banks and economic change|मुद्रा, बैंक र आर्थिक परिवर्तन','cross-era','Trade & everyday life','atlas-tansen',['Nationwide'])
q('first-bank','bank','Which bank began operations in 1937 as Nepal’s first bank?|सन् १९३७ मा नेपालको पहिलो बैंकका रूपमा कुन बैंक सुरु भयो?',
 'Nepal Bank Limited|नेपाल बैंक लिमिटेड;Nepal Rastra Bank|नेपाल राष्ट्र बैंक;Rastriya Banijya Bank|राष्ट्रिय वाणिज्य बैंक;Agricultural Development Bank|कृषि विकास बैंक',
 'Nepal Bank Limited records its establishment on 15 November 1937, marking the beginning of formal banking in Nepal.|नेपाल बैंक लिमिटेडले आफ्नो स्थापना १५ नोभेम्बर १९३७ मा भएको अभिलेख गर्छ। यसले नेपालमा औपचारिक बैंकिङको सुरुवात जनाउँछ।')
q('central-bank','nrb','Nepal Rastra Bank was established in which year?|नेपाल राष्ट्र बैंक कुन वर्ष स्थापना भयो?',
 '1956 CE|सन् १९५६;1937 CE|सन् १९३७;1901 CE|सन् १९०१;1816 CE|सन् १८१६',
 'Nepal Rastra Bank was established in 1956 under the 1955 Act, so the law’s year and the institution’s founding year differ.|नेपाल राष्ट्र बैंक सन् १९५५ को ऐनअन्तर्गत सन् १९५६ मा स्थापना भयो। त्यसैले ऐनको वर्ष र संस्थाको स्थापना वर्ष फरक छन्।')
q('role','nrb','Which description distinguishes Nepal Rastra Bank from an ordinary commercial bank?|कुन वर्णनले नेपाल राष्ट्र बैंकलाई साधारण वाणिज्य बैंकभन्दा छुट्याउँछ?',
 'It is Nepal’s central bank|यो नेपालको केन्द्रीय बैंक हो;It is a medieval coin mint only|यो मध्यकालीन टक्सार मात्र हो;It is a private moneylender|यो निजी साहु हो;It is an airline corporation|यो वायुसेवा निगम हो',
 'NRB’s institutional history describes its central banking role, including monetary and financial responsibilities beyond ordinary retail banking.|राष्ट्र बैंकको संस्थागत इतिहासले साधारण खुद्रा बैंकिङभन्दा परका मौद्रिक र वित्तीय जिम्मेवारीसहित केन्द्रीय बैंकको भूमिका वर्णन गर्छ।')
q('before-banks','bank','Before Nepal Bank, who handled monetary transactions according to its history?|नेपाल बैंकको इतिहासअनुसार यसको स्थापनाअघि मौद्रिक कारोबार कसले गर्थे?',
 'Private dealers and trading centres|निजी कारोबारी र व्यापार केन्द्र;The 2015 provincial assemblies|सन् २०१५ का प्रदेश सभा;Modern mobile banking apps|आधुनिक मोबाइल बैंकिङ एप;The 1956 central bank|सन् १९५६ को केन्द्रीय बैंक',
 'The bank’s introduction mentions private dealers and trading centres, showing that exchange existed before formal banking institutions.|बैंकको परिचयमा निजी कारोबारी र व्यापार केन्द्र उल्लेख छन्। औपचारिक बैंकिङ संस्थाभन्दा पहिले पनि विनिमय हुन्थ्यो।')
q('purpose','bank-history','What problem did Nepal Bank’s founding statement seek to address?|नेपाल बैंकको स्थापना वक्तव्यले कुन समस्या समाधान गर्न खोज्यो?',
 'The absence of banking services for economic activity|आर्थिक गतिविधिका लागि बैंकिङ सेवाको अभाव;The absence of a royal army|राजकीय सेनाको अभाव;The lack of a Buddhist pilgrimage route|बौद्ध तीर्थमार्गको अभाव;The need to build medieval city walls|मध्यकालीन सहरको पर्खाल बनाउने आवश्यकता',
 'The founding account links the bank to economic development and service to the public, placing institutions within everyday economic history.|स्थापना विवरणले बैंकलाई आर्थिक विकास र जनसेवासँग जोड्छ। यसले संस्थालाई दैनिक आर्थिक इतिहाससँग सम्बन्धित बनाउँछ।')

chapter('rights','Equality and social rights in 2015|सन् २०१५ मा समानता र सामाजिक अधिकार','modern','Democracy & society','wiki-constitution',['Nationwide'])
q('untouchability','constitution-text','Which article of the 2015 Constitution addresses untouchability and discrimination?|सन् २०१५ को संविधानको कुन धाराले छुवाछूत र भेदभावविरुद्धको अधिकार समेट्छ?',
 'Article 24|धारा २४;Article 56|धारा ५६;Article 76|धारा ७६;Article 274|धारा २७४',
 'Article 24 sets out the right against untouchability and discrimination. It is distinct from the separate article on Dalit rights.|धारा २४ ले छुवाछूत तथा भेदभावविरुद्धको अधिकार दिन्छ। यो दलितको अधिकारसम्बन्धी छुट्टै धाराभन्दा फरक छ।')
q('dalit','constitution-text','Which article specifically sets out rights of Dalits in the 2015 Constitution?|सन् २०१५ को संविधानमा दलितको अधिकार विशेष रूपमा कुन धारामा छ?',
 'Article 40|धारा ४०;Article 1|धारा १;Article 56|धारा ५६;Article 275|धारा २७५',
 'Article 40 addresses Dalit rights, including participation and provisions concerning education, health, skills and livelihoods.|धारा ४० ले सहभागिता तथा शिक्षा, स्वास्थ्य, सीप र जीविकासँग सम्बन्धित व्यवस्थासहित दलितको अधिकार समेट्छ।')
q('women','constitution-text','Which article sets out rights of women in the 2015 Constitution?|सन् २०१५ को संविधानमा महिलाको अधिकार कुन धारामा छ?',
 'Article 38|धारा ३८;Article 56|धारा ५६;Article 76|धारा ७६;Article 274|धारा २७४',
 'Article 38 addresses women’s rights. Studying its wording helps connect political change with demands for equality and participation.|धारा ३८ ले महिलाको अधिकार समेट्छ। यसको शब्दावली अध्ययन गर्दा राजनीतिक परिवर्तनलाई समानता र सहभागिताको मागसँग जोड्न सकिन्छ।')
q('equality','constitution-text','Which principle is the focus of Article 18 of the 2015 Constitution?|सन् २०१५ को संविधानको धारा १८ को मुख्य विषय के हो?',
 'Equality|समानता;Hereditary premiership|वंशानुगत प्रधानमन्त्री पद;Royal succession|राजगद्दी उत्तराधिकार;Foreign military recruitment|विदेशी सैन्य भर्ती',
 'Article 18 concerns equality. Constitutional rights provide a framework whose implementation must also be examined through lived experience.|धारा १८ समानतासम्बन्धी हो। संवैधानिक अधिकारले आधार दिन्छन्, तर तिनको कार्यान्वयन मानिसको अनुभवबाट पनि जाँच्नुपर्छ।')
q('implementation','constitution','What distinction matters when studying constitutional social reform?|संवैधानिक सामाजिक सुधार अध्ययन गर्दा कुन भिन्नता महत्त्वपूर्ण हुन्छ?',
 'A legal guarantee and its practical implementation|कानुनी प्रत्याभूति र व्यावहारिक कार्यान्वयन;A constitution and a weather forecast|संविधान र मौसम पूर्वानुमान;A banknote and an aircraft|बैंकनोट र विमान;A mountain and a river|पहाड र नदी',
 'A constitution records legal commitments. Whether people can exercise those rights requires evidence about institutions and social conditions.|संविधानले कानुनी प्रतिबद्धता अभिलेख गर्छ। मानिसले ती अधिकार उपभोग गर्न सक्छन् कि सक्दैनन् भन्ने बुझ्न संस्था र सामाजिक अवस्थाको प्रमाण चाहिन्छ।')

chapter('representation','Women, Dalits and indigenous participation|महिला, दलित र आदिवासी सहभागिता','modern','People & ideas','wiki-democracy',['Nationwide'])
q('convention','indigenous','Which ILO convention did Nepal ratify in 2007 concerning indigenous peoples?|आदिवासी जनजातिसम्बन्धी कुन आईएलओ महासन्धि नेपालले सन् २००७ मा अनुमोदन गर्‍यो?',
 'Convention 169|महासन्धि १६९;The Sugauli Treaty|सुगौली सन्धि;The UN Charter of 1945|सन् १९४५ को संयुक्त राष्ट्र बडापत्र;The 1923 Nepal-Britain Treaty|सन् १९२३ को नेपाल-बेलायत सन्धि',
 'The ILO records Nepal’s 2007 ratification of Convention 169 on indigenous and tribal peoples, following debate and advocacy.|आईएलओले बहस र पैरवीपछि नेपालले आदिवासी जनजातिसम्बन्धी महासन्धि १६९ सन् २००७ मा अनुमोदन गरेको अभिलेख गर्छ।')
q('two-dates','indigenous','Why do 1989 and 2007 both appear in Nepal’s Convention 169 history?|नेपालको महासन्धि १६९ को इतिहासमा सन् १९८९ र २००७ दुवै किन आउँछन्?',
 'The convention’s adoption and Nepal’s ratification were different events|महासन्धिको स्वीकृति र नेपालको अनुमोदन फरक घटना थिए;They are two names for the same calendar year|ती एउटै पात्रो वर्षका दुई नाम हुन्;Nepal ratified it before it existed|महासन्धि बन्नुअघि नेपालले अनुमोदन गर्‍यो;Both are dates of local elections|दुवै स्थानीय निर्वाचनका मिति हुन्',
 'The convention was adopted internationally in 1989; Nepal ratified it in 2007. International adoption and national ratification are separate steps.|महासन्धि अन्तर्राष्ट्रिय रूपमा सन् १९८९ मा स्वीकृत भयो र नेपालले सन् २००७ मा अनुमोदन गर्‍यो। यी अलग चरण हुन्।')
q('ward-women','local-women','Under the 2017 local election arrangement, how many of four elected ward members must be women?|सन् २०१७ को स्थानीय निर्वाचन व्यवस्थामा चार निर्वाचित वडा सदस्यमध्ये कति महिला हुनुपर्छ?',
 'Two|दुई;None|कुनै पनि होइन;All four|चारै जना;Three men only|तीन पुरुष मात्र',
 'The ward-member arrangement reserves two of the four seats for women. The ward chair is a separate position.|वडा सदस्य व्यवस्थाले चारमध्ये दुई स्थान महिलाका लागि सुरक्षित गर्छ। वडाध्यक्ष छुट्टै पद हो।')
q('dalit-seat','local-women','One of the two reserved women’s ward-member seats is specifically for whom?|महिलाका लागि सुरक्षित दुई वडा सदस्य स्थानमध्ये एउटा विशेषतः कसका लागि हो?',
 'A Dalit woman|दलित महिला;A hereditary noble|वंशानुगत कुलीन;A foreign ambassador|विदेशी राजदूत;A former king|पूर्व राजा',
 'The 2017 arrangement includes a seat for a Dalit woman, linking gender representation with the history of caste exclusion.|सन् २०१७ को व्यवस्थामा दलित महिलाका लागि स्थान छ। यसले लैङ्गिक प्रतिनिधित्वलाई जातीय बहिष्करणको इतिहाससँग जोड्छ।')
q('leadership','badi','Why include local Dalit women leaders in political history?|राजनीतिक इतिहासमा स्थानीय दलित महिला नेतृत्वलाई किन समेट्ने?',
 'Political change also involves previously excluded communities|राजनीतिक परिवर्तनमा पहिले बहिष्कृत समुदाय पनि संलग्न हुन्छन्;Only national rulers make history|राष्ट्रिय शासकले मात्र इतिहास बनाउँछन्;Local representatives have no public role|स्थानीय प्रतिनिधिको सार्वजनिक भूमिका हुँदैन;Elections erase all inequality immediately|निर्वाचनले तुरुन्त सबै असमानता मेटाउँछ',
 'UN Women’s account of Laxmi Badi shows how local leadership and the struggle against exclusion belong within Nepal’s political history.|लक्ष्मी बादीबारे यूएन वुमनको विवरणले स्थानीय नेतृत्व र बहिष्करणविरुद्धको सङ्घर्ष नेपालको राजनीतिक इतिहासकै अंश भएको देखाउँछ।')

chapter('transport','Aviation and modern connections|उड्डयन र आधुनिक सम्पर्क','modern','Trade & everyday life','wiki-aviation',['Nationwide'])
q('landing','aviation','CAAN’s brief chronology marks which year as the formal beginning of aviation in Nepal?|नागरिक उड्डयन प्राधिकरणको संक्षिप्त कालक्रमले नेपालमा उड्डयनको औपचारिक सुरुवात कुन वर्ष मान्छ?',
 '1949 CE|सन् १९४९;1816 CE|सन् १८१६;1768 CE|सन् १७६८;2015 CE|सन् २०१५',
 'CAAN’s chronology identifies the 1949 aircraft landing as a formal aviation milestone; this is distinct from later scheduled airline service.|प्राधिकरणको कालक्रमले सन् १९४९ को विमान अवतरणलाई औपचारिक उड्डयनको चरण मान्छ। यो पछिको नियमित वायुसेवाभन्दा फरक हो।')
q('airline','airline','When was Royal Nepal Airlines Corporation established?|रोयल नेपाल एयरलाइन्स कर्पोरेसन कहिले स्थापना भयो?',
 'July 1958|जुलाई १९५८;July 1937|जुलाई १९३७;July 1901|जुलाई १९०१;July 2008|जुलाई २००८',
 'Nepal Airlines’ corporate history dates the corporation’s establishment to July 1958, initially with a single DC-3 aircraft.|नेपाल वायुसेवाको संस्थागत इतिहासले निगमको स्थापना जुलाई १९५८ मा भएको र सुरुमा एउटा डीसी-३ विमान रहेको बताउँछ।')
q('regulator','caan','Which institution was established as an autonomous aviation regulator on 31 December 1998?|३१ डिसेम्बर १९९८ मा स्वायत्त उड्डयन नियामकका रूपमा कुन संस्था स्थापना भयो?',
 'Civil Aviation Authority of Nepal|नेपाल नागरिक उड्डयन प्राधिकरण;Nepal Bank Limited|नेपाल बैंक लिमिटेड;Tribhuvan University|त्रिभुवन विश्वविद्यालय;The Constituent Assembly|संविधान सभा',
 'CAAN’s institutional history dates its establishment to 31 December 1998. A regulator and an airline have different functions.|प्राधिकरणको संस्थागत इतिहासले स्थापना ३१ डिसेम्बर १९९८ मा भएको बताउँछ। नियामक र वायुसेवाको काम फरक हुन्छ।')
q('aircraft','airline','Which aircraft type appears in Nepal Airlines’ account of its 1958 beginning?|नेपाल वायुसेवाको सन् १९५८ को सुरुवातको विवरणमा कुन विमान उल्लेख छ?',
 'DC-3|डीसी-३;Airbus A380|एयरबस ए३८०;Concorde|कङ्कोर्ड;Boeing 787|बोइङ ७८७',
 'The corporation began with a DC-3 according to its own historical account, long before the later aircraft in the other choices.|निगमको आफ्नै इतिहासअनुसार यसको सुरुवात डीसी-३ बाट भयो। अन्य विकल्पका विमान धेरै पछिका हुन्।')
q('milestones','aviation','Why distinguish an early landing, an airline’s founding and a regulator’s creation?|प्रारम्भिक अवतरण, वायुसेवाको स्थापना र नियामकको गठनलाई किन छुट्याउने?',
 'They measure different stages of aviation development|तिनले उड्डयन विकासका फरक चरण जनाउँछन्;They must always happen on the same day|ती सधैँ एकै दिन हुनुपर्छ;A landing automatically creates a regulator|अवतरणले स्वतः नियामक बनाउँछ;Every airport is an airline|हरेक विमानस्थल वायुसेवा हो',
 'Aviation histories record different kinds of milestones. Defining the event avoids contradictory claims about a single supposed beginning.|उड्डयन इतिहासले विभिन्न किसिमका चरण अभिलेख गर्छ। घटना स्पष्ट पार्दा एउटै कथित सुरुवातबारे विरोधाभासी दाबीबाट बचिन्छ।')

chapter('peace-federalism','Peace, constitution and federal change|शान्ति, संविधान र सङ्घीय परिवर्तन','modern','Democracy & society','wiki-constitution',['Nationwide'])
q('agreement','peace','Which two parties signed the Comprehensive Peace Agreement in November 2006?|नोभेम्बर २००६ मा विस्तृत शान्ति सम्झौता कुन दुई पक्षले गरे?',
 'Nepal’s government and the CPN (Maoist)|नेपाल सरकार र नेकपा (माओवादी);Nepal Bank and Nepal Rastra Bank|नेपाल बैंक र नेपाल राष्ट्र बैंक;The Malla courts of Patan and Bhaktapur|पाटन र भक्तपुरका मल्ल दरबार;Nepal Airlines and CAAN|नेपाल वायुसेवा र उड्डयन प्राधिकरण',
 'The UN Security Council welcomed the agreement signed on 21 November 2006 by the government and the CPN (Maoist).|संयुक्त राष्ट्र सुरक्षा परिषद्ले सरकार र नेकपा (माओवादी) बीच २१ नोभेम्बर २००६ मा भएको सम्झौताको स्वागत गर्‍यो।')
q('unmin','unmin','What was part of UNMIN’s mandate under Resolution 1740 in 2007?|सन् २००७ को प्रस्ताव १७४० अन्तर्गत अनमिनको कार्यादेशमा के थियो?',
 'Monitoring arms management and supporting the electoral process|हतियार व्यवस्थापनको अनुगमन र निर्वाचन प्रक्रियामा सहयोग;Ruling Nepal as a colony|नेपाललाई उपनिवेशका रूपमा शासन गर्ने;Appointing a hereditary prime minister|वंशानुगत प्रधानमन्त्री नियुक्त गर्ने;Replacing every local government|सबै स्थानीय सरकार प्रतिस्थापन गर्ने',
 'Resolution 1740 established a political mission with monitoring and electoral-support tasks; it did not give the UN authority to govern Nepal.|प्रस्ताव १७४० ले अनुगमन र निर्वाचन सहयोगको कामसहित राजनीतिक मिसन स्थापना गर्‍यो। यसले संयुक्त राष्ट्रलाई नेपाल शासन गर्ने अधिकार दिएन।')
q('assembly','republic','Which body declared Nepal a republic at its first meeting in 2008?|सन् २००८ मा पहिलो बैठकमै नेपाललाई गणतन्त्र घोषणा गर्ने निकाय कुन थियो?',
 'The elected Constituent Assembly|निर्वाचित संविधान सभा;Nepal Rastra Bank|नेपाल राष्ट्र बैंक;The Rana family council|राणा परिवार परिषद्;The World Heritage Committee|विश्व सम्पदा समिति',
 'Nepal’s 2008 UN statement describes the elected Constituent Assembly declaring a federal democratic republic at its first meeting.|संयुक्त राष्ट्रमा नेपालको सन् २००८ को वक्तव्यले निर्वाचित संविधान सभाले पहिलो बैठकमा सङ्घीय लोकतान्त्रिक गणतन्त्र घोषणा गरेको बताउँछ।')
q('levels','constitution-text','Which three levels of government are identified by Article 56 of the 2015 Constitution?|सन् २०१५ को संविधानको धारा ५६ ले सरकारका कुन तीन तह चिनाउँछ?',
 'Federal, provincial and local|सङ्घ, प्रदेश र स्थानीय;Royal, hereditary and colonial|राजकीय, वंशानुगत र औपनिवेशिक;Temple, monastery and palace|मन्दिर, गुम्बा र दरबार;Bank, university and airline|बैंक, विश्वविद्यालय र वायुसेवा',
 'Article 56 sets out federal, provincial and local levels. Federal restructuring is a different development from the earlier peace agreement.|धारा ५६ ले सङ्घ, प्रदेश र स्थानीय तहको व्यवस्था गर्छ। सङ्घीय पुनर्संरचना पहिलेको शान्ति सम्झौताभन्दा फरक विकास हो।')
q('constitution-date','constitution','Which date marks the promulgation of Nepal’s 2015 Constitution?|नेपालको सन् २०१५ को संविधान जारी भएको मिति कुन हो?',
 '20 September 2015|२० सेप्टेम्बर २०१५;21 November 2006|२१ नोभेम्बर २००६;15 November 1937|१५ नोभेम्बर १९३७;31 December 1998|३१ डिसेम्बर १९९८',
 'The Constitution was promulgated on 20 September 2015. This date should not be confused with the peace agreement or the republic declaration.|संविधान २० सेप्टेम्बर २०१५ मा जारी भयो। यसलाई शान्ति सम्झौता वा गणतन्त्र घोषणाको मितिसँग झुक्याउनु हुँदैन।')


def write(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')


def expand(root, chapters, questions):
    assert len(QUESTIONS) == 60 and len(CHAPTERS) == 12
    assert set(Counter(q['category'] for q in QUESTIONS).values()) == {5}
    assert not ({q['id'] for q in QUESTIONS} & {q['id'] for q in questions})
    assert not ({c['id'] for c in CHAPTERS} & {c['id'] for c in chapters})
    for question in QUESTIONS:
        assert len(set(question['choices'])) == 4
        assert len(question['explanation']) > 60
    chapters.extend(CHAPTERS)
    sources = {k: dict(title=v[0], publisher=v[1], url=v[2], checked='2026-09-22') for k,v in SOURCES.items()}
    write(root/'backend/content/coverage-questions.json', QUESTIONS)
    write(root/'backend/content/coverage-sources.json', sources)
    catalog = json.loads((root/'backend/content/nepali-translations.json').read_text(encoding='utf-8'))
    for en, ne in TRANSLATIONS.items(): catalog['entries'].setdefault(en, ne)
    for folder in ['backend/content', 'mobile/assets']:
        write(root/folder/'nepali-translations.json', catalog)
    return questions + QUESTIONS

"""Additive Nepal studies pack, reviewed 22 September 2026; bilingual and sourced."""
import json, random
from collections import Counter
REVIEWED='2026-09-22'
TRANSLATIONS={}
CHAPTERS=[]
QUESTIONS=[]
SOURCES={
 'crafts':('Cultural treasures of Nepal','Nepal Tourism Board','https://trade.ntb.gov.np/wp-content/uploads/2023/04/cultural-treasures-of-nepal-inside.pdf'),
 'ilam':('Ilam and Kanyam tea landscapes','Nepal Tourism Board','https://ntb.gov.np/ilam'),
 'geography':('Geography of Nepal','Nepal Tourism Board','https://ntb.gov.np/plan-your-trip/about-nepal/geography'),
 'provinces':('The seven provinces','Nepal Tourism Board','https://ntb.gov.np/en/provinces'),
 'rara':('Rara Lake','Nepal Tourism Board','https://ntb.gov.np/rara'),
 'chitwan':('Chitwan National Park','Department of National Parks and Wildlife Conservation','https://dnpwc.gov.np/content/26/chitwan-national-park/'),
 'sagarmatha':('Sagarmatha National Park','UNESCO World Heritage Centre','https://whc.unesco.org/en/list/120/'),
 'glaciers':('Decadal glacier observations in Nepal','ICIMOD','https://geoapps.icimod.org/glacier/nepalglacier/'),
 'forests':('Community forestry and landscape change in Dolakha','ICIMOD','https://lib.icimod.org/records/ycn0x-30x49'),
 'farms':('Crop diversification in Nepal','Food and Agriculture Organization','https://www.fao.org/4/X6906E/x6906e09.htm'),
 'soil':('Plant nutrient management in Nepal','Food and Agriculture Organization','https://www.fao.org/4/ag120e/ag120e10.htm'),
 'migration':('Intermediaries in labour migration from Nepal','International Labour Organization','https://www.ilo.org/publications/facilitating-journeys-role-intermediaries-labour-migration-process-nepal'),
 'nrb':('Annual Report 2024/25, published 2026','Nepal Rastra Bank','https://www.nrb.org.np/contents/uploads/2026/05/Annual-Report-2024-25-English.pdf'),
 'census':('National Population and Housing Census 2021','National Statistics Office','https://censusnepal.cbs.gov.np/results/files/result-folder/National%20Report_English.pdf'),
 'languages':('Caste, ethnicity, language and religion: Census 2021','National Statistics Office','https://censusnepal.cbs.gov.np/results/files/result-folder/Caste%20Ethnicity_report_NPHC_2021.pdf'),
 'film':('Kathmandu, Creative City of Film','UNESCO','https://www.unesco.org/en/creative-cities/kathmandu'),
 'music':('Lalitpur, Creative City of Music','UNESCO','https://www.unesco.org/en/creative-cities/lalitpur'),
 'creative':('Cultural and creative industries in the Kathmandu Valley','UNESCO','https://www.unesco.org/en/articles/strengthening-nepals-cultural-and-creative-industries-findings-kathmandu-valleys-first-baseline'),
 'power':('Generation Directorate Annual Report 2021/22','Nepal Electricity Authority','https://www.nea.org.np/admin/assets/uploads/annual_publications/Generation_2021-22.pdf'),
 'health':('A sense of security: community health volunteers','UNICEF Nepal','https://www.unicef.org/nepal/stories/sense-security'),
 'education':('Powering education, January 2026','UNDP','https://www.undp.org/asia-pacific/stories/powering-education'),
 'satellite':('NepaliSat-1 deployed from Kibo, June 2019','Japan Aerospace Exploration Agency','https://iss.jaxa.jp/en/kiboexp/news/190625_jssod11.html'),
 'sport':('Scotland v Nepal, 17 February 2026','International Cricket Council','https://www.icc-cricket.com/videos/categories/match-268098'),
 'sport2024':('Nepal at the 2024 T20 World Cup','International Cricket Council','https://www.icc-cricket.com/tournaments/t20cricketworldcup/news/live-rain-delays-toss-in-florida-as-sri-lanka-and-nepal-chase-first-victory/'),
 'un':('Nepal’s multilateral affairs','Ministry of Foreign Affairs, Nepal','https://mofa.gov.np/pages/multilateral-affairs-of-nepal/'),
}
from nepal_chronicle import SOURCES as CHRONICLE_SOURCES
for k in ['constitution','indigenous','tu','bank','aviation','shah-2026','election-2026','floods-2026','ldc']:
 SOURCES[k]=CHRONICLE_SOURCES[k]
SOURCES['ldc']=('Nepal graduation readiness assessment','United Nations OHRLLS','https://www.un.org/ohrlls/news/nepal-graduation-readiness-assessment')

def t(pair):
 en,ne=pair.split('|',1);TRANSLATIONS[en]=ne;return en

def chapter(slug,name,theme,photo,fact,source):
 cid='focus-'+slug
 CHAPTERS.append(dict(id=cid,name=t(name),parent_id='history',description=t('Explore Nepal with five sourced questions and related discoveries.|स्रोतसहितका पाँच प्रश्न र सम्बन्धित रोचक तथ्यबाट नेपाल चिन्नुहोस्।'),eraId='cross-era',era=t('Across the periods|विभिन्न कालखण्डमा'),theme=theme,group='focus',image='/media/photos/'+photo+'.jpg',questionCount=5,discovery=t(fact),discoverySource=source))

def q(slug,source,prompt,options,explanation):
 chapter=CHAPTERS[-1];cid=chapter['id'];qid='np-'+cid+'-'+slug
 choices=[t(v) for v in options.split(';')];answer=choices[0];random.Random(qid).shuffle(choices)
 prompt=t(prompt);explanation=t(explanation)
 f=SOURCES[chapter['discoverySource']]
 QUESTIONS.append(dict(id=qid,category=cid,prompt=prompt,choices=choices,correct=choices.index(answer),explanation=explanation,source=SOURCES[source][2],lesson=prompt+'\n\n'+explanation,kind='history',image=None,alt=None,credit=None,facts=[dict(text=chapter['discovery'],surprise=chapter['discovery'],title=f[0],publisher=f[1],url=f[2],attribution='SochaaNaa! original learning notes',sourceNote='Reviewed 22 September 2026. Dated statistics and events are not live updates.')]))

chapter('regions','Seven provinces and varied landscapes|सात प्रदेश र विविध भू-दृश्य','Regional kingdoms','focus-rara',
 'Rara drains through Nijar Khola towards the Mugu Karnali river system.|राराको पानी निजार खोलाबाट मुगु कर्णाली नदी प्रणालीतर्फ बग्छ।','rara')
q('names','provinces','Which list names only provinces of Nepal?|कुन सूचीमा नेपालका प्रदेश मात्रै छन्?',
 'Koshi, Madhesh, Bagmati|कोशी, मधेश, बागमती;Lumbini, Assam, Gandaki|लुम्बिनी, असम, गण्डकी;Karnali, Sikkim, Bagmati|कर्णाली, सिक्किम, बागमती;Madhesh, Bihar, Koshi|मधेश, बिहार, कोशी',
 'Koshi, Madhesh and Bagmati are three of Nepal’s seven provinces, alongside Gandaki, Lumbini, Karnali and Sudurpashchim.|कोशी, मधेश र बागमती नेपालको सात प्रदेशमध्ये तीन हुन्। अन्य प्रदेश गण्डकी, लुम्बिनी, कर्णाली र सुदूरपश्चिम हुन्।')
q('landlocked','geography','What does Nepal being landlocked mean?|नेपाल भूपरिवेष्टित हुनुको अर्थ के हो?',
 'It has no coastline on an ocean|यसको महासागरसँग जोडिएको तट छैन;It has no rivers|यसमा नदी छैनन्;It has no international borders|यसका अन्तर्राष्ट्रिय सीमा छैनन्;It is entirely desert|यो पूरै मरुभूमि हो',
 'Landlocked describes access to the sea. Nepal borders China and India and still has many rivers, lakes and wetlands.|भूपरिवेष्टितले समुद्री पहुँच जनाउँछ। नेपाल चीन र भारतसँग जोडिएको छ र यहाँ धेरै नदी, ताल र सिमसार छन्।')
q('belts','geography','Which broad landscape sequence goes from low to high in Nepal?|नेपालमा होचोदेखि अग्लोतर्फ कुन भू-दृश्य क्रम मिल्छ?',
 'Terai, hills, Himalaya|तराई, पहाड, हिमाल;Himalaya, Terai, hills|हिमाल, तराई, पहाड;Ocean, islands, desert|महासागर, टापु, मरुभूमि;Hills, ocean, Terai|पहाड, महासागर, तराई',
 'These are broad physical regions, not provincial boundaries. Elevation and local conditions vary within each province.|यी प्राकृतिक क्षेत्र हुन्, प्रदेशका सीमा होइनन्। हरेक प्रदेशभित्र पनि उचाइ र स्थानीय अवस्था फरक हुन्छ।')
q('rara','rara','Through which small stream does Rara Lake drain?|रारा तालको पानी कुन खोलाबाट बाहिरिन्छ?',
 'Nijar Khola|निजार खोला;Bagmati|बागमती;Bishnumati|विष्णुमती;Hanumante|हनुमन्ते',
 'The Nepal Tourism Board describes the lake’s outlet through Nijar Khola towards Mugu Karnali, linking lake and river landscapes.|नेपाल पर्यटन बोर्डले राराको निकास निजार खोलाबाट मुगु कर्णालीतर्फ हुने बताउँछ। यसले ताल र नदीको सम्बन्ध देखाउँछ।')
q('boundaries','provinces','Why should a province map and a mountain map be read differently?|प्रदेश र हिमालको नक्सा किन फरक तरिकाले पढ्नुपर्छ?',
 'One shows administrative units, the other physical features|एउटाले प्रशासनिक एकाइ र अर्कोले प्राकृतिक स्वरूप देखाउँछ;Every mountain is a province|हरेक हिमाल एउटा प्रदेश हो;Provinces have no settlements|प्रदेशमा बस्ती हुँदैनन्;Both maps show only rainfall|दुवैले वर्षा मात्रै देखाउँछन्',
 'Provincial boundaries organise government. Physical maps show terrain; the two kinds of information can be compared without confusing them.|प्रदेशका सीमाले शासनका एकाइ छुट्याउँछन्। प्राकृतिक नक्साले भू-सतह देखाउँछ। यी सूचना नमिसाई तुलना गर्न सकिन्छ।')

chapter('water','Rivers, electricity and connections|नदी, विद्युत् र सम्बन्ध','Trade & everyday life','focus-bridge',
 'Pharping’s early power station opened in 1911, decades before today’s national electricity network.|फर्पिङको प्रारम्भिक विद्युत् केन्द्र सन् १९११ मा खुलेको थियो, आजको राष्ट्रिय विद्युत् सञ्जालभन्दा धेरै दशकअघि।','power')
q('pharping','power','In which year did the historic Pharping power station open?|ऐतिहासिक फर्पिङ विद्युत् केन्द्र कुन वर्ष खुलेको थियो?',
 '1911|१९११;1959|१९५९;1990|१९९०;2015|२०१५',
 'The Nepal Electricity Authority records 22 May 1911 as the inauguration date of the Pharping station, also known as Chandrajyoti.|नेपाल विद्युत् प्राधिकरणले चन्द्रज्योति भनेर पनि चिनिने फर्पिङ केन्द्रको उद्घाटन मिति २२ मे १९११ उल्लेख गर्छ।')
q('electricity','power','What energy source does a hydropower station use to turn turbines?|जलविद्युत् केन्द्रले टर्बाइन घुमाउन कुन ऊर्जा प्रयोग गर्छ?',
 'Moving water|बगिरहेको पानी;Burning rice|धान बालेर;Moonlight alone|चन्द्रमाको प्रकाश मात्रै;Ocean salt|समुद्रको नुन',
 'Water moving through a height difference turns turbines connected to generators. Rivers and engineering are both part of hydropower.|उचाइको फरकबाट बग्ने पानीले जेनेरेटरसँग जोडिएका टर्बाइन घुमाउँछ। जलविद्युत्मा नदी र इन्जिनियरिङ दुवै जोडिन्छन्।')
q('lake','rara','What does Rara’s outlet illustrate about water geography?|राराको निकासले जल-भूगोलबारे के देखाउँछ?',
 'Lakes can connect to wider river systems|ताल ठूला नदी प्रणालीसँग जोडिन सक्छन्;All lakes are oceans|सबै ताल महासागर हुन्;Rivers stop at provincial borders|नदी प्रदेशको सीमामा रोकिन्छन्;A lake cannot drain|तालबाट पानी बाहिरिन सक्दैन',
 'Rara’s connection through Nijar Khola to Mugu Karnali is a concrete example of water moving between a lake and a river network.|निजार खोलामार्फत रारा मुगु कर्णालीसँग जोडिनु ताल र नदी सञ्जालबीच पानी बग्ने ठोस उदाहरण हो।')
q('school','education','What did UNDP’s January 2026 Nepal school example connect electricity with?|यूएनडीपीको जनवरी २०२६ को नेपाली विद्यालयको उदाहरणले विद्युत्लाई केसँग जोड्यो?',
 'Continuity of digital learning|डिजिटल सिकाइको निरन्तरता;An ocean port|समुद्री बन्दरगाह;A royal coronation|राज्याभिषेक;A new glacier|नयाँ हिमनदी',
 'The Madhesh school example describes lessons continuing with reliable power. Access involves functioning services, not only a wire reaching a building.|मधेशको विद्यालयको उदाहरणले भरपर्दो विद्युत्ले पाठ चलिरहने देखाउँछ। पहुँच भनेको भवनसम्म तार पुर्‍याउनु मात्रै होइन, सेवा चल्नु पनि हो।')
q('comparison','power','Which comparison keeps a historical power date separate from a current energy statistic?|कुन तुलनाले ऐतिहासिक विद्युत् मिति र हालको ऊर्जा तथ्याङ्क छुट्याउँछ?',
 'A station’s opening year versus generation in a stated year|केन्द्र खुलेको वर्ष र तोकिएको वर्षको उत्पादन;Assuming 1911 output equals today’s output|सन् १९११ को उत्पादन आजकै बराबर मान्नु;Using an undated photograph as a meter reading|मिति नभएको फोटोबाट मिटरको मान निकाल्नु;Treating every dam as equally productive|सबै बाँधको उत्पादन बराबर मान्नु',
 'An inauguration date is a historical event. Generation depends on the plant, water and reporting period, so figures need their own date.|उद्घाटन मिति ऐतिहासिक घटना हो। उत्पादन केन्द्र, पानी र प्रतिवेदन अवधिमा निर्भर हुन्छ, त्यसैले तथ्याङ्कको छुट्टै मिति चाहिन्छ।')

chapter('wildlife','Wildlife and conservation history|वन्यजन्तु र संरक्षणको इतिहास','Trade & everyday life','focus-rhino',
 'Chitwan’s protected landscape includes forests, grasslands and rivers, rather than one animal’s habitat alone.|चितवनको संरक्षित भू-दृश्यमा वन, घाँसेमैदान र नदी पर्छन्, एउटै जनावरको बासस्थान मात्रै होइन।','chitwan')
q('first','chitwan','Which park began Nepal’s national park system in 1973?|सन् १९७३ मा नेपालको राष्ट्रिय निकुञ्ज प्रणाली कुन निकुञ्जबाट सुरु भयो?',
 'Chitwan|चितवन;Sagarmatha|सगरमाथा;Rara|रारा;Shey Phoksundo|शे-फोक्सुन्डो',
 'Chitwan was established in 1973 as Nepal’s first national park. Its later World Heritage inscription was a separate event.|चितवन सन् १९७३ मा नेपालको पहिलो राष्ट्रिय निकुञ्ज बन्यो। पछिको विश्व सम्पदा सूचीकरण भने छुट्टै घटना हो।')
q('heritage','chitwan','When was Chitwan inscribed on UNESCO’s World Heritage List?|चितवन युनेस्कोको विश्व सम्पदा सूचीमा कहिले सूचीकृत भयो?',
 '1984|१९८४;1973|१९७३;1911|१९११;2026|२०२६',
 'Chitwan became a national park in 1973 and a World Heritage property in 1984. These dates refer to different forms of recognition.|चितवन सन् १९७३ मा राष्ट्रिय निकुञ्ज र १९८४ मा विश्व सम्पदा बन्यो। यी मितिले फरक मान्यता जनाउँछन्।')
q('sagarmatha','sagarmatha','Which Nepal park was established in 1976 and inscribed by UNESCO in 1979?|सन् १९७६ मा स्थापित र १९७९ मा युनेस्कोमा सूचीकृत नेपालको निकुञ्ज कुन हो?',
 'Sagarmatha National Park|सगरमाथा राष्ट्रिय निकुञ्ज;Chitwan National Park|चितवन राष्ट्रिय निकुञ्ज;Bardia National Park|बर्दिया राष्ट्रिय निकुञ्ज;Banke National Park|बाँके राष्ट्रिय निकुञ्ज',
 'Sagarmatha protects a high Himalayan landscape. Its establishment and World Heritage inscription happened three years apart.|सगरमाथाले उच्च हिमाली भू-दृश्य संरक्षण गर्छ। यसको स्थापना र विश्व सम्पदा सूचीकरणबीच तीन वर्षको अन्तर छ।')
q('habitat','chitwan','Which habitat combination is important in Chitwan?|चितवनमा कुन बासस्थानको संयोजन महत्त्वपूर्ण छ?',
 'Forests, grasslands and river habitats|वन, घाँसेमैदान र नदीका बासस्थान;Coral reefs and ocean trenches|प्रवाल भित्ति र समुद्री खाडल;Only permanent ice|स्थायी हिउँ मात्रै;Only paved streets|पक्की सडक मात्रै',
 'Different species depend on connected habitats. Chitwan’s conservation history includes protecting a landscape, not simply counting rhinos.|फरक प्रजाति जोडिएका बासस्थानमा निर्भर हुन्छन्। चितवनको संरक्षण इतिहास गैंडा गन्नु मात्रै होइन, भू-दृश्य जोगाउनु पनि हो।')
q('dated-count','chitwan','How should a wildlife count from 2015 be labelled in a 2026 lesson?|२०२६ को पाठमा २०१५ को वन्यजन्तु गणना कसरी चिनाउनुपर्छ?',
 'As a 2015 count, not a live total|२०१५ को गणना भनेर, हालको कुल संख्या भनेर होइन;As today’s exact total|आजको ठ्याक्कै कुल संख्या भनेर;As a count of all species|सबै प्रजातिको गणना भनेर;Without a date|मिति नदिई',
 'Population estimates belong to a survey period and place. Retaining those labels lets learners compare surveys without inventing current numbers.|जनसंख्याको अनुमान सर्वेक्षण अवधि र ठाउँसँग सम्बन्धित हुन्छ। यी चिनारी राख्दा हालको संख्या नबनाई गणना तुलना गर्न सकिन्छ।')

chapter('environment','Climate, forests and disaster memory|जलवायु, वन र विपद्को स्मृति','Trade & everyday life','everest-glacier',
 'ICIMOD’s Nepal glacier application compares observations from 1980, 1990, 2000 and 2010 using a consistent method.|इसिमोडको नेपाल हिमनदी अनुप्रयोगले सन् १९८०, १९९०, २००० र २०१० का अवलोकन एउटै विधिबाट तुलना गर्छ।','glaciers')
q('glaciers','glaciers','What makes repeated glacier mapping useful?|हिमनदीको नक्सा बारम्बार बनाउनु किन उपयोगी हुन्छ?',
 'It allows changes across dated observations to be compared|यसले मितिसहितका अवलोकनबीच परिवर्तन तुलना गर्न दिन्छ;It predicts every flood exactly|यसले हरेक बाढी ठ्याक्कै भविष्यवाणी गर्छ;It proves every glacier behaves identically|यसले सबै हिमनदी उस्तै व्यवहार गर्छन् भन्ने प्रमाणित गर्छ;It replaces all fieldwork|यसले सबै स्थलगत अध्ययन हटाउँछ',
 'Comparable methods and dated observations help identify change. A map series does not by itself predict the time of a particular disaster.|तुलनायोग्य विधि र मितिसहितका अवलोकनले परिवर्तन चिन्न मद्दत गर्छन्। नक्साको शृङ्खलाले मात्र कुनै खास विपद्को समय बताउँदैन।')
q('forestry','forests','What did the Dolakha community-forestry study combine to examine landscape change?|दोलखाको सामुदायिक वन अध्ययनले भू-दृश्य परिवर्तन हेर्न के संयोजन गर्‍यो?',
 'Repeat photographs and satellite remote sensing|दोहोर्‍याइएका फोटो र उपग्रह सुदूर संवेदन;Only royal portraits|राजाका चित्र मात्रै;Only cricket scores|क्रिकेटका स्कोर मात्रै;An undated rumour|मिति नभएको हल्ला',
 'The ICIMOD study uses repeat photography with satellite observations. Comparing the same place over time can reveal forest-cover changes.|इसिमोडको अध्ययनले दोहोर्‍याइएको फोटोग्राफी र उपग्रह अवलोकन प्रयोग गर्छ। एउटै ठाउँ समयसँगै तुलना गर्दा वनावरणको परिवर्तन देखिन सक्छ।')
q('appeal','floods-2026','What was the purpose of the UN’s 4 September 2026 Nepal appeal?|४ सेप्टेम्बर २०२६ को संयुक्त राष्ट्रसङ्घको नेपालसम्बन्धी आह्वानको उद्देश्य के थियो?',
 'Emergency support after floods|बाढीपछि आपत्कालीन सहयोग;Announcing a new royal dynasty|नयाँ राजवंश घोषणा गर्नु;Opening the first university|पहिलो विश्वविद्यालय खोल्नु;Naming a new ocean|नयाँ महासागरको नाम राख्नु',
 'The dated appeal supported government-led flood relief. It was an emergency response document, not a statement that all rebuilding had finished.|मितिसहितको आह्वानले सरकारको नेतृत्वमा बाढी राहतलाई सहयोग गर्‍यो। यो आपत्कालीन प्रतिक्रिया थियो, सबै पुनर्निर्माण सकिएको घोषणा होइन।')
q('observation','glaciers','Which evidence is stronger for comparing a glacier in two different years?|दुई वर्षमा हिमनदी तुलना गर्न कुन प्रमाण बलियो हुन्छ?',
 'Dated measurements made with comparable methods|तुलनायोग्य विधिबाट लिइएका मितिसहितका मापन;Two unrelated mountain postcards|सम्बन्ध नभएका दुई हिमाली पोस्टकार्ड;A photograph with no location|ठाउँ नखुलेको फोटो;An unlabelled drawing|चिनारी नभएको चित्र',
 'Location, date and method make observations comparable. Visually dramatic pictures without that context can lead to mistaken comparisons.|ठाउँ, मिति र विधिले अवलोकन तुलना गर्न मिल्ने बनाउँछन्। यस्तो सन्दर्भबिनाका आकर्षक फोटोले गलत तुलना गराउन सक्छन्।')
q('response','floods-2026','Why should a relief appeal and completed reconstruction have different timeline labels?|राहतको आह्वान र सम्पन्न पुनर्निर्माणलाई फरक समयरेखा चिनारी किन चाहिन्छ?',
 'They describe different stages of recovery|तिनले पुनःस्थापनाका फरक चरण जनाउँछन्;An appeal proves every home is rebuilt|आह्वानले सबै घर बनिसकेको प्रमाणित गर्छ;All disasters end on publication day|सबै विपद् प्रकाशनकै दिन सकिन्छन्;A date is unnecessary|मिति आवश्यक हुँदैन',
 'An appeal records needs and planned assistance at a particular time. Completing repairs requires later evidence about actual work.|आह्वानले खास समयमा आवश्यकता र प्रस्तावित सहयोग अभिलेख गर्छ। मर्मत सम्पन्न भएको भन्न पछि भएका कामको प्रमाण चाहिन्छ।')

chapter('farms','Farming, food and regional livelihoods|खेती, खाना र क्षेत्रीय जीविका','Trade & everyday life','focus-terraces',
 'FAO describes different crop combinations in the Terai, hills and mountains; Nepal’s agriculture is not one uniform system.|एफएओले तराई, पहाड र हिमालमा फरक बाली संयोजन बताउँछ। नेपालको कृषि एउटै खालको प्रणाली होइन।','farms')
q('khet','soil','What does khet commonly describe in Nepal’s hill farming systems?|नेपालको पहाडी कृषिमा खेतले सामान्यतः के जनाउँछ?',
 'Irrigated terraces often used for rice|प्रायः धान लगाइने सिँचाइयुक्त गरा;A coral reef|प्रवाल भित्ति;A mountain summit|हिमालको चुचुरो;An airport runway|विमानस्थलको धावनमार्ग',
 'FAO distinguishes irrigated khet terraces from upland bari systems. Water availability influences which crops can be grown.|एफएओले सिँचाइयुक्त खेत र पाखो बारी प्रणाली छुट्याउँछ। पानीको उपलब्धताले कुन बाली लगाउन सकिन्छ भन्नेमा असर गर्छ।')
q('bari','soil','Which crop is closely associated with Nepal’s upland bari systems in FAO’s overview?|एफएओको विवरणमा नेपालको पाखो बारी प्रणालीसँग कुन बाली बढी जोडिएको छ?',
 'Maize|मकै;Coconut in seawater|समुद्री पानीमा नरिवल;Seaweed|समुद्री झार;Only irrigated rice|सिँचाइयुक्त धान मात्रै',
 'Upland bari systems commonly include maize, sometimes followed or accompanied by other crops. Farming changes with slope, water and season.|पाखो बारीमा सामान्यतः मकै र त्यसपछि वा सँगसँगै अन्य बाली हुन्छन्। खेती भिरालोपन, पानी र मौसमसँग बदलिन्छ।')
q('mountain','farms','Which crop group appears in FAO’s discussion of mountain agriculture in Nepal?|नेपालको हिमाली कृषिबारे एफएओको विवरणमा कुन बाली समूह उल्लेख छ?',
 'Potato, barley and buckwheat|आलु, जौ र फापर;Only rubber and cocoa|रबर र कोको मात्रै;Only coconut and dates|नरिवल र खजुर मात्रै;Only sugarcane in every field|हरेक खेतमा उखु मात्रै',
 'FAO lists potato, barley and buckwheat among crops suited to mountain areas. That does not mean every mountain household grows the same crops.|एफएओले आलु, जौ र फापर हिमाली क्षेत्रमा उपयुक्त बालीमध्ये राख्छ। यसको अर्थ सबै हिमाली परिवारले उही बाली लगाउँछन् भन्ने होइन।')
q('diversity','farms','Why is one food photograph insufficient to represent every Nepali community?|एउटै खानाको फोटोले सबै नेपाली समुदाय किन प्रतिनिधित्व गर्न सक्दैन?',
 'Crops, access and food traditions differ|बाली, पहुँच र खाद्य परम्परा फरक हुन्छन्;Every household eats identical meals|सबै परिवारले ठ्याक्कै उही खाना खान्छन्;Nepal grows no crops|नेपालमा बाली उब्जिँदैन;Food never changes with season|खाना मौसमसँग कहिल्यै बदलिँदैन',
 'Regional crops and livelihoods vary across Nepal. A meal photograph illustrates one example, not a complete national menu.|नेपालभर क्षेत्रीय बाली र जीविका फरक छन्। खानाको फोटोले एउटा उदाहरण देखाउँछ, देशको सम्पूर्ण भोजनसूची होइन।')
q('water','soil','What is an important difference between irrigated khet and rainfed bari?|सिँचाइयुक्त खेत र वर्षामा निर्भर बारीबीच महत्त्वपूर्ण फरक के हो?',
 'How water reaches the crop|बालीसम्म पानी कसरी पुग्छ;Whether the farm is on the Moon|खेती चन्द्रमामा छ कि छैन;Whether crops need sunlight at all|बालीलाई घाम चाहिन्छ कि चाहिँदैन;Whether soil exists|माटो छ कि छैन',
 'Irrigation and rainfall support different cultivation conditions. These terms help explain farming decisions rather than ranking farming communities.|सिँचाइ र वर्षाले खेतीका फरक अवस्था बनाउँछन्। यी शब्दले कृषिसम्बन्धी निर्णय बुझाउँछन्, कृषक समुदायको स्तर तोक्दैनन्।')

chapter('economy','Work, migration and the economy|काम, बसाइँसराइ र अर्थतन्त्र','Trade & everyday life','focus-tea',
 'Labour migration connects decisions made in Nepali households with recruiters, employers and institutions in other countries.|श्रम आप्रवासनले नेपाली परिवारका निर्णयलाई अन्य देशका भर्तीकर्ता, रोजगारदाता र संस्थासँग जोड्छ।','migration')
q('remittance','migration','What is a remittance in the context of labour migration?|श्रम आप्रवासनको सन्दर्भमा विप्रेषण भनेको के हो?',
 'Money a migrant sends home|आप्रवासीले घर पठाउने पैसा;A mountain’s height|हिमालको उचाइ;A river’s original name|नदीको पुरानो नाम;A type of temple roof|मन्दिरको छानाको प्रकार',
 'Remittances are money transfers, often from workers to households. They are connected to employment and family life across borders.|विप्रेषण पैसा पठाउने प्रक्रिया हो, प्रायः कामदारबाट परिवारतर्फ। यो सीमापार रोजगारी र पारिवारिक जीवनसँग जोडिन्छ।')
q('central-bank','nrb','Which institution publishes Nepal’s central-bank annual report?|नेपालको केन्द्रीय बैंकको वार्षिक प्रतिवेदन कुन संस्थाले प्रकाशित गर्छ?',
 'Nepal Rastra Bank|नेपाल राष्ट्र बैंक;Nepal Tourism Board|नेपाल पर्यटन बोर्ड;UNESCO|युनेस्को;International Cricket Council|अन्तर्राष्ट्रिय क्रिकेट परिषद्',
 'Nepal Rastra Bank is the central bank. Its annual reports distinguish financial years and publication dates for monetary and economic information.|नेपाल राष्ट्र बैंक केन्द्रीय बैंक हो। यसका प्रतिवेदनले मौद्रिक तथा आर्थिक सूचनामा आर्थिक वर्ष र प्रकाशन मिति छुट्याउँछन्।')
q('period','nrb','A report published in 2026 covers 2024/25. Which period should accompany its annual figures?|२०२६ मा प्रकाशित प्रतिवेदनले २०२४/२५ समेट्छ। यसको वार्षिक तथ्याङ्कसँग कुन अवधि राख्नुपर्छ?',
 '2024/25, the reporting period|प्रतिवेदन अवधि २०२४/२५;Every future year|भविष्यका सबै वर्ष;Only the download date|डाउनलोड मिति मात्रै;No period at all|कुनै अवधि नराख्ने',
 'A publication year and the period measured are different. Keeping both prevents old economic figures being presented as live 2026 totals.|प्रकाशन वर्ष र मापन गरिएको अवधि फरक हुन्। दुवै राख्दा पुराना आर्थिक तथ्याङ्कलाई २०२६ को प्रत्यक्ष कुल संख्या भन्नबाट बचिन्छ।')
q('recruitment','migration','What does the ILO’s study of migration intermediaries examine?|आप्रवासनका मध्यस्थबारे आईएलओको अध्ययनले के हेर्छ?',
 'How workers interact with recruitment intermediaries|कामदारले भर्तीका मध्यस्थसँग कसरी व्यवहार गर्छन्;How glaciers produce stars|हिमनदीले तारा कसरी बनाउँछन्;The exact age of every temple|हरेक मन्दिरको ठ्याक्कै उमेर;Only royal succession|राजगद्दीको उत्तराधिकार मात्रै',
 'The study follows prospective and returning migrants and their recruitment experiences. It shows that migration includes processes as well as destinations.|अध्ययनले विदेश जान चाहने र फर्किएका आप्रवासीका भर्ती अनुभव हेर्छ। यसले आप्रवासनमा गन्तव्यसँगै प्रक्रिया पनि महत्त्वपूर्ण हुने देखाउँछ।')
q('ldc','ldc','As reviewed on 22 September 2026, how should Nepal’s 24 November 2026 LDC graduation be described?|२२ सेप्टेम्बर २०२६ को समीक्षाअनुसार २४ नोभेम्बर २०२६ को नेपालको अतिकम विकसित मुलुकबाट स्तरोन्नतिलाई कसरी वर्णन गर्नुपर्छ?',
 'A scheduled future milestone|निर्धारित भविष्यको चरण;An event completed in 1911|१९११ मा सम्पन्न घटना;The date of the 2021 census|२०२१ को जनगणनाको मिति;A completed September event|सेप्टेम्बरमा सम्पन्न घटना',
 'The UN listed 24 November 2026 as the scheduled graduation date. The review date comes earlier, so the app must not mark it completed.|संयुक्त राष्ट्रसङ्घले २४ नोभेम्बर २०२६ स्तरोन्नतिको निर्धारित मिति राखेको थियो। समीक्षा त्यसअघि भएकाले एपले यसलाई सम्पन्न भन्न मिल्दैन।')

chapter('communities','Communities, languages and population|समुदाय, भाषा र जनसंख्या','People & ideas','myth-sakela',
 'The 2021 census language report distinguishes a mother-tongue count from the number of caste and ethnic categories.|२०२१ को जनगणनाको भाषा प्रतिवेदनले मातृभाषाको संख्या र जातजातिका समूहको संख्या छुट्याउँछ।','languages')
q('population','census','What population did Nepal’s 2021 census report?|नेपालको २०२१ को जनगणनाले कति जनसंख्या देखायो?',
 '29,164,578|२९,१६४,५७८;2,916,457|२,९१६,४५७;291,645,780|२९१,६४५,७८०;9,164,578|९,१६४,५७८',
 'The census reported 29,164,578 people for 2021. This is a dated census result and should not be presented as a live population counter.|जनगणनाले २०२१ मा २९,१६४,५७८ जनसंख्या देखायो। यो मितिसहितको नतिजा हो, हालको प्रत्यक्ष जनसंख्या गणक होइन।')
q('tongues','languages','How many mother tongues were recorded in the 2021 census language report?|२०२१ को जनगणनाको भाषा प्रतिवेदनमा कति मातृभाषा अभिलेख गरिए?',
 '124|१२४;7|७;77|७७;14|१४',
 'The report records 124 mother tongues. A language category is not the same thing as a province or an ethnic category.|प्रतिवेदनले १२४ मातृभाषा अभिलेख गर्छ। भाषाको वर्ग प्रदेश वा जातीय वर्गसँग एउटै कुरा होइन।')
q('mother-tongue','languages','What does a mother-tongue census question primarily record?|मातृभाषासम्बन्धी जनगणनाको प्रश्नले मुख्यतः के अभिलेख गर्छ?',
 'A person’s reported first language|व्यक्तिले बताएको पहिलो भाषा;Their province’s elevation|उनीहरूको प्रदेशको उचाइ;Their favourite sport only|मनपर्ने खेल मात्रै;The age of their house|घरको उमेर',
 'Mother-tongue information concerns language. People can use several languages, so one category does not describe every part of their identity.|मातृभाषाको सूचना भाषासँग सम्बन्धित हुन्छ। व्यक्तिले धेरै भाषा प्रयोग गर्न सक्छन्, त्यसैले एउटै वर्गले सम्पूर्ण पहिचान बताउँदैन।')
q('national-language','constitution','How does the 2015 Constitution describe languages spoken as mother tongues in Nepal?|२०१५ को संविधानले नेपालमा मातृभाषाका रूपमा बोलिने भाषालाई कसरी वर्णन गर्छ?',
 'All are languages of the nation|सबै राष्ट्रभाषा हुन्;Only English is a national language|अङ्ग्रेजी मात्रै राष्ट्रभाषा हो;Only one community may use a language|एउटै समुदायले मात्रै भाषा प्रयोग गर्न सक्छ;They are all foreign languages|ती सबै विदेशी भाषा हुन्',
 'Article 6 recognises all mother tongues spoken in Nepal as languages of the nation. This differs from provisions about official language use.|धारा ६ ले नेपालमा बोलिने सबै मातृभाषालाई राष्ट्रभाषा मान्छ। यो सरकारी कामकाजको भाषासम्बन्धी व्यवस्थाभन्दा फरक विषय हो।')
q('identity','languages','Which approach best respects Nepal’s linguistic diversity?|कुन तरिकाले नेपालको भाषिक विविधताको सम्मान गर्छ?',
 'Name languages carefully and avoid equating one language with every person|भाषाको नाम सावधानीपूर्वक राख्ने र एउटै भाषा सबैसँग नजोड्ने;Assume everyone has one identical mother tongue|सबैको एउटै मातृभाषा मान्ने;Replace all community names with a number|सबै समुदायका नामको ठाउँमा अंक राख्ने;Treat language and altitude as identical|भाषा र उचाइ एउटै मान्ने',
 'Census categories help describe patterns, but individuals and communities have richer identities than a single statistical label can express.|जनगणनाका वर्गले ढाँचा बुझाउँछन्, तर व्यक्ति र समुदायको पहिचान एउटा तथ्याङ्कीय चिनारीभन्दा धेरै विस्तृत हुन्छ।')

chapter('arts','Craft, music and cinema|शिल्प, सङ्गीत र चलचित्र','Art & heritage','focus-pottery',
 'Kathmandu’s City of Film designation and Lalitpur’s City of Music designation recognise different creative fields.|काठमाडौंको चलचित्र सहर र ललितपुरको सङ्गीत सहरको मान्यताले फरक सिर्जनात्मक क्षेत्रलाई चिन्छन्।','creative')
q('film-year','film','When did Kathmandu join UNESCO’s Creative Cities Network as a City of Film?|काठमाडौं चलचित्र सहरका रूपमा युनेस्कोको सिर्जनात्मक सहर सञ्जालमा कहिले जोडियो?',
 '2023|२०२३;1979|१९७९;1911|१९११;2008|२००८',
 'Kathmandu’s City of Film designation dates to 2023. It is separate from the Kathmandu Valley’s 1979 World Heritage inscription.|काठमाडौंको चलचित्र सहरको मान्यता सन् २०२३ को हो। यो काठमाडौं उपत्यकाको १९७९ को विश्व सम्पदा सूचीकरणभन्दा फरक हो।')
q('music-city','music','Which Nepali city joined the Creative Cities Network for music in 2025?|सन् २०२५ मा सङ्गीतका लागि सिर्जनात्मक सहर सञ्जालमा कुन नेपाली सहर जोडियो?',
 'Lalitpur|ललितपुर;Biratnagar|विराटनगर;Dhangadhi|धनगढी;Jumla|जुम्ला',
 'UNESCO lists Lalitpur as a Creative City of Music from 2025, connecting living musical traditions with contemporary creative activity.|युनेस्कोले २०२५ देखि ललितपुरलाई सङ्गीतको सिर्जनात्मक सहर राख्छ। यसले जीवित सङ्गीत परम्परा र समकालीन सिर्जना जोड्छ।')
q('network','creative','What is the difference between Creative City membership and World Heritage inscription?|सिर्जनात्मक सहर सदस्यता र विश्व सम्पदा सूचीकरणबीच के फरक छ?',
 'They are different UNESCO programmes with different purposes|ती फरक उद्देश्य भएका युनेस्कोका फरक कार्यक्रम हुन्;They are the same title with two spellings|ती दुई हिज्जे भएको एउटै उपाधि हुन्;Every member city is a new country|हरेक सदस्य सहर नयाँ देश हो;Both are cricket competitions|दुवै क्रिकेट प्रतियोगिता हुन्',
 'Creative Cities focus on creative fields and cooperation. World Heritage inscription identifies properties of outstanding universal value.|सिर्जनात्मक सहरले सिर्जनात्मक क्षेत्र र सहकार्यमा जोड दिन्छ। विश्व सम्पदाले उत्कृष्ट विश्वव्यापी मूल्य भएका सम्पदा चिनाउँछ।')
q('industry','creative','Why study crafts and music alongside Nepal’s political history?|नेपालको राजनीतिक इतिहाससँगै शिल्प र सङ्गीत किन पढ्ने?',
 'They reveal livelihoods, skills and cultural participation|तिनले जीविका, सीप र सांस्कृतिक सहभागिता देखाउँछन्;Only rulers ever make history|शासकले मात्रै इतिहास बनाउँछन्;Creative work has no workers|सिर्जनात्मक काममा कामदार हुँदैनन्;All art was made in one year|सबै कला एउटै वर्ष बनाइयो',
 'The UNESCO assessment treats cultural activity as work and community life. It broadens history beyond changes of government alone.|युनेस्कोको मूल्याङ्कनले सांस्कृतिक गतिविधिलाई काम र सामुदायिक जीवन मान्छ। यसले सरकार परिवर्तनभन्दा परको इतिहास पनि देखाउँछ।')
q('film-context','film','Which activity belongs to Kathmandu’s recognised film ecosystem?|काठमाडौंको मान्यता प्राप्त चलचित्र क्षेत्रमा कुन गतिविधि पर्छ?',
 'Film festivals and local filmmaking|चलचित्र महोत्सव र स्थानीय चलचित्र निर्माण;Only measuring glacier depth|हिमनदीको गहिराइ नाप्ने मात्रै;Only managing ocean ports|समुद्री बन्दरगाह चलाउने मात्रै;Only counting rhinos|गैंडा गन्ने मात्रै',
 'UNESCO describes film festivals, filmmakers and supporting local communities as part of Kathmandu’s creative film scene.|युनेस्कोले चलचित्र महोत्सव, चलचित्रकर्मी र सहयोगी स्थानीय समुदायलाई काठमाडौंको सिर्जनात्मक चलचित्र क्षेत्रको हिस्सा मान्छ।')

chapter('services','Education, health and scientific milestones|शिक्षा, स्वास्थ्य र वैज्ञानिक चरण','People & ideas','focus-school',
 'NepaliSat-1 travelled to space before its June 2019 deployment from the International Space Station: launch and deployment are different events.|नेपालीस्याट–१ अन्तर्राष्ट्रिय अन्तरिक्ष स्टेसनबाट जुन २०१९ मा छोडिनुअघि अन्तरिक्षमा पुगेको थियो। प्रक्षेपण र कक्षमा छोड्नु फरक घटना हुन्।','satellite')
q('health-year','health','When did Nepal’s Female Community Health Volunteer programme begin?|नेपालको महिला सामुदायिक स्वास्थ्य स्वयंसेविका कार्यक्रम कहिले सुरु भयो?',
 '1988|१९८८;1911|१९११;1816|१८१६;2026|२०२६',
 'UNICEF dates the programme’s beginning to 1988. Community volunteers help connect households with public-health services and information.|युनिसेफले कार्यक्रमको सुरुवात सन् १९८८ मा भएको बताउँछ। स्वयंसेविकाले परिवारलाई जनस्वास्थ्य सेवा र सूचनासँग जोड्छन्।')
q('tu','tu','In which year was Tribhuvan University established?|त्रिभुवन विश्वविद्यालय कुन वर्ष स्थापना भयो?',
 '1959|१९५९;1768|१७६८;1911|१९११;2008|२००८',
 'Tribhuvan University’s institutional history records its establishment in 1959, a milestone in the development of higher education in Nepal.|त्रिभुवन विश्वविद्यालयको संस्थागत इतिहासले स्थापना वर्ष १९५९ उल्लेख गर्छ। यो नेपालको उच्च शिक्षाको विकासमा महत्त्वपूर्ण चरण हो।')
q('satellite-date','satellite','When was NepaliSat-1 deployed from the Kibo module?|नेपालीस्याट–१ किबो मोड्युलबाट कहिले छोडियो?',
 '17 June 2019|१७ जुन २०१९;20 September 2015|२० सेप्टेम्बर २०१५;22 May 1911|२२ मे १९११;14 December 1955|१४ डिसेम्बर १९५५',
 'JAXA reports deployment on 17 June 2019. The date describes release from the space station, not the earlier launch carrying it there.|जाक्साले १७ जुन २०१९ मा छोडिएको बताउँछ। यो अन्तरिक्ष स्टेसनबाट छोडिएको मिति हो, त्यहाँ लैजाने पहिलेको प्रक्षेपण मिति होइन।')
q('satellite-partners','satellite','Which partnership developed NepaliSat-1?|नेपालीस्याट–१ कुन सहकार्यबाट विकास भयो?',
 'NAST and Kyushu Institute of Technology|नास्ट र क्युशु इन्स्टिच्युट अफ टेक्नोलोजी;UNESCO and the ICC|युनेस्को र आईसीसी;Only a cricket club|एउटा क्रिकेट क्लब मात्रै;The Malla royal courts|मल्ल दरबारहरू',
 'JAXA names Nepal Academy of Science and Technology and Kyushu Institute of Technology as co-developers within the BIRDS collaboration.|जाक्साले बर्ड्स सहकार्यमा नेपाल विज्ञान तथा प्रविधि प्रज्ञा प्रतिष्ठान र क्युशु इन्स्टिच्युट अफ टेक्नोलोजीलाई सहविकासकर्ता बताउँछ।')
q('public-service','education','Why include a school’s electricity supply in a lesson about education?|शिक्षासम्बन्धी पाठमा विद्यालयको विद्युत् आपूर्ति किन समेट्ने?',
 'Learning depends partly on reliable supporting services|सिकाइ केही हदसम्म भरपर्दा सहायक सेवामा निर्भर हुन्छ;Education only means owning a screen|शिक्षा भनेको स्क्रिन हुनु मात्रै हो;Electricity replaces all teachers|विद्युत्ले सबै शिक्षकलाई प्रतिस्थापन गर्छ;Every school has identical needs|सबै विद्यालयको आवश्यकता उस्तै हुन्छ',
 'The UNDP school example links dependable power with digital lessons. Equipment, trained people and usable services work together.|यूएनडीपीको विद्यालय उदाहरणले भरपर्दो विद्युत् र डिजिटल पाठ जोड्छ। उपकरण, तालिमप्राप्त व्यक्ति र प्रयोगयोग्य सेवा मिलेर काम गर्छन्।')

chapter('citizenship','Citizenship, rights and international links|नागरिकता, अधिकार र अन्तर्राष्ट्रिय सम्बन्ध','Democracy & society','wiki-constitution',
 'Nepal joined the United Nations in 1955 and began contributing to UN peacekeeping in 1958: two related but distinct milestones.|नेपाल सन् १९५५ मा संयुक्त राष्ट्रसङ्घमा जोडियो र १९५८ मा शान्ति स्थापनामा योगदान सुरु गर्‍यो। यी सम्बन्धित तर फरक चरण हुन्।','un')
q('government','constitution','Which three levels form Nepal’s federal structure under the 2015 Constitution?|२०१५ को संविधानअनुसार नेपालको सङ्घीय संरचना कुन तीन तहबाट बन्छ?',
 'Federation, provinces and local level|सङ्घ, प्रदेश र स्थानीय तह;King, empire and colony|राजा, साम्राज्य र उपनिवेश;Only districts and villages|जिल्ला र गाउँ मात्रै;Only one city government|एउटा नगर सरकार मात्रै',
 'Article 56 describes the federation, provinces and local level. Their constitutional relationship is different from Nepal’s earlier centralised systems.|धारा ५६ ले सङ्घ, प्रदेश र स्थानीय तह वर्णन गर्छ। तिनको संवैधानिक सम्बन्ध नेपालको पहिलेको केन्द्रीकृत प्रणालीभन्दा फरक छ।')
q('un-date','un','On which date did Nepal join the United Nations?|नेपाल संयुक्त राष्ट्रसङ्घमा कुन मितिमा प्रवेश गर्‍यो?',
 '14 December 1955|१४ डिसेम्बर १९५५;17 June 2019|१७ जुन २०१९;22 May 1911|२२ मे १९११;5 March 2026|५ मार्च २०२६',
 'Nepal’s Ministry of Foreign Affairs records admission on 14 December 1955 under General Assembly resolution 995(X).|नेपालको परराष्ट्र मन्त्रालयले महासभाको प्रस्ताव ९९५(१०) अनुसार १४ डिसेम्बर १९५५ मा सदस्यता प्राप्त गरेको उल्लेख गर्छ।')
q('peacekeeping','un','When did Nepal begin participating in UN peacekeeping?|नेपालले संयुक्त राष्ट्रसङ्घीय शान्ति स्थापनामा कहिलेदेखि भाग लिन थाल्यो?',
 '1958|१९५८;1769|१७६९;1846|१८४६;2015|२०१५',
 'The Ministry of Foreign Affairs dates Nepal’s peacekeeping participation to 1958, three years after joining the United Nations.|परराष्ट्र मन्त्रालयले नेपालको शान्ति स्थापना सहभागिता १९५८ देखि भएको बताउँछ, संयुक्त राष्ट्रसङ्घमा प्रवेश गरेको तीन वर्षपछि।')
q('indigenous','indigenous','Which ILO convention did Nepal ratify in 2007 concerning Indigenous and tribal peoples?|नेपालले आदिवासी र जनजातिसम्बन्धी आईएलओको कुन महासन्धि २००७ मा अनुमोदन गर्‍यो?',
 'Convention 169|महासन्धि १६९;Convention 1 only|महासन्धि १ मात्रै;The Sugauli Treaty|सुगौली सन्धि;The ICC playing conditions|आईसीसीको खेल नियम',
 'ILO records Nepal’s ratification of Convention 169 in 2007. Ratification is a dated international commitment, not proof that every challenge is resolved.|आईएलओले नेपालले २००७ मा महासन्धि १६९ अनुमोदन गरेको अभिलेख गर्छ। अनुमोदन अन्तर्राष्ट्रिय प्रतिबद्धता हो, सबै चुनौती समाधान भएको प्रमाण होइन।')
q('sources','constitution','For a question about the 2015 constitutional structure, which source is most direct?|२०१५ को संवैधानिक संरचनाको प्रश्नका लागि सबैभन्दा प्रत्यक्ष स्रोत कुन हो?',
 'The Constitution’s text|संविधानको पाठ;An uncaptioned landscape photo|क्याप्सन नभएको भू-दृश्य फोटो;A cricket scorecard|क्रिकेटको स्कोरकार्ड;A fictional king’s diary|काल्पनिक राजाको डायरी',
 'The constitutional text directly states institutional arrangements. Photographs and stories may provide context but do not replace that written source.|संविधानको पाठले संस्थागत व्यवस्था प्रत्यक्ष बताउँछ। फोटो र कथाले सन्दर्भ दिन सक्छन्, तर लिखित स्रोतको ठाउँ लिन सक्दैनन्।')

chapter('sport','Sport and Nepal on the world stage|खेलकुद र विश्व मञ्चमा नेपाल','People & ideas','focus-cricket',
 'A photograph of Kirtipur’s cricket ground shows a place, not proof that a particular international match was played there.|कीर्तिपुरको क्रिकेट मैदानको फोटोले ठाउँ देखाउँछ, कुनै खास अन्तर्राष्ट्रिय खेल त्यहीँ भएको प्रमाण होइन।','sport')
q('scotland','sport','Which opponent did Nepal beat at the Men’s T20 World Cup on 17 February 2026?|१७ फेब्रुअरी २०२६ मा पुरुष टी–२० विश्वकपमा नेपालले कुन प्रतिद्वन्द्वीलाई हरायो?',
 'Scotland|स्कटल्यान्ड;Brazil|ब्राजिल;Japan|जापान;Canada|क्यानडा',
 'The ICC’s dated match page records Scotland versus Nepal on 17 February 2026 and Nepal’s landmark victory. This is a specific match result.|आईसीसीको मितिसहितको खेल पृष्ठले १७ फेब्रुअरी २०२६ को स्कटल्यान्ड–नेपाल खेल र नेपालको महत्त्वपूर्ण जित अभिलेख गर्छ।')
q('format','sport','Which cricket format was used in Nepal’s February 2026 World Cup match with Scotland?|फेब्रुअरी २०२६ मा स्कटल्यान्डसँग नेपालको विश्वकप खेल कुन ढाँचामा थियो?',
 'T20|टी–२०;A five-day Test|पाँचदिने टेस्ट;A football final|फुटबल फाइनल;A marathon|म्याराथन',
 'The match belonged to the ICC Men’s T20 World Cup. Naming the format avoids confusing it with ODI or Test cricket competitions.|खेल आईसीसी पुरुष टी–२० विश्वकपको थियो। ढाँचा खुलाउँदा यसलाई एकदिवसीय वा टेस्ट क्रिकेटसँग मिसिन दिँदैन।')
q('2024','sport2024','What happened to Nepal’s scheduled 2024 World Cup match against Sri Lanka in Florida?|फ्लोरिडामा श्रीलङ्कासँग नेपालको निर्धारित २०२४ विश्वकप खेलमा के भयो?',
 'It was abandoned because of rain|वर्षाका कारण रद्द भयो;Nepal won a five-day Test|नेपालले पाँचदिने टेस्ट जित्यो;It was moved to Rara Lake|रारा तालमा सारियो;It became a football match|फुटबल खेल बन्यो',
 'The ICC reported the match abandoned after heavy rain. A scheduled fixture does not always produce a completed match result.|आईसीसीले भारी वर्षापछि खेल रद्द भएको बतायो। निर्धारित खेलबाट सधैँ सम्पन्न खेलको नतिजा निस्कँदैन।')
q('match-date','sport','Which detail makes a sporting milestone suitable for a historical timeline?|कुन विवरणले खेल उपलब्धिलाई ऐतिहासिक समयरेखामा राख्न उपयुक्त बनाउँछ?',
 'The date, competition and verified result|मिति, प्रतियोगिता र पुष्टि भएको नतिजा;Only a player’s nickname|खेलाडीको उपनाम मात्रै;An unrelated stadium photograph|सम्बन्ध नभएको रंगशालाको फोटो;A prediction presented as a result|भविष्यवाणीलाई नतिजा भनेर प्रस्तुत गर्नु',
 'A dated match record identifies what happened in a particular competition. A prediction or generic venue image cannot establish the result.|मितिसहितको खेल अभिलेखले खास प्रतियोगितामा के भयो बताउँछ। भविष्यवाणी वा सामान्य मैदानको फोटोले नतिजा पुष्टि गर्दैन।')
q('record','sport2024','How should a rain-abandoned match appear in learning notes?|वर्षाले रद्द भएको खेल सिकाइ नोटमा कसरी देखाउनुपर्छ?',
 'As abandoned, with its date and context|मिति र सन्दर्भसहित रद्द भएको भनेर;As a win for both teams|दुवै टोलीको जित भनेर;As proof no tournament existed|प्रतियोगिता नै नभएको प्रमाण भनेर;As a future match forever|सधैँ भविष्यको खेल भनेर',
 'An abandoned fixture is part of sporting history even without a winner. Reporting its actual status is more accurate than inventing a result.|विजेता नभए पनि रद्द खेल खेलकुद इतिहासको हिस्सा हो। नतिजा बनाउनु भन्दा वास्तविक अवस्था लेख्नु सही हुन्छ।')

chapter('2026','Nepal through September 2026|सेप्टेम्बर २०२६ सम्मको नेपाल','Democracy & society','wiki-balen',
 'A current-affairs lesson needs both the event date and a review date so readers know the limits of the snapshot.|समसामयिक पाठमा घटना मिति र समीक्षा मिति दुवै चाहिन्छ, ताकि पाठकले जानकारीको समयसीमा बुझून्।','election-2026')
q('election-date','election-2026','In Nepal’s March 2026 timeline, which date marks the House election rather than the prime minister’s appointment?|नेपालको मार्च २०२६ को समयरेखामा प्रधानमन्त्री नियुक्तिको सट्टा प्रतिनिधिसभा निर्वाचन जनाउने मिति कुन हो?',
 '5 March 2026|५ मार्च २०२६;17 February 2026|१७ फेब्रुअरी २०२६;24 November 2026|२४ नोभेम्बर २०२६;17 June 2019|१७ जुन २०१९',
 'The UNDP election report documents the House election held on 5 March 2026. Election day and a later government’s appointment are different events.|यूएनडीपीको निर्वाचन प्रतिवेदनले ५ मार्च २०२६ को प्रतिनिधिसभा निर्वाचन अभिलेख गर्छ। मतदान र पछि सरकार नियुक्त हुनु फरक घटना हुन्।')
q('appointment','shah-2026','Who took office as Nepal’s prime minister on 27 March 2026?|२७ मार्च २०२६ मा नेपालको प्रधानमन्त्री पद कसले सम्हाले?',
 'Balendra Shah|बालेन्द्र शाह;Prithvi Narayan Shah|पृथ्वीनारायण शाह;Jung Bahadur Rana|जङ्गबहादुर राणा;Manadeva|मानदेव',
 'Japan’s Ministry of Foreign Affairs issued congratulations on Balendra Shah taking office on 27 March 2026, providing a dated diplomatic record.|जापानको परराष्ट्र मन्त्रालयले २७ मार्च २०२६ मा बालेन्द्र शाहले पद सम्हालेकोमा बधाई दियो। यो मितिसहितको कूटनीतिक अभिलेख हो।')
q('review','election-2026','What does “reviewed through 22 September 2026” tell a learner?|“२२ सेप्टेम्बर २०२६ सम्म समीक्षा गरिएको” ले सिक्ने व्यक्तिलाई के बताउँछ?',
 'The latest date covered by this checked snapshot|यस जाँचिएको विवरणले समेटेको पछिल्लो मिति;That every future event is known|भविष्यका सबै घटना थाहा छन्;That no later changes are possible|पछि परिवर्तन सम्भव छैन;That every statistic was measured that day|सबै तथ्याङ्क त्यही दिन मापन गरिएका हुन्',
 'A review date marks the information cutoff. Individual facts still retain their event or survey dates, and later developments need a new review.|समीक्षा मितिले जानकारीको सीमा देखाउँछ। तथ्यको आफ्नै घटना वा सर्वेक्षण मिति हुन्छ, र पछिका परिवर्तनलाई नयाँ समीक्षा चाहिन्छ।')
q('sequence','shah-2026','Which sequence correctly places Nepal’s March 2026 milestones?|नेपालका मार्च २०२६ का चरणको कुन क्रम सही छ?',
 'House election, then Shah taking office|प्रतिनिधिसभा निर्वाचन, त्यसपछि शाहले पद सम्हाल्नु;Shah taking office, then the 1955 UN admission|शाहले पद सम्हाल्नु, त्यसपछि १९५५ को राष्ट्रसङ्घ प्रवेश;LDC graduation completed before the election|निर्वाचनअघि स्तरोन्नति सम्पन्न हुनु;NepaliSat deployment after the March election|मार्च निर्वाचनपछि नेपालीस्याट छोडिनु',
 'The House election was on 5 March and Shah took office on 27 March 2026. A timeline keeps related events distinct and ordered.|प्रतिनिधिसभा निर्वाचन ५ मार्च र शाहको पदबहाली २७ मार्च २०२६ मा भयो। समयरेखाले सम्बन्धित घटना छुट्टाछुट्टै क्रममा राख्छ।')
q('multiple-fields','creative','Which approach gives a broader picture of Nepal through 2026?|२०२६ सम्मको नेपालको विस्तृत चित्र कुन तरिकाले दिन्छ?',
 'Combine political, social, cultural and environmental histories|राजनीतिक, सामाजिक, सांस्कृतिक र वातावरणीय इतिहास जोड्ने;Study only the latest prime minister|पछिल्लो प्रधानमन्त्री मात्रै पढ्ने;Replace all dates with rumours|सबै मितिको ठाउँमा हल्ला राख्ने;Treat one photograph as the whole country|एउटै फोटो पूरै देश मान्ने',
 'Creative industries, communities, public services and environmental change belong alongside political milestones in a wider study of Nepal.|नेपालको विस्तृत अध्ययनमा राजनीतिक चरणसँगै सिर्जनात्मक उद्योग, समुदाय, सार्वजनिक सेवा र वातावरणीय परिवर्तन पनि पर्छन्।')

def write(path,data):path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def publish_translations(root):
 catalog=json.loads((root/'backend/content/nepali-translations.json').read_text(encoding='utf-8'))
 catalog['entries'].update(TRANSLATIONS)
 for folder in ['backend/content','mobile/assets']:write(root/folder/'nepali-translations.json',catalog)

def publish_photos(root):
 photos=json.loads((root/'backend/content/photos.json').read_text(encoding='utf-8'))
 new=json.loads((root/'backend/content/focus-photos.json').read_text(encoding='utf-8'))
 photos=[p for p in photos if not p['id'].startswith('focus-')]+new
 for folder in ['backend/content','mobile/assets']:write(root/folder/'photos.json',photos)

def expand(root,chapters,questions):
 assert len(QUESTIONS)==60 and len(CHAPTERS)==12
 assert set(Counter(q['category'] for q in QUESTIONS).values())=={5}
 assert not ({q['id'] for q in QUESTIONS}&{q['id'] for q in questions})
 chapters.extend({k:v for k,v in c.items() if k not in ['discovery','discoverySource']} for c in CHAPTERS)
 write(root/'backend/content/focus-questions.json',QUESTIONS)
 write(root/'backend/content/focus-sources.json',{k:dict(title=v[0],publisher=v[1],url=v[2],checked=REVIEWED) for k,v in SOURCES.items()})
 publish_photos(root);publish_translations(root)
 return questions+QUESTIONS

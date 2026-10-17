"""Reading companions to the regional and social history expansion."""
import json
import math
from history_coverage import t, SOURCES, TRANSLATIONS, write

LESSONS = []


def lesson(slug, title, subtitle, photo, chapters, intro, sections, goals, takeaways, reflection, glossary):
    rows = []
    for heading, first, second, refs in sections:
        rows.append(dict(title=t(heading), paragraphs=[t(first),t(second)], sources=['coverage-'+s for s in refs.split()]))
    item = dict(id='coverage-'+slug, path='history', title=t(title), subtitle=t(subtitle),
        image='/media/photos/'+photo+'.jpg', chapters=['coverage-'+s for s in chapters.split()],
        intro=t(intro), sections=rows, goals=[t(v) for v in goals],
        takeaways=[t(v) for v in takeaways], reflection=t(reflection),
        glossary=[dict(term=t(a),meaning=t(b)) for a,b in glossary], note='',
        sourceIds=list(dict.fromkeys(s for row in rows for s in row['sources'])))
    item['wordCount']=len(' '.join([item['intro'],*[p for row in rows for p in row['paragraphs']],*item['takeaways'],item['reflection']]).split())
    item['minutes']=max(2,math.ceil(item['wordCount']/180))
    assert item['wordCount'] >= 250, (slug,item['wordCount'])
    LESSONS.append(item)


lesson('regions','Many regions, connected histories|धेरै क्षेत्र, जोडिएका इतिहास',
 'Read Nepal from the Terai to the eastern and western hills.|तराईदेखि पूर्वी र पश्चिमी पहाडसम्मको नेपाल पढ्नुहोस्।',
 'atlas-lo','early-terai mithila east farwest himalayan',
 'Nepal’s history cannot be reduced to the succession of rulers in one valley. Settlements, trade routes, local institutions and remembered traditions help us ask different questions. This guide connects places already introduced in the quiz while showing why the evidence for one region cannot simply be transferred to another.|नेपालको इतिहासलाई एउटै उपत्यकाका शासकको उत्तराधिकारमा सीमित गर्न मिल्दैन। बस्ती, व्यापार मार्ग, स्थानीय संस्था र स्मृतिमा रहेका परम्पराले फरक प्रश्न उठाउँछन्। यस पाठले क्विजका स्थल जोड्दै एउटा क्षेत्रको प्रमाण अर्कोमा जस्ताको तस्तै लागू गर्न नमिल्ने देखाउँछ।',[
 ('The plains contain many kinds of evidence|मैदानमा विभिन्न प्रकारका प्रमाण छन्',
  'Tilaurakot’s settlement remains and Ramagrama’s buried structures invite questions about town planning, religious activity and the extent of an archaeological site. A visible monument may be only one part of a much larger landscape. Protection depends on knowing what lies beneath nearby ground as well as what stands above it.|तिलौराकोटका बस्ती अवशेष र रामग्रामका जमिनमुनिका संरचनाले नगर योजना, धार्मिक गतिविधि र पुरातात्त्विक स्थलको विस्तारबारे प्रश्न उठाउँछन्। देखिने स्मारक ठूलो भू-दृश्यको एउटा अंश मात्र हुन सक्छ। संरक्षणमा जमिनमाथि र मुनि दुवैतिर के छ भन्ने ज्ञान चाहिन्छ।',
  'Janakpur adds another kind of connection: Mithila artistic practice and religious remembrance. The association with Sita belongs to religious and literary tradition. The age of a surviving temple, the age of a story and the date of a modern heritage nomination are different matters. Keep these distinctions when comparing places.|जनकपुरले मिथिलाको कलात्मक अभ्यास र धार्मिक स्मृतिको अर्को सम्बन्ध थप्छ। सीतासँगको सम्बन्ध धार्मिक र साहित्यिक परम्परामा पर्छ। हालको मन्दिर, कथा र आधुनिक सम्पदा मनोनयनका मिति फरक कुरा हुन्। स्थल तुलना गर्दा यी भिन्नता सम्झनुपर्छ।',
  'tilaurakot ramagrama janaki mithila'),
 ('Follow the eastern and western hills|पूर्वी र पश्चिमी पहाडलाई पछ्याउनुहोस्',
  'Dharan’s municipal account locates Vijayapur within the history of the eastern hills, while a government account distinguishes the older Chandra Nagar market from later Juddha Nagar. Such records let us study several layers of the same town rather than assign its entire history to a single founding moment.|धरानको नगर विवरणले विजयपुरलाई पूर्वी पहाडको इतिहासमा राख्छ। अर्को सरकारी विवरणले पुरानो चन्द्रनगर र पछिको जुद्धनगर बजार छुट्याउँछ। यस्ता अभिलेखले सहरको सम्पूर्ण इतिहासलाई एउटै स्थापना क्षणमा सीमित नगरी विभिन्न तह अध्ययन गर्न दिन्छन्।',
  'In the far west, Dadeldhura’s district introduction identifies Ajaymerukot and Amargadhi as historical sites. Local accounts also describe festivals and community life. A place-name in an official guide can establish a useful starting point, but it cannot by itself settle every disputed date, founder or boundary of a former kingdom.|सुदूरपश्चिममा डडेल्धुराको परिचयले अजयमेरुकोट र अमरगढीलाई ऐतिहासिक स्थल चिनाउँछ। स्थानीय विवरणमा पर्व र सामुदायिक जीवन पनि छन्। सरकारी विवरणको स्थलनाम उपयोगी सुरुवात हो, तर त्यसैले मात्र पुरानो राज्यका सबै विवादित मिति, संस्थापक वा सीमा निश्चित हुँदैनन्।',
  'dharan dharan-markets dadeldhura ajaymeru'),
 ('Connect regions without flattening them|क्षेत्रको भिन्नता नमेटी तिनलाई जोड्नुहोस्',
  'Sinja and Lo Manthang illustrate the importance of political centres beyond Kathmandu. Their remains and descriptions point to different regional settings. At Lo, the palace, monasteries and trading route belong to one connected settlement. Studying exchange helps us ask who moved, what institutions supported movement and how communities maintained relationships.|सिँजा र लोमान्थाङले काठमाडौँबाहिरका राजनीतिक केन्द्रको महत्त्व देखाउँछन्। तिनका अवशेष र विवरण फरक क्षेत्रीय परिवेशसँग जोडिन्छन्। लोमा दरबार, गुम्बा र व्यापार मार्ग एउटै बस्तीका सम्बन्धित अंश हुन्। आदानप्रदान अध्ययन गर्दा मानिसको आवागमन, सहयोगी संस्था र समुदायबीचको सम्बन्ध बुझ्न सकिन्छ।',
  'Use a map and a timeline together. Mark where an event or object belongs, then identify the source behind the claim. Leave a question open when the evidence is incomplete. This approach makes room for regional histories without pretending that every community shared the same experience or changed at the same pace.|नक्सा र समयरेखा सँगै प्रयोग गर्नुहोस्। घटना वा वस्तुको स्थान राखेर दाबीको स्रोत चिनाउनुहोस्। प्रमाण अपूरो हुँदा प्रश्न खुलै राख्नुहोस्। यसरी सबै समुदायको अनुभव र परिवर्तनको गति उस्तै थियो नभनी क्षेत्रीय इतिहास समेट्न सकिन्छ।',
  'sinja lo tansen')],
 ['Compare regional histories using place and evidence|स्थान र प्रमाणबाट क्षेत्रीय इतिहास तुलना गर्ने','Distinguish archaeological dates from remembered traditions|पुरातात्त्विक मिति र सम्झिएका परम्परा छुट्याउने'],
 ['One capital’s history is not the whole country’s history.|एउटा राजधानीको इतिहास देशको सम्पूर्ण इतिहास होइन।','A site can preserve several historical layers.|एउटा स्थलमा इतिहासका धेरै तह सुरक्षित हुन सक्छन्।'],
 'Choose a historical place outside your own region. Which source tells you where it is, and what further evidence would you need before assigning an exact date to it?|आफ्नो क्षेत्रबाहिरको ऐतिहासिक स्थल छान्नुहोस्। कुन स्रोतले त्यसको स्थान बताउँछ र ठ्याक्कै मिति दिन थप कस्तो प्रमाण चाहिन्छ?',
 [('Regional history|क्षेत्रीय इतिहास','The study of a particular area and its connections with other places.|कुनै क्षेत्र र अन्य स्थानसँग त्यसका सम्बन्धको अध्ययन।'),('Historical layer|ऐतिहासिक तह','Evidence of one period within a place shaped by several periods.|धेरै कालले बनाएको स्थलमा कुनै एक कालको प्रमाण।')])

lesson('society','History from the lives of ordinary people|साधारण मानिसको जीवनबाट इतिहास',
 'Connect labour, equality and public participation.|श्रम, समानता र सार्वजनिक सहभागितालाई जोड्नुहोस्।',
 'wiki-democracy','labour rights representation',
 'Political history includes much more than the people who hold the highest offices. Work, land, education and the ability to speak in public also shape lives. Studying social reform means following both a decision written on paper and the experiences of the people it was supposed to benefit.|राजनीतिक इतिहासमा उच्च पदका व्यक्तिभन्दा धेरै कुरा पर्छन्। काम, भूमि, शिक्षा र सार्वजनिक रूपमा बोल्न पाउने क्षमताले पनि जीवन बनाउँछन्। सामाजिक सुधार अध्ययन गर्दा कागजको निर्णय र त्यसबाट लाभ पाउनुपर्ने मानिसको अनुभव दुवै पछ्याउनुपर्छ।',[
 ('Freedom and livelihoods|स्वतन्त्रता र जीविका',
  'The ILO records the government’s decision to abolish the Kamaiya system in July 2000. Debt obligations had tied families to labour arrangements that restricted their freedom. To understand this change, ask what the announcement ended legally and what kinds of material support were needed to make that freedom usable in everyday life.|आईएलओले जुलाई २००० मा कमैया प्रथा उन्मूलन गर्ने सरकारी निर्णय उल्लेख गर्छ। ऋण दायित्वले परिवारलाई स्वतन्त्रता सीमित हुने श्रम व्यवस्थामा बाँधेको थियो। परिवर्तन बुझ्न कानुनी रूपमा के अन्त्य भयो र दैनिक जीवनमा स्वतन्त्रता उपयोग गर्न के सहयोग चाहियो भनेर सोध्नुपर्छ।',
  'Later reporting describes former bonded labourers facing difficulties with land and employment. Training and livelihood opportunities therefore belong to the same history as the original declaration. Do not confuse the announcement of a reform with proof that every family’s situation changed immediately or that unequal social relations disappeared on the same day.|पछिका विवरणले पूर्व बँधुवा श्रमिकलाई भूमि र रोजगारीमा समस्या रहेको देखाउँछन्। त्यसैले तालिम र जीविकाका अवसर पनि घोषणाकै इतिहासका अंश हुन्। सुधारको घोषणालाई सबै परिवारको अवस्था तुरुन्त बदलिएको वा असमान सम्बन्ध त्यही दिन हराएको प्रमाण नमान्नुहोस्।',
  'kamaiya bonded liberation'),
 ('Read rights carefully|अधिकार ध्यानपूर्वक पढ्नुहोस्',
  'The 2015 Constitution addresses equality, untouchability, women’s rights and Dalit rights in separate provisions. These categories should not be treated as interchangeable. Reading the relevant article helps explain what kind of protection or participation is being described, while also revealing why a short quiz answer cannot replace careful study of the full text.|सन् २०१५ को संविधानले समानता, छुवाछूत, महिला र दलितका अधिकार छुट्टाछुट्टै व्यवस्थामा समेट्छ। यी विषयलाई एउटै मान्नु हुँदैन। सम्बन्धित धारा पढ्दा कुन संरक्षण वा सहभागिता वर्णन गरिएको हो बुझिन्छ। छोटो क्विज उत्तरले पूरा पाठको सावधानीपूर्ण अध्ययन प्रतिस्थापन गर्दैन।',
  'A legal guarantee is an important historical change, but implementation is another question. Institutions, resources and social practices affect whether people can exercise a right. Comparing a constitutional provision with people’s accounts can help identify both progress and continuing barriers without dismissing either the law or the people describing their experiences.|कानुनी प्रत्याभूति महत्त्वपूर्ण ऐतिहासिक परिवर्तन हो, तर कार्यान्वयन अर्को प्रश्न हो। संस्था, स्रोत र सामाजिक अभ्यासले अधिकार उपभोगमा असर गर्छन्। संवैधानिक व्यवस्था र मानिसका अनुभव तुलना गर्दा कानुन वा अनुभव नकारिकन प्रगति र बाँकी अवरोध दुवै चिनिन्छन्।',
  'constitution constitution-text'),
 ('Whose voice is represented?|कसको आवाज प्रतिनिधित्व हुन्छ?',
  'Nepal’s ratification of ILO Convention 169 in 2007 brought indigenous and tribal peoples’ rights into another institutional framework. Keep the convention’s international adoption distinct from Nepal’s later ratification. A history of participation asks how organisations, communities and public debate helped place questions of representation on the national agenda.|सन् २००७ मा नेपालले आईएलओ महासन्धि १६९ अनुमोदन गर्दा आदिवासी जनजातिका अधिकार अर्को संस्थागत आधारसँग जोडिए। अन्तर्राष्ट्रिय स्वीकृति र नेपालको पछिल्लो अनुमोदन छुट्याउनुहोस्। सहभागिताको इतिहासले संस्था, समुदाय र सार्वजनिक बहसले प्रतिनिधित्वको प्रश्न राष्ट्रिय विषय बनाउन कसरी सघाए भनेर सोध्छ।',
  'The 2017 local election arrangement included reserved ward-member seats for women, including a Dalit woman. UN Women’s account of Laxmi Badi shows why local leadership matters to this story. Representation creates opportunities, while the ability to use those opportunities can still depend on support, resources and the treatment of elected representatives.|सन् २०१७ को स्थानीय निर्वाचन व्यवस्थामा दलित महिलासहित महिलाका लागि वडा सदस्य स्थान सुरक्षित गरिए। लक्ष्मी बादीबारे यूएन वुमनको विवरणले स्थानीय नेतृत्वको महत्त्व देखाउँछ। प्रतिनिधित्वले अवसर खोल्छ, तर त्यसको उपयोग सहयोग, स्रोत र निर्वाचित प्रतिनिधिप्रतिको व्यवहारमा पनि निर्भर हुन्छ।',
  'indigenous local-women badi')],
 ['Connect legal reform with lived experience|कानुनी सुधारलाई जीवनको अनुभवसँग जोड्ने','Recognise labour and inclusion as historical subjects|श्रम र समावेशितालाई इतिहासका विषय मान्ने'],
 ['Reform is a process as well as a dated decision.|सुधार मिति भएको निर्णयसँगै प्रक्रिया पनि हो।','Local voices belong in national history.|राष्ट्रिय इतिहासमा स्थानीय आवाज पनि पर्छन्।'],
 'Choose one reform in this guide. What evidence would help you compare the promise in its official wording with the changes experienced by a family or community?|यस पाठबाट एउटा सुधार छान्नुहोस्। आधिकारिक शब्दको प्रतिबद्धता र परिवार वा समुदायको वास्तविक परिवर्तन तुलना गर्न कुन प्रमाण उपयोगी हुन्छ?',
 [('Bonded labour|बँधुवा श्रम','Labour constrained by debt or obligations that prevent a person from freely leaving.|स्वतन्त्र रूपमा छाड्न नदिने ऋण वा दायित्वले बाँधिएको श्रम।'),('Representation|प्रतिनिधित्व','Participation through people who speak or act within public institutions.|सार्वजनिक संस्थामा बोल्ने वा काम गर्ने व्यक्तिमार्फत हुने सहभागिता।')])

lesson('institutions','How modern institutions changed Nepal|आधुनिक संस्थाले नेपाल कसरी बदले',
 'Follow newspapers, education, banking, aviation and government.|समाचारपत्र, शिक्षा, बैंकिङ, उड्डयन र शासनको विकास पछ्याउनुहोस्।',
 'wiki-newspaper','education economy transport peace-federalism',
 'A national timeline becomes more useful when it includes the institutions that connect everyday life with political change. Schools, newspapers, banks and transport services each have their own history. Their founding dates help establish an order, but explaining what they did is more useful than memorising a list of firsts.|दैनिक जीवन र राजनीतिक परिवर्तन जोड्ने संस्था समेट्दा राष्ट्रिय समयरेखा उपयोगी हुन्छ। विद्यालय, समाचारपत्र, बैंक र यातायात सेवाको आफ्नै इतिहास छ। स्थापना मितिले क्रम बुझाउँछ, तर पहिलो घटनाको सूची कण्ठ पार्नुभन्दा तिनको काम बुझ्नु उपयोगी हुन्छ।',[
 ('Learning and the public record|सिकाइ र सार्वजनिक अभिलेख',
  'Gorkhapatra’s founding records place its first publication in 1901. Tri-Chandra College followed in 1918, while Tribhuvan University was established in 1959. These are different kinds of institutions, not steps in a single organisation. Put them on a timeline and ask what new forms of learning or communication each made possible.|गोरखापत्रको अभिलेखले पहिलो प्रकाशन सन् १९०१ मा राख्छ। त्रिचन्द्र कलेज सन् १९१८ र त्रिभुवन विश्वविद्यालय सन् १९५९ मा स्थापना भए। यी एउटै संस्थाका चरण होइनन्, फरक प्रकारका संस्था हुन्। समयरेखामा राखेर प्रत्येकले कस्तो सिकाइ वा सञ्चार सम्भव बनायो सोध्नुहोस्।',
  'A dated newspaper is also a historical source. It records what was published, including the choices of editors and the limits of reporting. Compare it with other evidence rather than assuming that an issue contains every event or represents every reader. The public record can be valuable and incomplete at the same time.|मिति भएको समाचारपत्र ऐतिहासिक स्रोत पनि हो। यसले सम्पादकको छनोट र समाचारको सीमासहित प्रकाशित विषय अभिलेख गर्छ। एउटा अङ्कमा सबै घटना वा पाठकको विचार हुन्छ नभनी अरू प्रमाणसँग तुलना गर्नुहोस्। सार्वजनिक अभिलेख उपयोगी र अपूरो दुवै हुन सक्छ।',
  'press college tu press-archive'),
 ('Money and movement|मुद्रा र आवागमन',
  'Nepal Bank began in 1937 and Nepal Rastra Bank in 1956. A commercial bank and a central bank do different work, so their dates should not be used as competing answers to an undefined question about the first bank. Specify the institution, its role and the event that the date actually describes.|नेपाल बैंक सन् १९३७ र नेपाल राष्ट्र बैंक सन् १९५६ मा सुरु भए। वाणिज्य बैंक र केन्द्रीय बैंकको काम फरक हुन्छ। अस्पष्ट पहिलो बैंक भन्ने प्रश्नमा तिनका मितिलाई प्रतिस्पर्धी उत्तर नबनाउनुहोस्। संस्था, भूमिका र मितिले जनाउने घटना स्पष्ट पार्नुहोस्।',
  'Aviation offers the same lesson. CAAN’s chronology identifies a formal milestone in 1949, Nepal Airlines dates its corporation to 1958, and the aviation regulator was established in 1998. A landing, the creation of an airline and the creation of a regulator describe different stages of a connected transport system.|उड्डयनले पनि यही पाठ दिन्छ। प्राधिकरणको कालक्रममा सन् १९४९ को औपचारिक चरण, नेपाल वायुसेवाको स्थापना सन् १९५८ र नियामकको स्थापना सन् १९९८ उल्लेख छन्। अवतरण, वायुसेवा र नियामकको गठनले सम्बन्धित यातायात प्रणालीका फरक चरण जनाउँछन्।',
  'bank nrb aviation airline caan'),
 ('Political change has several milestones|राजनीतिक परिवर्तनका धेरै चरण हुन्छन्',
  'The peace agreement of 2006, the republic declaration of 2008 and the Constitution of 2015 are connected but distinct events. Each changed a different part of public life. The UN mission’s monitoring and electoral-support mandate also needs to be distinguished from the authority of Nepal’s own political institutions and elected representatives.|सन् २००६ को शान्ति सम्झौता, सन् २००८ को गणतन्त्र घोषणा र सन् २०१५ को संविधान सम्बन्धित तर फरक घटना हुन्। प्रत्येकले सार्वजनिक जीवनको फरक भाग बदल्यो। संयुक्त राष्ट्र मिसनको अनुगमन र निर्वाचन सहयोगलाई नेपालको आफ्नै राजनीतिक संस्था र निर्वाचित प्रतिनिधिको अधिकारबाट छुट्याउनुपर्छ।',
  'When revising, make two columns: what happened and why it mattered. Add the source and keep the calendar consistent. This method helps connect institutional history with people’s access to information, education, services and representation. It also leaves space to ask who benefited first and whose access remained limited after an institution was founded.|पुनरावृत्तिमा दुई स्तम्भ बनाउनुहोस्: के भयो र किन महत्त्वपूर्ण भयो। स्रोत थपेर एउटै पात्रो प्रयोग गर्नुहोस्। यसले संस्थागत इतिहासलाई सूचना, शिक्षा, सेवा र प्रतिनिधित्वको पहुँचसँग जोड्छ। संस्था खुलेपछि पहिले कसले लाभ पाए र कसको पहुँच सीमित रह्यो भनेर सोध्न पनि ठाउँ दिन्छ।',
  'peace unmin republic constitution')],
 ['Distinguish different institutional milestones|संस्थागत विकासका फरक चरण छुट्याउने','Explain why a date matters in everyday life|कुनै मिति दैनिक जीवनमा किन महत्त्वपूर्ण छ व्याख्या गर्ने'],
 ['Name the event before comparing dates.|मिति तुलना गर्नुअघि घटना चिनाउनुहोस्।','Institutions connect public decisions with daily life.|संस्थाले सार्वजनिक निर्णयलाई दैनिक जीवनसँग जोड्छन्।'],
 'Compare two institutions from this guide. Which came first, what did each do, and what sources would show whether ordinary people could use their services?|यस पाठका दुई संस्था तुलना गर्नुहोस्। कुन पहिले आयो, प्रत्येकले के गर्थ्यो र साधारण मानिसले सेवा लिन सक्थे कि सक्दैनथे भन्ने कुन स्रोतले देखाउँछ?',
 [('Institutional history|संस्थागत इतिहास','The study of how organisations develop, operate and affect people.|संस्था कसरी विकसित हुन्छन्, चल्छन् र मानिसलाई असर गर्छन् भन्ने अध्ययन।'),('Milestone|महत्त्वपूर्ण चरण','A significant event used to organise a sequence of changes.|परिवर्तनको क्रम व्यवस्थित गर्न प्रयोग हुने महत्त्वपूर्ण घटना।')])


def publish(root):
    path=root/'backend/content/learning-library.json'
    lib=json.loads(path.read_text(encoding='utf-8'))
    lib['lessons']=[l for l in lib['lessons'] if not l['id'].startswith('coverage-')]+LESSONS
    lib['sources']=[s for s in lib['sources'] if not s['id'].startswith('coverage-')]
    used={s for l in LESSONS for s in l['sourceIds']}
    lib['sources'] += [dict(id='coverage-'+k,title=v[0],publisher=v[1],url=v[2]) for k,v in SOURCES.items() if 'coverage-'+k in used]
    catalog=json.loads((root/'backend/content/nepali-translations.json').read_text(encoding='utf-8'))
    for en,ne in TRANSLATIONS.items(): catalog['entries'].setdefault(en,ne)
    for folder in ['backend/content','mobile/assets']:
        write(root/folder/'learning-library.json',lib)
        write(root/folder/'nepali-translations.json',catalog)

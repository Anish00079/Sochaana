import json
from pathlib import Path
root=Path('backend/content');l=json.loads((root/'learning-library.json').read_text(encoding='utf-8'))
p=root/'nepali-overrides.json';d=json.loads(p.read_text(encoding='utf-8')) if p.exists() else {}
revisions={
'reading-the-past':('नेपालको विगत कसरी थाहा पाउने?','इतिहासको अध्ययन प्रमाणबारे प्रश्न सोधेर सुरु हुन्छ। ढुङ्गामा कुँदिएको लेख, सम्झनामा बाँचेको गीत र पछि लेखिएको वंशावलीले विगतबारे फरक किसिमका कुरा बताउँछन्। त्यसैले पुराना राजाहरूको नाम मात्र कण्ठ गर्नुको साटो यी स्रोतलाई तुलना गर्न सिक्नु उपयोगी हुन्छ।'),
'lumbini':('लुम्बिनी: इतिहासका धेरै तह भएको स्थल','लुम्बिनी नेपालको दक्षिणी तराईमा पर्छ। बौद्ध धर्मावलम्बीले यसलाई सिद्धार्थ गौतम बुद्धको जन्मस्थलका रूपमा श्रद्धा गर्छन्। यसको महत्त्व एउटा स्मारकमा मात्र सीमित छैन। यहाँ पूजा, निर्माण र स्मरणका बदलिँदा अभ्याससँग सम्बन्धित भौतिक प्रमाण पनि भेटिन्छन्।'),
'licchavi-evidence':('लिच्छवि काल: शिलालेखबाट राज्य बुझ्दै','लिच्छवि कालको अध्ययनका लागि आजसम्म बाँचेका लिखित प्रमाण पाइन्छन्। काठमाडौं उपत्यकाका शिलालेखमा शासक, धार्मिक दान र जमिनसम्बन्धी व्यवस्थाको उल्लेख छ। यस्ता प्रमाणले प्राचीन राजाहरूको क्रमबद्ध सूचीभन्दा भरपर्दो आधार दिन सक्छन्। तर तिनमा समाजका सबै मानिसको जीवन समेटिएको हुँदैन।'),
'malla-cities':('मल्लकालीन नगर: दरबारभन्दा परको जीवन','काठमाडौं, पाटन र भक्तपुरका नगर कसरी चल्थे भन्ने प्रश्नबाट पनि इतिहास बुझ्न सकिन्छ। दरबार क्षेत्रहरू आकर्षक छन्, तर वरपरका गल्ली, चोक, कार्यशाला र धार्मिक स्थल पनि मल्लकालीन समाज बुझ्न उत्तिकै महत्त्वपूर्ण छन्।'),
'regional-kingdoms':('उपत्यकाबाहिरको इतिहास: सिँजा र लो','काठमाडौंमा मात्र केन्द्रित समयरेखाले नेपालको धेरै इतिहास समेट्दैन। कर्णालीको सिँजा र मुस्ताङको लो मन्थाङमा फरक राजनीतिक केन्द्र, वातावरण र सांस्कृतिक सम्बन्धका प्रमाण छन्। यी स्थानलाई काठमाडौं उपत्यकासँगै अध्ययन गर्दा इतिहासको दायरा फराकिलो हुन्छ।'),
'gorkha-unification':('गोरखाबाट ठूलो राज्यको निर्माणसम्म','आधुनिक नेपाल एकै क्षणमा बनेको होइन। एकीकरण बुझ्न शासकले शक्ति विस्तार गरेको, बस्तीको राजनीतिक सम्बन्ध बदलिएको र राज्यको भूभाग फेरिएको प्रक्रियालाई हेर्नुपर्छ। एकीकरण भन्ने शब्दले नतिजा जनाउँछ, तर त्यस क्रममा भएका द्वन्द्वलाई ओझेलमा पार्नु हुँदैन।'),
'rana-democracy':('सत्ता कसको हातमा थियो? राणा, राजा र निर्वाचित नेता',None),
'peace-republic':('शान्ति सम्झौतादेखि गणतन्त्रसम्म',None),
'towns-exchange':('तानसेन: व्यापार र आदानप्रदानका बाटाहरू',None),
'diplomatic-connections':('नेपाल र विश्व: कूटनीतिक सम्बन्धका मुख्य मोड',None),
'swayambhu-stories':('स्वयम्भू: कमल, ताल र पवित्र डाँडाको कथा',None),
'shiva-vishnu':('शिव, विष्णु र नेपालका पवित्र जलस्थल',None),
'sita-mithila':('सीता, जनकपुर र मिथिलाको संसार',None),
'compassion-protection':('तारा, दुर्गा र कुमारी: करुणा र संरक्षणका रूप',None),
'festival-city':('जब सहर नै जात्रा बन्छ',None),
'languages-voices':('धेरै भाषा, स्मरणका धेरै तरिका',None),
'craft-and-art':('स्मारक कसले बनायो?',None),
'food-and-seasons':('खानामा ठाउँ र मौसमका कथा',None),
'mountains-and-rain':('उचाइसँगै नेपालको भू-दृश्य किन बदलिन्छ?',None),
'rivers-connections':('नक्साभन्दा पर नदीलाई पछ्याउँदै',None),
'wild-nepal':('तराईको वनदेखि हिमाली बासस्थानसम्म',None),
'heritage-care':('भूकम्पपछि पुनर्निर्माण गर्नुको अर्थ के हो?',None)}
for lesson in l['lessons']:
 title,intro=revisions[lesson['id']];d[lesson['title']]=title
 if intro:d[lesson['intro']]=intro
# Names are identifiers in a lesson or answer choice, not words to translate literally.
d.update({
'Patan':'पाटन','Kathmandu':'काठमाडौं','Kathmandu Valley':'काठमाडौं उपत्यका','Bhaktapur':'भक्तपुर','Gorkha':'गोरखा','Lumbini':'लुम्बिनी','Janakpur':'जनकपुर','Tansen':'तानसेन','Sinja':'सिँजा','Lo Manthang':'लो मन्थाङ','Mithila':'मिथिला','Changu Narayan':'चाँगुनारायण','Swayambhu':'स्वयम्भू','Manjushri':'मञ्जुश्री','Prithvi Narayan Shah':'पृथ्वीनारायण शाह','Manadeva':'मानदेव','Gautama Buddha':'गौतम बुद्ध','Ashoka':'अशोक','Malla rulers':'मल्ल शासकहरू','Newar artisans':'नेवार शिल्पकारहरू','Khasa communities':'खस समुदायहरू','Loba communities':'लोबा समुदायहरू','Rana prime ministers':'राणा प्रधानमन्त्रीहरू','Political movements':'राजनीतिक आन्दोलनहरू','Constituent Assembly':'संविधानसभा','Nepali citizens':'नेपाली नागरिकहरू','Mount Everest':'सगरमाथा','Annapurna':'अन्नपूर्ण','Dhaulagiri':'धौलागिरि','Manaslu':'मनास्लु',
'Nepal through time':'समयक्रममा नेपाल','Sacred stories & living traditions':'पवित्र कथा र जीवित परम्परा','People, craft & celebration':'मानिस, शिल्प र उत्सव','Land, water & heritage':'भूमि, जल र सम्पदा',
'Follow the evidence from early sites to the modern republic.':'प्रारम्भिक स्थलदेखि आधुनिक गणतन्त्रसम्मका प्रमाण पछ्याउनुहोस्।',
'Explore stories as traditions and see how communities keep them alive.':'कथालाई परम्पराका रूपमा बुझ्नुहोस् र समुदायले तिनलाई कसरी जीवित राख्छन् हेर्नुहोस्।',
'Connect festivals, languages, objects and food with everyday life.':'चाडपर्व, भाषा, वस्तु र खानालाई दैनिक जीवनसँग जोडेर बुझ्नुहोस्।',
'Follow the connections between landscapes and the people who care for them.':'भू-दृश्य र त्यसको संरक्षण गर्ने मानिसबीचको सम्बन्ध बुझ्नुहोस्।',
'Which mountain is also known as Sagarmatha in Nepal?':'कुन हिमाललाई नेपालमा सगरमाथा भनिन्छ?',
'The Licchavi period brings us into a past with surviving written evidence.':'लिच्छवि कालको अध्ययनका लागि आजसम्म बाँचेका लिखित प्रमाण पाइन्छन्।',
'Religious tradition':'धार्मिक परम्परा','Documented history':'प्रमाणमा आधारित इतिहास','Evidence & interpretation':'प्रमाण र व्याख्या',
})
p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Editorial overrides:',len(d))

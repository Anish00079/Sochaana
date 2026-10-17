"""Concise editorial notes adapted from the pinned Wikipedia articles.
Do not generate scored answers from live Wikipedia edits. Notes retain attribution.
"""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
NOTES='''
nepal|Nepal’s history crosses many communities, languages and religious traditions. The modern kingdom grew through the unification campaigns of the eighteenth century.
gopala|The Gopal Raj Vamshavali is a fourteenth-century chronicle, written in Classical Newar and Sanskrit using the Bhujimol script. It is an important source for Nepal’s traditional royal genealogies.
mahispala|Early dynastic traditions are preserved in chronicles such as the Gopal Raj Vamshavali. That manuscript combines royal genealogy with historical writing, rather than modern census-style records.
kirat|Kirati communities live across the eastern Himalayas, including eastern Nepal and neighbouring parts of India. Kirat heritage continues through living languages and traditions as well as stories about early rulers.
licchavi|Licchavi government included a maharaja, a chief minister and other officials. Inscriptions from this period are important evidence for the history of the Kathmandu Valley.
thakuri|Amshuverma first rose as a powerful official under the Licchavi ruler Shivadeva I. His career shows why the transition between royal lines is more complex than a simple list of dynasties.
amshuvarma|Amshuverma rose from a feudatory position to hold great power in the early seventh century. Shivadeva I remained a royal figure while Amshuverma’s authority increased.
bhrikuti|Tibetan tradition connects Bhrikuti with the spread of Buddhism and with Green Tara. These religious traditions should be distinguished from securely dated evidence about her life.
karnata|The Karnata rulers’ territory extended across Mithila, covering areas now in northern India and southeastern Nepal. Simraungadh was a major centre of their power.
khas|Sinja was the capital of the Khasa Malla kingdom in the western Himalayas. These rulers shared the name Malla with the Valley dynasty but belonged to a different kingdom.
malla|Malla means “wrestler” in Sanskrit. The Valley’s Malla period lasted for centuries and supported the flourishing of Newar cities and trade between India and Tibet.
pratap-malla|Pratap Malla was a poet as well as a ruler. His reign supported Kathmandu’s architecture, and his image appears in the art around Hanuman Dhoka.
bhupatindra|Bhupatindra Malla supported temple building and literature in Bhaktapur. Alongside his architectural legacy, he composed plays in Maithili.
jaya-prakash|Jaya Prakash Malla ruled Kantipur in two separate periods, with an exile between them. He was the city’s last Malla king before the Shah conquest.
siddhi-narasimha|Siddhi Narasimha Malla ruled Lalitpur from 1619 to 1661. His name is also written Siddhi Narasingh or Siddhi Nar Singh in different sources.
ranjit-malla|Ranajit Malla was Bhaktapur’s last Malla king. He also contributed to Newar and Maithili literature, particularly through plays.
shah|The Shah dynasty ruled Gorkha before it ruled a unified Nepal. Its Gorkha kingship began in 1559, while the wider kingdom emerged in the eighteenth century.
prithvi|Prithvi Narayan Shah first ruled Gorkha before becoming ruler of a larger, unified kingdom. His campaigns brought the Kathmandu Valley into that kingdom and made Kathmandu the royal capital.
dravya|Dravya Shah established the Gorkha kingship in 1559. He was the father of Purna Shah and an early ruler in the line that later produced Prithvi Narayan Shah.
ram-shah|Ram Shah is remembered for standardising weights and measures in Gorkha. His reputation also connects his rule with justice and legal administration.
pratap-singh|Pratap Singh Shah succeeded his father, Prithvi Narayan Shah, but ruled for less than three years. His young son Rana Bahadur Shah then inherited the throne.
rana-bahadur|Rana Bahadur Shah inherited the throne as a small child. Regents therefore played an important part in governing and expanding the kingdom during his early reign.
bahadur-shah|Bahadur Shah was a younger son of Prithvi Narayan Shah. As regent, he continued the expansion of the kingdom after Queen Rajendra Laxmi’s period of power.
gorkha|Gorkha Palace stands on a hill above the town. Its setting helps explain why the palace and its surrounding fortifications are prominent landmarks in the history of unification.
nuwakot|Nuwakot Palace is an eighteenth-century royal complex associated with Prithvi Narayan Shah. It is on Nepal’s UNESCO tentative list, which is different from being an inscribed World Heritage Site.
bhimsen|Bhimsen Thapa began his rise close to Rana Bahadur Shah’s court. He later held the title Mukhtiyar and exercised power for about three decades.
balbhadra|Balbhadra Kunwar is associated with the defence of Nalapani near Dehradun. His military career included service connected with both Nepal and the Sikh Empire.
amar-singh|Bada Kaji Amar Singh Thapa commanded campaigns in the western Himalayas. His title helps distinguish him from other historical figures with the same name.
bhakti-thapa|Bhakti Thapa initially served Lamjung before joining the expanding Nepali state. His later military service included the western front of the Anglo-Nepalese War.
anglo-war|The Anglo-Nepalese War pitted Nepal against the British East India Company. Fighting in difficult Himalayan terrain ended with the Treaty of Sugauli in 1816.
rana|Rana power was centred on a hereditary premiership. Shah kings remained on the throne during this period, so the ruling prime-ministerial family and the royal dynasty were different.
jung|Jung Bahadur’s original name was Bir Narsingh Kunwar. He rose through court politics and became the first Rana ruler and Maharaja of Lamjung and Kaski.
chandra|Chandra Shamsher remained prime minister from 1901 until 1929. His period in office included the abolition of slavery and the Nepal–Britain treaty of 1923.
bir|Bir Shamsher grew up in the Rana household at Thapathali. His administration is associated with infrastructure improvements as well as changes in government.
dev|Dev Shamsher’s premiership lasted only 114 days in 1901. That short tenure makes him an unusual figure in a dynasty known for long-serving hereditary rulers.
juddha|Juddha Shamsher governed during the devastating 1934 earthquake. His administration was involved in rebuilding damaged structures, including Dharahara.
padma|Padma Shamsher served as hereditary prime minister from 1945 to 1948. He advocated social development during the final years of Rana rule.
mohan|Mohan Shamsher was the last prime minister of the hereditary Rana regime. He also headed the coalition cabinet formed during the transition of 1951.
tribhuvan|Tribhuvan’s reign spanned both Rana domination and the transition away from it. The events of 1950–1951 connected the monarchy’s struggle for power with the democratic movement.
mahendra|Mahendra dismissed B.P. Koirala’s government in December 1960. The political system that followed placed royal authority above party competition.
birendra|Birendra inherited the Panchayat system when he became king in 1972. After the 1990 movement, he became a constitutional monarch under a new political arrangement.
gyanendra|Gyanendra held the title of king twice: briefly as a child in 1950–1951 and again from 2001 to 2008. The second period ended with the declaration of the republic.
narayanhiti|Narayanhiti was both a royal residence and a workplace for the monarch. The former palace complex became a public museum after Nepal’s transition to a republic.
singha|Singha Durbar began as a Rana palace and later became a government complex. Its European-influenced architecture differs markedly from the older palace squares of the Valley.
democracy|The 1950–1951 revolution is also remembered as Saat Saalko Kranti, referring to the year 2007 in Bikram Sambat. It brought the long period of hereditary Rana rule to an end.
panchayat|The Panchayat system restricted political parties and concentrated authority in the monarchy. Its institutions operated at several levels, from local bodies to the national assembly.
movement|The 1990 movement brought together Nepali Congress and left-wing groups. Its outcome changed Nepal from Panchayat rule to multiparty constitutional monarchy.
civil-war|The conflict that began in February 1996 ended through the Comprehensive Peace Accord of November 2006. The agreement marked a shift from armed conflict to a negotiated political process.
constitution|Nepal’s 2015 Constitution replaced the Interim Constitution of 2007. It is organised into 35 parts, 308 articles and nine schedules.
parliament|Nepal’s federal legislature has two houses. Under the 2015 constitutional structure, the House of Representatives has 275 seats and the National Assembly has 59.
provinces|The seven provinces replaced the earlier arrangement of development regions and zones. Their formation under the 2015 Constitution grouped existing districts into new federal units.
mp-koirala|Matrika Prasad Koirala headed two governments in the 1950s. His younger brothers B.P. Koirala and Girija Prasad Koirala also became prime ministers.
bp-koirala|B.P. Koirala was both a political leader and a novelist. His elected government of 1959 ended when King Mahendra carried out the 1960 royal coup.
gp-koirala|Girija Prasad Koirala was associated with the labour movement in Biratnagar before becoming prime minister. He later played a major role during the transition from monarchy to republic.
sushil|Sushil Koirala headed the government from February 2014 to October 2015. His premiership coincided with the earthquake and the promulgation of the new constitution.
deuba|Sher Bahadur Deuba comes from Dadeldhura in far-western Nepal. Before his first premiership, he served as home minister in Girija Prasad Koirala’s government.
oli|K.P. Sharma Oli’s first premiership began in 2015. Later periods in office included the 2020 lockdown and a further appointment in July 2024.
prachanda|Pushpa Kamal Dahal is widely known by the name Prachanda. His premierships began in 2008, 2016 and 2022, crossing several stages of Nepal’s republican politics.
karki|Sushila Karki served as Nepal’s first woman chief justice before becoming its first woman interim prime minister. Her legal and political roles occurred in different periods of her career.
balen|Balen Shah trained as a structural engineer and also worked as a rapper. His elected political career began with Kathmandu’s mayoral election in 2022.
bhattarai|Krishna Prasad Bhattarai was popularly known as Kishunji. He headed the interim government after the 1990 movement and later served another term as prime minister.
adhikari|Man Mohan Adhikari led a government in 1994–1995. He is remembered as Nepal’s first communist prime minister.
surya|Surya Bahadur Thapa’s political career spanned more than fifty years and three kings. His periods in office crossed both the Panchayat and multiparty eras.
tulsi|Tulsi Giri trained in medicine before entering politics. He held senior governmental roles both before and during the Panchayat period.
chand|Lokendra Bahadur Chand is also a literary writer. His book Bisarjan received the Madan Puraskar, linking his public career with Nepali literature.
regmi|Khil Raj Regmi was chief justice before heading the interim election government in 2013. His cabinet was formed to oversee the next Constituent Assembly election.
paudel|Ram Chandra Paudel served as Speaker of the House in the 1990s before becoming president in 2023. His earlier career also included ministerial responsibilities.
yadav|Ram Baran Yadav trained as a physician and served as health minister. In 2008, he became the first president of republican Nepal.
bhandari|Bidya Devi Bhandari held ministerial positions before becoming president. She was Nepal’s first woman president and had earlier served as defence minister.
congress|Nepali Congress was central to the movement that ended Rana rule. Matrika Prasad Koirala was the first Congress leader to head a government after that transition.
uml|CPN-UML became a major parliamentary party after the Panchayat era ended. It led the minority government of Man Mohan Adhikari following the 1994 election.
rsp|Rabi Lamichhane founded the Rastriya Swatantra Party in 2022. The party contested its first general election that same year.
gurkhas|Gurkha units have served in several countries’ armed forces, not just one army. The khukuri, a forward-curving knife, is closely associated with their military tradition.
kulbir|Kulbir Thapa was the first Nepalese Gurkha to receive the Victoria Cross. The award recognises acts of exceptional bravery in military service.
army|The Nepali Army traces its origins to the forces of the Gorkha Kingdom. Its history therefore connects the unification campaigns with the later national army.
india|The 1950 Treaty of Peace and Friendship is an important part of Nepal–India relations. Trade and transit arrangements are also central to the relationship between the two neighbouring countries.
china|Nepal and China signed a Treaty of Peace and Friendship in 1960. Agreements concerning their Himalayan boundary followed during the same period.
saarc|SAARC was founded in Dhaka in December 1985. Its secretariat is located in Kathmandu, giving Nepal an important institutional role in regional cooperation.
law|Muluki Ain combined several areas of law in one national code. Separate civil and criminal codes, with their procedures, replaced it in 2018.
yogmaya|Yogmaya was a poet and religious leader as well as a social reformer. Her poetry and activism challenged the treatment of women and marginalised communities during Rana rule.
kamaiya|Kamaiya was a bonded-labour system associated with Nepal’s western Terai. Its abolition in 2000 followed campaigns against that system.
supreme|The Supreme Court is Nepal’s highest court and a court of record. Its responsibilities include hearing appeals from the High Courts.
census|Nepal’s 2021 census recorded about 29.16 million people. Census totals describe a specific counting year, so they should not be treated as a permanently current population figure.
bank|Nepal Rastra Bank is the central bank, rather than an ordinary commercial bank. Established in 1956, its responsibilities include issuing currency and supervising the financial system.
hydropower|Kulekhani uses stored reservoir water to produce electricity. Its first power station was commissioned in 1982, with additional stations added later.
aviation|Nepal Airlines was founded in 1958. Its first aircraft was a Douglas DC-3, linking the early national airline to a very different era of aviation from today’s jets.
gautam-airport|Gautam Buddha International Airport is at Siddharthanagar, also known as Bhairahawa. Its location serves visitors travelling to the Lumbini area.
pokhara-airport|Pokhara’s newer international airport began operations on 1 January 2023. It is a separate site from the city’s older domestic airport.
tourism|Nepal attracts visitors for Himalayan landscapes as well as Hindu and Buddhist heritage. These different interests connect mountain tourism with the country’s historic and sacred places.
literature|Nepali literature means writing in the Nepali language. It is one part of Nepal’s wider literary heritage, which also includes writing in other languages.
bhanubhakta|Bhanubhakta translated the Ramayana from Sanskrit into Nepali. The work circulated orally before Motiram Bhatta helped compile and publish it in the nineteenth century.
devkota|Laxmi Prasad Devkota wrote poetry, fiction and plays. Muna Madan is one of his best-known works, alongside writings such as Shakuntala and Sulochana.
parijat|Parijat was the pen name of Bishnu Kumari Waiba. She became the first woman to receive the Madan Puraskar for her novel Shirishko Phool.
sama|Balkrishna Sama is celebrated especially for drama. His literary reputation earned him the title Natya Siromani, honouring his contribution as a playwright.
cinema|Cinema in Nepal includes films in Nepali, Newar, Maithili, Tamang and other languages. The country’s film history is therefore broader than a single language industry.
everest|Everest’s summit lies on the Nepal–China boundary. The jointly announced 2020 measurement gave its height as 8,848.86 metres above sea level.
tenzing|Tenzing Norgay and Edmund Hillary reached Everest’s summit together on 29 May 1953. They were members of the British expedition led by John Hunt.
hillary|Edmund Hillary was a New Zealand mountaineer and philanthropist. After his climbing achievements, he also served as a diplomat in South Asia.
pasang|Pasang Lhamu Sherpa became the first Nepali woman to summit Everest in April 1993. She died during the descent and was honoured posthumously for her achievement.
nims|Nirmal Purja completed the fourteen eight-thousanders in six months and six days in 2019. That project used supplementary oxygen; records with and without oxygen are different categories.
annapurna|The 1950 French expedition made Annapurna I the first eight-thousander to be successfully climbed. The surrounding massif is now part of the Annapurna Conservation Area.
kanchenjunga|Kangchenjunga is the world’s third-highest mountain, at 8,586 metres. Its peaks straddle the Nepal–India border region.
machhapuchhre|Machhapuchhre’s name refers to a fishtail. The mountain stands in the Annapurna massif, and its summit has no officially recognised successful ascent.
earthquake|The main Gorkha earthquake struck on 25 April 2015, with its epicentre near Barpak. It caused damage across much of central Nepal, including historic buildings in the Valley.
covid|Nepal confirmed its first COVID-19 case on 23 January 2020. A nationwide lockdown began two months later, on 24 March.
lumbini|Lumbini lies in Rupandehi District, rather than Kapilvastu District. The pilgrimage area includes the Maya Devi Temple and monasteries supported by Buddhist communities from different countries.
buddha|Siddhartha Gautama is remembered as the founder of Buddhism. Buddhist tradition distinguishes his birthplace at Lumbini from Bodh Gaya, where he attained awakening.
janakpur|Janakpur is an important centre of Maithili language and culture. Its religious traditions connect it with Sita and the ancient kingdom of Mithila.
swayambhu|Swayambhunath stands on a hill west of central Kathmandu. Its name is associated with the idea of something arising by itself, reflecting the site’s religious traditions.
boudha|Boudhanath’s huge stupa is laid out as a mandala. It is a major centre of Buddhist pilgrimage in the northeastern part of Kathmandu.
pashupati|Pashupatinath is dedicated to Shiva in the form of Pashupati. The wider religious complex extends along the Bagmati River and forms one of the Kathmandu Valley’s heritage monument zones.
changu|Changu Narayan stands on a hill in Bhaktapur District and is dedicated to Vishnu. The temple is part of the Kathmandu Valley World Heritage property.
kathmandu|Kathmandu Durbar Square combines temples with former royal palaces. Its richly carved buildings reflect the work of Newar artisans across successive reigns.
patan|Patan Durbar Square is at the centre of Lalitpur. Its former Malla palace faces a collection of temples and statues around the brick-paved square.
bhaktapur|Bhaktapur Durbar Square was a royal palace complex before becoming a protected heritage area. Its history connects the city’s Malla rulers with later preservation and restoration work.
araniko|Araniko carried artistic traditions from Nepal through Tibet to the Yuan court in China. The White Stupa at Beijing’s Miaoying Temple is one of his best-known works.
calendar|Nepal Sambat has appeared on coins, inscriptions, manuscripts and royal documents. It remains culturally important to Newar communities and their festivals.
bikram|Bikram Sambat runs roughly 56–57 years ahead of the Gregorian calendar. The difference changes during the year because the two calendars begin their years in different months.
festivals|Indra Jatra includes masked dances and displays of sacred images. The associated Kumari Jatra features the chariot procession of the living goddess Kumari.
symbols|Nepal’s flag combines two pennant shapes. Its non-rectangular outline distinguishes it from the rectangular national flags used by other countries.
university|Tribhuvan University was established in 1959 and is based in Kirtipur. It is Nepal’s oldest university.
newspaper|Gorkhapatra began as a weekly newspaper in 1901. It became a daily in 1961, long after its first issue appeared.
historians|Baburam Acharya studied Nepal’s inscriptions and wrote a multi-volume biography of Prithvi Narayan Shah. He is remembered by the title Itihas Shiromani, honouring his work as a historian.
'''
rows=[]
for line in NOTES.strip().splitlines():
 key,text=line.split('|',1)
 rows.append(dict(id=key,text=text,sourceId={'mahispala':'gopala','thakuri':'amshuvarma','tenzing':'hillary'}.get(key,key)))
assert len(rows)==len({r['id'] for r in rows})
(ROOT/'backend/content/topic-notes.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
print(len(rows),'curated topic notes')

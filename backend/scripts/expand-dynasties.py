"""Author-reviewed expansion. Stable IDs, fixed choices and explicit source references.
Rows contain prompt | answer | three distractors | explanation; no AI/network calls at build time.
"""
import hashlib,json,random
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
raw=json.loads((ROOT/'backend/content/history-source.json').read_text(encoding='utf-8'))
items=[]
def pdf(*numbers):
    return '; '.join(f'History of Nepal Question Bank, Q{n}, p. {raw[n-1]["page"]}; answer key p. {raw[n-1]["answerPage"]}' for n in numbers)
def add(category,source,block,kind='history'):
    for line in block.strip().splitlines():
        if not line.strip():continue
        values=[v.strip() for v in line.split('|')]
        assert len(values)==6,(len(values),line)
        prompt,answer,a,b,c,explanation=values
        key=hashlib.sha256(prompt.encode()).hexdigest()[:12]
        options=[answer,a,b,c];random.Random(key).shuffle(options)
        items.append(dict(id='np-extra-'+key,category=category,prompt=prompt,choices=options,
                          correct=options.index(answer),explanation=explanation,source=source,
                          lesson=prompt+'\n\n'+explanation,kind=kind))

customs='https://giwmscdntwo.gov.np/media/pdf_upload/History%20of%20Nepal%20Customs%20English%20Final%20printed_2020-03-11-20-40-18_jdjs7lz.pdf (early history, printed p. 10)'
history='https://trade.ntb.gov.np/know-nepal/nepals-history/'
add('dynasty-gopala',customs,'''
According to the Gopalaraj Vamsavali, how many Gopala rulers are listed? | Eight | Three | Twelve | Twenty-two | The chronicle lists eight Gopala rulers; this is a traditional genealogy.
Which medieval chronicle preserves the traditional Gopala genealogy? | Gopalaraj Vamsavali | Divya Upadesh | Muluki Ain | Muna Madan | The Gopalaraj Vamsavali records the early dynastic traditions.
In which century was the Gopalaraj Vamsavali compiled? | Fourteenth century | Fifth century | Eighteenth century | Twentieth century | The customs history dates this chronicle to the fourteenth century.
''','belief')
add('dynasty-gopala',pdf(1,2,22),'''
What occupation is reflected in the traditional name Gopala? | Cowherding | Metal casting | Soldiering | Pottery | The supplied question bank describes the Gopalas as cowherds.
Which pair appears earliest in the traditional dynastic sequence? | Gopala then Mahispala | Shah then Rana | Malla then Shah | Rana then Licchavi | The chronicles place Gopala before Mahispala.
Does the traditional Gopala period come before or after the Licchavi period? | Before | After | Both began together | Both names mean the same dynasty | The traditional sequence places the Gopalas earlier than the Licchavis.
''','belief')
add('dynasty-mahispala',customs,'''
How many Mahispala rulers does the Gopalaraj Vamsavali list? | Three | Eight | Fifteen | Twenty-four | The chronicle lists three rulers in the Mahispala line.
Which ruling group followed the Mahispalas in the traditional sequence? | Kirat | Rana | Shah | Malla | The traditional genealogy places Kirat rule after Mahispala rule.
Are Mahispala reign lengths best treated as modern census records or traditional chronicles? | Traditional chronicles | Modern census records | Parliamentary records | Newspaper reports | The early sequence is transmitted through chronicles, with discrepancies between accounts.
''','belief')
add('dynasty-mahispala',pdf(1,2,22),'''
Which alternative name accompanies Mahispala in the supplied answer key? | Abhira | Shamsher | Karnata | Shakya | The key identifies Mahispala with the Abhira dynasty.
Which dynasty lies between Gopala and Kirat in the traditional sequence? | Mahispala | Licchavi | Malla | Shah | Mahispala occupies the middle position in this traditional sequence.
Which dynasty is traditionally placed earlier: Mahispala or Licchavi? | Mahispala | Licchavi | Both began in 1846 | They are identical names | The Mahispala tradition precedes the Licchavi period.
''','belief')
add('dynasty-kirat',history,'''
Which epic mentions the traditional Kirat king Yalumber? | Mahabharata | Ramayana | Muna Madan | Divya Upadesh | Nepal Tourism Board links Yalumber with the Mahabharata tradition.
In traditional accounts, the Kirat rulers governed which valley? | Kathmandu Valley | Pokhara Valley | Dang Valley | Surkhet Valley | The tradition concerns early rule in Kathmandu Valley.
Which early dynasties are associated with Matatirtha in NTB's account? | Gopala and Mahispala | Shah and Rana | Malla and Shah | Karnata and Rana | NTB places their traditional capital at Matatirtha.
''','belief')
add('dynasty-kirat',pdf(3,4,22),'''
Yalamber is remembered in the tradition of which dynasty? | Kirat | Rana | Shah | Malla | The question bank identifies Yalamber as the traditional first Kirat king.
Which present-day communities are especially linked with Kirat heritage in the question bank? | Rai and Limbu | Newar and Thakali | Gurung and Sherpa | Tharu and Rajbanshi | The supplied question bank names Rai and Limbu; Kirat heritage is broader than a single community.
Which change of rule follows the Kirat period in the traditional chronology? | Rise of the Licchavis | Rise of the Ranas | Start of Panchayat | Declaration of the republic | The traditional sequence places Licchavi rule after Kirat rule.
''','belief')
add('dynasty-thakuri',history,'''
In NTB's traditional account, Amshuvarma is associated with which royal line? | Thakuri | Rana | Shah | Karnata | NTB uses the Thakuri label; Amshuvarma's dynastic classification varies between historians.
In the traditional Bhrikuti story, the royal marriage linked Nepal with which neighbour? | Tibet | Sri Lanka | Japan | Bhutan | The tradition describes a marriage connecting Nepal and Tibet.
''','belief')
add('dynasty-thakuri',pdf(29,31,38,39,40,41),'''
Which palace name belongs with Amshuverma in the early-medieval question bank? | Kailashkut Bhawan | Singha Durbar | Narayanhiti | Rani Mahal | Kailashkut Bhawan is associated with Amshuverma in the supplied source.
Which calendar era began in 879 CE during early-medieval Nepal? | Nepal Sambat | Gregorian era | Hijri era | Saka era | Nepal Sambat began in 879 CE; this does not establish a particular king as its founder.
Was Sankhadhar Sakhwa remembered as a merchant or a Rana prime minister? | Merchant | Rana prime minister | British Resident | Qing general | The question bank describes Sankhadhar Sakhwa as a merchant.
Which Newar observance accompanies the Nepal Sambat New Year? | Mha Puja | Ghode Jatra | Janai Purnima | Maghe Sankranti | The supplied bank connects Mha Puja with the Nepal Sambat New Year.
''')
add('dynasty-karnata',pdf(42,43,44,45,46),'''
Nanyadeva's kingdom is associated with which fortified centre? | Simraungadh | Gorkha | Lo Manthang | Nuwakot | Nanyadeva founded the Karnata kingdom at Simraungadh in 1097 CE.
Which dynasty connects Nanyadeva and Harisimhadeva? | Karnata | Rana | Shah | Licchavi | Both rulers belong to the Karnata history of Simraungadh.
The Karnata centre of Simraungadh lay in which present-day district? | Bara | Jumla | Mustang | Kaski | Simraungadh is in Bara district in Nepal's southern plains.
Which event came earlier in Karnata history? | Nanyadeva's foundation of the kingdom | The fall of Simraungadh in 1324 | Both occurred in 1768 | Harisimhadeva's flight preceded its foundation | The kingdom's 1097 foundation preceded its 1324 fall.
Harisimhadeva fled following an invasion associated with which ruler? | Ghiyasuddin Tughlaq | Kublai Khan | Ashoka | Ranjit Singh | The supplied bank associates the 1324 invasion with Ghiyasuddin Tughlaq.
Which century saw the fall of Simraungadh to Tughlaq's forces? | Fourteenth | Eleventh | Seventeenth | Nineteenth | The year 1324 falls in the fourteenth century.
''')
add('dynasty-khas-malla','https://whc.unesco.org/en/tentativelists/5263/','''
Sinja's excavated earthen pipes provide evidence of what? | A water-supply system | Gunpowder factories | Railways | Printing presses | The pipes show how the settlement distributed water.
Which river is mentioned beside Sinja's caves and inscriptions? | Hima | Bagmati | Mechi | Rapti | The heritage description places the caves across the Hima River.
Which language's origins are closely associated with Sinja? | Nepali | Japanese | Persian | Tamil | Sinja is associated with the historical development of Nepali.
Which institutions jointly investigated Sinja's archaeology? | Department of Archaeology and Cambridge University | NASA and ISRO | Nepal Bank and Radio Nepal | The UN Security Council and SAARC | Nepal's archaeological department worked with Cambridge researchers.
Which temples are named among Sinja's excavated remains? | Kanak Sundari and Tripura Sundari | Janaki Mandir and Krishna Mandir | Taleju and Nyatapola | Pashupati and Dakshinkali | The tentative-list account names these two temple remains.
Which later political grouping followed the Khasa kingdom's fragmentation? | Baise kingdoms | Three Malla cities only | Rana premiership | Federal provinces | The western kingdom fragmented into the Baise states.
''')
add('dynasty-khas-malla',pdf(54,55,56,57,58),'''
Ripu Malla's Lumbini inscription is evidence of a visit by a ruler from which kingdom? | Khas Malla | Rana | Shah | Karnata | Ripu Malla belonged to the western Khas Malla kingdom.
Which number distinguishes Chaubise from Baise states? | Chaubise means 24; Baise means 22 | Chaubise means 22; Baise means 24 | Both mean 55 | Both mean seven | The two names distinguish the traditional groups of 24 and 22 principalities.
''')
add('history-02','https://ntb.gov.np/changu-narayan-temple','''
Changu Narayan is principally dedicated to which deity? | Vishnu | Ganesh | Kartikeya | Indra | Narayan is a name of Vishnu.
Which figure stands before Changu Narayan as Vishnu's carrier? | Garuda | Nandi | Airavata | A peacock | Garuda is Vishnu's vehicle in Hindu iconography.
How many main roof tiers does Changu Narayan's pagoda have? | Two | Five | Seven | Nine | The present temple has a two-tiered pagoda form.
What damaged the old Changu Narayan temple before its 1702 rebuilding? | Fire | A railway project | A volcanic eruption | A cyclone at sea | The temple was rebuilt after a fire.
The Licchavi-period Garuda at Changu Narayan is notable for which feature? | A humanlike body with wings | Four elephant heads | A horse's body | No human features | This Garuda combines human and bird characteristics.
What are the carved crests above Changu Narayan's doorways called? | Toranas | Chautaras | Ghats | Chaityas | Toranas decorate the temple's entrances.
''')
add('history-02',pdf(24,25,26,27,28,29,31,36,37),'''
Manadeva's Changu Narayan inscription belongs to which century? | Fifth century CE | First century BCE | Twelfth century CE | Nineteenth century CE | Its 464 CE date places it in the fifth century.
Which kind of object is the Mananka? | A coin | A palace | A treaty | A calendar | Mananka is the coin associated with Manadeva.
Which ruler is paired correctly with the 733 CE Pashupatinath inscription? | Jayadeva II | Jung Bahadur | Pratap Singh Shah | Pratap Malla | The source attributes the inscription to Jayadeva II.
Which ruler's inscription came earlier: Manadeva's or Jayadeva II's? | Manadeva's | Jayadeva II's | Both were issued in 1846 | Neither issued an inscription | Manadeva's 464 CE inscription precedes Jayadeva II's 733 CE inscription.
Which site connects Licchavi royal history with a dated stone record? | Changu Narayan | Rani Mahal | Singha Durbar | Narayanhiti's modern palace | The Changu Narayan pillar preserves Manadeva's dated inscription.
What is a dated royal inscription especially useful for? | Anchoring historical chronology | Predicting tomorrow's weather | Counting modern voters | Measuring earthquake magnitude | The dates in inscriptions help place rulers and events in time.
''')
add('history-03',pdf(59,60,61,62,63,64,68,70),'''
Which Malla ruler is especially associated with social reorganisation? | Jayasthiti Malla | K.P. Sharma Oli | Drabya Shah | Chandra Shamsher | The question bank links Jayasthiti Malla with social reorganisation.
Which ruler expanded Nepal Mandala during a reign beginning in 1428? | Yaksha Malla | Bhimsen Thapa | Tribhuvan | Dev Shamsher | Yaksha Malla's reign is given as 1428–1482.
Which pair names the same Malla city? | Kantipur and Kathmandu | Patan and Pokhara | Bhaktapur and Biratnagar | Gorkha and Janakpur | Kantipur is the historical name for Kathmandu.
Which pair names Patan correctly? | Patan and Lalitpur | Patan and Bara | Patan and Jumla | Patan and Gorkha | Patan is also called Lalitpur.
Which city was also called Bhadgaon? | Bhaktapur | Gorkha | Tansen | Dharan | Bhadgaon is another name for Bhaktapur.
Which ruler belongs with Patan's Malla court? | Siddhi Narasimha Malla | Pratap Malla | Bhupatindra Malla | Ranajit Malla | Siddhi Narasimha Malla ruled Patan; the others are associated with Kathmandu or Bhaktapur.
''')
add('history-03','https://ntb.gov.np/kathmandu-valley','''
The three Malla cities are located in which valley? | Kathmandu Valley | Pokhara Valley | Dang Valley | Sinja Valley | Kathmandu, Patan and Bhaktapur form the historic valley-city group.
Which activity is strongly reflected in the Malla cities' surviving palaces? | Architectural patronage | Ocean shipbuilding | Oil drilling | Railway manufacturing | Royal patronage supported elaborate palaces and temples.
''')
add('dynasty-malla-kathmandu','https://ntb.gov.np/kathmandu-durbar-square','''
Which Kathmandu courtyard was used for royal coronations? | Nasal Chowk | Sundari Chowk in Patan | Taumadhi Square | Lumbini's Sacred Garden | Nasal Chowk served as a royal ceremonial courtyard.
Which goddess's living representative resides at Kathmandu's Kumari Ghar? | Kumari | Ganga | Saraswati's swan | Annapurna's lion | Kumari Ghar houses Kathmandu's Living Goddess, Kumari.
Kathmandu's Taleju temple opens to the general public during which festival? | Dashain | Holi | Chhath | Maghe Sankranti | Public access is associated with Dashain.
Which form of Vishnu is represented by Pratap Malla's Narsingha image? | Man-lion | Fish | Tortoise | Boar | Narsingha combines human and lion forms.
Which Kathmandu structure is associated with a displayed Malla throne? | Shisha Baithak | Dharahara | Rani Mahal | Gorkha Museum | The NTB description places the Malla throne in Shisha Baithak.
Which deity is represented by Swet Bhairav? | A form of Shiva | A form of Brahma | A form of Agni | A form of Varuna | Bhairav is a form of Shiva in Hindu tradition.
''')
add('dynasty-malla-kathmandu',pdf(64,65,66,67,72,74,89,90),'''
Which Malla king is linked with both poetry and Rani Pokhari? | Pratap Malla | Ranajit Malla | Bhupatindra Malla | Siddhi Narasimha Malla | Pratap Malla is remembered as a poet-king and Rani Pokhari's builder.
Rani Pokhari's memorial is associated with the death of whose son? | Pratap Malla's | Jung Bahadur's | Manadeva's | Nanyadeva's | The supplied bank identifies Pratap Malla's son Chakravartendra.
Which Malla kingdom fell during Indra Jatra in 1768? | Kantipur | Bhaktapur | Simraungadh | Lo | Gorkhali forces entered Kantipur during Indra Jatra.
Who was the Kathmandu Malla ruler at the end of its independence? | Jaya Prakash Malla | Ranajit Malla | Yaksha Malla | Bhupatindra Malla | Jaya Prakash Malla was the last Malla king of Kathmandu.
''')
add('dynasty-malla-patan','https://ntb.gov.np/patan','''
Which material forms Patan's Krishna Mandir? | Stone | Bamboo alone | Mud bricks alone | Glass | Krishna Mandir is built of stone.
How many gilded spires does Patan's Krishna temple have? | 21 | 5 | 9 | 55 | NTB describes 21 gilded spires.
What is Tusha Hiti in Patan's Sundari Chowk? | A sunken bath | A royal coin | A battle flag | A calendar | Tusha Hiti is a richly decorated sunken bath.
Mahabouddha in Patan is especially associated with which material? | Terracotta | Steel | Marble only | Glass | Terracotta reliefs are a defining feature of Mahabouddha.
Which Patan monastery is also known as Uku Bahal? | Rudra Varna Mahavihar | Boudhanath | Swayambhu | Namobuddha | Uku Bahal is another name for Rudra Varna Mahavihar.
Which Patan temple is a five-storey pagoda dedicated to Shiva? | Kumbheshwar | Krishna Mandir | Mahabouddha | Jagat Narayan | Kumbheshwar is Patan's five-storey Shiva temple.
''')
add('dynasty-malla-patan','https://ntb.gov.np/patan-museum','''
Patan Museum occupies part of which kind of historic building? | A Malla palace | A railway station | A modern airport | A Rana army barracks | The museum is housed within the former royal palace.
Which courtyard contains Patan Museum? | Keshav Narayan Chowk | Nasal Chowk | Taumadhi Square | Hanuman Dhoka's outer square | The museum occupies Keshav Narayan Chowk.
Which country partnered with Nepal in the Patan Museum restoration? | Austria | Brazil | Egypt | Canada | Austrian and Nepali cooperation supported the restoration.
In which year did Patan Museum open? | 1997 | 1854 | 1920 | 2015 | The restored museum opened in 1997.
Which scholar wrote interpretive commentary for Patan Museum's exhibits? | Mary Slusser | Marie Curie | Jane Austen | Florence Nightingale | Mary Slusser helped explain the collection's cultural context.
Which craft is especially represented in Patan Museum? | Metal sculpture | Ocean navigation | Modern car design | Oil refining | Cast bronzes and worked copper are central to the collection.
''')
add('dynasty-malla-bhaktapur','https://ntb.gov.np/bhaktapur','''
What does the name Nyatapola refer to? | Five storeys | Fifty-five windows | Three courtyards | Seven provinces | Nyatapola's name refers to its five levels.
Which king's statue stands on a tall pillar in Bhaktapur Durbar Square? | Bhupatindra Malla | Prithvi Narayan Shah | Ashoka | Mahendra | Bhupatindra Malla is commemorated on the pillar.
Which Bhaktapur temple exemplifies Shikhara-style stone architecture? | Batsala Devi | Nyatapola | Bhairavnath | Dattatreya | Batsala Devi is a stone Shikhara-style temple.
What is another name for Bhaktapur's famous bronze bell? | Bell of Barking Dogs | Liberty Bell | Big Ben | Bell of Peace at Hiroshima | NTB records the local name Bell of Barking Dogs.
What did the bell erected by Ranjit Malla announce? | The beginning and end of curfew | Train departures | School examinations | Monsoon forecasts | The bell signalled daily curfew times.
Which three deities are combined in Dattatreya's form? | Brahma, Vishnu and Shiva | Indra, Agni and Varuna | Ganesh, Kartikeya and Hanuman | Lakshmi, Durga and Saraswati | Dattatreya combines the three Hindu deities.
''')
add('dynasty-malla-bhaktapur',pdf(70,71,73,92,101,456,457),'''
Which Malla city continued independently after Kantipur fell in 1768? | Bhaktapur | Biratnagar | Nepalgunj | Dharan | Bhaktapur fell in 1769, after Kantipur.
Which ruler belongs with the building of Nyatapola? | Bhupatindra Malla | Chandra Shamsher | Tribhuvan | Manadeva | Nyatapola is associated with Bhupatindra Malla.
Which Bhaktapur landmark gives a palace its familiar numerical name? | Its 55 windows | Its 24 gates | Its 7 domes | Its 104 towers | The palace is famous for its fifty-five windows.
Which kingdom's final Malla king was Ranajit Malla? | Bhaktapur | Gorkha | Simraungadh | Lo | Ranajit Malla was Bhaktapur's last Malla ruler.
''')
add('history-04','https://ntb.gov.np/gorkha','''
The Shah ancestral seat of Gorkha lies in which province? | Gandaki | Madhesh | Koshi | Sudurpashchim | Gorkha district belongs to Gandaki Province.
Which major pilgrimage temple is located in Gorkha district? | Manakamana | Janaki Mandir | Changu Narayan | Nyatapola | Manakamana is a major Gorkha pilgrimage site.
Gorkha Durbar occupies what kind of setting? | A hilltop | A coastal island | A desert dune | A lake bed | Its elevated setting is a characteristic of the palace complex.
Which mountain is a prominent part of Gorkha's landscape? | Manaslu | Kilimanjaro | Fuji | Elbrus | Manaslu is one of Gorkha's major Himalayan peaks.
''')
add('history-04','https://whc.unesco.org/en/tentativelists/842/','''
Which sacred cave belongs to Gorkha's palace complex? | Gorakhnath's cave | Milarepa's cave at Nyalam | Ajanta Cave 1 | Elephanta Cave | Gorakhnath's cave forms part of the Gorkha complex.
Which goddess's temple stands within Gorkha's historic complex? | Kalika | Sita | Saraswati alone | Ganga | The complex includes the Kalika temple.
''')
add('history-04',pdf(77,78,80,81,82,83,84,85,88,89,90,91,92,93,94,95,96,97,98,100),'''
Which dynasty founded the Gorkha kingdom in 1559? | Shah | Rana | Karnata | Licchavi | Drabya Shah founded the Gorkha kingdom.
Which ruler was Prithvi Narayan Shah's father? | Narabhupal Shah | Pratap Singh Shah | Rana Bahadur Shah | Girvan Yuddha Shah | Narabhupal Shah was his father.
Which milestone came first in Prithvi Narayan Shah's career? | Becoming King of Gorkha | Capturing Nuwakot | Taking Kantipur | Taking Bhaktapur | He became king in 1743, before the conquests listed.
How many years separate the 1743 accession and the 1744 capture of Nuwakot? | One | Ten | Twenty-five | Fifty | The two milestones occurred one year apart.
Which battle occurred one year before the capture of Kantipur in 1768? | Sindhuli | Nalapani | Deuthal | Malaun | The Battle of Sindhuli occurred in 1767.
Which city became the Shah capital after Gorkha? | Kathmandu | Pokhara | Tansen | Janakpur | Prithvi Narayan Shah moved his capital to Kathmandu.
What kind of work is Divya Upadesh? | A collection of teachings and advice | A novel by Devkota | A railway timetable | A modern constitution | Divya Upadesh records teachings attributed to Prithvi Narayan Shah.
Which Shah king ruled between Prithvi Narayan Shah and Rana Bahadur Shah? | Pratap Singh Shah | Mahendra | Tribhuvan | Birendra | Pratap Singh Shah succeeded his father in 1775.
''')
add('history-05','https://whc.unesco.org/en/tentativelists/5260','''
Nuwakot Palace lay on a trade route connecting Kathmandu Valley with where? | Tibet | Sri Lanka | Java | Arabia | Nuwakot occupied a strategic position on the Tibet trade route.
Which architectural tradition influenced Nuwakot Palace? | Malla-style architecture | Gothic cathedral design | Japanese castle design | Roman amphitheatres | Its design combines Malla architecture with fort-like features.
Which temple is prominent in the Nuwakot Palace complex? | Bhairab Temple | Janaki Mandir | Mahabouddha | Nyatapola | The heritage description specifically names the Bhairab Temple.
In which century was the Nuwakot palace complex built? | Eighteenth | Fifth | Tenth | Twentieth | The tentative-list description dates the complex to the eighteenth century.
''')
add('history-05',pdf(107,108,118,119,120,121,122,123,124,125,126,130,131),'''
Which commander is paired correctly with Nalapani? | Balbhadra Kunwar | Ripu Malla | Araniko | Sankhadhar Sakhwa | Balbhadra Kunwar commanded the defence of Nalapani.
Which commander surrendered at Malaun in 1815? | Amar Singh Thapa | Manadeva | Nanyadeva | Pratap Malla | Amar Singh Thapa surrendered at Malaun after the western campaign.
Was the Sugauli Treaty signed before or after it was ratified? | Before | After | Both happened in 1860 | It was never signed | It was signed in December 1815 and ratified in March 1816.
Which event ended the Anglo-Nepal War diplomatically? | The Treaty of Sugauli | The Delhi Compromise | The 12-point understanding | The 2015 Constitution | Sugauli established the post-war settlement.
What does the historical name Naya Muluk refer to here? | Four Terai districts returned in 1860 | The three Malla cities | All seven modern provinces | A Licchavi palace | Banke, Bardiya, Kailali and Kanchanpur were returned in 1860.
Which event belongs to the Anglo-Nepal War rather than the unification campaign? | The defence of Nalapani | The capture of Nuwakot in 1744 | The fall of Kantipur | The fall of Bhaktapur | Nalapani was fought in 1814 during the Anglo-Nepal War.
''')
add('history-06','https://ntb.gov.np/national-museum-of-nepal','''
Nepal's National Museum at Chhauni occupies a building associated with whom? | Bhimsen Thapa | Ripu Malla | Araniko | Bhanubhakta Acharya | The building was once Bhimsen Thapa's residence.
Which Kathmandu neighbourhood is home to the National Museum? | Chhauni | Thamel | Baneshwor | Lazimpat | The National Museum is located in Chhauni near Swayambhu.
Which French ruler gifted a sword displayed in Nepal's National Museum? | Napoleon III | Louis XIV | Charlemagne | Henry IV | NTB identifies a sword gifted by Napoleon III.
Which unusual weapon is highlighted in the museum's collection? | A Tibetan leather cannon | A Roman submarine | A Viking helicopter | A laser rifle from 1800 | The collection includes a Tibetan leather cannon.
''')
add('history-06',pdf(136,137,140,141,142,143,144,145,146,147,148,150,151,152),'''
What was Bhimsen Thapa's governing title in the early nineteenth century? | Mukhtiyar | President | Shree Teen Maharaja | British Resident | Mukhtiyar was the chief ministerial office associated with Bhimsen Thapa.
Which prime minister was Bhimsen Thapa's nephew? | Mathabar Singh Thapa | Dev Shamsher | B.P. Koirala | Ranodip Singh | Mathabar Singh Thapa was his nephew.
Which event immediately preceded Jung Bahadur's rise in 1846? | Kot Massacre | First general election | Nepal's UN admission | The 1980 referendum | The Kot Massacre marked Jung Bahadur's rise to power.
Gagan Singh Bhandari's murder helped trigger which event? | Kot Massacre | Sindhuli battle | Sugauli ratification | Unification of Bhaktapur | His murder precipitated the court crisis known as Kot Parva.
''')
add('history-07','https://gardenofdreams.org.np/about/','''
Which Rana created Kathmandu's Garden of Dreams? | Kaiser Shumsher Rana | Mohan Shumsher | Bam Bahadur | Ranodip Singh | Kaiser Shumsher created the garden in the early 1920s.
What did the Garden of Dreams' original six pavilions represent? | Nepal's six seasons | Six provinces | Six planets | Six rivers of Europe | Each pavilion represented one of the six seasons.
Who designed the Garden of Dreams? | Kishore Narshingh | Benjamin Polk | Araniko | Manadeva | Architect Kishore Narshingh supervised the garden's design.
Which palace did the garden's architect also design in 1907? | Singha Durbar | Kailashkut Bhawan | Hanuman Dhoka's ancient core | The Licchavi Managriha | Kishore Narshingh also designed Singha Durbar.
Which country financed the Garden of Dreams restoration? | Austria | Mexico | Kenya | Argentina | Austrian support financed the restoration project.
Which organisation implemented that restoration? | Eco Himal | NASA | FIFA | ASEAN | Eco Himal implemented the garden's restoration.
''')
add('history-07','https://ntb.gov.np/tansen--palpa','''
Rani Mahal stands beside which river? | Kali Gandaki | Bagmati | Mechi | Hima | Rani Mahal overlooks the Kali Gandaki.
Which district is associated with Rani Mahal and Tansen? | Palpa | Bara | Jumla | Mustang | Tansen is Palpa's historic hill town.
''')
add('history-07',pdf(154,155,156,157,158,159,160,166,167,168,169,170,172,173,174,175,176,177,178,179,180,181,186,187,188,189,191,193,196),'''
During Rana rule, which office became hereditary within the Rana family? | Prime minister | Elected president | UN representative | Chief election commissioner | The Rana family controlled the hereditary premiership.
Which dynasty's kings remained on the throne during Rana premiership? | Shah | Licchavi | Karnata | Khas Malla | Rana prime ministers dominated government while Shah kings remained monarchs.
Which Rana is paired correctly with the 1854 Muluki Ain? | Jung Bahadur | Bir Shamsher | Juddha Shamsher | Mohan Shamsher | Jung Bahadur promulgated the 1854 legal code.
Which British queen received Jung Bahadur during his 1850 visit? | Victoria | Elizabeth I | Anne | Mary I | Queen Victoria received him during his European visit.
Who was the first Shamsher Rana to become prime minister? | Bir Shamsher | Chandra Shamsher | Juddha Shamsher | Mohan Shamsher | Bir Shamsher took power in 1885.
Which Rana's brief administration is associated with launching Gorkhapatra? | Dev Shamsher | Bam Bahadur | Ranodip Singh | Mohan Shamsher | Dev Shamsher's brief 1901 rule included the newspaper's launch.
Which reform came first under Chandra Shamsher? | Abolition of sati | Abolition of slavery | Both occurred in 1951 | Neither reform occurred | Sati was abolished in 1920 and slavery in 1924.
Which Rana was in office when Tri-Chandra College was established? | Chandra Shamsher | Jung Bahadur | Padma Shamsher | Mohan Shamsher | The college was founded in 1918 during Chandra Shamsher's rule.
Which Rana's tenure included the 1934 earthquake? | Juddha Shamsher | Dev Shamsher | Bir Shamsher | Bam Bahadur | Juddha Shamsher governed from 1932 to 1945.
Which Rana issued Nepal's first written constitution? | Padma Shamsher | Chandra Shamsher | Bir Shamsher | Jung Bahadur | Padma Shamsher promulgated the 1948 Government of Nepal Act.
Which Rana prime minister was in office at the regime's end? | Mohan Shamsher | Dev Shamsher | Ranodip Singh | Bhim Shamsher | Mohan Shamsher was the last Rana prime minister.
Which institution opened first during Rana rule? | Durbar School | Tri-Chandra College | Nepal Bank Limited | Bir Hospital | Durbar School opened in 1853, before the other institutions listed.
''')
add('dynasty-shah-monarchy','https://ntb.gov.np/en/narayanhiti-palace-museum','''
Which dynasty used Narayanhiti as its royal residence? | Shah | Licchavi | Karnata | Khas Malla | Narayanhiti housed Nepal's Shah royal family.
Which architect designed the modern Narayanhiti main palace? | Benjamin Polk | Araniko | Kishore Narshingh | Gustave Eiffel | Benjamin Polk designed the modern palace.
In which year was the modern Narayanhiti palace completed? | 1969 | 1637 | 1854 | 2008 | The modern building was completed in 1969.
What is the name of Narayanhiti's main entrance gate? | Gaurishankar | Golden Gate of Bhaktapur | Lion Gate of Bhaktapur | Chobhar Gate | The palace's entrance is called Gaurishankar Gate.
Which residence in the Narayanhiti complex is associated with King Birendra? | Shree Sadan | Kailashkut Bhawan | Rani Mahal | Keshav Narayan Chowk | Shree Sadan was Birendra's private residence.
Narayanhiti's main rooms are named after what? | Nepalese districts | European rivers | Planets | Ocean currents | The palace rooms bear district names.
''')
add('dynasty-shah-monarchy','https://ntb.gov.np/hanuman-dhoka-museum','''
Which Shah king is commemorated by the Tribhuvan Museum? | Tribhuvan | Pratap Singh Shah | Girvan Yuddha Shah | Rana Bahadur Shah | The museum presents Tribhuvan's life and belongings.
What does dhoka mean in the name Hanuman Dhoka? | Gate | River | Crown | Coin | The name refers to the gate associated with Hanuman's statue.
Which Malla king is associated with the Hanuman statue at the palace entrance? | Pratap Malla | Yaksha Malla | Ranajit Malla | Siddhi Narasimha Malla | NTB places the entrance statue in Pratap Malla's reign.
Which personal objects help illustrate Tribhuvan's life in the museum? | His bicycle and photographic equipment | His astronaut suit | His medieval ship | His steam locomotive | The collection includes everyday royal possessions as well as ceremonial items.
''')
add('dynasty-shah-monarchy',pdf(207,221,229,230,231,232,263,264,265,280,408,409,410,411,412,413,414,415,416),'''
Which Shah king introduced the party-less Panchayat system? | Mahendra | Tribhuvan | Prithvi Narayan Shah | Girvan Yuddha Shah | Mahendra introduced the Panchayat system after his 1960 coup.
Which Shah king succeeded Mahendra? | Birendra | Tribhuvan | Rana Bahadur Shah | Rajendra | Birendra succeeded Mahendra in 1972.
Which king made the Zone of Peace proposal at his coronation? | Birendra | Pratap Singh Shah | Surendra | Prithvi Bir Bikram Shah | Birendra proposed Nepal as a Zone of Peace in 1975.
Which institution voted to end the Shah monarchy in 2008? | Constituent Assembly | British Parliament | Rana family council | League of Nations | The Constituent Assembly abolished the monarchy on 28 May 2008.
Which king's reign immediately followed Rajendra's? | Surendra | Tribhuvan | Mahendra | Birendra | Surendra's reign began in 1847 after Rajendra's.
Which Shah monarch's reign began in 1911? | Tribhuvan | Mahendra | Birendra | Gyanendra | Tribhuvan ascended the throne in 1911.
''')

assert len({q['prompt'].lower() for q in items})==len(items)
out=ROOT/'backend/content/dynasty-questions.json'
out.write_text(json.dumps(items,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(f'Wrote {len(items)} additional authored dynasty questions.')

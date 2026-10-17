"""Original history atlas questions. Sources reviewed 22 September 2026.

All dates are CE unless explicitly labelled otherwise. UNESCO tentative-list
texts are Nepal's Department of Archaeology submissions, not inscriptions on
the World Heritage List. Existing question identities and answers stay stable.
"""
import json
import random

SOURCES = {
 'lumbini': ('Lumbini: archaeology and pilgrimage', 'UNESCO World Heritage Centre', 'https://whc.unesco.org/en/list/666/'),
 'valley-ntb': ('Kathmandu Valley: cities and heritage', 'Nepal Tourism Board', 'https://ntb.gov.np/kathmandu-valley'),
 'valley': ('Kathmandu Valley: seven monument zones', 'UNESCO World Heritage Centre', 'https://whc.unesco.org/en/list/121/'),
 'sinja': ('Sinja Valley: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/5263/'),
 'bhurti': ('Bhurti temples: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/5264/'),
 'lo': ('Lo Manthang: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/5256/'),
 'tansen': ('Tansen: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/5262/'),
 'panauti': ('Panauti: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/839/'),
 'khokana': ('Khokana: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/844/'),
 'gorkha': ('Gorkha palace: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/842/'),
 'nuwakot': ('Nuwakot palace: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/5260/'),
 'kirtipur': ('Kirtipur: tentative-list submission', 'Department of Archaeology, Nepal / UNESCO', 'https://whc.unesco.org/en/tentativelists/5258/'),
 'uk': ('Nepal–United Kingdom relations', 'Ministry of Foreign Affairs, Nepal', 'https://mofa.gov.np/content/1011/nepal-united-kingdom-relations/'),
 'us': ('Nepal–US relations', 'Ministry of Foreign Affairs, Nepal', 'https://mofa.gov.np/content/772/nepal-us-relations/'),
 'ntb': ('History of Nepal', 'Nepal Tourism Board', 'https://trade.ntb.gov.np/know-nepal/nepals-history/'),
 'peace': ('Statement on Nepal, 22 November 2006', 'United Nations Secretary-General', 'https://www.un.org/sg/en/content/former-secretary-general/statement/2006-11-22/statement-attributable-the-spokesman-for-the-secretary-general-nepal'),
 'assembly': ('Nepal at the General Assembly, 26 September 2008', 'United Nations', 'https://www.un.org/en/ga/63/generaldebate/nepal.shtml'),
 'heritage': ('Nepal: World Heritage properties and tentative list', 'UNESCO World Heritage Centre', 'https://whc.unesco.org/en/statesparties/np/'),
}
# source | stable ID | prompt | answer | distractor 1 | distractor 2 | distractor 3 | explanation
PACKS = [
('evidence','Reading the ancient evidence','ancient','Evidence & archaeology','lumbini', '''
lumbini|pillar-record|Which object at Lumbini records Ashoka's visit? | An inscribed pillar | A copper roof | A painted royal throne | A wooden chariot | The pillar inscription connects Lumbini with Ashoka's pilgrimage in the third century BCE.
lumbini|pilgrimage-layers|What do Lumbini's layers of monasteries and stupas help trace? | A long history of pilgrimage | The start of the Rana premiership | The route of the Sugauli boundary | The founding of Gorkha | Archaeological layers at Lumbini show repeated religious activity across many centuries.
lumbini|maurya|Ashoka, whose pillar stands at Lumbini, belonged to which imperial dynasty? | Maurya | Gupta | Mughal | Rana | Ashoka was a Mauryan emperor; his commemorative pillar is a surviving historical record.
lumbini|terai-evidence|The archaeological site of Lumbini lies in which broad landscape? | Southern Terai plains | Upper Mustang plateau | Khumbu glaciers | Kathmandu's northern ridge | Lumbini's sacred archaeological area is in Nepal's southern plains, below the Himalayan hills.
valley|dated-inscription|Which valley monument zone contains an inscription from the fifth century CE? | Changu Narayan | Hanuman Dhoka | Boudhanath | Pashupati | Changu Narayan preserves an early inscription, useful evidence for the valley's historic period.
valley|urban-evidence|What do the three Durbar Squares preserve together with temples and palaces? | Historic public spaces | Only royal tombs | Only military trenches | Only modern offices | The squares are urban ensembles: public space is part of their historical significance.
valley|religions|Which two religious traditions prominently shaped the valley's monument zones? | Hinduism and Buddhism | Jainism and Zoroastrianism | Shinto and Taoism | Christianity and Islam | The listed monuments reflect intertwined Hindu and Buddhist artistic and religious traditions.
valley|zone-pair|Which pair consists of Buddhist stupa monument zones in the Kathmandu Valley property? | Swayambhu and Boudhanath | Pashupati and Changu Narayan | Patan and Bhaktapur | Hanuman Dhoka and Pashupati | Swayambhu and Boudhanath are the property's two major stupa ensembles.
'''),
('west','Karnali: kingdoms in stone','medieval','Regional kingdoms','sinja', '''
sinja|water-pipes|What excavated objects reveal a developed water system at ancient Sinja? | Earthen pipes | Iron railway tracks | Glass diving bells | Steel turbines | Earthen pipes at Sinja provide evidence of water engineering in the historic settlement.
sinja|hima|Which river is named beside Sinja's caves and Buddhist remains? | Hima | Bagmati | Mechi | Arun | The submission places caves with Buddhist chaityas across the Hima River from Sinja.
sinja|capital-remains|Sinja's palace and settlement remains belonged to which medieval power? | Western Khasa kingdom | Kingdom of Lo | Karnata kingdom of Simraungadh | Malla kingdom of Patan | Sinja was a centre of the western Khasa kingdom, distinct from the valley Malla courts.
sinja|baise|What does the name Baise refer to in the successor kingdoms of western Nepal? | Twenty-two kingdoms | Twelve kingdoms | Twenty-four kingdoms | Seven kingdoms | After Khasa power fragmented, the western region included the Baise, or twenty-two, kingdoms.
bhurti|masonry|Which construction method characterizes the Bhurti temples? | Dry stone masonry | Reinforced concrete frames | Cast-iron panels | Bamboo lattice and paper | Bhurti's stone construction is associated with the Panchadeval tradition of the Khasa region.
bhurti|uncertainty|What does Nepal's tentative-list submission say about Bhurti's exact founder and date? | They are not known | They are recorded on every roof | They are fixed at 1768 | They are documented as Rana work | The submission leaves the founder and exact construction date unresolved; a precise attribution would overstate the evidence.
bhurti|ensemble|How many monuments make up the Bhurti ensemble in the submission? | 22 | 7 | 12 | 55 | The Bhurti description records twenty-two monuments in this western Nepal temple ensemble.
bhurti|district|Which district contains the Bhurti temple complex? | Dailekh | Bhaktapur | Mustang | Dhanusha | Bhurti is in Dailekh; its architecture broadens the story beyond Kathmandu's palace squares.
'''),
('routes','Lo & Tansen: towns of exchange','medieval','Trade & everyday life','atlas-lo', '''
lo|river-route|Lo Manthang stood on a historic trade route along which river? | Kali Gandaki | Bagmati | Mechi | Kankai | The Kali Gandaki corridor linked Lo Manthang with travel and exchange through the Himalayas.
lo|walls|What material characterizes Lo Manthang's enclosing wall? | Earth | Cast iron | Glass blocks | Reinforced concrete | An earthen enclosure surrounds the compact settlement, an important part of Lo's built heritage.
lo|monastery-era|Jampa Lakhang and Thupchen Lakhang are dated to which century in the submission? | Fifteenth | Ninth | Eighteenth | Twentieth | These two monasteries belong to the fifteenth-century fabric described for the walled city.
lo|choede|Which monastery is dated to the eighteenth century, later than Jampa and Thupchen? | Choede Lakhang | Chilancho Vihar | Kwa Bahal | Itum Bahal | The description distinguishes eighteenth-century Choede Lakhang from Lo's earlier monasteries.
tansen|magarat|What did Bara Magarat designate in the Tansen region's early history? | Twelve Magar-administered territories | Twenty-two Rana districts | Seven provincial capitals | Three valley courts | The Tansen submission links the region's early history with twelve territories under Magar rulers.
tansen|craft|Which pair of crafts helped Tansen develop as a market centre? | Metalwork and dhaka cloth | Shipbuilding and coral carving | Glassmaking and silk diving | Papermaking and porcelain alone | Newar traders and artisans helped shape Tansen through metalworking and dhaka textile production.
tansen|hill|On which hill's southern slope did historic Tansen develop? | Shreenagar | Shivapuri | Pulchowki | Nagarjun | Tansen's hillside setting is on Shreenagar, giving the trading town its distinctive terrain.
tansen|sen|Tansen's surviving ruins include remains associated with which ruling house? | Sen | Licchavi | Karnata | Maurya | The submission identifies Sen-period remains as one layer in Tansen's longer urban history.
'''),
('settlements','Courtyards, crafts & confluences','medieval','Trade & everyday life','atlas-panauti', '''
panauti|rivers|Which two rivers meet at Panauti's sacred confluence in the heritage description? | Roshi and Punyamati | Bagmati and Bishnumati | Seti and Madi | Trishuli and Marsyangdi | Panauti's temple ensemble stands at the meeting of the Roshi and Punyamati rivers.
panauti|principal|Which is the principal temple named in Panauti's architectural complex? | Indreshwar Mahadev | Kasthamandap | Nyatapola | Krishna Mandir of Patan | Indreshwar Mahadev anchors Panauti's historic complex of temples and traditional buildings.
panauti|origin-year|The submission dates the original Indreshwar Mahadev temple to which year CE? | 1294 | 1637 | 1702 | 1816 | The source gives 1294 for the original temple; this is not a claim that every surviving part is original.
panauti|brahmayani|Panauti's Brahmayani temple is associated with which century in the description? | Seventeenth | Fifth | Ninth | Twentieth | The Brahmayani temple represents a later layer within Panauti's medieval architectural setting.
khokana|industry|Which industry is central to Khokana's living heritage? | Mustard-oil production | Tea processing | Carpet dyeing alone | Iron smelting | Khokana's mustard-oil industry connects everyday work with the village's cultural history.
khokana|planning|Which features are highlighted in Khokana's settlement pattern? | Drainage and chowks | Grid highways and flyovers | Moats and sea docks | Glacial canals and igloos | The settlement description highlights drainage and courtyards as elements of village planning.
khokana|sacred|Which combination of sacred structures is recorded in Khokana? | Chaityas and a Mother Goddess temple | Only royal tombs | Only cave monasteries | Only observatories | Khokana's built heritage includes Buddhist chaityas and a shrine to a Mother Goddess.
khokana|district|Khokana's tentative-list entry places the village in which district? | Lalitpur | Jumla | Palpa | Gorkha | Khokana belongs to Lalitpur district and preserves a distinct village-scale heritage.
'''),
('forts','Gorkha to the valley','unification','Power & diplomacy','gorkha', '''
gorkha|cave|Which cave belongs to the Gorkha palace heritage complex? | Gorakhnath cave | Mahendra cave | Gupteshwar cave | Maratika cave | Gorkha's hilltop ensemble includes a palace, Gorakhnath cave and the Kalika temple.
gorkha|setting|Which landscape setting defines the historic Gorkha palace complex? | A hilltop | A lake island | A coastal promontory | A glacial basin | The Gorkha submission emphasizes the hilltop setting of its palace and sacred monuments.
nuwakot|corridor|Nuwakot Palace stood along a historic route linking Kathmandu Valley with where? | Tibet | Bengal's coast | Sri Lanka | Bhutan's eastern border | Nuwakot occupied a strategic corridor on the route between the valley and Tibet.
nuwakot|style|Which architectural influence is identified in the eighteenth-century Nuwakot palace? | Malla style | Gothic revival | Mughal charbagh only | Modernist concrete | The palace combines Malla architectural influence with fort-like characteristics.
nuwakot|shrine|Which shrine is singled out as prominent within the Nuwakot complex? | Bhairab Temple | Janaki Mandir | Tal Barahi | Maya Devi Temple | The Bhairab shrine is one of the temples associated with the Nuwakot palace ensemble.
kirtipur|ridge|Which terrain shaped medieval Kirtipur's settlement? | A narrow ridge | A coral island | A wide delta | A glacial moraine | Kirtipur developed along a ridge southwest of Kathmandu Valley, with defensive characteristics.
kirtipur|vihar|Which monastery is included among Kirtipur's listed monuments? | Chilancho Vihar | Jampa Lakhang | Thupchen Lakhang | Choede Lakhang | Chilancho Vihar is among the Buddhist monuments in Kirtipur's historic settlement.
kirtipur|conquest-context|Why was Gorkha's capture of Kirtipur historically significant? | It was pivotal to Nepal's unification | It established Rana hereditary rule | It ended the 2006 conflict | It created the United Nations mission | The settlement's heritage description links its capture with the Gorkha-led unification campaign.
'''),
('diplomacy','Nepal opens diplomatic doors','cross-era','Power & diplomacy','wiki-singha', '''
uk|legation|Where did Nepal establish its first diplomatic legation in 1934? | London | Washington, DC | Beijing | Tokyo | Nepal established a legation in London in 1934, a milestone in formal overseas representation.
uk|envoy|After the 1923 friendship treaty, Britain's representative in Kathmandu was raised to what rank? | Envoy | Governor-General | Viceroy | Provincial governor | The treaty was followed by an upgrade of the British representative to envoy status.
uk|ambassadors|In what year were Nepal–UK representatives raised to ambassador rank? | 1947 | 1816 | 1923 | 1955 | The two countries elevated their diplomatic representatives to ambassador level in 1947.
uk|treaty-provision|Which arrangement was provided for by the 1816 Treaty of Sugauli? | Exchange of accredited ministers | A single shared parliament | Nepal's UN membership | Abolition of the Shah monarchy | The Foreign Ministry links the treaty with reciprocal diplomatic representation at the two courts.
us|second-partner|Which country became Nepal's second diplomatic partner after Britain? | United States | Japan | China | France | Nepal established diplomatic ties with the United States on 25 April 1947, after its ties with Britain.
us|washington|Nepal opened its embassy in Washington, DC in which year? | 1958 | 1934 | 1947 | 1965 | The Washington embassy opened in February 1958, after bilateral relations had been established.
us|mission|In which city did Nepal establish its permanent UN mission in 1956? | New York | Geneva | Paris | Vienna | Nepal opened its New York mission in 1956, following admission to the United Nations.
us|un-date|Which date marks Nepal's admission to the United Nations? | 14 December 1955 | 25 April 1947 | 21 November 2006 | 28 May 2008 | UN membership in December 1955 preceded the establishment of Nepal's permanent mission.
'''),
('transition','From protest to peace','modern','Democracy & society','wiki-democracy', '''
ntb|election-coup|Which sequence correctly describes Nepal's 1959–1960 political events? | Elected government, then royal dismissal | Royal dismissal, then the first election | Republic, then Rana restoration | Peace accord, then UN admission | The 1959 elected government was dismissed by King Mahendra in 1960.
ntb|1990-outcome|What political arrangement followed the 1990 People's Movement? | Multiparty constitutional monarchy | Hereditary Rana premiership | Immediate abolition of monarchy | A single-party republic | The movement led to constitutional reforms with a multiparty parliament and a constitutional monarch.
ntb|2008-order|Which came first in 2008: the Constituent Assembly election or the republic declaration? | The Assembly election | The republic declaration | Both happened on the same day | Neither happened in 2008 | The election was held in April; the Assembly declared a republic in May.
ntb|2006-parliament|Which institution was reinstated after the April 2006 movement? | Parliament | The Rana family council | The League of Nations | The abolished royal court of Patan | Following the movement, King Gyanendra reinstated Parliament as the political transition advanced.
peace|parties|The 2006 Comprehensive Peace Agreement was signed between the government and whom? | Communist Party of Nepal (Maoist) | The United Kingdom | The United Nations | The Rana court | The agreement joined the government and CPN (Maoist) in ending the armed conflict.
peace|un-role|Which immediate assistance did the peace process request from the United Nations? | Arms monitoring and electoral assistance | Annexation of disputed land | Appointment of a new king | Creation of a hereditary cabinet | The UN statement identifies monitoring arms and armed personnel, alongside electoral support.
assembly|first-meeting|At which meeting did the 2008 Constituent Assembly declare Nepal a republic? | Its first meeting | Its tenth annual meeting | Its last meeting in 2015 | A meeting before its election | Nepal's September 2008 UN statement recalls the republic declaration at the Assembly's first meeting.
assembly|peacekeeping|By Nepal's 2008 UN statement, since which year had it regularly sent peacekeepers? | 1958 | 1816 | 1934 | 1996 | The statement connects Nepal's UN participation with peacekeeping contributions beginning in 1958.
'''),
('heritage','Heritage: reading the map','cross-era','Art & heritage','patan-evening', '''
heritage|two-cultural|Which pair comprises Nepal's two inscribed cultural World Heritage properties? | Kathmandu Valley and Lumbini | Sinja and Lo Manthang | Tansen and Khokana | Gorkha and Nuwakot | UNESCO lists Kathmandu Valley and Lumbini as Nepal's inscribed cultural properties.
heritage|tentative-distinction|What does inclusion on Nepal's UNESCO Tentative List mean? | A site is proposed for possible future nomination | It is already inscribed as World Heritage | UNESCO owns the site | The site has no cultural value | Tentative status is a preparatory step and is distinct from World Heritage inscription.
heritage|inscription-order|Which was inscribed first: Kathmandu Valley or Lumbini? | Kathmandu Valley | Lumbini | Both in 1984 | Both in 1997 | Kathmandu Valley was inscribed in 1979, while Lumbini followed in 1997.
heritage|natural-pair|Which pair are Nepal's inscribed natural World Heritage properties? | Chitwan and Sagarmatha | Rara and Langtang | Makalu Barun and Banke | Khaptad and Shivapuri | Chitwan and Sagarmatha are the two natural properties listed for Nepal by UNESCO.
valley-ntb|single-property|How are Kathmandu Valley's seven monument zones treated on the World Heritage List? | As parts of one property | As seven separate countries | As seven unrelated natural parks | As tentative sites only | The seven zones collectively make up the Kathmandu Valley World Heritage property.
valley|hanuman|Which city's Durbar Square is identified as Hanuman Dhoka? | Kathmandu | Patan | Bhaktapur | Tansen | Hanuman Dhoka is the Kathmandu Durbar Square zone within the shared heritage property.
valley|pashupati|Which monument zone includes an extensive Hindu temple precinct? | Pashupati | Boudhanath | Swayambhu | Chilancho | Pashupati is identified as a Hindu temple precinct within the valley's seven-zone property.
valley-ntb|three-squares|Which group contains all three Durbar Squares in the Kathmandu Valley property? | Kathmandu, Patan and Bhaktapur | Kathmandu, Tansen and Gorkha | Patan, Panauti and Janakpur | Bhaktapur, Kirtipur and Nuwakot | These three historic city centres contribute the property's palace-square ensembles.
'''),
]

ERAS = [
 dict(id='ancient', name='Origins & early evidence', period='Ancient to early medieval', image='lumbini', summary='Separate archaeological evidence, inscriptions and remembered traditions.'),
 dict(id='medieval', name='Kingdoms & trading towns', period='Medieval Nepal', image='atlas-lo', summary='Explore valley courts, western kingdoms and communities along the trade routes.'),
 dict(id='unification', name='Gorkha & unification', period='18th–early 19th centuries', image='gorkha', summary='Follow the growth of the Shah state, its courts, campaigns and treaties.'),
 dict(id='rana', name='Rana rule & diplomacy', period='1846–1951 and diplomatic legacies', image='singha', summary='Trace hereditary government, social change and Nepal’s connections abroad.'),
 dict(id='modern', name='Democracy & the republic', period='1951 onward', image='wiki-democracy', summary='Place elections, protests, peace and republican change in their historical sequence.'),
 dict(id='cross-era', name='Across the centuries', period='Themes across periods', image='patan-evening', summary='Connect art, public life, historical methods and heritage across different eras.'),
]

def expand(root, chapters, questions):
    photos = {p['id']: p for p in json.loads((root/'backend/content/photos.json').read_text(encoding='utf-8'))}
    additions=[]
    for slug,name,era,theme,photo_id,rows in PACKS:
        cid='atlas-'+slug
        pack=[]
        for index,line in enumerate(rows.strip().splitlines()):
            source,uid,prompt,answer,b,c,d,note=[x.strip() for x in line.split('|')]
            title,publisher,url=SOURCES[source]
            qid='np-atlas-'+slug+'-'+uid
            options=[answer,b,c,d]; random.Random(qid).shuffle(options)
            # Match actual places rather than using a generic chapter picture.
            photo_key={'lumbini':'lumbini','valley-ntb':'patan-evening','valley':'changu' if slug=='evidence' else 'patan-evening','sinja':'sinja',
                'bhurti':'atlas-bhurti','lo':'atlas-lo','tansen':'atlas-tansen','panauti':'atlas-panauti','khokana':'atlas-khokana',
                'gorkha':'gorkha','nuwakot':'nuwakot-tower','kirtipur':'atlas-kirtipur','uk':'wiki-singha',
                'us':'wiki-parliament','ntb':'wiki-democracy','peace':'wiki-parliament','assembly':'wiki-parliament','heritage':'lumbini'}[source]
            photo=photos.get(photo_key)
            fact=dict(text=note,title=title,publisher=publisher,url=url,attribution='SochaaNaa! editorial notes',
                sourceNote='Original learning note checked against the linked source on 22 September 2026. Dates are CE unless labelled BCE. Tentative-list entries are Nepal government submissions, not World Heritage inscriptions.')
            pack.append(dict(id=qid,category=cid,prompt=prompt,choices=options,correct=options.index(answer),
                explanation=note,lesson=prompt+'\n\n'+note,source=url,kind='history',difficulty=2 if index%3 else 1,
                image=photo['path'] if photo else None,alt=photo['caption'] if photo else None,
                credit=(photo['author']+' · '+photo['license']) if photo else None, facts=[fact],eraId=era,theme=theme,revealImageAfterAnswer=True))
        assert len(pack)==8,slug
        chapters.append(dict(id=cid,name=name,parent_id='history',description=f'{theme}: eight discoveries with public reading sources',
            era=next(e['period'] for e in ERAS if e['id']==era),eraId=era,theme=theme,group='atlas',
            image=photos[photo_id]['path'],questionCount=len(pack)))
        additions.extend(pack)
    assert len(additions)==64
    assert len({q['id'] for q in questions+additions})==len(questions)+64
    def write(path,data):path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    write(root/'backend/content/atlas-questions.json',additions)
    write(root/'backend/content/atlas-sources.json',{k:dict(title=v[0],publisher=v[1],url=v[2],checked='2026-09-22') for k,v in SOURCES.items()})
    return questions+additions

# Every history-related chapter is explicitly assigned; no keyword guessing.
ERA_CHAPTERS = {
 'ancient': ['history-01','dynasty-gopala','dynasty-mahispala','dynasty-kirat','history-02','dynasty-thakuri','trail-early','discovery-early'],
 'medieval': ['dynasty-karnata','dynasty-khas-malla','history-03','dynasty-malla-kathmandu','dynasty-malla-patan','dynasty-malla-bhaktapur','trail-kingdoms','discovery-malla'],
 'unification': ['history-04','history-05','history-06','discovery-shah'],
 'rana': ['history-07','discovery-rana'],
 'modern': ['history-08','history-09','history-10','history-11','history-12','history-13','history-25','history-34','history-43','trail-republic','discovery-monarchy','discovery-democracy','discovery-peace','discovery-republic'],
 'cross-era': ['dynasty-shah-monarchy','history-14','history-15','history-16','history-17','history-19','history-20','history-21','history-22','history-23','history-27','history-29','history-30','history-35','history-36','history-40','history-41','history-42','history-45','trail-royal','discovery-culture'],
}
THEME_CHAPTERS = {
 'Evidence & archaeology': ['history-01','history-02','history-20','history-36','history-40','history-42','trail-early','discovery-early'],
 'Regional kingdoms': ['dynasty-gopala','dynasty-mahispala','dynasty-kirat','dynasty-thakuri','dynasty-karnata','dynasty-khas-malla','history-03','dynasty-malla-kathmandu','dynasty-malla-patan','dynasty-malla-bhaktapur','discovery-malla'],
 'Power & diplomacy': ['history-04','history-05','history-06','history-07','history-15','history-27','trail-royal','discovery-shah','discovery-rana'],
 'Democracy & society': ['history-08','history-09','history-10','history-11','history-12','history-13','history-14','history-16','history-25','history-29','history-30','history-34','history-35','history-43','trail-republic','discovery-monarchy','discovery-democracy','discovery-peace','discovery-republic'],
 'People & ideas': ['dynasty-shah-monarchy','history-17','history-19','history-21','history-23','history-41'],
 'Art & heritage': ['history-22','history-45','trail-kingdoms','discovery-culture'],
}

def classify(root, chapters, questions):
    era_by={cid:era for era,ids in ERA_CHAPTERS.items() for cid in ids}
    theme_by={cid:theme for theme,ids in THEME_CHAPTERS.items() for cid in ids}
    photos={p['id']:p for p in json.loads((root/'backend/content/photos.json').read_text(encoding='utf-8'))}
    for c in chapters:
        if c['id'] in era_by:
            c.update(eraId=era_by[c['id']],theme=theme_by[c['id']])
        assert c['parent_id']!='history' or c.get('eraId'),c['id']
    # Preserve the previous question records verbatim. Classification lives on chapters.
    eras=[{**e,'image':photos[e['image']]['path']} for e in ERAS]
    timeline=[
      dict(year='Third century BCE',title='An inscription at Lumbini',text='Ashoka’s pillar gives material evidence for an early pilgrimage.',source=SOURCES['lumbini'][2],chapter='atlas-evidence',eraId='ancient'),
      dict(year='Fifth century CE',title='The valley speaks in stone',text='Changu Narayan preserves one of the valley’s early inscriptions.',source=SOURCES['valley'][2],chapter='history-02',eraId='ancient'),
      dict(year='12th–14th centuries',title='A western capital at Sinja',text='Palaces, temples and water pipes reveal the Khasa settlement.',source=SOURCES['sinja'][2],chapter='atlas-west',eraId='medieval'),
      dict(year='15th century',title='A walled city in Mustang',text='Lo Manthang develops along a trans-Himalayan trade corridor.',source=SOURCES['lo'][2],chapter='atlas-routes',eraId='medieval'),
      dict(year='18th century',title='Nuwakot on the trade route',text='A fortified palace connects the valley’s architecture with state expansion.',source=SOURCES['nuwakot'][2],chapter='atlas-forts',eraId='unification'),
      dict(year='1816',title='Formal ties with Britain',text='The Sugauli settlement provides for diplomatic representation.',source=SOURCES['uk'][2],chapter='atlas-diplomacy',eraId='unification'),
      dict(year='1934',title='A legation in London',text='Nepal establishes its first diplomatic mission overseas.',source=SOURCES['uk'][2],chapter='atlas-diplomacy',eraId='rana'),
      dict(year='1955',title='Nepal joins the United Nations',text='Admission on 14 December is followed by a permanent mission in New York.',source=SOURCES['us'][2],chapter='atlas-diplomacy',eraId='modern'),
      dict(year='1990',title='Multiparty politics restored',text='The People’s Movement brings constitutional reform.',source=SOURCES['ntb'][2],chapter='history-10',eraId='modern'),
      dict(year='2006',title='An agreement to end the conflict',text='The government and CPN (Maoist) sign the Comprehensive Peace Agreement.',source=SOURCES['peace'][2],chapter='atlas-transition',eraId='modern'),
      dict(year='2008',title='The Assembly declares a republic',text='The elected Constituent Assembly ends the monarchy at its first meeting.',source=SOURCES['assembly'][2],chapter='atlas-transition',eraId='modern'),
      dict(year='1979',title='The valley joins the World Heritage List',text='The valley’s seven monument zones are inscribed as one cultural property.',source=SOURCES['heritage'][2],chapter='atlas-heritage',eraId='cross-era'),
    ]
    # Keep the timeline chronological, with the cross-era heritage entry before 1990.
    timeline.insert(8,timeline.pop())
    manifest=dict(eras=eras,themes=list(THEME_CHAPTERS)+['Trade & everyday life'],timeline=timeline,
        note='Era groupings are study guides. Some chapters span periods. Early dynastic traditions are distinguished from archaeological evidence in the questions. Dates use CE/BCE, not Bikram Sambat.')
    for path in [root/'backend/content/history-atlas.json',root/'mobile/assets/history-atlas.json']:
        path.write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

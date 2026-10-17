"""Forty original questions checked against the linked public references, 2026-09-21.

Distractors are alternatives for the quiz, not factual claims. No network is needed
for regeneration. Existing published IDs and answer order are never modified.
"""
import json
import random

SOURCES = {
 'chitwan': ('Chitwan National Park', 'UNESCO', 'https://whc.unesco.org/en/list/284/'),
 'sagarmatha': ('Sagarmatha National Park', 'UNESCO', 'https://whc.unesco.org/en/list/120/'),
 'koshi': ('Koshi Tappu Wildlife Reserve', 'Nepal Tourism Board', 'https://ntb.gov.np/koshi-tappu-wildlife-reserve'),
 'rara': ('Rara', 'Nepal Tourism Board', 'https://ntb.gov.np/rara'),
 'pokhara': ('Pokhara', 'Nepal Tourism Board', 'https://ntb.gov.np/pokhara'),
 'barahi': ('Taal Barahi, Kaski', 'Nepal Tourism Board', 'https://ntb.gov.np/taal-barahi--kaski'),
 'phoksundo': ('Phoksundo Lake', 'Film Development Board, Nepal', 'https://film.gov.np/destination/52'),
 'yomari': ('Yomari Punhi', 'Nepal Tourism Board', 'https://ntb.gov.np/yomari-punhi'),
 'maghe': ('Maghe Sankranti', 'Nepal Tourism Board', 'https://ntb.gov.np/en/maghe-sankranti'),
 'tihar': ('Tihar', 'Nepal Tourism Board', 'https://ntb.gov.np/tihar'),
 'evaporation': ('Evaporation and the Water Cycle', 'USGS', 'https://www.usgs.gov/water-science-school/science/evaporation-and-water-cycle'),
 'condensation': ('Condensation and the Water Cycle', 'USGS', 'https://www.usgs.gov/water-science-school/science/condensation-and-water-cycle'),
 'seasons': ('What Causes the Seasons?', 'NASA', 'https://spaceplace.nasa.gov/seasons/en/'),
 'plates': ('Seismicity of the Earth 1900?2010: Himalaya and vicinity', 'USGS', 'https://www.usgs.gov/publications/seismicity-earth-1900-2010-himalaya-and-vicinity'),
}
# Each line: source | stable slug | prompt | correct | three distractors | original fact.
PACKS = [
 ('wild', 'Wild Nepal', 'nature', 'Habitats, protected places and remarkable wildlife', 'everest-sunset', """
chitwan | sal | Which tree forms important forests in Chitwan National Park? | Sal | Olive | Cork oak | Date palm | Sal forests are a defining habitat in Chitwan, alongside riverside woodland and grassland.
chitwan | terai | Which landscape region does Chitwan National Park help protect? | Terai lowlands | Tibetan plateau | Arctic tundra | Coastal delta | Chitwan protects lowland ecosystems below the Himalayan foothills, a different environment from Nepal's high mountain parks.
chitwan | horn | Which rhinoceros is associated with Chitwan's floodplain habitats? | Greater one-horned rhinoceros | White rhinoceros | Black rhinoceros | Sumatran rhinoceros | Chitwan's riverine forests and floodplains provide habitat for the greater one-horned rhinoceros.
chitwan | grasslands | Which habitat occurs beside Chitwan's rivers? | Grasslands | Coral reefs | Polar ice shelves | Mangrove coastlines | Chitwan combines grasslands and riverine forests; conserving this variety supports different kinds of wildlife.
sagarmatha | snow-leopard | Which wild cat is recorded in Sagarmatha National Park? | Snow leopard | Jaguar | Ocelot | Cheetah | Sagarmatha protects rare mountain wildlife, including snow leopards, within its high valleys and peaks.
sagarmatha | glacier | How do Sagarmatha's glaciers benefit people downstream? | They store and supply freshwater | They create ocean tides | They turn rivers salty | They stop all rainfall | Glaciers in Sagarmatha are freshwater stores that link high mountain landscapes with communities farther downstream.
sagarmatha | culture | Which community's culture is closely linked with Sagarmatha's conservation? | Sherpa | Inuit | Maori | Sami | UNESCO recognizes the connection between Sherpa cultural practices and conservation in Sagarmatha National Park.
koshi | buffalo | Which animal is a notable conservation focus at Koshi Tappu? | Wild water buffalo | Polar bear | Giant panda | Mountain gorilla | Koshi Tappu shelters wild buffalo in a landscape of grassland, scrub and riverside forest.
koshi | dolphins | Which river is associated with Gangetic dolphins near Koshi Tappu? | Koshi | Thames | Nile | Danube | Nepal Tourism Board records Gangetic dolphins in the Koshi River, alongside the reserve's land wildlife.
koshi | migration | Some winter birds at Koshi Tappu migrate from which region? | Siberia | Antarctica | Patagonia | New Zealand | Seasonal visitors connect Koshi Tappu with distant places; some winter birds arrive from Siberia.
"""),
 ('waters', 'Lakes and landscapes', 'geography', 'Discover lakes, islands and mountain reflections', 'wiki-machhapuchhre', """
rara | outlet | Which stream carries water out of Rara Lake? | Nijar Khola | Tukucha | Bishnumati | Manohara | Rara's water drains through Nijar Khola toward the Mugu Karnali river system in northwestern Nepal.
rara | fish | Which fish group is recorded in Rara Lake? | Snow trout | Clownfish | Seahorses | Bluefin tuna | Snow trout live in Rara's fresh water; the lake also supports a wider mountain ecosystem.
rara | viewpoint | Which hill offers a viewpoint above Rara Lake? | Chuchemara | Shivapuri | Pulchowki | Chandragiri | Chuchemara Hill overlooks Rara, bringing the lake, forested slopes and distant snowy peaks into view.
pokhara | trio | Which group contains three lakes associated with Pokhara? | Phewa, Begnas and Rupa | Rara, Gokyo and Tilicho | Phoksundo, Rara and Gosaikunda | Tilicho, Rupa and Rara | Phewa, Begnas and Rupa are three prominent lakes in the Pokhara Valley's wider lake cluster.
pokhara | reflection | Which mountain is famous for its fishtail profile above Pokhara? | Machhapuchhre | Makalu | Manaslu | Dhaulagiri | Machhapuchhre's distinctive outline can appear reflected in Phewa Lake when conditions are calm and clear.
pokhara | gateway | Pokhara is a gateway for trekking in which mountain region? | Annapurna | Kanchenjunga | Api-Saipal | Makalu-Barun | Pokhara links a lakeside landscape with access to the Annapurna region and its trekking routes.
barahi | island | What occupies a small island in Phewa Lake? | Taal Barahi Temple | Changu Narayan Temple | Nyatapola Temple | Janaki Mandir | Taal Barahi stands on an island within Phewa Lake, rather than on the surrounding lakeshore.
phoksundo | district | In which district is Phoksundo Lake located? | Dolpa | Kaski | Ilam | Bhaktapur | Phoksundo Lake lies in Dolpa, in the Lower Dolpa area of Nepal's mountain landscape.
phoksundo | shape | Which letter resembles the shape of Phoksundo Lake? | Y | O | S | Z | Nepal's Film Development Board describes Phoksundo as a Y-shaped lake set within a protected mountain landscape.
phoksundo | park | Which national park contains Phoksundo Lake? | Shey Phoksundo | Chitwan | Shivapuri Nagarjun | Banke | Phoksundo Lake lies inside Shey Phoksundo National Park, connecting the lake with its surrounding protected terrain.
"""),
 ('table', 'Food and celebrations', 'food', 'Explore festival foods and living traditions', 'bisket-festival', """
yomari | flour | Which flour forms the outer covering of a traditional yomari? | Rice flour | Chickpea flour | Buckwheat flour | Millet flour | Yomari uses rice flour from the harvest, linking a festive sweet with the agricultural season.
yomari | cooking | How is a traditional yomari cooked? | Steamed | Grilled | Roasted over charcoal | Sun-dried | Steaming cooks the rice-flour covering of yomari while enclosing its sweet filling inside.
yomari | filling | Which sweet ingredient can fill a yomari? | Chaku | Gundruk | Timur | Mustard paste | Chaku is a molasses filling used in yomari; khuwa is another filling described by Nepal Tourism Board.
yomari | harvest | Yomari Punhi is associated especially with the harvest of which crop? | Rice | Tea | Cotton | Coffee | Yomari Punhi brings Newar food traditions together with gratitude and prayers connected to the rice harvest.
maghe | sesame | What is the main seed ingredient of til ko laddu? | Sesame | Mustard | Cumin | Coriander | Sesame sweets are among the foods shared during Maghe Sankranti, alongside chaku and seasonal roots.
maghe | month | Maghe Sankranti falls on the first day of which Nepali month? | Magh | Baisakh | Ashwin | Shrawan | Maghe Sankranti begins Magh in the Bikram Sambat calendar and is celebrated around mid-January.
maghe | tharu | Which name is associated with this festival among Tharu communities? | Maghi | Yomari Punhi | Indra Jatra | Bisket Jatra | Tharu communities celebrate Maghi; related seasonal celebrations have different names and customs across Nepal.
tihar | dogs | Which animals are honoured during Kukur Tihar? | Dogs | Horses | Sheep | Ducks | Kukur Tihar honours dogs as part of the wider Tihar cycle of household and community observances.
tihar | siblings | Which Tihar observance celebrates the bond between brothers and sisters? | Bhai Tika | Ghode Jatra | Janai Purnima | Rato Machhindranath Jatra | During Bhai Tika, sisters traditionally offer tika and blessings to brothers as part of Tihar celebrations.
tihar | lights | Tihar is commonly described as a festival of what? | Lights | Boats | Kites alone | Snow sculptures | Lamps and colourful celebrations are characteristic of Tihar, which includes several distinct observances.
"""),
 ('science', 'Earth, water and sky', 'science', 'Understand water, seasons and the forces beneath Nepal', 'everest-glacier', """
evaporation | vapour | What is liquid water changing into water vapour called? | Evaporation | Freezing | Condensation | Deposition | Evaporation moves liquid water into the air as vapour, including from lakes and wet ground.
evaporation | energy | What supplies much of the energy driving evaporation in the water cycle? | The Sun | Earth's magnetic field | Moonlight | Ocean salt | Solar energy helps water evaporate, connecting surface water with moisture circulating through the atmosphere.
condensation | droplets | Water vapour becoming liquid droplets is called what? | Condensation | Melting | Sublimation | Erosion | Condensation changes water from gas to liquid and helps form droplets in clouds and fog.
condensation | glass | Why can droplets appear outside a cold drinking glass? | Water vapour in air condenses | Water passes through the glass | Glass produces new water | The drink becomes a solid | Moist air touching a cool surface can form liquid droplets, an everyday example of condensation.
seasons | tilt | What is the main cause of Earth's seasons? | Earth's tilted axis | Earth changing size | The Moon blocking sunlight | A changing number of stars | Earth's tilted axis changes how sunlight reaches each hemisphere during the yearly journey around the Sun.
seasons | opposite | When the Northern Hemisphere has summer, which season does the Southern Hemisphere have? | Winter | Summer | Spring | Autumn | The hemispheres have opposite seasons because one tilts toward the Sun while the other tilts away.
seasons | rotation | What movement of Earth produces the regular cycle of day and night? | Rotation on its axis | A yearly orbit alone | Movement of tectonic plates | Expansion of the atmosphere | As Earth rotates, different places turn toward sunlight and then away, producing day and night.
plates | collision | Which two continental plates collide in the Himalayan region? | India and Eurasia | Pacific and Nazca | Africa and Antarctica | Arabia and South America | Collision between the India and Eurasia plates is the dominant tectonic process in the Himalayan region.
plates | motion | At the Himalayan collision zone, the India and Eurasia plates mainly do what? | Converge | Separate | Stop permanently | Melt into the atmosphere | Convergence means moving toward one another, the broad plate motion associated with the Himalayan collision.
plates | earthquakes | Himalayan earthquakes are primarily linked to which process? | Continental plate collision | Daily tides alone | Seasonal leaf fall | The Moon changing shape | USGS links much Himalayan seismic activity to the ongoing collision of the India and Eurasia continental plates.
"""),
]

def expand(root, chapters, questions):
    additions = []
    photos = {p['id']: p for p in json.loads((root / 'backend/content/photos.json').read_text(encoding='utf-8'))}
    for slug, name, parent, description, photo_id, rows in PACKS:
        chapter_id = f'explore-{slug}'
        pack = []
        for line in rows.strip().splitlines():
            source_id, qslug, prompt, answer, b, c, d, fact_text = [x.strip() for x in line.split('|')]
            title, publisher, url = SOURCES[source_id]
            qid = f'np-explore-{slug}-{qslug}'
            options = [answer, b, c, d]
            random.Random(qid).shuffle(options)
            fact = dict(text=fact_text, title=title, publisher=publisher, url=url,
                attribution='SochaaNaa! editorial notes',
                sourceNote='Original short learning note checked against the linked reference on 21 September 2026. Traditions vary by community.')
            pack.append(dict(id=qid, category=chapter_id, prompt=prompt,
                choices=options, correct=options.index(answer), explanation=answer + '.',
                source=url, image=None, alt=None, credit=None, lesson=fact_text,
                kind='science' if parent == 'science' else 'tradition' if parent == 'food' else 'geography',
                facts=[fact]))
        assert len(pack) == 10
        chapters.append(dict(id=chapter_id, name=name, parent_id=parent,
            description=description, image=photos[photo_id]['path'], questionCount=len(pack)))
        additions.extend(pack)
    assert len(additions) == 40
    assert len({q['id'] for q in questions + additions}) == len(questions) + len(additions)
    (root / 'backend/content/explorer-questions.json').write_text(json.dumps(additions, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    manifest = {key: dict(title=v[0], publisher=v[1], url=v[2], checked='2026-09-21') for key, v in SOURCES.items()}
    (root / 'backend/content/explorer-sources.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    return questions + additions

"""Reviewed mythology guides and stable quiz IDs; regular builds need no network."""
import json
import random

GROUPS = [
    ('gods', 'Gods & guardians', 'Meet Shiva, Vishnu, Ganesh and Bhairav'),
    ('goddesses', 'Goddesses & compassion', 'Explore Durga, Laxmi, Kumari and Tara'),
    ('stories', 'Sacred stories & places', 'Discover valley legends, sacred waters and Janakpur'),
    ('living', 'Festivals & living traditions', 'Follow chariots, masked dances and Kirat traditions'),
]

# id, group, name, subtitle, tradition, place, photo, source, story, connection,
# two questions (correct answer first; choices are shuffled deterministically).
ENTRIES = [
('shiva', 'gods', 'Shiva · Pashupatinath', 'The lord of living beings', 'Hindu traditions', 'Pashupatinath, Kathmandu', 'pashupati', 'https://ntb.gov.np/pashupatinath',
 'At Pashupatinath, Shiva is worshipped as Pashupati, the lord of living beings. One local sacred account tells of Shiva taking the form of a deer in the forest beside the Bagmati. The temple and its surrounding shrines remain an important setting for worship. The deer story belongs to religious tradition; it is not an archaeological account of the temple’s construction.',
 'Maha Shivaratri brings devotees to Pashupatinath. The photograph shows the sacred site associated with Shiva, rather than a portrait of the deity.',
 [('Which deity is worshipped as Pashupatinath?', 'Shiva|Vishnu|Indra|Ganesh'), ('In the Pashupatinath tradition described here, which animal form does Shiva take?', 'A deer|An elephant|A peacock|A horse')]),
('vishnu', 'gods', 'Vishnu · Budhanilkantha', 'Narayan resting on serpents', 'Hindu traditions', 'Budhanilkantha, Kathmandu', 'myth-vishnu', 'https://ntb.gov.np/budhanilkantha',
 'The reclining stone figure at Budhanilkantha represents Vishnu, also known as Narayan. He rests on a bed of serpents in a pool. Local folklore tells of a farmer whose plough struck the buried image and revealed it. This discovery story is a traditional explanation of the shrine, separate from the historical study of its sculpture.',
 'The sleeping Vishnu image connects this Kathmandu shrine with the wider Hindu sacred imagination. Devotees gather for the Ekadashi observances associated with Vishnu’s rest and awakening.',
 [('Which deity does the reclining image at Budhanilkantha represent?', 'Vishnu|Ganesh|Indra|Bhairav'), ('What supports the reclining Vishnu at Budhanilkantha?', 'A bed of serpents|A chariot|A peacock|A mountain throne')]),
('ganesh', 'gods', 'Ganesh · Ashok Binayak', 'The elephant-headed deity', 'Hindu and Newar traditions', 'Maru, Kathmandu', 'myth-ganesh', 'wiki:ganesh',
 'Ganesh is widely recognized by his elephant head. In Nepal, the name Binayak appears in several shrines dedicated to him. Ashok Binayak stands in Kathmandu’s old city near Hanuman Dhoka. This small shrine is part of a living network of neighborhood worship, showing that sacred importance is not measured by the size of a temple.',
 'Ashok Binayak is one of the Kathmandu Valley’s well-known Ganesh shrines. The photograph identifies this particular place of worship.',
 [('Ashok Binayak is a shrine to which deity?', 'Ganesh|Vishnu|Indra|Surya'), ('Which city is home to the Ashok Binayak shrine near Hanuman Dhoka?', 'Kathmandu|Janakpur|Pokhara|Dharan')]),
('bhairav', 'gods', 'Bhairav · The fierce guardian', 'A powerful form of Shiva', 'Hindu and Newar traditions', 'Kathmandu Durbar Square', 'myth-bhairav', 'wiki:bhairav',
 'Bhairav is a fierce manifestation of Shiva. The large Kaal Bhairav image in Kathmandu Durbar Square is one of the city’s striking sacred sculptures. Its fearsome appearance expresses divine power. Accounts of the shrine associate it with truth and oaths, illustrating how religious belief could be woven into public life and ideas of justice.',
 'Kaal Bhairav, Akash Bhairav and Swet Bhairav have distinct shrines and observances. A photograph of one should not be labelled as another.',
 [('Bhairav is commonly understood as a fierce form of which deity?', 'Shiva|Vishnu|Ganesh|Brahma'), ('Where is the Kaal Bhairav shrine shown in this guide?', 'Kathmandu Durbar Square|Janaki Mandir|Lumbini’s Sacred Garden|Gosaikunda Lake')]),
('durga', 'goddesses', 'Durga · Strength & protection', 'The goddess at the heart of Dashain', 'Hindu traditions', 'Dashain celebrations across Nepal', 'myth-durga', 'https://ntb.gov.np/dashain',
 'Dashain honors Durga as a powerful mother goddess. In the sacred account, the gods contribute their energy and weapons to her. Her strength gives the festival a language of protection, courage and the overcoming of destructive forces. Families celebrate with blessings and visits, while the details of observance differ among communities.',
 'Tika and blessings from elders are familiar parts of Dashain. Kathmandu’s Taleju temple also has a special connection with the festival.',
 [('Which goddess is especially honored during Dashain?', 'Durga|Saraswati|Tara|Ganga'), ('Which practice is associated with Dashain family visits?', 'Receiving tika and blessings|Pulling the Rato Machhindranath chariot|Putting Naga pictures above doors|Performing Bhai Tika during Tihar')]),
('laxmi', 'goddesses', 'Laxmi · Light & prosperity', 'Welcoming the goddess during Tihar', 'Hindu traditions', 'Homes and neighborhoods across Nepal', 'myth-laxmi', 'https://ntb.gov.np/tihar',
 'Laxmi, also spelled Lakshmi, is honored as the goddess of wealth and prosperity. During Tihar, households welcome her with light and worship. The festival also includes observances involving animals and the bond between siblings. These connected celebrations bring sacred stories into courtyards, doorways and family life.',
 'Laxmi Puja is one part of Tihar. Bhai Tika emphasizes the relationship between brothers and sisters; it is a distinct observance within the festival.',
 [('Which goddess is welcomed during Laxmi Puja?', 'Laxmi|Durga|Saraswati|Kumari'), ('Laxmi Puja is a major part of which festival in Nepal?', 'Tihar|Indra Jatra|Sakela|Bisket Jatra')]),
('kumari', 'goddesses', 'Kumari · The living goddess', 'A living tradition connected with Taleju', 'Newar Hindu and Buddhist traditions', 'Kathmandu Valley', 'myth-kumari', 'https://ntb.gov.np/living-goddess-kumari',
 'In the Kumari tradition, a girl is revered as a living manifestation of Taleju Bhawani. The Kathmandu Kumari is selected from the Newar Buddhist Shakya community, while her sacred role is honored across Hindu and Buddhist communities. There are Kumaris in several towns: the tradition is not limited to Kathmandu’s royal Kumari.',
 'The Kathmandu Kumari takes part in the chariot procession during Indra Jatra. The photograph records a particular Kumari at the time it was taken; it does not identify the current officeholder.',
 [('The Kumari is revered as a living manifestation of which goddess?', 'Taleju Bhawani|Saraswati|Ganga|Sita'), ('Which festival includes the Kathmandu Kumari’s chariot procession?', 'Indra Jatra|Nag Panchami|Holi|Janai Purnima')]),
('tara', 'goddesses', 'Tara · Buddhist compassion', 'A compassionate female Buddhist deity', 'Buddhist traditions', 'Kathmandu Valley’s sacred art', 'myth-tara', 'https://www.metmuseum.org/art/collection/search/50799',
 'Tara is a revered female deity in Buddhist traditions. Nepalese artists have portrayed her in finely worked metal sculptures, often with lotus imagery. She appears in several forms, including White Tara. A Nepalese Tara sculpture in the Metropolitan Museum of Art shows how the Kathmandu Valley’s devotional traditions are also preserved through art.',
 'A sacred sculpture is an artistic depiction. Its gestures, ornaments and accompanying symbols help viewers recognize the figure and understand its devotional setting.',
 [('Tara in this guide belongs to which religious tradition?', 'Buddhist traditions|Ancient Greek religion|Ancient Egyptian religion|Norse traditions'), ('Which flower is associated with Tara in the museum’s description?', 'Lotus|Sunflower|Marigold|Daffodil')]),
('manjushri', 'stories', 'Manjushri · Opening the valley', 'The sword and the ancient lake', 'Buddhist and Newar traditions', 'Swayambhu and Chobar, Kathmandu Valley', 'swayambhu', 'https://trade.ntb.gov.np/tourist-destination/around-kathmandu/',
 'A Buddhist origin story describes the Kathmandu Valley as a lake. Manjushri opens a passage with his sword at Chobar, allowing the waters to drain and making the valley habitable. This sacred narrative gives a religious meaning to the landscape around Swayambhu. It is one tradition among several accounts of the valley’s beginnings.',
 'The photograph shows Swayambhu, a site connected with the story. The legendary action of Manjushri is distinct from geological explanations of the valley’s ancient lake.',
 [('In the Buddhist valley-origin story, who opens a passage for the lake to drain?', 'Manjushri|Indra|Ganesh|Hanuman'), ('Which place is associated with Manjushri’s opening in this story?', 'Chobar|Janakpur|Lumbini|Gorkha')]),
('sita', 'stories', 'Sita · Janaki of Mithila', 'Janakpur and the Ramayana tradition', 'Hindu and Mithila traditions', 'Janakpur, Madhesh', 'janakpur', 'https://ntb.gov.np/janakpur',
 'Janakpur is closely associated with Sita, also called Janaki, in the Ramayana tradition. Devotees understand it as her birthplace and a setting of her marriage to Ram. Janaki Mandir gives this sacred connection a visible center. The story belongs to a wider Mithila cultural world that extends across today’s Nepal–India border.',
 'Vivah Panchami commemorates the marriage of Sita and Ram. The temple photograph represents the place where the tradition is celebrated, not a surviving scene from the epic.',
 [('Sita is also known by which name associated with Janakpur?', 'Janaki|Taleju|Tara|Saraswati'), ('Which couple’s marriage is commemorated by Vivah Panchami?', 'Sita and Ram|Shiva and Parvati|Vishnu and Laxmi|Indra and Shachi')]),
('gosaikunda', 'stories', 'Gosaikunda · Shiva’s sacred waters', 'A trident, poison and a Himalayan lake', 'Hindu traditions', 'Gosaikunda, Rasuwa', 'myth-gosaikunda', 'https://ntb.gov.np/gosainkunda--rasuwa',
 'In the sacred account of the ocean’s churning, Shiva holds a dangerous poison in his throat to protect the world. Seeking relief, he strikes the mountain with his trident and brings forth cooling water. The story links Gosaikunda with Shiva’s blue throat and with the power of sacred water.',
 'Pilgrims visit Gosaikunda during Janai Purnima. The lake is a real Himalayan landscape; its creation by Shiva is presented here as a religious tradition.',
 [('In the Gosaikunda story, what does Shiva use to bring forth water?', 'His trident|A bow|A flute|A plough'), ('Which observance draws pilgrims to Gosaikunda?', 'Janai Purnima|Bhai Tika|Bisket Jatra|Vivah Panchami')]),
('nag', 'stories', 'Nagas · Guardians of water', 'Serpent deities and the gift of rain', 'Hindu and local traditions', 'Nagpokhari, Taudaha and Nagdaha', 'myth-nag', 'https://ntb.gov.np/nag-panchami',
 'Nagas are serpent deities associated with water and rain. A story retold for Nag Panchami describes a king persuading the Nagas to release rain and then honoring their power. Families place Naga images above doorways and make offerings. Sacred ponds connect the observance with water sources and the living landscape.',
 'Nag Panchami honors serpent deities. The tradition is about sacred relationships with water and protection, rather than a biological description of snakes.',
 [('What kind of beings are the Nagas in this tradition?', 'Serpent deities|Mountain birds|Royal horses|Forest deer'), ('Where do many households place Naga pictures during Nag Panchami?', 'Above their doorways|On chariot wheels|Inside prayer wheels|On kite strings')]),
('indra', 'living', 'Indra Jatra · Deities & processions', 'A city in celebration', 'Hindu and Newar traditions', 'Old Kathmandu', 'myth-indra', 'https://ntb.gov.np/indra-jatra',
 'Indra Jatra brings together several sacred traditions in the streets of Kathmandu. It honors Indra, while the Kumari, Ganesh and Bhairav appear in chariot processions. Sacred images and masked performances connect neighborhoods with the festival. Its Newar name, Yenya, reflects its deep connection with the city and its communities.',
 'The festival is more than a single procession. Different neighborhoods and ritual groups sustain its ceremonies, music and performances.',
 [('Which deity gives Indra Jatra its name?', 'Indra|Vishnu|Brahma|Surya'), ('Which living goddess appears in the Kathmandu festival’s chariot procession?', 'Kumari|Saraswati|Ganga|Sita')]),
('machhindranath', 'living', 'Rato Machhindranath · Rain & compassion', 'Bunga Dyah and the chariot of Patan', 'Newar Buddhist and Hindu traditions', 'Patan and Bungamati, Lalitpur', 'myth-machhindranath', 'https://ntb.gov.np/en/ratharohan-of-rato-machindranath',
 'Rato Machhindranath, also known as Bunga Dyah and Karunamaya, is honored in a major chariot festival in Lalitpur. Devotion to him is associated with rain and the well-being of crops. The festival brings Buddhist and Hindu sacred understandings into a shared civic celebration, sustained by the work of local communities.',
 'The towering chariot is built and pulled as part of the festival. A photograph of the procession shows a living ritual setting, rather than the deity’s legendary biography.',
 [('Rato Machhindranath is especially associated with which blessing?', 'Rain for crops|Snow for skiing|Ocean tides|Desert winds'), ('Which other name is used for Rato Machhindranath?', 'Bunga Dyah|Janaki|Ashok Binayak|Nilkantha')]),
('lakhey', 'living', 'Lakhey · The masked protector', 'Fierce faces in Newar folklore', 'Newar folklore and performance', 'Kathmandu and other Newar communities', 'myth-lakhey', 'wiki:lakhey',
 'Lakhey figures in Newar folklore are recognized through fierce masks and vigorous dancing. Although described as a demonic being, a Lakhey can have a protective role in local tradition. Kathmandu’s Majipa Lakhey is especially associated with Indra Jatra. Stories and performance practices vary between communities, so one version should not stand for every Lakhey tradition.',
 'The photograph shows a masked performance. It is a portrayal maintained by performers and their communities, not a photograph of a supernatural being.',
 [('Which visual feature is especially associated with Lakhey performance?', 'A fierce mask|A sleeping serpent bed|A stone inscription|A royal coin'), ('Kathmandu’s Majipa Lakhey is especially associated with which festival?', 'Indra Jatra|Vivah Panchami|Janai Purnima|Bhai Tika')]),
('sakela', 'living', 'Mundhum & Sakela · Ancestral traditions', 'Oral heritage in Nepal’s eastern hills', 'Kirat traditions', 'Eastern Nepal', 'myth-sakela', 'https://ntb.gov.np/en/mundhum-trail-nepals-hidden-cultural-ridge-trek-in-2025',
 'Mundhum is an oral sacred tradition connected with Kirat communities. It carries accounts of origins, ritual knowledge and relationships with ancestors and the natural world. Sakela Ubhauli and Udhauli are among the seasonal celebrations described along the Mundhum Trail. Traditions differ between communities; they should not be reduced to a single uniform mythology.',
 'The Sakela photograph shows a community celebration. It represents living cultural practice, rather than an image of an ancestral deity.',
 [('Mundhum is especially associated with which communities?', 'Kirat communities|Ancient Roman communities|Viking communities|Ancient Egyptian communities'), ('How is Mundhum described in this guide?', 'An oral sacred tradition|A royal tax register|A modern railway timetable|A collection of ocean navigation charts')]),
]

def expand(root, chapters, questions):
    content = root / 'backend/content'
    photos = {p['id']: p for p in json.loads((content / 'photos.json').read_text(encoding='utf-8'))}
    sources = {s['id']: s for s in json.loads((content / 'mythology-sources.json').read_text(encoding='utf-8'))}
    guides, extra = [], []
    for key, group, name, subtitle, tradition, place, photo_id, source, story, connection, quizzes in ENTRIES:
        photo = photos[photo_id]
        fact = dict(text=story, title=name, url=source, publisher='Nepal Tourism Board', attribution='SochaaNaa! editorial guide', sourceNote='Written for SochaaNaa! from the linked reference. Stories are presented as traditions; versions vary by community.')
        if source.startswith('wiki:'):
            s = sources[source[5:]]
            source = s['url']
            fact.update(url=source, title=s['title'], publisher='Wikipedia', revisionUrl=f'https://en.wikipedia.org/w/index.php?oldid={s["revision"]}', attribution='Adapted from Wikipedia contributors', license='CC BY-SA 4.0', licenseUrl='https://creativecommons.org/licenses/by-sa/4.0/')
        elif 'metmuseum.org' in source:
            fact['publisher'] = 'The Met'
        guide = dict(id=key, group=group, name=name, subtitle=subtitle, tradition=tradition, place=place, image=photo['path'], story=story, connection=connection, fact=fact)
        guides.append(guide)
        for index, (prompt, answers) in enumerate(quizzes, 1):
            choices = answers.split('|')
            answer = choices[0]
            random.Random(f'mythology-{key}-{index}').shuffle(choices)
            extra.append(dict(id=f'np-myth-{key}-{index:02}', category=f'mythology-{group}', topic=key, prompt=prompt, choices=choices, correct=choices.index(answer), explanation=f'{answer}. {connection}', lesson=story + '\n\n' + connection, source=source, image=photo['path'], alt=photo['caption'], credit=f'{photo["author"]} · {photo["license"]} · {photo["source"]}', kind='belief', facts=[fact]))
    for group, name, description in GROUPS:
        chapters.append(dict(id=f'mythology-{group}', parent_id='mythology', name=name, description=description, group='mythology', era='Living traditions', image=next(g['image'] for g in guides if g['group'] == group), questionCount=sum(q['category'] == f'mythology-{group}' for q in extra)))
    write = lambda path, data: path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    write(content / 'mythology-guides.json', guides)
    write(root / 'mobile/assets/mythology-guides.json', guides)
    write(content / 'mythology-questions.json', extra)
    credits_path = content / 'WIKIPEDIA_CREDITS.md'
    credits = credits_path.read_text(encoding='utf-8').split('\n## Mythology guides')[0]
    credits += '\n## Mythology guides\n\nThe Ganesh, Bhairav and Lakhey guides and their quiz notes are adapted from Wikipedia contributors under CC BY-SA 4.0. Other mythology guides use separately linked Nepal Tourism Board or museum references and do not claim this license. Image licenses are separate.\n\n'
    for key in ['ganesh', 'bhairav', 'lakhey']:
        s = sources[key]
        credits += f'- **{key}**: [{s["title"]}]({s["url"]}) · [Pinned revision](https://en.wikipedia.org/w/index.php?oldid={s["revision"]}) · [Contributors]({s["url"]}?action=history)\n'
    credits_path.write_text(credits, encoding='utf-8')
    return questions + extra

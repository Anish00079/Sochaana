"""Stable chapter IDs and photo context for the expanded history library."""
import json
import runpy

def expand(root, chapters, published, starter):
    runpy.run_path(str(root/'backend/scripts/expand-dynasties.py'))
    extra = json.loads((root/'backend/content/dynasty-questions.json').read_text(encoding='utf-8'))
    photos = {p['id']: p for p in json.loads((root/'backend/content/photos.json').read_text(encoding='utf-8'))}
    new = [
        ('gopala', 'Gopala dynasty', 'Cowherd origins and traditional chronicles', 'Traditional early history', 'swayambhu'),
        ('mahispala', 'Mahispala dynasty', 'Buffalo herders in the traditional king lists', 'Traditional early history', 'pashupati'),
        ('kirat', 'Kirat dynasty', 'Yalamber, early traditions and living communities', 'Traditional early history', 'swayambhu'),
        ('thakuri', 'Thakuri & early medieval Nepal', 'Transitional rulers, Bhrikuti and Nepal Sambat', 'Early medieval period', 'changu'),
        ('karnata', 'Karnata dynasty', 'Nanyadeva, Simraungadh and the southern plains', '11th–14th centuries', 'simraungadh'),
        ('khas-malla', 'Khas Malla kingdom', 'Sinja, the western kingdom and Nepali language', '12th–14th centuries', 'sinja'),
        ('malla-kathmandu', 'Malla · Kathmandu', 'Pratap Malla, Jaya Prakash and Kantipur', 'Valley kingdoms · to 1768', 'kathmandu'),
        ('malla-patan', 'Malla · Patan', 'Siddhi Narasimha, Krishna Mandir and Lalitpur', 'Valley kingdoms · to 1768', 'patan'),
        ('malla-bhaktapur', 'Malla · Bhaktapur', 'Bhupatindra, Ranjit Malla and Nyatapola', 'Valley kingdoms · to 1769', 'bhaktapur'),
        ('shah-monarchy', 'Shah dynasty · royal Nepal', 'Tribhuvan, Mahendra, Birendra and the royal palaces', '1768–2008 · changing monarchy', 'narayanhiti'),
    ]
    photo_by_chapter = {}
    for key, name, description, era, photo in new:
        cid = 'dynasty-'+key
        chapters.append(dict(id=cid, name=name, description=description, era=era, parent_id='history', group='dynasties'))
        photo_by_chapter[cid] = photo
    changes = {
        'history-02': ('Licchavi dynasty', 'Inscriptions, Manadeva and Changu Narayan', 'Early historic Nepal', 'changu'),
        'history-03': ('Malla dynasty · origins & kingdoms', 'Jayasthiti, Yaksha Malla and medieval neighbours', 'Medieval Nepal', 'patan'),
        'history-04': ('Shah dynasty · unification', 'Gorkha, Prithvi Narayan Shah and Nuwakot', '18th century', 'gorkha'),
        'history-05': ('Shah dynasty · expansion & wars', 'Regents, commanders and border treaties', 'Late 18th–19th centuries', 'nuwakot'),
        'history-06': ('Shah court · Bhimsen Thapa', 'Court politics and the rise of Rana power', 'Early–mid 19th century', 'kathmandu'),
        'history-07': ('Rana dynasty', 'Hereditary prime ministers, reform and grand palaces', '1846–1951', 'singha'),
    }
    for c in chapters:
        c.setdefault('group', 'topics')
        if c['id'] in changes:
            c['name'], c['description'], c['era'], photo_by_chapter[c['id']] = changes[c['id']]
            c['group'] = 'dynasties'
    photo_by_chapter.update({f'history-{i:02}': p for i, p in {
        1:'lumbini', 8:'kathmandu', 9:'narayanhiti', 10:'kathmandu', 11:'kathmandu',
        12:'kathmandu', 13:'kathmandu', 14:'kathmandu', 15:'boudha', 16:'singha',
        17:'patan', 18:'everest', 19:'narayanhiti', 20:'nuwakot', 21:'kathmandu', 22:'patan',
    }.items()})
    ordered = ['history-01', 'dynasty-gopala', 'dynasty-mahispala', 'dynasty-kirat', 'history-02',
        'dynasty-thakuri', 'dynasty-karnata', 'dynasty-khas-malla', 'history-03',
        'dynasty-malla-kathmandu', 'dynasty-malla-patan', 'dynasty-malla-bhaktapur',
        'history-04', 'history-05', 'history-06', 'history-07', 'dynasty-shah-monarchy']
    ordered += [f'history-{i:02}' for i in range(8,23)]
    chapters.sort(key=lambda c: ordered.index(c['id']))
    reassigned = {}
    for cid, numbers in {
        'dynasty-gopala': [1], 'dynasty-mahispala': [2], 'dynasty-kirat': [3,4,22],
        'dynasty-thakuri': [29,31,32,33,38,39,40,41],
        'dynasty-karnata': list(range(42,47)), 'dynasty-khas-malla': list(range(54,59)),
        'dynasty-malla-kathmandu': [64,65,66,67,72,74],
        'dynasty-malla-patan': [68,69], 'dynasty-malla-bhaktapur': [70,71,73],
        'history-04': [77,78,79], 'history-05': [75], 'history-03': list(range(47,54)),
    }.items():
        reassigned.update({n: cid for n in numbers})
    for q in published:
        q['category'] = reassigned.get(q['sourceQuestion'], q['category'])
    all_questions = starter + published + extra
    starter_photos = {'geo-sagarmatha':'everest', 'history-lumbini':'lumbini', 'arts-kathmandu':'patan'}
    special_photos = {16:'swayambhu', 17:'swayambhu', 18:'swayambhu', 23:'swayambhu',
        65:'rani-pokhari', 66:'rani-pokhari', 67:'rani-pokhari', 71:'bhaktapur',
        84:'nuwakot', 164:'rani-mahal', 455:'kathmandu', 456:'bhaktapur',
        457:'bhaktapur', 458:'patan', 459:'changu', 460:'boudha', 461:'pashupati'}
    for q in all_questions:
        key = special_photos.get(q.get('sourceQuestion'), starter_photos.get(q['id'], photo_by_chapter.get(q['category'], 'pashupati')))
        # Site-specific additions show the corresponding place where a bundled photo exists.
        text = (q['prompt']+' '+q['explanation']).lower()
        if q['id'].startswith('np-extra-'):
            for term, site in [('rani mahal','rani-mahal'), ('rani pokhari','rani-pokhari'), ('nuwakot','nuwakot'), ('narayanhiti','narayanhiti')]:
                if term in text: key = site; break
        p = photos[key]
        q.update(image=p['path'], alt=p['caption']+'. Site photograph for context; not a portrait of the ruler.',
                 credit=f'{p["author"]} · {p["license"]} · {p["source"]}')
        if q['id'] == 'geo-sagarmatha':
            q['explanation'] = 'Sagarmatha National Park includes Mount Everest, the world’s highest mountain.'
    for index, c in enumerate(chapters):
        c['order'] = index
        c['image'] = photos[photo_by_chapter[c['id']]]['path']
        c['questionCount'] = sum(q['category'] == c['id'] for q in all_questions)
        assert c['questionCount'] > 0, c['id']
    return all_questions

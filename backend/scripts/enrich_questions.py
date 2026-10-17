"""Attach reviewed facts and relevant picture variety, without network access."""
import json
import re
from collections import Counter

FALLBACK = {
 'trail-early':'gopala', 'trail-kingdoms':'malla', 'trail-royal':'prithvi', 'trail-republic':'constitution',
 'history-01':'buddha', 'dynasty-gopala':'gopala', 'dynasty-mahispala':'mahispala',
 'dynasty-kirat':'kirat', 'history-02':'licchavi', 'dynasty-thakuri':'thakuri',
 'dynasty-karnata':'karnata', 'dynasty-khas-malla':'khas', 'history-03':'malla',
 'dynasty-malla-kathmandu':'kathmandu', 'dynasty-malla-patan':'patan',
 'dynasty-malla-bhaktapur':'bhaktapur', 'history-04':'prithvi', 'history-05':'anglo-war',
 'history-06':'bhimsen', 'history-07':'rana', 'dynasty-shah-monarchy':'shah',
 'history-08':'democracy', 'history-09':'panchayat', 'history-10':'movement',
 'history-11':'civil-war', 'history-12':'constitution', 'history-13':'parliament',
 'history-14':'symbols', 'history-15':'saarc', 'history-16':'university',
 'history-17':'literature', 'history-18':'everest', 'history-19':'shah',
 'history-20':'nepal', 'history-21':'nepal', 'history-22':'kathmandu',
 'history-23':'parliament', 'history-25':'congress', 'history-27':'gurkhas',
 'history-29':'law', 'history-30':'hydropower', 'history-31':'provinces',
 'history-34':'earthquake', 'history-35':'supreme', 'history-36':'lumbini',
 'history-40':'nepal', 'history-41':'nepal', 'history-42':'historians',
 'history-43':'constitution', 'history-45':'bikram',
 'geography':'everest', 'history':'buddha', 'arts':'patan',
}
# Geographic context can alternate with a subject's portrait; never another ruler's portrait.
CONTEXT = {
 'nepal':'kathmandu gorkha', 'gopala':'swayambhu pashupati', 'mahispala':'pashupati swayambhu',
 'kirat':'swayambhu', 'licchavi':'changu wiki-changu', 'thakuri':'changu wiki-changu',
 'amshuvarma':'changu', 'bhrikuti':'boudha', 'karnata':'simraungadh', 'khas':'sinja',
 'malla':'patan bhaktapur kathmandu', 'pratap-malla':'rani-pokhari kathmandu',
 'bhupatindra':'bhaktapur wiki-bhaktapur', 'jaya-prakash':'kathmandu',
 'siddhi-narasimha':'patan', 'ranjit-malla':'bhaktapur',
 'shah':'gorkha narayanhiti', 'prithvi':'gorkha nuwakot', 'dravya':'gorkha',
 'ram-shah':'gorkha', 'pratap-singh':'kathmandu', 'rana-bahadur':'kathmandu narayanhiti',
 'bahadur-shah':'nuwakot gorkha', 'gorkha':'gorkha', 'nuwakot':'nuwakot',
 'bhimsen':'kathmandu', 'anglo-war':'nuwakot gorkha',
 'rana':'singha rani-mahal', 'jung':'singha', 'chandra':'singha', 'bir':'singha',
 'dev':'singha', 'juddha':'singha', 'padma':'singha', 'mohan':'singha',
 'tribhuvan':'narayanhiti', 'mahendra':'narayanhiti', 'birendra':'narayanhiti',
 'gyanendra':'narayanhiti', 'narayanhiti':'narayanhiti', 'singha':'singha',
 'democracy':'kathmandu', 'panchayat':'narayanhiti kathmandu', 'movement':'kathmandu',
 'civil-war':'singha kathmandu', 'constitution':'singha', 'parliament':'singha',
 'provinces':'sinja janakpur everest', 'mp-koirala':'singha', 'bp-koirala':'singha',
 'gp-koirala':'singha wiki-singha', 'sushil':'singha wiki-constitution',
 'deuba':'singha wiki-singha', 'oli':'singha wiki-parliament',
 'prachanda':'singha wiki-parliament', 'karki':'wiki-supreme', 'balen':'kathmandu',
 'bhattarai':'singha', 'adhikari':'singha', 'surya':'singha', 'tulsi':'singha',
 'chand':'singha', 'regmi':'wiki-supreme', 'paudel':'singha', 'yadav':'wiki-constitution singha',
 'bhandari':'wiki-constitution', 'congress':'singha wiki-democracy', 'uml':'singha',
 'rsp':'singha', 'gurkhas':'gorkha', 'kulbir':'wiki-gurkhas gorkha',
 'army':'wiki-gurkhas gorkha', 'india':'janakpur lumbini', 'china':'boudha',
 'saarc':'kathmandu wiki-singha', 'law':'singha wiki-supreme', 'yogmaya':'pashupati',
 'kamaiya':'singha wiki-constitution', 'supreme':'singha', 'census':'kathmandu janakpur sinja',
 'bank':'singha wiki-singha', 'hydropower':'wiki-hydropower',
 'aviation':'wiki-aviation wiki-gautam-airport', 'tourism':'everest lumbini',
 'literature':'patan kathmandu', 'bhanubhakta':'patan', 'devkota':'patan kathmandu',
 'parijat':'kathmandu', 'sama':'kathmandu', 'cinema':'kathmandu wiki-kathmandu',
 'everest':'everest', 'tenzing':'everest', 'hillary':'everest', 'pasang':'everest',
 'nims':'everest', 'annapurna':'wiki-annapurna', 'earthquake':'kathmandu bhaktapur',
 'covid':'kathmandu singha', 'lumbini':'lumbini', 'buddha':'lumbini wiki-lumbini',
 'janakpur':'janakpur', 'swayambhu':'swayambhu', 'boudha':'boudha',
 'pashupati':'pashupati', 'changu':'changu', 'kathmandu':'kathmandu',
 'patan':'patan', 'bhaktapur':'bhaktapur', 'araniko':'patan', 'calendar':'kathmandu',
 'bikram':'wiki-calendar kathmandu', 'festivals':'rani-pokhari', 'symbols':'singha kathmandu',
 'university':'singha kathmandu', 'newspaper':'kathmandu', 'historians':'kathmandu',
}

def normalize(text):
    return re.sub(r'[^\w]+', ' ', text.casefold()).strip()

def enrich(root, chapters, questions):
    content = root / 'backend/content'
    read = lambda name: json.loads((content/name).read_text(encoding='utf-8'))
    sources = {s['id']:s for s in read('wikipedia-sources.json')}
    notes = {n['id']:n for n in read('topic-notes.json')}
    topics = read('topic-catalog.json')
    aliases = {
        'rana': ['rana rule', 'ranodip singh'],
        'chandra': ['abolition of sati', 'abolition of slavery', 'slavery was abolished'],
        'provinces': ['provinces'], 'narayanhiti': ['dipendra'],
        'democracy': ['nepal praja parishad', 'tanka prasad acharya'],
        'shah': ['abolished the monarchy'], 'bp-koirala': ['first general election'],
    }
    for t in topics:
        t['keywords'] += aliases.get(t['id'], [])
    photos = {p['id']:p for p in read('photos.json')}
    pools = read('topic-photo-pools.json')
    for addition in read('adventure-photos.json'):
        pools.setdefault(addition['topic'], []).append(addition['photo']['id'])
    for tid in notes:
        pools[tid] = list(dict.fromkeys(pools.get(tid, []) + CONTEXT.get(tid, '').split()))
        pools[tid] = [pid for pid in pools[tid] if pid in photos] or ['kathmandu', 'patan']
    used = Counter()
    generic = set('nepal india china literature kathmandu patan bhaktapur buddha everest provinces constitution parliament shah rana university'.split())
    for q in questions:
        prompt = ' '+normalize(q['prompt'])+' '
        answer = ' '+normalize(q['choices'][q['correct']])+' '
        scores = []
        for t in topics:
            score = 0
            for kw in t['keywords']:
                term = ' '+normalize(kw)+' '
                specificity = min(len(term), 35) + (0 if t['id'] in generic else 12)
                if term in prompt: score = max(score, specificity)
                # A generic answer such as "districts" must not displace the
                # named subject of a question about Narayanhiti Palace.
                if term in answer: score = max(score, specificity + (5 if t['id'] in generic else 35))
            if score: scores.append((score, t['id']))
        topic = q.get('curatedTopic') or (max(scores)[1] if scores else FALLBACK.get(q['category'], 'nepal'))
        # Keep a photograph of the explicitly named site for place-identification questions.
        image_topic = topic
        site_terms = {'rani mahal':'rani-mahal', 'rani pokhari':'rani-pokhari'}
        site_photo = next((pid for term,pid in site_terms.items() if ' '+term+' ' in prompt+answer), None)
        pool = pools[image_topic]
        p = photos[site_photo or pool[used[image_topic] % len(pool)]]
        used[image_topic] += 1
        note = notes[topic]
        source = sources[note['sourceId']]
        q.update(topic=topic, image=p['path'], alt=p['caption'],
                 credit=f'{p["author"]} · {p["license"]} · {p["source"]}',
                 facts=[dict(text=note['text'], title=source['title'],
                     url=source['url'], revisionUrl=f'https://en.wikipedia.org/w/index.php?oldid={source["revision"]}',
                     attribution='Adapted from Wikipedia contributors', license='CC BY-SA 4.0',
                     licenseUrl='https://creativecommons.org/licenses/by-sa/4.0/')])
        if 'curatedFacts' in q:
            q['facts'] = q.pop('curatedFacts')
    for c in chapters:
        c['questionCount'] = sum(q['category']==c['id'] for q in questions)
        c['image'] = photos[pools[c.get('pictureTopic') or FALLBACK.get(c['id'], 'nepal')][0]]['path']
    credits = ['# Wikipedia fact credits', '',
       'The short fact notes in topic-notes.json are adapted from Wikipedia contributors and licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). They have been shortened and rewritten for this quiz. This license applies to these adapted notes, independently of app code, PDF questions and separately licensed images. Article revisions were retrieved on 20 September 2026. Article history links identify contributors.', '']
    for n in notes.values():
        s = sources[n['sourceId']]
        credits += [f'- **{n["id"]}**: [{s["title"]}]({s["url"]}) · [Pinned revision](https://en.wikipedia.org/w/index.php?oldid={s["revision"]}) · [Contributors]({s["url"]}?action=history)']
    (content/'WIKIPEDIA_CREDITS.md').write_text('\n'.join(credits)+'\n', encoding='utf-8')
    print(f'Facts added to {len(questions)} questions; {len(set(q["image"] for q in questions))} pictures used.')

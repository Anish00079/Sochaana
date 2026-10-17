"""Assemble reviewed, pinned Commons images. Download with fetch-photos.py."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
C = ROOT / 'backend/content'
read = lambda name: json.loads((C / name).read_text(encoding='utf-8'))
photos = [p for p in read('photos.json') if not p['id'].startswith('wiki-')]
sources = read('wikipedia-sources.json')
# Ambiguous identification, duplicate generic maps, unsuitable collage, or irrelevant charts.
exclude = {'nepal', 'mahispala', 'thakuri', 'panchayat', 'licchavi', 'shah',
           'rana-bahadur', 'civil-war', 'census', 'literature', 'anglo-war'}
captions = {
    'gopala': 'A folio from the Gopal Raj Vamshavali chronicle',
    'kirat': 'Historical photograph of a Kirati woman in Sikkim',
    'amshuvarma': 'Statue of Amshuvarma',
    'bhrikuti': 'Artistic depiction of Bhrikuti',
    'karnata': 'Shatkona seal from Simraungadh',
    'khas': 'Ripumalla depicted in a White Tara painting',
    'malla': 'Kathmandu Valley map by Charles Crawford, 1802–03',
    'pratap-malla': 'Historical painting of Pratap Malla at prayer',
    'bhupatindra': 'Historical painting of Bhupatindra Malla',
    'jaya-prakash': 'Historical portrait of Jaya Prakash Malla',
    'siddhi-narasimha': 'Historical portrait of Siddhi Narasimha Malla',
    'ranjit-malla': 'Ranajit Malla in a painting dated 1722',
    'prithvi': 'Painted portrait of Prithvi Narayan Shah',
    'ram-shah': 'Painted portrait of Ram Shah',
    'pratap-singh': 'Painted portrait of Pratap Singh Shah',
    'bhimsen': 'Painted portrait of Bhimsen Thapa',
    'balbhadra': 'Portrait depicting Balbhadra Kunwar',
    'amar-singh': 'Portrait depicting Amar Singh Thapa',
    'bhakti-thapa': 'Portrait depicting Bhakti Thapa',
    'jung': 'Historical portrait of Jung Bahadur Rana',
    'democracy': 'Tribhuvan and Nepali Congress leaders, 1951',
    'movement': 'Durga Thapa during the 1990 democracy movement',
    'constitution': 'The Constitution of Nepal',
    'parliament': 'Emblem of the House of Representatives',
    'tulsi': 'Tulsi Giri, photographed during his US visit in 1963',
    'sama': 'Statue of Balkrishna Sama',
    'pasang': 'Statue of Pasang Lhamu Sherpa',
    'bhanubhakta': 'Portrait depicting Bhanubhakta Acharya',
    'rsp': 'Flag of the Rastriya Swatantra Party',
    'gurkhas': 'Nepalese soldiers photographed by Gustave Le Bon, 1885',
    'china': 'Locator map showing Nepal and China',
    'yogmaya': 'Artist’s impression of Yogmaya Neupane',
    'hydropower': 'Kulekhani dam and reservoir',
    'aviation': 'Nepal Airlines aircraft landing in Beijing',
    'tourism': 'Namche Bazaar in the Khumbu region',
    'earthquake': 'Heritage square after the 2015 Nepal earthquake',
    'buddha': 'Buddha statue in the Sarnath Museum, India',
    'patan': 'Patan Durbar Square painted by Henry Ambrose Oldfield, 1855',
    'araniko': 'Statue of Araniko at Miaoying Temple, Beijing',
    'calendar': 'Ajima costumes in a Nepal Sambat New Year parade',
    'festivals': 'Sweta Bhairava mask at Kathmandu Durbar Square',
    'newspaper': 'The first issue of Gorkhapatra',
}
site_topics = set('gorkha nuwakot narayanhiti singha supreme hydropower aviation gautam-airport pokhara-airport tourism everest annapurna kanchenjunga machhapuchhre earthquake lumbini janakpur swayambhu boudha pashupati changu kathmandu bhaktapur calendar festivals'.split())
pools = {}
def key(p): return p['source'].replace('_', ' ').lower()
known = {key(p): p['id'] for p in photos}
for source in sources:
    topic = source['id']
    p = source.get('photo')
    if topic in exclude or not p: continue
    if not p['original'].split('?')[0].lower().endswith(('.jpg', '.jpeg', '.png', '.webp')): continue
    if key(p) in known:
        pools[topic] = [known[key(p)]]
        continue
    p['caption'] = captions.get(topic, source['title'])
    p['fit'] = 'cover' if topic in site_topics else 'contain'
    photos.append(p)
    known[key(p)] = p['id']
    pools[topic] = [p['id']]
for filename, data in [('photos.json', photos), ('topic-photo-pools.json', pools)]:
    (C / filename).write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
print(f'{len(photos)} licensed images selected')

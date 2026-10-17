"""Optional editorial research: cache free Commons photographs for mythology."""
import html
import json
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / 'tmp/mythology-research'
CACHE.mkdir(parents=True, exist_ok=True)
TOPICS = {
    'vishnu': 'Budhanilkantha Temple',
    'bhairav': 'Kaal Bhairav, Kathmandu',
    'ganesh': 'Ashok Binayak Temple',
    'kumari': 'Kumari (goddess)',
    'taleju': 'Taleju Temple, Kathmandu',
    'manjushri': 'Manjushri',
    'machhindranath': 'Rato Machindranath Jatra',
    'tara': 'Green Tara',
    'gosaikunda': 'Gosaikunda',
    'indra': 'Indra Jatra',
    'lakhey': 'Lakhey',
    'nag': 'Nag Panchami',
    'sakela': 'Sakela',
    'durga': 'Dashain',
    'laxmi': 'Tihar (festival)',
    'saraswati': 'Saraswati',
}

def query(host, **params):
    url = f'https://{host}/w/api.php?' + urllib.parse.urlencode(dict(action='query', format='json', formatversion=2, **params))
    request = urllib.request.Request(url, headers={'User-Agent': 'NepalQuest/0.7 (educational app; attributed offline photographs)'})
    with urllib.request.urlopen(request, timeout=35) as response:
        return json.load(response)

def clean(value):
    return html.unescape(re.sub('<[^>]+>', '', value)).strip()

if __name__ == '__main__':
    for key, title in TOPICS.items():
        path = CACHE / f'{key}.json'
        if path.exists():
            continue
        time.sleep(4)
        try:
            p = query('en.wikipedia.org', titles=title, redirects=1, prop='extracts|pageimages|revisions|info', exintro=1, explaintext=1, exchars=4500, piprop='name', pilicense='free', rvprop='ids', inprop='url')['query']['pages'][0]
            row = dict(id=key, title=p['title'], url=p['fullurl'], revision=p['revisions'][0]['revid'], extract=p.get('extract', ''), retrieved='2026-09-20')
            if p.get('pageimage'):
                info = query('commons.wikimedia.org', titles='File:' + p['pageimage'], prop='imageinfo', iiprop='url|extmetadata|size', iiurlwidth=960)['query']['pages'][0].get('imageinfo', [{}])[0]
                meta = info.get('extmetadata', {})
                val = lambda k: clean(meta.get(k, {}).get('value', ''))
                license_name = val('LicenseShortName')
                if license_name.startswith(('CC BY', 'CC0', 'Public domain')):
                    row['photo'] = dict(id='myth-' + key, title='File:' + p['pageimage'], url=info.get('thumburl', info['url']), original=info['url'], source=info['descriptionurl'], author=val('Artist'), license=license_name, licenseUrl=val('LicenseUrl') or info['descriptionurl'] + '#Licensing', description=val('ImageDescription'), path=f'/media/photos/myth-{key}.jpg', fit='contain', changes='Resized and JPEG-compressed; displayed without cropping.')
            path.write_text(json.dumps(row, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
            print(key, row.get('photo', {}).get('title', 'NO FREE PHOTO'), flush=True)
        except Exception as error:
            print(key, str(error), flush=True)

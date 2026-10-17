"""Optional editorial step: select and bundle reviewed, licensed mythology images."""
import importlib
import io
import json
import shutil
import time
import urllib.request
from PIL import Image, ImageOps, ImageDraw

research = importlib.import_module('research-mythology')
ROOT, CACHE = research.ROOT, research.CACHE
CAPTIONS = {
    'vishnu': 'Reclining Vishnu sculpture at Budhanilkantha, Kathmandu',
    'bhairav': 'Kaal Bhairav sculpture in Kathmandu Durbar Square',
    'ganesh': 'Ashok Binayak shrine dedicated to Ganesh, Kathmandu',
    'kumari': 'Trishna Shakya photographed as Kumari; a record of this living tradition',
    'durga': 'Nepalese sculpture of Durga defeating the buffalo demon; The Metropolitan Museum of Art',
    'laxmi': 'Laxmi Puja during Tihar in Kathmandu; a festival photograph',
    'tara': 'Tara, the Buddhist Savior: a Nepalese sculpture from the Kathmandu Valley; The Metropolitan Museum of Art',
    'gosaikunda': 'Gosaikunda Lake in winter, Rasuwa; landscape associated with Shiva’s sacred story',
    'nag': 'Naga shrine at Indradaha, Dahachwok, Kathmandu; serpent imagery',
    'indra': 'Swet Bhairav mask in Kathmandu Durbar Square, associated with Indra Jatra; this depicts Bhairav, not Indra',
    'machhindranath': 'Rato Machhindranath (Bunga Dyah) festival chariot in Patan',
    'lakhey': 'A Lakhey dancer wearing a ceremonial mask; a portrayal from Newar folklore',
    'sakela': 'Sakela celebration at Nakhipot in the Kathmandu Valley',
}
OVERRIDES = {
    'tara': 'File:MET DT5221.jpg',
    'sakela': 'File:Sakela at Nakhipot, Kathmandu Nepal.jpg',
    'laxmi': 'File:Laxmi Puja.jpg',
}

def write(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

if __name__ == '__main__':
    metadata_path = CACHE / 'selected-overrides.json'
    if metadata_path.exists():
        pages = json.loads(metadata_path.read_text(encoding='utf-8'))
    else:
        pages = research.query('commons.wikimedia.org', titles='|'.join(OVERRIDES.values()), prop='imageinfo', iiprop='url|extmetadata|size', iiurlwidth=960)['query']['pages']
        write(metadata_path, pages)
    selected, sources = [], []
    for key, caption in CAPTIONS.items():
        cache = CACHE / f'{key}.json'
        row = json.loads(cache.read_text(encoding='utf-8')) if cache.exists() else {}
        if row:
            sources.append({k: v for k, v in row.items() if k != 'photo'})
        if key in OVERRIDES:
            page = next(p for p in pages if p['title'] == OVERRIDES[key])
            info = page['imageinfo'][0]
            val = lambda k: research.clean(info.get('extmetadata', {}).get(k, {}).get('value', ''))
            photo = dict(id=f'myth-{key}', title=page['title'], url=info.get('thumburl', info['url']), original=info['url'], source=info['descriptionurl'], author=val('Artist') or 'Unidentified artist; The Metropolitan Museum of Art', license=val('LicenseShortName'), licenseUrl=val('LicenseUrl') or info['descriptionurl'] + '#Licensing', path=f'/media/photos/myth-{key}.jpg', changes='Resized and JPEG-compressed; displayed without cropping.')
        else:
            photo = row['photo']
        if key == 'durga' and not photo['author']:
            photo['author'] = 'Unidentified Nepalese artist; image courtesy of The Metropolitan Museum of Art'
        assert photo['license'].startswith(('CC BY', 'CC0', 'Public domain')), photo
        photo.update(caption=caption, fit='contain')
        selected.append(photo)
        destination = ROOT / 'backend/media/photos' / f'{photo["id"]}.jpg'
        if not destination.exists():
            for url in [photo['url'], photo['original']]:
                try:
                    req = urllib.request.Request(url, headers={'User-Agent': research.__dict__.get('UA', 'NepalQuest/0.7 educational app')})
                    with urllib.request.urlopen(req, timeout=45) as response:
                        image = ImageOps.exif_transpose(Image.open(io.BytesIO(response.read()))).convert('RGB')
                    image.thumbnail((1100, 1000))
                    image.save(destination, quality=85, optimize=True)
                    break
                except Exception:
                    if url == photo['original']:
                        raise
                    time.sleep(2)
            time.sleep(2)
        shutil.copy2(destination, ROOT / 'mobile/assets/photos' / destination.name)
        print(key, photo['license'], destination.stat().st_size, flush=True)
    content = ROOT / 'backend/content'
    photos = json.loads((content / 'photos.json').read_text(encoding='utf-8'))
    by_id = {p['id']: p for p in photos}
    by_id.update({p['id']: p for p in selected})
    write(content / 'photos.json', list(by_id.values()))
    write(ROOT / 'mobile/assets/photos.json', list(by_id.values()))
    write(content / 'mythology-photos.json', selected)
    write(content / 'mythology-sources.json', sources)
    sheet = Image.new('RGB', (1000, 260 * 4), '#fffaf1')
    draw = ImageDraw.Draw(sheet)
    for index, photo in enumerate(selected):
        im = Image.open(ROOT / 'backend/media/photos' / f'{photo["id"]}.jpg')
        im.thumbnail((240, 225))
        x, y = (index % 4) * 250, (index // 4) * 260
        sheet.paste(im, (x + (250 - im.width) // 2, y))
        draw.text((x + 8, y + 230), photo['id'], fill='black')
    sheet.save(ROOT / 'tmp/mythology-contact-sheet.jpg')

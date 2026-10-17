"""Download the pinned, licensed photographs. Requires Pillow; regular builds use bundled files."""
import io
import json
import shutil
import time
import urllib.request
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
photos = json.loads((ROOT/'backend/content/photos.json').read_text(encoding='utf-8'))
target = ROOT/'backend/media/photos'
mobile = ROOT/'mobile/assets/photos'
target.mkdir(parents=True, exist_ok=True)
mobile.mkdir(parents=True, exist_ok=True)
for photo in photos:
    path = target/f'{photo["id"]}.jpg'
    if not path.exists():
        for attempt in range(4):
            try:
                request = urllib.request.Request(photo['url'] if attempt < 2 else photo['original'], headers={'User-Agent': 'NepalQuest/0.3 educational quiz photo bundling'})
                with urllib.request.urlopen(request, timeout=60) as response:
                    im = ImageOps.exif_transpose(Image.open(io.BytesIO(response.read()))).convert('RGB')
                high_resolution = photo['id'].startswith('focus-')
                im.thumbnail((1800, 1400) if high_resolution else (1100, 900))
                im.save(path, quality=90 if high_resolution else 84, optimize=True)
                break
            except Exception:
                if attempt == 3: raise
                time.sleep(5*(attempt+1))
        time.sleep(2)
    shutil.copy2(path, mobile/path.name)
    print(photo['id'], path.stat().st_size, flush=True)
(ROOT/'mobile/assets/photos.json').write_text(json.dumps(photos, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
credits = ['# Picture credits', '', 'Photographs, historical artwork, manuscripts and maps are bundled for offline use. Each retains the license listed below. Images were resized and JPEG-compressed; site photographs may be cropped by the app layout. Captions identify depictions and geographic context. Portraits, maps and documents are displayed without cropping.', '']
for p in photos:
    credits += [f'## {p["caption"]}', '', f'- File: `{p["id"]}.jpg`', f'- Photographer / author: {p["author"]}', f'- Original: [{p["title"]}]({p["source"]})', f'- License: [{p["license"]}]({p["licenseUrl"]})', '']
(ROOT/'backend/content/PHOTO_CREDITS.md').write_text('\n'.join(credits), encoding='utf-8')

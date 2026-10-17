"""Verify shipped offline data and image bytes against the maintained sources."""
import hashlib
import io
from PIL import Image
import json
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'backend/content'
MANIFESTS = ['learning-library.json', 'questions.json', 'chapters.json', 'photos.json', 'history-atlas.json', 'mythology-guides.json', 'journeys.json', 'nepali-translations.json']
MANIFESTS += ['world-history.json', 'world-history-photos.json', 'world-knowledge.json', 'world-knowledge-photos.json', 'world-reflections.json']

def verify_json(read, label):
    for filename in MANIFESTS:
        expected = json.loads((CONTENT / filename).read_text(encoding='utf-8'))
        actual = json.loads(read(filename))
        assert actual == expected, f'{label}: {filename} is stale'
    photos = json.loads((CONTENT / 'photos.json').read_text(encoding='utf-8'))
    for filename in ['world-history-photos.json', 'world-knowledge-photos.json']:
        photos += json.loads((CONTENT / filename).read_text(encoding='utf-8'))
    for photo in photos:
        filename = photo['path'].split('/')[-1]
        assert read('photos/' + filename) == (ROOT / 'backend/media/photos' / filename).read_bytes(), f'{label}: image mismatch {filename}'
    for filename in ['fonts/NotoSans.ttf', 'fonts/NotoSans-OFL.txt', 'fonts/NotoSansThai.ttf', 'fonts/Thai-OFL.txt', 'fonts/NotoSansDevanagari.ttf', 'fonts/OFL.txt', 'logo.svg', 'logo.png', 'wordmark.png', 'google-mark.svg']:
        assert read(filename) == (ROOT / 'mobile/assets' / filename).read_bytes(), f'{label}: missing or stale bundled font/logo'
    print(f'{label}: Latin/Nepali/Thai fonts, licenses and app logo verified.')
    print(f'{label}: all offline manifests and {len(photos)} licensed images match maintained sources.')

if __name__ == '__main__':
    web = ROOT / 'mobile/build/web/assets/assets'
    verify_json(lambda name: (web / name).read_bytes(), 'Web')
    for filename in ['favicon.png', 'icons/Icon-192.png', 'icons/Icon-512.png', 'icons/Icon-maskable-192.png', 'icons/Icon-maskable-512.png', 'icons/apple-touch-icon.png']:
        assert (ROOT / 'mobile/build/web' / filename).read_bytes() == (ROOT / 'mobile/web' / filename).read_bytes(), f'Web: stale icon {filename}'
    print('Web: favicon, installed-app icons and Apple touch icon verified.')
    apk = ROOT / 'dist/sochaanaa.apk'
    with zipfile.ZipFile(apk) as archive:
        verify_json(lambda name: archive.read('assets/flutter_assets/assets/' + name), 'APK')
        # Release resource shrinking renames files, so compare decoded pixels.
        packaged_icons = set()
        for name in archive.namelist():
            if name.startswith('res/') and name.endswith('.png'):
                image = Image.open(io.BytesIO(archive.read(name))).convert('RGBA')
                packaged_icons.add((image.size, hashlib.sha256(image.tobytes()).digest()))
        res = ROOT / 'mobile/android/app/src/main/res'
        for density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']:
            for icon in ['sochaanaa_launcher', 'sochaanaa_launcher_round']:
                expected = Image.open(res / f'mipmap-{density}/{icon}.png').convert('RGBA')
                signature = (expected.size, hashlib.sha256(expected.tobytes()).digest())
                assert signature in packaged_icons, f'APK: missing launcher pixels for {density} {icon}'
        print('APK: standard/round launcher pixels verified at all five densities.')

    digest = hashlib.sha256(apk.read_bytes()).hexdigest()
    recorded = (ROOT / 'dist/sochaanaa.apk.sha256').read_text().split()[0]
    assert recorded == digest, 'APK checksum file does not match'
    print(f'APK: {apk.stat().st_size / 1048576:.1f} MiB; SHA256 {digest}')

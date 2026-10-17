"""Build launcher/web assets from the reviewed SVG adaptation of the user's logo.
Run render-logo.mjs first to create the two 1024px source renders.
"""
from pathlib import Path
import json
import re
import xml.etree.ElementTree as ET
from PIL import Image, ImageDraw
ROOT=Path(__file__).resolve().parents[2]
RES=ROOT/'mobile/android/app/src/main/res'
logo=Image.open(ROOT/'tmp/branding/logo.png').convert('RGBA')
maskable=Image.open(ROOT/'tmp/branding/maskable.png').convert('RGBA')

def png(image,path,size):
    path.parent.mkdir(parents=True,exist_ok=True)
    image.resize((size,size),Image.Resampling.LANCZOS).save(path,optimize=True)

png(logo,ROOT/'mobile/assets/logo.png',512)
# A circular legacy icon for launchers using android:roundIcon.
round_logo=Image.new('RGBA',logo.size,'#FFF8E9')
round_logo.alpha_composite(logo)
round_mask=Image.new('L',logo.size)
ImageDraw.Draw(round_mask).ellipse((0,0,logo.width-1,logo.height-1),fill=255)
round_logo.putalpha(round_mask)
for density,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    png(logo,RES/f'mipmap-{density}/sochaanaa_launcher.png',size)
    png(round_logo,RES/f'mipmap-{density}/sochaanaa_launcher_round.png',size)
for size in [192,512]:
    png(logo,ROOT/f'mobile/web/icons/Icon-{size}.png',size)
    png(maskable,ROOT/f'mobile/web/icons/Icon-maskable-{size}.png',size)
png(logo,ROOT/'mobile/web/favicon.png',48)
png(logo,ROOT/'mobile/web/icons/apple-touch-icon.png',180)
png(logo,ROOT/'dist/sochaanaa-logo.png',1024)
(ROOT/'dist/sochaanaa-logo.svg').write_bytes((ROOT/'mobile/assets/logo.svg').read_bytes())
# Vectors use precisely the same paths as the SVG, with launcher-safe padding.
svg=ET.parse(ROOT/'mobile/assets/logo.svg').getroot()
ns={'s':'http://www.w3.org/2000/svg'}
paths=[]
for element in svg.find('s:g',ns):
    attrs=element.attrib
    if element.tag.endswith('circle'):
        x,y,r=map(float,[attrs['cx'],attrs['cy'],attrs['r']])
        d=f'M{x-r:g},{y:g}a{r:g},{r:g} 0,1 0,{2*r:g},0a{r:g},{r:g} 0,1 0,{-2*r:g},0'
    else:d=attrs['d']
    android={'pathData':d,'fillColor':'#00000000' if attrs.get('fill')=='none' else attrs.get('fill','#17373C')}
    for source,target in [('stroke','strokeColor'),('stroke-width','strokeWidth'),('stroke-linecap','strokeLineCap')]:
        if source in attrs:android[target]=attrs[source]
    paths.append('    <path '+' '.join(f'android:{k}="{v}"' for k,v in android.items())+' />')
vector='''<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="1024" android:viewportHeight="1024">
  <group android:scaleX="0.76" android:scaleY="0.76" android:pivotX="512" android:pivotY="512">
'''+ '\n'.join(paths)+'\n  </group>\n</vector>\n'
(RES/'drawable/sochaanaa_mark.xml').write_text(vector)
(RES/'values/brand_colors.xml').write_text('<resources>\n  <color name="sochaanaa_mark_background">#FFF8E9</color>\n</resources>\n')
folder=RES/'mipmap-anydpi-v26';folder.mkdir(exist_ok=True)
(folder/'sochaanaa_launcher.xml').write_text('''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/sochaanaa_mark_background" />
  <foreground android:drawable="@drawable/sochaanaa_mark" />
</adaptive-icon>
''')
# The system tints this silhouette when themed icons are enabled.
monochrome=re.sub(r'android:(fillColor|strokeColor)="#[A-Fa-f0-9]+"',
    lambda m: m.group(0) if '#00000000' in m.group(0) else f'android:{m.group(1)}="#FFFFFFFF"',vector)
(RES/'drawable/sochaanaa_mark_monochrome.xml').write_text(monochrome,encoding='utf-8')
adaptive=(folder/'sochaanaa_launcher.xml').read_text()
(folder/'sochaanaa_launcher_round.xml').write_text(adaptive,encoding='utf-8')
themed=RES/'mipmap-anydpi-v33';themed.mkdir(exist_ok=True)
adaptive=adaptive.replace('</adaptive-icon>',
    '  <monochrome android:drawable="@drawable/sochaanaa_mark_monochrome" />\n</adaptive-icon>')
for name in ['sochaanaa_launcher','sochaanaa_launcher_round']:
    (themed/f'{name}.xml').write_text(adaptive,encoding='utf-8')
# Contact sheet for actual-small-size and masked visual inspection.
sheet=Image.new('RGB',(960,540),'#e4e9e7');draw=ImageDraw.Draw(sheet)
sheet.paste(logo.resize((400,400),Image.Resampling.LANCZOS),(20,40),logo.resize((400,400),Image.Resampling.LANCZOS))
for i,size in enumerate([192,96,48,32]):
    tile=logo.resize((size,size),Image.Resampling.LANCZOS)
    sheet.paste(tile,(460+i*120 if size<192 else 450,270 if size<192 else 40),tile)
    draw.text((460+i*120 if size<192 else 450,280+size if size<192 else 240),f'{size}px',fill='#17373c')
# Composite Android 108dp foreground, then show its central circular mask.
adaptive=Image.new('RGBA',(1024,1024),'#FFF8E9')
# Rendering the complete cream-backed logo at .76 yields the same visible composite.
tile=logo.resize((778,778),Image.Resampling.LANCZOS);adaptive.alpha_composite(tile,(123,123))
cut=adaptive.crop((171,171,853,853)).resize((192,192),Image.Resampling.LANCZOS)
mask=Image.new('L',(192,192));ImageDraw.Draw(mask).ellipse((0,0,191,191),fill=255)
sheet.paste(cut,(710,40),mask);draw.text((710,240),'Android circular mask',fill='#17373c')
sheet.save(ROOT/'tmp/branding/logo-contact-sheet.png')
print('Logo assets generated: Android densities + adaptive vector, web, favicon, header and export.')

# Remove only obsolete generated launcher assets; the manifest uses branded names.
for density in ['mdpi','hdpi','xhdpi','xxhdpi','xxxhdpi']:
    (RES/f'mipmap-{density}/ic_launcher.png').unlink(missing_ok=True)
(RES/'mipmap-anydpi-v26/ic_launcher.xml').unlink(missing_ok=True)
(RES/'drawable/quest_icon.xml').unlink(missing_ok=True)

# Review the standard, circular, adaptive and themed presentations together.
preview=Image.new('RGB',(920,310),'#edf0f5');label=ImageDraw.Draw(preview)
mono=Image.open(ROOT/'tmp/branding/monochrome.png').convert('RGBA')
tinted=Image.new('RGBA',mono.size,'#263C83');tinted.putalpha(mono.getchannel('A'))
themed=Image.new('RGBA',mono.size,'#DEE5FF');themed.alpha_composite(tinted)
for i,(title,img,circular) in enumerate([
    ('Standard',logo,False),('Round',round_logo,False),
    ('Adaptive',logo,True),
    ('Themed',themed.crop((171,171,853,853)),True),
]):
    if title=='Adaptive':
        img=Image.new('RGBA',(1024,1024),'#FFF8E9')
        img.alpha_composite(logo.resize((778,778),Image.Resampling.LANCZOS),(123,123))
        img=img.crop((171,171,853,853))
    tile=img.resize((160,160),Image.Resampling.LANCZOS)
    if circular:
        clip=Image.new('L',(160,160));ImageDraw.Draw(clip).ellipse((0,0,159,159),fill=255)
        tile.putalpha(clip)
    preview.paste(tile,(35+i*230,45),tile)
    label.text((35+i*230,225),title,fill='#202D48')
preview.save(ROOT/'dist/sochaanaa-app-icons.png')

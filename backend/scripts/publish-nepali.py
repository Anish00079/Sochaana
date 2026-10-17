"""Publish reviewed edits, keep choice order, and report translation issues.
--audit-only leaves shipped files untouched. Draft cache never counts as reviewed.
"""
import json,re,sys,unicodedata
from collections import Counter
from pathlib import Path
from translation_catalog import collect
ROOT=Path(__file__).resolve().parents[2];C=ROOT/'backend/content'
cache=json.loads((ROOT/'tmp/nepali-translation-cache.json').read_text(encoding='utf-8'))
overrides=json.loads((C/'nepali-overrides.json').read_text(encoding='utf-8'))
expected=collect(ROOT)
TERMS=[
 (r'Sankhu',[('सन्खु','साँखु')]),
 (r'UNESCO.*account',[('युनेस्कोको खाता','युनेस्कोको विवरण')]),
 (r'facades',[('मोर्चा','अग्रभाग')]),

 (r'lotus',[('लोटस','कमल')]),
 (r'Harati',[('हराटी','हारती')]),
 (r'Budhanilkantha',[('बुद्धानिलकण्ठ','बूढानीलकण्ठ')]),
 (r'Vajrayana',[('वज्रायण','वज्रयान')]),
 (r'Dashain',[('दशैनी','दशैँ')]),
 (r'prayer wheel',[('प्रार्थना व्हील','माने')]),

 (r'hereditary',[('आनुवंशिक','वंशानुगत')]),
 (r'Comprehensive Peace Agreement',[('व्यापक शान्ति सम्झौता','विस्तृत शान्ति सम्झौता')]),
 (r'Foreign Ministry',[('विदेश मन्त्रालय','परराष्ट्र मन्त्रालय')]),
 (r'valley',[('घाटी','उपत्यका')]),

 (r'\bPatan\b',[('पतन','पाटन')]),
 (r'\bMalla',[('मल्ला','मल्ल')]),
 (r'\bLi[cc]*havi',[('लिकचावी','लिच्छवि'),('लिच्छवी','लिच्छवि'),('लिचावी','लिच्छवि'),('लिक्चावी','लिच्छवि')]),
 (r'\bKathmandu',[('काठमाण्डौ','काठमाडौं'),('काठमांडू','काठमाडौं'),('काठमाण्डु','काठमाडौं')]),
 (r'\bTansen',[('टान्सन','तानसेन'),('तान्सेन','तानसेन'),('टानसेन','तानसेन')]),
 (r'\bSinja',[('सिन्जा','सिँजा')]),
 (r'\bGorkha',[('गोर्खा','गोरखा')]),
 (r'\bKhasa?\b',[('खासा','खस'),('खास','खस')]),
 (r'\bKarnata\b',[('कर्णाली','कर्णाट'),('कर्नाटक','कर्णाट'),('कर्नाट','कर्णाट')]),
 (r'\bKarnali\b',[('कर्नाली','कर्णाली')]),
 (r'\bNewar',[('न्यूअर','नेवार'),('न्यूआरी','नेवारी')]),
 (r'\bRana',[('राना','राणा')]),
 (r'\bBhimsen',[('बिमसेन','भीमसेन')]),
 (r'Constituent Assembly|2008.*Assembly',[('विधानसभा','संविधानसभा'),('संविधान सभाको','संविधानसभाको')]),
 (r'Budhanilkantha',[('बुढानीलकण्ठ','बूढानीलकण्ठ'),('बुढानिलकन्था','बूढानीलकण्ठ')]),
 (r'Gosaikunda',[('गोसाइकुंडा','गोसाइँकुण्ड'),('गोसाइकुण्ड','गोसाइँकुण्ड')]),
 (r'Lo Manthang',[('लो मंथाङ','लो मन्थाङ'),('लो मन्थांग','लो मन्थाङ')]),
 (r'palace square',[('महल स्क्वायर','दरबार क्षेत्र'),('दरबार वर्ग','दरबार क्षेत्र')]),
]
def edited(src,dst):
 for pattern,pairs in TERMS:
  if re.search(pattern,src,re.I):
   for a,b in pairs:dst=dst.replace(a,b)
 return dst
entries={s:edited(s,overrides.get(s,cache.get(s,s))) for s in expected}
# Composite legacy study-card text inherits corrections to its actual components.
questions=json.loads((C/'questions.json').read_text(encoding='utf-8'))
for q in questions:
 if q.get('lesson')==q['prompt']+'\n\n'+q['explanation']:
  entries[q['lesson']]=entries.get(q['prompt'],q['prompt'])+'\n\n'+entries.get(q['explanation'],q['explanation'])
def ascii_digits(s):return ''.join(str(unicodedata.decimal(c)) if c.isdecimal() else c for c in s)
def numbers(s):return Counter(re.findall(r'\d+(?:\.\d+)?',ascii_digits(s).replace(',','')))
issues=[]
for src,dst in entries.items():
 if src not in cache and src not in overrides:issues.append({'type':'missing','en':src,'ne':dst})
 elif numbers(src) and numbers(src)!=numbers(dst):issues.append({'type':'numbers','en':src,'ne':dst})
 if '\u2047' in dst or '<unk>' in dst or (re.search(r'\[.*पृष्ठ|पृष्ठ.*चित्र',dst) and not re.search(r'page|picture',src,re.I)):
  issues.append({'type':'unwanted-text','en':src,'ne':dst})
 if len(src.split())>20 and len(dst.split())<len(src.split())*0.48:issues.append({'type':'short','en':src,'ne':dst})
collisions=[]
for q in questions:
 choices=[entries.get(x,x) for x in q['choices']]
 if len(set(choices))!=len(choices):collisions.append({'id':q['id'],'en':q['choices'],'ne':choices})
report={'strings':len(entries),'editorialOverrides':len(overrides),'issues':issues,'choiceCollisions':collisions}
(ROOT/'tmp/nepali-review-report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Strings:',len(entries),'overrides:',len(overrides),'issues:',dict(Counter(i['type'] for i in issues)),'choice collisions:',len(collisions))
if '--audit-only' not in sys.argv:
 blockers=[i for i in issues if i['type'] in ['missing','numbers','unwanted-text']]
 if blockers or collisions:raise SystemExit('Resolve review report before publishing.')
 out={'version':1,'language':'ne','reviewStatus':'Machine-assisted translation with editorial corrections and structural checks; independent native-language review pending.','model':'facebook/nllb-200-distilled-600M; local draft generation only','editorialOverrides':len(overrides),'entries':entries}
 for folder in ['backend/content','mobile/assets']:(ROOT/folder/'nepali-translations.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print('Published checked Nepali catalogue.')

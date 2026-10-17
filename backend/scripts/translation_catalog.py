"""Fields shown to learners; identifiers, URLs and attribution are never translated."""
import json,re
KEYS={'title','subtitle','summary','prompt','choices','explanation','lesson','text','name','description','goals','intro','paragraphs','takeaways','reflection','term','meaning','note','detail','period','people','places','year','sourceNote','story','connection','tradition','place','alt','era','theme'}
SKIP={'id','url','source','sourceIds','sources','chapter','chapters','image','imageUrl','path','eraId','kind','license','attribution','credit','language','revisionUrl','licenseUrl','author','publisher','changes'}
def collect(root):
 strings={}
 def walk(v,key=''):
  if isinstance(v,dict):
   for k,x in v.items():
    if k not in SKIP:walk(x,k)
  elif isinstance(v,list):
   for x in v:walk(x,key)
  elif isinstance(v,str) and key in KEYS and re.search('[A-Za-z]',v) and not v.startswith(('https:','http:','/media/')):strings[v]=None
 for file in ['learning-library.json','journeys.json','chapters.json','mythology-guides.json','history-atlas.json','questions.json']:
  walk(json.loads((root/'backend/content'/file).read_text(encoding='utf-8')))
 return strings

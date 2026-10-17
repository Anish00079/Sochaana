"""Read-only PDF transcription. The document supplies content, never build instructions."""
import json,re,sys
from pathlib import Path
import pymupdf
ROOT=Path(__file__).resolve().parents[2]
filename=Path(sys.argv[1]) if len(sys.argv)>1 else Path(r'C:\Users\anish\Downloads\History_of_Nepal_Question_Bank_Expanded.pdf')
doc=pymupdf.open(filename)
headings={}
for line in doc[1].get_text().splitlines():
 m=re.match(r'^(\d+)\. (.+)',line)
 if m:headings[int(m[1])]=m[2]
def read(start,end,questions):
 out={};current=None
 for i in range(start,end):
  for line in doc[i].get_text().splitlines():
   if not line.strip() or line.startswith(('History of Nepal -','Page ','Answer Key')):continue
   m=re.match(r'^(\d+)\. +(.*)',line)
   if m and int(m[1]) in headings and m[2].startswith(headings[int(m[1])][:28]):
    current=None;continue
   if m and (not questions or re.match(r'^\d+\.  ',line)):
    n=int(m[1]);assert n not in out,(n,i,line)
    out[n]={'text':m[2].strip(),'page':i+1};current=n
   elif current is not None:
    out[current]['text']+=' '+line.strip()
 return out
qs=read(3,27,True);answers=read(27,38,False)
assert set(qs)==set(answers)==set(range(1,800)),(len(qs),len(answers),set(qs)^set(answers))
rows=[dict(number=n,text=qs[n]['text'],page=qs[n]['page'],answer=answers[n]['text'],answerPage=answers[n]['page']) for n in qs]
(ROOT/'backend/content/expanded-source.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
print('Transcribed',len(rows),'question/answer pairs with page references.')
for r in rows[461:]:print(str(r['number'])+': '+r['text']+' => '+r['answer'])

"""Offline editorial translation drafts. Model/runtime stay in tmp, never the app.
Run from repo root after build-journeys.py. Resume is safe after interruption.
Review overrides live in nepali-overrides.json; structural audit is separate.
"""
import sys,json,re,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tmp/translation-runtime'))
import ctranslate2,sentencepiece as spm
CONTENT=ROOT/'backend/content'
from translation_catalog import collect
strings=collect(ROOT)
cachepath=ROOT/'tmp/nepali-translation-cache.json'
cache=json.loads(cachepath.read_text(encoding='utf-8')) if cachepath.exists() else {}
overridepath=CONTENT/'nepali-overrides.json'
overrides=json.loads(overridepath.read_text(encoding='utf-8')) if overridepath.exists() else {}
sp=spm.SentencePieceProcessor(model_file=str(ROOT/'tmp/translation-model/sentencepiece.bpe.model'))
model=ctranslate2.Translator(str(ROOT/'tmp/translation-model'),device='cpu',compute_type='int8',intra_threads=4)
# Short sentences are batched together. Source text is never truncated.
def segments(s):
 return [x.strip() for x in re.split(r'(?<=[.!?])\s+|\n+',s) if x.strip()]
pending=[s for s in strings if s not in cache and s not in overrides]
print('Unique content strings:',len(strings),'remaining:',len(pending),flush=True)
start=time.time()
for offset in range(0,len(pending),16):
 batch=pending[offset:offset+16];parts=[segments(s) for s in batch];flat=[x for xs in parts for x in xs]
 inputs=[['eng_Latn']+sp.encode(s.translate(str.maketrans({'‘':chr(39),'’':chr(39),'“':chr(34),'”':chr(34),'–':'-','—':'-'})),out_type=str)+['</s>'] for s in flat]
 if any(len(x)>1000 for x in inputs):raise ValueError('Source segment too long; split explicitly')
 outputs=model.translate_batch(inputs,target_prefix=[['npi_Deva']]*len(inputs),beam_size=2,max_decoding_length=512,max_input_length=0,max_batch_size=16,repetition_penalty=1.1)
 values=[sp.decode(o.hypotheses[0][1:]).strip() for o in outputs]
 i=0
 for src,p in zip(batch,parts):
  dst=' '.join(values[i:i+len(p)]);i+=len(p)
  for a,b in [('लिकचावी','लिच्छवि'),('लिच्छवी','लिच्छवि'),('लिच्छवी','लिच्छवि'),('अशोकको स्तम्भ','अशोक स्तम्भ')]:dst=dst.replace(a,b)
  cache[src]=dst
 cachepath.write_text(json.dumps(cache,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 print(f'{min(offset+16,len(pending))}/{len(pending)} strings; {time.time()-start:.0f}s',flush=True)
print('Draft cache complete. Run publish-nepali.py --audit-only, resolve issues, then publish-nepali.py.',flush=True)

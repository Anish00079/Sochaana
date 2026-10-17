"""Build reproducible quiz assets from the supplied PDF transcription.

history-source.json retains all 461 original Q/A pairs and page references.
Curated alternatives below are quiz distractors, never additional historical claims.
Run: py backend/scripts/build-content.py (no third-party dependencies).
"""
import json
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'backend/content'
source = json.loads((CONTENT / 'history-source.json').read_text(encoding='utf-8'))
specs = [
    (1, 23, 'Ancient Nepal & the Buddha', 'Origins, legends and early communities', 'history', 'stupa'),
    (24, 53, 'Licchavis & early kingdoms', 'Inscriptions, artists and early rulers', 'history', 'temple'),
    (54, 79, 'The Malla kingdoms', 'Three cities, extraordinary craftsmanship', 'history', 'temple'),
    (80, 101, 'The unification of Nepal', 'Gorkha and Prithvi Narayan Shah', 'history', 'fort'),
    (102, 135, 'Expansion & border wars', 'Campaigns, commanders and treaties', 'history', 'fort'),
    (136, 153, 'Court intrigue & the Kot Massacre', 'Bhimsen Thapa and a changing court', 'history', 'fort'),
    (154, 197, 'The Rana era', 'A century of power and change', 'history', 'temple'),
    (198, 220, 'The road to democracy', 'Revolution and the first elections', 'history', 'flag'),
    (221, 241, 'The Panchayat years', 'Nepal from 1960 to 1990', 'history', 'flag'),
    (242, 255, 'The 1990 movement', 'The return of multiparty democracy', 'history', 'flag'),
    (256, 285, 'Conflict, peace & a republic', 'Nepal from 1996 to 2008', 'history', 'flag'),
    (286, 311, 'A new constitution', 'Federalism and the 2015 turning point', 'civics', 'flag'),
    (312, 336, 'Contemporary Nepal', 'Dated events from 2017 to 2026', 'civics', 'flag'),
    (337, 356, 'Government & national symbols', 'The institutions that shape Nepal', 'civics', 'flag'),
    (357, 372, 'Nepal & the world', 'Diplomacy, neighbours and treaties', 'history', 'scroll'),
    (373, 376, 'Firsts & institutions', 'Education, energy and development', 'civics', 'scroll'),
    (377, 388, 'Poets, books & languages', 'Meet the voices of Nepali literature', 'languages', 'scroll'),
    (389, 407, 'Mountains & world heritage', 'Summits, explorers and protected places', 'geography', 'himalaya'),
    (408, 425, 'Kings & prime ministers', 'A quick tour of Nepal’s leaders', 'people', 'scroll'),
    (426, 437, 'Which came first?', 'Put the past in order', 'history', 'scroll'),
    (438, 453, 'Lives that shaped Nepal', 'Births and deaths of key figures', 'people', 'scroll'),
    (454, 461, 'Kathmandu Valley treasures', 'Squares, stupas and sacred places', 'arts', 'temple'),
]
chapters = [dict(id=f'history-{i:02}', name=s[2], description=s[3], parent_id=s[4],
                 first=s[0], last=s[1], image=f'/media/{s[5]}.svg') for i, s in enumerate(specs, 1)]

# Ambiguous source material is retained for editorial review but never scored.
held = {
    30: 'The traditional Thakuri affiliation of Amshuverma needs a qualified scholarly source.',
    102: 'Answer key gives Bahadur Shah for 1778–1785; regency chronology conflicts with Rajendra Laxmi. Needs revision.',
    138: 'Dharahara construction dates vary by tower and reconstruction; identify the structure before scoring.',
    303: 'Border-blockade attribution is contested; rewrite with an attributed, neutral source.',
    388: 'Malla court languages varied by period and location; Maithili is omitted in the supplied answer.',
}

# Preserve meaning while removing answer giveaways or ambiguity in the question.
prompts = {
    28: 'Which coin is named after King Manadeva?',
    32: 'According to Tibetan tradition, which Nepali princess married Songtsen Gampo?',
    33: 'According to Tibetan tradition, which king married Princess Bhrikuti?',
    62: 'Which three major Malla city-kingdoms eventually emerged in the Kathmandu Valley?',
    75: 'A dispute about which currency contributed to the Nepal–Tibet war of 1788?',
    139: 'In which year did Dharahara collapse in the April Gorkha earthquake?',
    225: 'In which year was the new Muluki Ain promulgated during King Mahendra’s reign?',
    263: 'According to the official inquiry, which crown prince was responsible for the 2001 royal massacre?',
    264: 'Who became king after Dipendra’s brief reign in June 2001?',
    266: 'In which year did King Gyanendra dismiss Prime Minister Deuba in October and assume executive powers?',
    279: 'Which party won the most seats in the 2008 Constituent Assembly election?',
    313: 'In which year were the first federal and provincial elections under the 2015 constitution held?',
    324: 'In which year did K.P. Sharma Oli return as prime minister in July, succeeding Pushpa Kamal Dahal?',
    329: 'On which date was Nepal’s 2026 House of Representatives election held?',
    331: 'How many House of Representatives seats did the RSP win in the March 2026 election?',
    334: 'Which former prime minister did Balen Shah defeat in Jhapa-5 in the March 2026 election?',
    336: 'Who became President of Nepal in March 2023?',
    337: 'How many constitutions did Nepal adopt from 1948 through 2015?',
    349: 'What is the ordinary constitutional term of a President of Nepal?',
    350: 'What is the ordinary constitutional term of the House of Representatives?',
    421: 'Who became Nepal’s first woman prime minister, serving in an interim role in September 2025?',
    422: 'Who took office as Prime Minister of Nepal on 27 March 2026?',
}
answer_overrides = {62: 'Kathmandu, Patan and Bhaktapur', 63: 'Kathmandu, Patan and Bhaktapur', 225: '1963', 313: '2017', 337: 'Seven', 370: '1985'}
custom = {}
def choices(numbers, alternatives):
    for n in numbers: custom[n] = alternatives.split('|')

choices([1,2,22,24], 'The Gopala (cowherd) dynasty|The Mahispala (Abhira) dynasty|The Licchavi dynasty|The Malla dynasty|The Shah dynasty')
choices([3,7,11,26,29,33,37,42,45,47,53,55,59,61,64,68,70,72,73,78,83,97,98,106,111,113,145,149,150,199,230,263,264,265,347,408,409,410,411,412,413,414,415,416],
        'Manadeva (Manadeva I)|Ashoka|Pratap Malla|Prithvi Narayan Shah|Jung Bahadur Rana|Birendra|Mahendra|Gyanendra|Tribhuvan|Rana Bahadur Shah|Amshuverma|Kublai Khan|Yalamber')
choices([8,15,32,146,158], 'Mayadevi (Maya Devi)|Bhrikuti (Bhrikuti Devi)|Charumati|Queen Victoria|Queen Rajya Laxmi Devi')
choices([4,21], 'Rai and Limbu|The Newars|Gurung and Magar|Tharu and Dhimal')
choices([5,10,19,27,44,84,93,101,133,257,296,335], 'Lumbini|Kapilvastu|Janakpur|Bhaktapur|Bara|Nuwakot|Kathmandu|Rolpa|Barpak, Gorkha|Pokhara|Biratnagar')
choices([9], 'The Shakya clan|The Kuru clan|The Yadava clan|The Ikshvaku clan')
choices([16,18], 'Manjushri|Ne Muni|Vishwamitra|Avalokiteshvara')
choices([17], 'Nagdaha|Phewa Tal|Rara Tal|Tilicho Tal')
choices([20], 'The Bagmati|The Karnali|The Koshi|The Gandaki')
choices([23,458,459,460,461], 'Swayambhunath|Krishna Mandir|Changu Narayan|Boudhanath|Pashupatinath|Nyatapola')
choices([28], 'Mananka|Mohar|Tanka|Rupee')
choices([31,457], 'Kailashkut Bhawan|The Fifty-five Window Palace|Narayanhiti Palace|Singha Durbar')
choices([34,35], 'Faxian (Fa-Hien)|Xuanzang (Hiuen Tsang)|Yijing|Kumarajiva')
choices([39,49], 'Sankhadhar Sakhwa|Araniko|Motiram Bhatta|Bhanubhakta Acharya')
choices([40,89,100], 'Mha Puja|Indra Jatra|Prithvi Jayanti (National Unity Day)|Bisket Jatra|Holi|Dashain')
choices([41], 'Bikram Sambat|Nepal Sambat|Gregorian calendar|Tibetan lunar calendar')
choices([56], 'The Sinja (Jumla) valley|The Kathmandu Valley|The Pokhara Valley|The Dang Valley')
choices([62,63], 'Kathmandu, Patan and Bhaktapur|Gorkha, Palpa and Jumla|Pokhara, Dharan and Biratnagar|Janakpur, Lumbini and Simraungadh')
choices([66], 'His son, Chakravartendra Malla|His father, Lakshmi Narasimha Malla|His son, Bhupalendra Malla|His son, Parthivendra Malla')
choices([75], 'The Nepali mohar (coin) dispute|A dispute about Chinese paper money|A dispute about British banknotes|A dispute about Indian postage stamps')
choices([76], 'Lo (Lo Manthang)|Sikkim|Bhutan|Ladakh')
choices([79], 'The Chaubise (24) principalities|The Baise (22) principalities|The three Malla kingdoms|The Licchavi kingdom')
choices([86,87,108,109,114,115,116,120,121,123,129,136,142,144,148,152,155,166,168,172,173,180,181,184,186,187,189,204,205,218,220,244,249,251,255,258,259,272,283,285,286,287,288,289,291,293,301,302,314,319,322,323,327,328,332,333,334,336,417,418,419,420,421,422,423,424,425],
        'Bhimsen Thapa|Jung Bahadur Rana|Amar Singh Thapa|Balbhadra Kunwar|Chandra Shamsher|B.P. Koirala|Girija Prasad Koirala|Man Mohan Adhikari|Sher Bahadur Deuba|K.P. Sharma Oli|Pushpa Kamal Dahal (Prachanda)|Sushila Karki|Bidya Devi Bhandari|Ram Baran Yadav|Balendra (Balen) Shah|Tanka Prasad Acharya')
choices([94,380,344], 'Divya Upadesh|The Ramayana|Muna Madan|Ritu Vichar|"Shriman Gambhir"')
choices([95], 'Two boulders: China and India (the British in India)|China and Russia|India and Bhutan|Tibet and Japan')
choices([99,156], 'Shree Paanch (Panch Sarkar)|Shree Teen (Sri 3 Maharaja)|Mukhtiyar|Bada Kaji')
choices([105,119], 'Kangra|Nalapani (Khalanga)|Malaun|Makwanpur')
choices([107,127], 'The Tista and the Sutlej|The Mechi (east) and the Mahakali (west)|The Bagmati and the Gandaki|The Koshi and the Karnali')
choices([110,162,200,268,357,362], 'The Treaty of Betrawati (Kerung)|The Treaty of Thapathali (1856)|The Delhi Compromise|The 12-point understanding|The Treaty of Peace and Friendship, 1950|The Sino-Nepal Boundary Treaty, 1961|The Treaty of Sugauli')
choices([128], 'Sikkim, Kumaon, Garhwal and parts of the Terai (about one-third of its territory)|Kathmandu, Patan and Bhaktapur|Mustang, Manang and Dolpa|Chitwan, Nuwakot and Gorkha')
choices([130], 'Banke, Bardiya, Kailali and Kanchanpur|Morang, Jhapa, Sunsari and Saptari|Parsa, Bara, Rautahat and Sarlahi|Rupandehi, Kapilvastu, Nawalparasi and Chitwan')
choices([132], 'The Indian Rebellion of 1857|The First World War|The Second World War|The Battle of Plassey')
choices([134], 'The Gurkha regiments|The Rajput regiments|The Sikh regiments|The Maratha regiments')
choices([171], 'Bir Dhara|Melamchi Water Supply Project|Kulekhani Project|Sundarijal Hydropower Project')
choices([188,339,340], 'The Government of Nepal Act, 1948|The Interim Government of Nepal Act, 1951|The Constitution of the Kingdom of Nepal, 1990|The Constitution of Nepal, 2015|The Constitution of Nepal, 1962')
choices([196], '10 (including Bam Bahadur)|8|12|14')
choices([202,300,355,356], 'Falgun 7|3 Ashwin|Jestha 15 (28 May)|Baisakh 11 (24 April)|Poush 27')
choices([217,248,279,330], 'The Nepali Congress|The Maoist party (CPN-Maoist)|The Rastriya Swatantra Party (RSP)|CPN-UML|Rastriya Prajatantra Party')
choices([222,246], 'The party-less Panchayat system|Multiparty parliamentary democracy under a constitutional monarchy|A federal presidential republic|Direct colonial administration')
choices([232], 'Nepal as a Zone of Peace|Nepal joining NATO|A military alliance with Japan|A common currency with Bhutan')
choices([235], 'The Panchayat system (by about 55% to 45%)|The multiparty system|Both sides tied exactly|The referendum was cancelled')
choices([274], 'G.P. Koirala and Pushpa Kamal Dahal (Prachanda)|B.P. Koirala and Mahendra|Sher Bahadur Deuba and Gyanendra|Madhav Kumar Nepal and Baburam Bhattarai')
choices([276], 'UNMIN|UNESCO|UNICEF|UNHCR')
choices([281], '560 to 4|275 to 59|165 to 110|300 to 301')
choices([295], '7.8|6.5|8.9|5.4')
choices([304,337,454], 'Seven|Five|Six|Eight')
choices([309], '165 direct and 110 proportional|110 direct and 165 proportional|200 direct and 75 proportional|150 direct and 125 proportional')
choices([310,311], 'Koshi|Madhesh|Bagmati|Gandaki|Lumbini|Karnali|Sudurpashchim')
choices([318], 'The Supreme Court|The Kathmandu District Court|The High Court of Patan|The International Court of Justice')
choices([326], 'A government ban on social media platforms|A ban on domestic air travel|Cancellation of the national census|Closure of all national parks')
choices([342,343,377,381,383,386], 'Byakul Maila (Pradip Kumar Rai)|Amber Gurung|Bhanubhakta Acharya|Motiram Bhatta|Laxmi Prasad Devkota|Lekhnath Paudyal')
choices([345], 'Two|Three|Four|Five')
choices([346], 'It is the only non-quadrilateral national flag|It is entirely white|It has no border|It is circular')
choices([348], 'Not more than 25|Not more than 15|Not more than 35|Not more than 50')
choices([349,350], 'Five years|Four years|Six years|Seven years')
choices([353,354], 'About 29.16 million|About 26.49 million|About 18.5 million|About 35.8 million')
choices([364], 'The Arniko (Araniko) Highway|The Tribhuvan Highway|The Prithvi Highway|The Siddhartha Highway')
choices([390,400], 'Tenzing Norgay and Edmund Hillary|Reinhold Messner and Peter Habeler|Maurice Herzog and Louis Lachenal|Achille Compagnoni and Lino Lacedelli')
choices([391,392], 'Sagarmatha|Annapurna I|Dhaulagiri|Manaslu|Makalu')
choices([393], 'Maurice Herzog|Edmund Hillary|Reinhold Messner|George Mallory')
choices([398,399], 'Junko Tabei|Pasang Lhamu Sherpa|Wanda Rutkiewicz|Bachendri Pal')
choices([403], '8,848.86 metres|8,611 metres|8,586 metres|8,167 metres')
choices([455,456], 'Kathmandu (Basantapur) Durbar Square|Taumadhi Square|Patan Durbar Square|Dattatreya Square')

chronology = {
    426: ['The Battle of Sindhuli', 'The Battle of Nalapani'],
    427: ['The fall of Kantipur', 'The fall of Bhaktapur'],
    428: ['The Rana regime', 'The Panchayat system'],
    429: ['Gorkhapatra', 'Tri-Chandra College'],
    430: ['Abolition of sati', 'Abolition of slavery'],
    431: ['Nepal Praja Parishad', 'The Communist Party of Nepal'],
    432: ['The Delhi Compromise', 'The Tribhuvan Rajpath'],
    433: ['The Maoist People’s War', 'The Royal Massacre'],
    434: ['The 1990 Constitution', 'The 2007 Interim Constitution'],
    435: ['The April 2006 movement', 'The 2008 election'],
    436: ['The April 2015 earthquake', 'The 2015 Constitution'],
    437: ['Everest’s first ascent', 'Nepal’s UN membership'],
}

def normalized(text):
    text = re.sub(r'\([^)]*\)|"[^"]*"', '', text.lower())
    text = re.sub(r'[^a-z0-9 ]', '', text).strip()
    return re.sub(r'^the |^queen |^king |^captain ', '', text)

def alternatives(row, answer):
    n = row['number']
    if n in chronology: return chronology[n]
    if n in custom:
        key = normalized(answer)
        options = [v for v in custom[n] if normalized(v) != key
                   and not (key.startswith('jung bahadur') and 'jung bahadur' in v.lower())
                   and not (key.startswith('bp koirala') and 'B.P. Koirala' in v)]
        return [answer] + random.Random(n).sample(options, 3)
    # Dates and quantities keep their units/era. Shift all years in a range together.
    if re.search(r'\d', answer):
        def shift(delta):
            return re.sub(r'\d[\d,]*', lambda m: str(int(m[0].replace(',', ''))+delta), answer)
        value = int(re.search(r'\d[\d,]*', answer)[0].replace(',', ''))
        if ',' in answer: offsets = [2000, -2000, 5000]
        elif value > 1000: offsets = [-10, 5, 20]
        elif value > 100: offsets = [-20, 10, 30]
        elif value > 10: offsets = [-5, 3, 7]
        else: offsets = [1, 2, 3]
        # Dates containing month names shift the year, not the day.
        if re.search(r'[A-Za-z]+ \d{4}$', answer) and not answer.endswith(' CE'):
            y = int(answer[-4:])
            return [answer] + [answer[:-4]+str(y+d) for d in [-2,1,4]]
        return [answer] + [shift(d) for d in offsets]
    raise ValueError(f'Missing curated choices: {n}: {answer}')

political_source = 'https://www.opmcm.gov.np/minister-detail/'
recent_source = 'https://apnews.com/article/19047838815c73ad4ac21d46c04fc24b'
published = []
for row in source:
    n = row['number']
    if n in held: continue
    chapter = next(c for c in chapters if c['first'] <= n <= c['last'])
    answer = answer_overrides.get(n, row['answer'])
    opts = alternatives(row, answer)
    correct_answer = opts[0]
    random.Random(1000+n).shuffle(opts)
    assert len(set(opts)) == len(opts) and len(opts) in [2,4], (n,opts)
    prompt = prompts.get(n, row['text'])
    kind = 'belief' if n in [1,2,3,6,15,16,17,18,19,32,33] else 'history'
    note = ('Traditional account: ' if kind == 'belief' else 'Remember: ') + answer + '.'
    if n in chronology: note = row['answer'] + '.'
    reference = f'History of Nepal Question Bank, Q{n}, p. {row["page"]}; answer key p. {row["answerPage"]}'
    if n in [332,335,422]: reference += ' | '+political_source
    if n in [329,333]: reference += ' | '+recent_source
    if n in [330,331]: reference += ' | https://apnews.com/article/2cf0332dcc8f56e313c27e846b8cbed5'
    if n in [323,336]: reference += ' | https://president.gov.np/personal-details-of-right-honuarable-president-mr-ramchandra-paudel/'
    if n in [325,326,327]: reference += ' | https://apnews.com/article/89cf500969536cf2a35c3fb884cfa620'
    if n in [328,421]: reference += ' | https://www.opmcm.gov.np/pages/former-prime-ministers/'
    if n == 28: note += ' The metal description in the source question has been omitted.'
    if n == 6: note += ' This is a traditional date; scholarly estimates differ.'
    published.append(dict(id=f'np-history-{n:03}',category=chapter['id'],prompt=prompt,
        choices=opts,correct=opts.index(correct_answer),explanation=note,source=reference,
        image=chapter['image'],alt='Symbolic '+chapter['image'].split('/')[-1][:-4]+' illustration; not a photograph of a specific historical site.',
        credit='SochaaNaa! original illustration · CC0', lesson=prompt+'\n\n'+note,kind=kind,
        sourceQuestion=n,sourcePage=row['page'],answerPage=row['answerPage']))

starter = json.loads((CONTENT / 'starter-questions.json').read_text(encoding='utf-8'))
def write(path, value): path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
from dynasty_catalog import expand
all_questions = expand(ROOT, chapters, published, starter)
from expanded_catalog import expand as expand_pdf
from enrich_questions import enrich
all_questions = expand_pdf(ROOT, chapters, all_questions)
from history_trails import expand as expand_trails
all_questions = expand_trails(ROOT, chapters, all_questions)
from britannica_catalog import expand as expand_britannica
all_questions = expand_britannica(ROOT, chapters, all_questions)
enrich(ROOT, chapters, all_questions)
from mythology_catalog import expand as expand_mythology
all_questions = expand_mythology(ROOT, chapters, all_questions)
from explorer_catalog import expand as expand_explorer
all_questions = expand_explorer(ROOT, chapters, all_questions)
from history_atlas import expand as expand_atlas, classify as classify_atlas
all_questions = expand_atlas(ROOT, chapters, all_questions)
from history_coverage import expand as expand_coverage
all_questions = expand_coverage(ROOT, chapters, all_questions)
from nepal_chronicle import expand as expand_chronicle
all_questions = expand_chronicle(ROOT, chapters, all_questions)
from nepal_focus import expand as expand_focus
all_questions = expand_focus(ROOT, chapters, all_questions)
classify_atlas(ROOT, chapters, all_questions)
from refine_choices import refine
refine(ROOT, all_questions)
write(CONTENT / 'britannica-questions.json', [q for q in all_questions if q['id'].startswith('np-discovery-')])
write(CONTENT / 'history-trail-questions.json', [q for q in all_questions if q['id'].startswith('np-trail-')])
write(CONTENT / 'expanded-questions.json', [q for q in all_questions if q['id'].startswith('np-expanded-')])
write(CONTENT / 'history-questions.json', published)
write(CONTENT / 'questions.json', all_questions)
write(CONTENT / 'chapters.json', chapters)
write(CONTENT / 'review-needed.json', [dict(number=n,reason=reason) for n,reason in held.items()])
write(ROOT / 'mobile/assets/questions.json', all_questions)
write(ROOT / 'mobile/assets/chapters.json', chapters)
print(f'{len(source)} source questions; {len(published)} published; {len(held)} held for review; {len(all_questions)} total playable questions across {len(chapters)} chapters.')

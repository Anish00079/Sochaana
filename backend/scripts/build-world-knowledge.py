"""Deterministic, independently authored companion quizzes; no PDF answer key is implied."""
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# Stable reference readings. Wording, distractors and explanations are original.
SOURCES = {
 'cosmos': ('NASA', 'Universe', 'https://science.nasa.gov/universe/overview/'),
 'physics': ('CERN', 'The Standard Model', 'https://home.cern/science/physics/standard-model'),
 'earth': ('USGS', 'Plate tectonics', 'https://pubs.usgs.gov/gip/dynamic/understanding.html'),
 'life': ('Smithsonian', 'Introduction to human evolution', 'https://humanorigins.si.edu/education/introduction-human-evolution'),
 'memory': ('OpenStax', 'How memory functions', 'https://openstax.org/books/psychology-2e/pages/8-1-how-memory-functions'),
 'emotion': ('OpenStax', 'Emotion', 'https://openstax.org/books/psychology-2e/pages/10-4-emotion'),
 'culture': ('OpenStax', 'What is culture?', 'https://openstax.org/books/introduction-sociology-3e/pages/3-1-what-is-culture'),
 'history': ('Library of Congress', 'Getting started with primary sources', 'https://www.loc.gov/programs/teachers/getting-started-with-primary-sources/'),
 'un': ('United Nations', 'UN Charter', 'https://treaties.un.org/doc/Publication/CTC/uncharter.pdf'),
 'economics': ('Federal Reserve Bank of St. Louis', 'Opportunity cost', 'https://www.stlouisfed.org/education/economic-lowdown-podcast-series/episode-1-opportunity-cost'),
 'ethics': ('OpenStax', 'Normative moral theory', 'https://openstax.org/books/introduction-philosophy/pages/9-1-requirements-of-a-normative-moral-theory'),
 'religion': ('OpenStax', 'The sociological approach to religion', 'https://openstax.org/books/introduction-sociology-3e/pages/15-1-the-sociological-approach-to-religion'),
 'science': ('UC Berkeley', 'Understanding science', 'https://undsci.berkeley.edu/understanding-science-101/'),
 'web': ('CERN', 'The birth of the Web', 'https://home.cern/science/computing/the-birth-of-the-web/'),
 'ai': ('Google', 'Machine learning crash course', 'https://developers.google.com/machine-learning/crash-course/overfitting/overfitting'),
 'future': ('United Nations', 'Sustainable Development Goals', 'https://sdgs.un.org/goals'),
 'space': ('NASA', 'Solar system facts', 'https://science.nasa.gov/solar-system/facts/'),
 'mortality': ('World Health Organization', 'Life expectancy', 'https://www.who.int/data/gho/indicator-metadata-registry/imr-details/2977'),
 'language': ('OpenStax', 'Language', 'https://openstax.org/books/psychology-2e/pages/7-2-language'),
 'art': ('MoMA', 'Art terms', 'https://www.moma.org/collection/terms/'),
 'learning': ('OpenStax', 'What is learning?', 'https://openstax.org/books/psychology-2e/pages/6-1-what-is-learning'),
 'meaning': ('OpenStax', 'The pursuit of happiness', 'https://openstax.org/books/psychology-2e/pages/14-5-the-pursuit-of-happiness'),
 'climate': ('NASA', 'Causes of climate change', 'https://science.nasa.gov/climate-change/causes/'),
 'heritage': ('UNESCO', 'What is intangible cultural heritage?', 'https://ich.unesco.org/en/what-is-intangible-heritage-00003'),
}
# Topic | stable slug | prompt | correct answer first, then three alternatives | explanation | reference
DATA = '''1|cosmology|Which field studies the universe's large-scale structure and history?|Cosmology;Geology;Ecology;Meteorology|Cosmology investigates the universe as a whole, including its expansion and development.|cosmos
1|light-year|What does a light-year measure?|Distance;Elapsed time;Brightness;Mass|A light-year is the distance light travels in a year, not a unit of time.|cosmos
1|galaxy|What is the name of the galaxy containing our solar system?|Milky Way;Andromeda;Triangulum;Whirlpool|Our Sun is one of the stars in the Milky Way galaxy.|cosmos
2|electron|Which particle has a negative electric charge?|Electron;Proton;Neutron;Photon|An electron carries negative charge. A proton carries positive charge.|physics
2|photon|What is the quantum of electromagnetic radiation called?|Photon;Neutrino;Proton;Neutron|A photon is the quantum associated with the electromagnetic field.|physics
2|forces|Which force binds quarks into protons and neutrons?|Strong interaction;Gravity;Weak interaction;Friction|The strong interaction binds quarks together inside these particles.|physics
3|plates|What are the moving pieces of Earth's lithosphere called?|Tectonic plates;Ocean currents;Weather fronts;Magnetic poles|Earth's rigid outer layer is divided into tectonic plates that move relative to one another.|earth
3|boundary|At a divergent plate boundary, the plates do what?|Move apart;Slide past each other;Always collide;Stop moving|Divergent boundaries occur where plates separate and new crust can form.|earth
3|earthquake|What commonly causes an earthquake at a fault?|Sudden slipping of rock;A change in moonlight;A drop in cloud cover;Seasonal leaf growth|Stress can build up along a fault and be released when rocks abruptly slip.|earth
4|selection|Natural selection directly favors traits that improve what in a particular environment?|Reproductive success;An organism's age alone;Physical size in every case;Similarity to humans|A heritable trait can become more common when its bearers leave more surviving offspring.|life
4|ancestor|Humans and modern chimpanzees are related because they share what?|A common ancestor;Identical genomes;The same species name;A direct parent-child relationship|Humans did not descend from chimpanzees alive today. The two lineages share earlier ancestors.|life
4|fossil|Which evidence can preserve traces of organisms from long ago?|Fossils;Weather forecasts;Satellite clocks;Modern road maps|Fossils include preserved remains and traces, such as footprints, from past life.|life
5|encoding|What is the process of getting information into memory called?|Encoding;Retrieval;Extinction;Reinforcement|Encoding transforms incoming information into a form that can be stored.|memory
5|retrieval|Remembering a stored fact is an example of what?|Retrieval;Sensation;Habituation;Mutation|Retrieval brings stored information back into use.|memory
5|semantic|Knowledge of the meaning of a word belongs mainly to which memory type?|Semantic;Episodic;Procedural;Sensory|Semantic memory stores general knowledge, including facts and word meanings.|memory
6|appraisal|In emotion research, cognitive appraisal refers to what?|Interpreting a situation;Measuring body height;Copying a gene;Recording a heartbeat alone|Appraisal concerns how someone interprets an event and its significance.|emotion
6|expression|Which is an example of an outward emotional expression?|A smile;A blood type;A chromosome;A bone length|Facial expressions can communicate emotion, although context affects their meaning.|emotion
6|physiology|Which is a physiological response that can accompany emotion?|A faster heartbeat;A changed surname;A different birth date;A new blood group|Emotions can involve bodily changes, such as changes in heart rate.|emotion
7|material|Which is an example of material culture?|A ceramic cooking pot;A belief about luck;An unwritten greeting rule;A shared moral value|Material culture includes physical objects people make and use.|culture
7|norm|What is a social norm?|A shared expectation for behavior;A genetic sequence;A weather pattern;A physical constant|Norms guide behavior in a group and can vary between communities.|culture
7|ethnocentrism|Judging another culture solely by the standards of one's own is called what?|Ethnocentrism;Photosynthesis;Urbanization;Migration|Ethnocentrism treats one's own cultural standards as the basis for judging other groups.|culture
8|primary|Which is a primary source for studying a person's daily life in 1910?|Their diary written in 1910;A novel written about them in 2020;A modern textbook summary;A recent fictional film|A contemporary diary provides firsthand evidence, though it still reflects its author's perspective.|history
8|corroboration|What does corroborating a historical claim involve?|Comparing independent evidence;Repeating one account many times;Removing contradictory records;Choosing the oldest rumor|Independent sources can support, complicate or challenge a historical claim.|history
8|context|Why ask who created a historical document and why?|To evaluate its perspective and purpose;To prove it is automatically false;To replace its text with guesses;To ignore its date|Authorship and purpose help a reader interpret what a source can and cannot establish.|history
9|charter|Which document sets out the purposes of the United Nations?|UN Charter;Magna Carta;Treaty of Versailles;Universal Postal Convention|The UN Charter is the organization's founding document.|un
9|assembly|In the UN General Assembly, each member state has how many votes?|One;Two;Five;Ten|The Charter gives each General Assembly member one vote.|un
9|peaceful|Which approach is consistent with the UN Charter's principle for settling international disputes?|Peaceful settlement;Automatic annexation;Mandatory retaliation;Permanent isolation|The Charter calls for international disputes to be settled by peaceful means.|un
10|cost|What is the opportunity cost of choosing one option?|The value of the best forgone alternative;The sum of all available alternatives;Only its sales tax;Only its price label|Choosing how to use limited resources means giving up the next-best alternative.|economics
10|time|Spending an hour studying instead of your best alternative use of that hour illustrates what?|An opportunity cost;Unlimited resources;A cost-free choice;A guaranteed profit|Time is scarce too. The best activity you forgo is the opportunity cost of your choice.|economics
10|scarcity|Why do opportunity costs arise?|Resources have competing uses;Every choice earns money;Prices never change;All goods are identical|Limited time and other resources can be used in different ways, so choosing involves tradeoffs.|economics
11|normative|What question is central to normative ethics?|How ought we to act?;How heavy is an atom?;How fast does light travel?;How old is this rock?|Normative ethics examines standards for evaluating actions and conduct.|ethics
11|descriptive|Which question describes behavior rather than prescribing it?|What do people in this survey believe is fair?;What should everyone do?;Which duties must we fulfill?;Which action is morally best?|A descriptive question asks what people believe or do, without itself deciding what they ought to do.|ethics
11|dilemma|What makes a moral dilemma challenging?|Important moral considerations conflict;There is no choice at all;All options have identical reasons;Only arithmetic is involved|Moral dilemmas can involve competing responsibilities or values.|ethics
12|ritual|Which term describes a patterned ceremonial practice?|Ritual;Latitude;Inflation;Erosion|Rituals are patterned practices that can carry religious or social meaning.|religion
12|monotheism|What does monotheism refer to?|Belief in one deity;Belief in many deities;Study of rocks;Absence of all ceremonies|Monotheism denotes belief in one god. This defines a belief category without judging its truth.|religion
12|polytheism|What does polytheism refer to?|Belief in multiple deities;Belief in one deity;Study of language sounds;Measurement of time|Polytheism denotes belief in more than one deity.|religion
13|hypothesis|Which is a testable scientific hypothesis?|A seed type germinates faster at 20 degrees C than at 10 degrees C;This flower is the most beautiful;Nature has a secret purpose that cannot be examined;Every explanation is equally reliable|The seed claim specifies conditions and an outcome that can be measured.|science
13|replication|Why repeat an experiment independently?|To check whether its findings recur;To guarantee the same result;To eliminate the need for evidence;To prove a claim by popularity|Independent repetition can reveal whether findings are robust or depend on particular conditions.|science
13|evidence|What should happen when strong evidence conflicts with a scientific explanation?|Reassess the explanation;Discard the evidence automatically;Treat the explanation as untouchable;Stop collecting observations|Scientific explanations remain open to revision when evidence warrants it.|science
14|web|Who proposed the World Wide Web at CERN in 1989?|Tim Berners-Lee;Alan Turing;Ada Lovelace;Charles Babbage|Tim Berners-Lee proposed the Web while working at CERN.|web
14|hyperlink|What lets a Web reader follow a connection to another resource?|A hyperlink;A cooling fan;A battery cell;A processor socket|Hyperlinks connect documents and resources, a central feature of the Web.|web
14|web-internet|How does the Web relate to the Internet?|It is a service that uses the Internet;It is the physical name for every cable;It existed before computer networks;It excludes linked documents|The Internet supports multiple services. The Web is the system of linked resources accessed through it.|web
15|overfit|A model performs well on training data but poorly on new data. What may have happened?|Overfitting;Perfect generalization;Lossless compression;Guaranteed fairness|An overfitted model learns details that do not transfer well beyond its training examples.|ai
15|testset|Why evaluate a model on data held out from training?|To estimate performance on unseen examples;To guarantee consciousness;To make every error disappear;To increase the number of training labels|Held-out evaluation helps assess how well the learned patterns generalize.|ai
15|generalization|In machine learning, generalization means what?|Performing well on new examples;Memorizing every training row;Using the largest possible file;Repeating one answer for all inputs|Generalization concerns useful performance beyond the examples used to train the model.|ai
16|sdg-count|How many Sustainable Development Goals were adopted in 2015?|17;8;12;25|The 2030 Agenda established 17 Sustainable Development Goals.|future
16|sdg-year|The Sustainable Development Goals are part of which agenda?|2030 Agenda;1980 Agenda;2050 Agenda;2100 Agenda|The goals form part of the UN's 2030 Agenda for Sustainable Development.|future
16|education|Which SDG focuses on quality education?|Goal 4;Goal 2;Goal 7;Goal 14|Goal 4 addresses inclusive, equitable quality education and lifelong learning.|future
17|planets|How many planets are recognized in our solar system?|Eight;Six;Nine;Twelve|The solar system contains eight planets. Pluto is classified as a dwarf planet.|space
17|largest|Which is the largest planet in our solar system?|Jupiter;Earth;Mars;Venus|Jupiter is the largest of the eight planets.|space
17|star|Which object is the star at the center of our solar system?|The Sun;Jupiter;The Moon;Sirius|The Sun is our local star. Sirius is a different star beyond the solar system.|space
18|life-expectancy|Life expectancy at birth is best understood as what?|A population estimate based on mortality rates;A guaranteed lifespan for each baby;The oldest recorded age;The age everyone retires|Life expectancy summarizes mortality conditions for a population. It cannot predict an individual's exact lifespan.|mortality
18|mortality-rate|A mortality rate measures which events relative to a population over time?|Deaths;Births only;Marriages only;School enrollments|Mortality rates describe how frequently deaths occur in a specified population and period.|mortality
18|life-table|Which tool summarizes survival and mortality across ages?|A life table;A weather chart;A language atlas;A periodic table|Life tables organize age-specific mortality and survival patterns for demographic analysis.|mortality
19|phoneme|What is a phoneme?|A basic sound unit that can distinguish meaning;A complete paragraph;A writing surface;A hand-held dictionary|Changing a phoneme can distinguish words, as with the initial sounds in bat and pat.|language
19|syntax|What does syntax concern?|Rules for arranging words into sentences;Only the volume of speech;Only handwriting speed;The age of a manuscript|Syntax concerns how words combine into structured phrases and sentences.|language
19|morpheme|What is a morpheme?|A smallest unit carrying meaning;Every whole sentence;A unit of sound volume;A kind of punctuation only|A morpheme carries meaning. A word can contain more than one, such as a base and a suffix.|language
20|portrait|What is a portrait primarily a representation of?|A person;A weather forecast;A chemical reaction;A musical scale|Portraits represent people and can use many media, including painting and photography.|art
20|sculpture|Which art form works primarily with three-dimensional form?|Sculpture;Sonnet;Novel;Calligraphy|Sculpture creates or assembles forms with physical depth as well as height and width.|art
20|collage|Which technique assembles materials such as paper onto a surface?|Collage;Casting;Engraving;Weaving|Collage combines pieces of material to form an artwork.|art
21|observational|Learning a skill by watching someone demonstrate it is called what?|Observational learning;Natural selection;Plate tectonics;Radioactive decay|Watching and imitating others is one route to learning a behavior.|learning
21|operant|Learning that an action leads to a reward is an example of what?|Operant conditioning;Genetic drift;Sensory adaptation alone;Classical conditioning alone|Operant conditioning links behavior with its consequences.|learning
21|classical|Learning an association between two stimuli is central to what?|Classical conditioning;Continental drift;Random sampling;Genetic inheritance|Classical conditioning concerns learned associations between stimuli.|learning
22|subjective|Why is the term subjective used in subjective wellbeing?|It includes a person's own evaluation of life;It measures only national income;It ignores personal experience;It has no connection to feelings|Subjective wellbeing includes how people judge and experience their own lives.|meaning
22|life-satisfaction|A question asking someone to evaluate their life as a whole measures what?|Life satisfaction;Blood pressure;Reaction time;Visual acuity|Life satisfaction is an evaluative aspect of wellbeing.|meaning
22|flow|What term describes deep absorption in an engaging activity?|Flow;Extinction;Projection;Habituation|Flow describes concentrated involvement in an activity, often with a balance of challenge and skill.|meaning
23|co2|Which gas released by burning fossil fuels contributes to warming?|Carbon dioxide;Helium;Neon;Argon|Burning coal, oil and gas adds carbon dioxide, a greenhouse gas, to the atmosphere.|climate
23|greenhouse|Greenhouse gases warm Earth's surface mainly by interacting with what?|Outgoing infrared radiation;Only visible green light;Only ocean salt;Only seismic waves|Greenhouse gases absorb and emit infrared radiation, affecting Earth's energy balance.|climate
23|human|What is the main driver of recent global warming?|Human greenhouse gas emissions;A recent increase in Earth's size;The Moon becoming hotter;A permanent halt in ocean circulation|Human activities, especially fossil fuel use, have increased heat-trapping gases.|climate
24|un-purpose|Which is a stated purpose of the United Nations?|Maintaining international peace and security;Replacing every national language;Selecting every country's government;Eliminating all cultural differences|The UN Charter identifies international peace and security as a core purpose.|un
24|negotiation|What does negotiation involve?|Parties discussing terms to reach agreement;A guaranteed use of force;A ban on communication;Automatic surrender by all sides|Negotiation is one peaceful means of seeking a settlement between parties.|un
24|mediation|In mediation, what role does a third party generally play?|Helping parties seek a settlement;Automatically declaring war;Replacing all participants;Erasing the dispute's history|Mediation brings assistance to a settlement process. It does not guarantee agreement.|un
25|living-heritage|Which is an example of intangible cultural heritage?|A traditional storytelling practice;A mountain's height;An atom's mass;A planet's orbit|Living heritage includes practices, expressions and knowledge passed on within communities.|heritage
25|transmission|What is central to keeping living heritage alive?|Passing knowledge and skills between generations;Keeping every practice secret forever;Replacing all local languages;Treating traditions as unchangeable objects|Transmission allows communities to continue and recreate their living heritage.|heritage
25|community|Whose recognition is central to identifying intangible cultural heritage?|The communities that practice it;Only foreign visitors;Only advertising agencies;Only building contractors|Communities and groups recognize practices as part of their own cultural heritage.|heritage'''

reflections = json.loads((ROOT / 'backend/content/world-reflections.json').read_text(encoding='utf-8'))
bank = []
for row in DATA.splitlines():
    topic, slug, prompt, options, explanation, source = row.split('|')
    number = int(topic)
    choices = options.split(';')
    answer = choices[0]
    random.Random('world-knowledge-' + slug).shuffle(choices)
    publisher, title, url = SOURCES[source]
    if source == 'art':
        title, url = slug.title(), url + slug
    elif slug in ['monotheism', 'polytheism']:
        title, url = 'World religions', 'https://openstax.org/books/introduction-sociology-3e/pages/15-2-world-religions'
    elif slug == 'earthquake':
        title, url = 'What causes earthquakes?', 'https://www.usgs.gov/faqs/what-earthquake-and-what-causes-them-happen'
    image = f'/media/photos/world-topic-{number:02}.png'
    bank.append(dict(id='world-knowledge-' + slug, category='world-knowledge', region='world',
        topicId=f'world-topic-{number:02}', prompt=prompt, choices=choices,
        correct=choices.index(answer), explanation=explanation, lesson=prompt+'\n\n'+explanation,
        source=url, kind='science', difficulty=1, image=image,
        alt=reflections['topics'][number-1]['title']+' thematic illustration',
        credit='SochaaNaa! original topic illustration · CC0', revealImageAfterAnswer=True,
        facts=[dict(text=explanation, title=title, publisher=publisher, url=url,
                    attribution='SochaaNaa! original educational text',
                    sourceNote='Companion knowledge question; not an answer to the open reflection prompts.')]))
assert len(bank) == 75 and len({q['id'] for q in bank}) == 75
for folder in ['backend/content', 'mobile/assets']:
    (ROOT / folder / 'world-knowledge.json').write_text(json.dumps(bank, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
print('Published 75 companion knowledge questions across all 25 topics.')

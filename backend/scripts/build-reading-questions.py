"""Quiz answers adapted from the two Wikipedia articles supplied by the user.

Keep this supplement separate so rebuilding the original world bank cannot
overwrite it. No prehistoric dates or Nepal questions are added to World History.
"""
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
questions = []

def add(slug, prompt, options, explanation, fact, hint, *, reading='history',
        date=None, person=None, place=None, topics=(), difficulty=1):
    # The first option is the key before deterministic shuffling.
    answer = options[0]
    qid = 'reading-' + slug
    options = list(options)
    random.Random(qid).shuffle(options)
    article = 'History' if reading == 'history' else 'Human_history'
    source = f'https://en.wikipedia.org/wiki/{article}'
    attribution = dict(title=article.replace('_', ' '), publisher='Wikipedia',
        url=source, attribution='Adapted from Wikipedia contributors',
        license='CC BY-SA 4.0', licenseUrl='https://creativecommons.org/licenses/by-sa/4.0/',
        sourceNote='Adapted from article text supplied by the user. Wording shortened; dates expressed in AD.')
    if reading == 'pompeii-example':
        source = 'https://whc.unesco.org/en/list/829/'
        attribution = dict(title='Archaeological Areas of Pompei, Herculaneum and Torre Annunziata',
            publisher='UNESCO World Heritage Centre', url=source,
            attribution='User-provided example; checked against UNESCO',
            sourceNote='Original quiz wording. Source checked 25 September 2026.')
    questions.append(dict(id=qid, category='world-history', region='world', calendar='AD',
        readingSource=reading, historyTopics=list(topics), prompt=prompt, choices=options,
        correct=options.index(answer), explanation=explanation, interestingFact=fact,
        yearDate=date, relatedPerson=person, relatedPlace=place, hint=hint,
        difficulty=difficulty, xpReward=10, kind='history', source=source,
        lesson=prompt+'\n\n'+explanation+'\n\n'+fact,
        image=None, alt=None, credit=None, revealImageAfterAnswer=True,
        facts=[dict(text=fact, **attribution)]))

add('history-definition', 'What does history primarily study as an academic discipline?',
    ['The human past using evidence', 'Only predictions of future events', 'Only the physical laws of nature', 'Fictional worlds without historical evidence'],
    'History investigates the human past by examining evidence. Historians build explanations of what happened, why it happened, and the circumstances surrounding events.',
    'Historical narratives can change when new evidence appears, even though the past events themselves do not change.',
    'Think about the relationship between past human activity and surviving evidence.')
add('primary-source', 'Which is a primary source for studying a soldier’s experiences during a war?',
    ['The soldier’s diary written during the war', 'A textbook published long after the war', 'A modern film review about the war', 'A recent encyclopedia summary of the war'],
    'A diary written by the soldier during the war is evidence created in the period being studied. It can record first-hand experiences, although its claims still need evaluation.',
    'Primary sources can include photographs, letters, official records, recordings and physical objects, as well as written diaries.',
    'Look for evidence created by a participant during the period itself.')
add('secondary-source', 'Which example is a secondary source about a past event?',
    ['A later historian’s analysis of documents about the event', 'An eyewitness letter written during the event', 'An original photograph of the event', 'An official record created at the time'],
    'A later historical analysis interprets evidence from other sources. This makes it a secondary source for the event it discusses.',
    'The same historical text can become a primary source when the research question concerns its author’s views.',
    'Look for an interpretation built from other evidence.')
add('external-criticism', 'What does external source criticism mainly examine?',
    ['A source’s authenticity and origin', 'Only whether its conclusions are popular', 'Only how entertaining its story is', 'Whether every sentence agrees with the reader'],
    'External criticism checks where a source came from, when it was made and who produced it. It can help distinguish an original document from a copy or forgery.',
    'Checking whether a document has been altered is part of evaluating its authenticity.',
    'Think about the source as an object before judging the claims inside it.', difficulty=2)
add('internal-criticism', 'What does internal source criticism mainly evaluate?',
    ['The meaning and reliability of a source’s content', 'Only the weight of the paper', 'Only the price paid for the document', 'Only the number of pages'],
    'Internal criticism examines what a source says and how trustworthy those claims are. Historians consider the author’s knowledge, purpose, biases and possible omissions.',
    'Understanding unfamiliar terms or translating a text may be necessary before evaluating its claims.',
    'Focus on what the source says and whether those claims deserve trust.', difficulty=2)
add('cross-checking', 'Why do historians compare a claim with other credible sources?',
    ['To assess its reliability and identify gaps or disagreement', 'To guarantee that every account is identical', 'To replace all evidence with majority opinion', 'To avoid examining the original source'],
    'Comparing sources can reveal agreement, contradiction and missing information. Historians still need to evaluate the quality and context of each source.',
    'An author’s intentions and prejudices can affect which details appear in an account.',
    'Consider what several independent perspectives can reveal.')
add('historical-synthesis', 'What is historical synthesis?',
    ['Connecting evidence into an interpretation of the past', 'Listing dates without considering their relationships', 'Treating every surviving statement as equally reliable', 'Ignoring events that have more than one explanation'],
    'Historical synthesis brings pieces of evidence together into a broader account. It explains connections, causes and consequences instead of leaving facts isolated.',
    'Historians can agree on individual facts while debating how those facts fit into a larger explanation.',
    'Think about turning separate findings into a connected account.', difficulty=2)
add('historiography', 'What does historiography study?',
    ['How historical research and writing develop', 'Only the movement of planets', 'Only the chemistry of volcanic rocks', 'How to predict the exact dates of future wars'],
    'Historiography studies historians’ methods, interpretations and changing approaches. It examines how accounts of the past are produced and how the discipline develops.',
    'Comparing historical schools of thought can reveal differences in their assumptions, sources and research priorities.',
    'The question is about studying the work of historians themselves.', difficulty=2)
add('archaeology', 'How does archaeology contribute to historical research?',
    ['By studying artefacts and other material remains', 'By requiring every society to have written records', 'By replacing physical evidence with legends alone', 'By studying only present-day opinion polls'],
    'Archaeology examines objects, buildings and other material traces of human activity. These can reveal aspects of past societies that were never written down.',
    'Material evidence can help researchers study people whose experiences are poorly represented in surviving written records.',
    'Think of the evidence recovered through excavation.', topics=['historical-places'])
add('archives', 'What is an important role of archives in historical research?',
    ['Preserving original records and making them accessible', 'Rewriting every old document to fit current opinions', 'Keeping only fictional accounts of past events', 'Discarding records as soon as they become old'],
    'Archives preserve original records and organize them so researchers can find and examine evidence. Historians also use libraries, museums and digital collections.',
    'Digital databases can help researchers search for and access historical documents.',
    'Think about the long-term care and organization of original records.')
add('new-evidence', 'What should historians do when reliable new evidence challenges an accepted account?',
    ['Reassess the account in light of the new evidence', 'Ignore the evidence because the account is older', 'Change the past event itself', 'Assume all historical research is therefore useless'],
    'Historical explanations should be tested against the available evidence. New sources may lead historians to revise or reject an interpretation that once seemed convincing.',
    'Revising an interpretation changes our understanding of the past, not the events that actually happened.',
    'An explanation should remain open to stronger evidence.')
add('source-context', 'What helps determine whether a text is a primary or secondary source?',
    ['The research question and how the text is being used', 'Only whether the text has a hard cover', 'Only how many copies were printed', 'Only the language in which it was written'],
    'Source status depends on the investigation. A historian’s book can be a secondary source about an earlier event and a primary source about that historian’s own thinking.',
    'A source’s usefulness depends on its relationship to the question being asked, not just its age.',
    'The same document can play different roles in different investigations.', difficulty=2)

add('mongol-unification', 'Who united Mongol and Turkic tribes under one banner in 1206 AD?',
    ['Genghis Khan', 'Timur', 'Babur', 'Ranjit Singh'],
    'Genghis Khan united these tribes in 1206 AD. The resulting Mongol Empire expanded across large parts of Asia and into Europe.',
    'The Mongol Empire became the largest contiguous land empire in history.',
    'Think of the founder associated with the rise of the Mongol Empire.', reading='human-history',
    date='1206 AD', person='Genghis Khan', place='Mongolia', topics=['medieval-history','kings-empires','historical-personalities'])
add('constantinople', 'Which empire conquered Constantinople in 1453 AD?',
    ['The Ottoman Empire', 'The Mughal Empire', 'The Qing Empire', 'The Maratha Empire'],
    'The Ottoman conquest of Constantinople in 1453 AD ended the Byzantine Empire. The city’s capture was an important turning point in the region’s history.',
    'Historians often discuss Constantinople’s fall when describing the transition from medieval to early modern history.',
    'Look for the empire that became a major power in the eastern Mediterranean.', reading='human-history',
    date='1453 AD', place='Constantinople', topics=['medieval-history','kings-empires','historical-places','wars-battles'])
add('mali-trade', 'Which trade network did the Mali Empire dominate?',
    ['Trans-Saharan trade', 'Trans-Pacific trade', 'North Atlantic trade', 'Baltic Sea trade'],
    'The Mali Empire became a dominant power in the trade that crossed the Sahara. Its influence linked West African regions with routes across the desert.',
    'Gao was conquered by Mali and later became the centre of the Songhai Empire.',
    'Think of the great desert north of West Africa.', reading='human-history',
    place='West Africa', topics=['medieval-history','kings-empires'])
add('renaissance', 'In which country did the Renaissance begin?',
    ['Italy', 'Japan', 'Mexico', 'Australia'],
    'The Renaissance began in Italy and renewed interest in classical culture. It produced influential developments in art, literature and intellectual life.',
    'Leonardo da Vinci’s paintings and sculptures are among the achievements associated with the Renaissance.',
    'Think of the country containing Florence.', reading='human-history',
    date='Fourteenth century AD', person='Leonardo da Vinci', place='Italy', topics=['art-culture'])
add('scientific-revolution', 'Which approach was central to the Scientific Revolution?',
    ['Direct observation and experiment', 'Accepting all claims without testing them', 'Avoiding the study of the natural world', 'Using artistic taste as the only scientific test'],
    'The Scientific Revolution emphasized investigating nature through observation and experiment. These methods helped researchers test explanations against evidence.',
    'The success of new scientific approaches influenced Enlightenment discussions of political and social questions.',
    'Think about how an explanation can be tested against the natural world.', reading='human-history',
    topics=['inventions-discoveries','important-events'])
add('mughal-founder', 'Who established the Mughal Empire in 1526 AD?',
    ['Babur', 'Shivaji', 'Ranjit Singh', 'Genghis Khan'],
    'Babur established the Mughal Empire in 1526 AD. The dynasty became a major power in the Indian subcontinent.',
    'Shivaji later founded the Maratha Empire in 1674 AD, creating another important power in the subcontinent.',
    'Distinguish the Mughal founder from the later Maratha and Sikh rulers.', reading='human-history',
    date='1526 AD', person='Babur', place='Indian subcontinent', topics=['kings-empires','historical-personalities'])
add('qing-dynasty', 'Which dynasty replaced the Ming in China in 1644 AD?',
    ['Qing', 'Tang', 'Song', 'Han'],
    'The Manchu Qing dynasty replaced the Ming in 1644 AD. Qing rule continued until 1912 AD.',
    'The Qing were the final imperial dynasty to rule China.',
    'Look for the dynasty associated with Manchu rule.', reading='human-history',
    date='1644 AD', place='China', topics=['kings-empires'])
add('industrial-revolution', 'Where did the Industrial Revolution begin?',
    ['Great Britain', 'Brazil', 'Japan', 'Mexico'],
    'The Industrial Revolution began in Great Britain. Mechanization, factories and mass production changed how goods were made and reshaped working life.',
    'Railroads and steamships later helped connect world regions more closely as industrialization spread.',
    'Think of the country associated with early steam-powered industrial production.', reading='human-history',
    date='Eighteenth century AD', place='Great Britain', topics=['inventions-discoveries','important-events'])
add('american-independence', 'In which year did Britain’s Thirteen Colonies declare independence as the United States?',
    ['1776 AD', '1783 AD', '1803 AD', '1914 AD'],
    'The Thirteen Colonies declared independence in 1776 AD. The Treaty of Paris in 1783 AD later ended the American Revolutionary War and recognized their independence.',
    'A declaration of independence and the treaty concluding a war can occur in different years.',
    'Separate the year of the declaration from the later peace treaty.', reading='human-history',
    date='1776 AD', place='United States', topics=['important-events','wars-battles'])
add('wright-flyer', 'In which year did the Wright Flyer make its first flight?',
    ['1903 AD', '1803 AD', '1914 AD', '1969 AD'],
    'The Wright Flyer flew on 17 December 1903 AD. It marked an important milestone in the development of powered aircraft.',
    'Balloon flight had already been developed before powered aircraft appeared.',
    'Think of the opening years of the twentieth century.', reading='human-history',
    date='17 December 1903 AD', topics=['inventions-discoveries','important-events'])
add('first-world-war', 'In which year did World War I begin?',
    ['1914 AD', '1918 AD', '1939 AD', '1945 AD'],
    'World War I began in 1914 AD and lasted until 1918 AD. Industrial technology contributed to destruction on a vast scale.',
    'The war was followed by the collapse of the Austro-Hungarian, German, Ottoman and Russian empires.',
    'Distinguish the start of the First World War from its end and the dates of the Second World War.', reading='human-history',
    date='1914 AD', topics=['wars-battles','important-events'])
add('meiji-restoration', 'In which country did the Meiji Restoration take place?',
    ['Japan', 'China', 'Brazil', 'Egypt'],
    'The Meiji Restoration took place in Japan. It was associated with political change and industrialization as Japan responded to pressure from foreign powers.',
    'Japan’s modernization was accompanied by the development of a colonial empire.',
    'Think of the East Asian country where the Edo period preceded the Meiji era.', reading='human-history',
    date='Nineteenth century AD', place='Japan', topics=['important-events'])

add('pompeii', 'Which city was buried by Mount Vesuvius in 79 AD?',
    ['Pompeii', 'Rome', 'Athens', 'Sparta'],
    'Pompeii was buried under volcanic ash and pumice after Mount Vesuvius erupted in 79 AD.',
    'The eruption preserved buildings, artwork and everyday objects, giving historians a detailed view of Roman life.',
    'Think of the Roman city whose excavated streets and buildings preserve evidence of everyday life.',
    reading='pompeii-example', date='79 AD', place='Pompeii', topics=['ancient-history','historical-places','important-events'])

for folder in ('backend/content', 'mobile/assets'):
    (ROOT / folder / 'history-reading-questions.json').write_text(
        json.dumps(questions, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
print(f'Published {len(questions)} questions from the supplied readings and Pompeii example.')

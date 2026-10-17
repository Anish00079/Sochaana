const card = document.querySelector('#quiz-card');
const topicSelect = document.querySelector('#quiz-topic');
let library;
let index = 0;
let score = 0;
let selected = null;
let graded = false;
const names = { nepal: 'Nepal', history: 'World history', science: 'Science & ideas' };

function element(tag, text, className) {
  const node = document.createElement(tag);
  if (text) node.textContent = text;
  if (className) node.className = className;
  return node;
}

function start(topic = topicSelect.value, focus = false) {
  topicSelect.value = topic;
  index = 0;
  score = 0;
  render(focus);
}

function render(focus = false) {
  if (!library) return;
  selected = null;
  graded = false;
  const round = library[topicSelect.value];
  const question = round[index];
  card.replaceChildren();
  card.setAttribute('aria-busy', 'false');
  const meta = element('div', '', 'quiz-meta');
  meta.append(element('span', names[topicSelect.value]), element('span', `Question ${index + 1} of ${round.length}`));
  const progress = element('div', '', 'progress');
  progress.setAttribute('aria-hidden', 'true');
  const fill = element('span');
  fill.style.width = `${index / round.length * 100}%`;
  progress.append(fill);
  const form = element('form');
  const fieldset = element('fieldset');
  const legend = element('legend', question.prompt);
  legend.tabIndex = -1;
  const choices = element('div', '', 'choices');
  question.choices.forEach((choice, i) => {
    const label = element('label', '', 'choice');
    const radio = element('input');
    radio.type = 'radio'; radio.name = 'answer'; radio.value = i;
    radio.addEventListener('change', () => { selected = i; submit.disabled = false; });
    label.append(radio, element('span', choice));
    choices.append(label);
  });
  fieldset.append(legend, choices);
  const feedback = element('div', '', 'feedback');
  feedback.hidden = true;
  feedback.setAttribute('role', 'status');
  const actions = element('div', '', 'quiz-actions');
  const hint = element('span', 'Choose one answer');
  const submit = element('button', 'Check answer →', 'button');
  submit.type = 'submit'; submit.disabled = true;
  actions.append(hint, submit);
  form.append(fieldset, feedback, actions);
  form.addEventListener('submit', event => {
    event.preventDefault();
    if (graded) {
      index++;
      if (index === round.length) showResult(round.length);
      else render(true);
      return;
    }
    if (selected === null) return;
    graded = true;
    const correct = selected === question.correct;
    if (correct) score++;
    choices.querySelectorAll('input').forEach((input, i) => {
      input.disabled = true;
      if (i === question.correct) { input.parentElement.classList.add('correct'); input.parentElement.append(element('span', '✓ Correct', 'choice-tag')); }
      else if (i === selected) { input.parentElement.classList.add('incorrect'); input.parentElement.append(element('span', '✕', 'choice-tag')); }
    });
    feedback.hidden = false;
    if (!correct) feedback.classList.add('wrong');
    feedback.append(element('strong', correct ? 'That’s right!' : 'A new thing to know.'), element('p', question.explanation));
    const source = element('a', 'Read the source ↗');
    source.href = question.source; source.target = '_blank'; source.rel = 'noopener noreferrer';
    source.setAttribute('aria-label', 'Read the source (opens in a new tab)');
    feedback.append(source);
    hint.textContent = `${score} correct so far`;
    submit.textContent = index === round.length - 1 ? 'See my result →' : 'Next question →';
  });
  card.append(meta, progress, form);
  if (focus) legend.focus({ preventScroll: true });
}

function showResult(total) {
  const result = element('div', '', 'result');
  const heading = element('h3', 'A little more discovered.');
  heading.tabIndex = -1;
  const actions = element('div', '', 'result-actions');
  const play = element('a', 'Keep exploring ↗', 'button'); play.href = '/play/';
  const again = element('button', 'Try again', 'button secondary');
  again.addEventListener('click', () => start(topicSelect.value, true));
  actions.append(play, again);
  result.append(element('p', 'Practice complete', 'eyebrow'), heading, element('div', `${score} / ${total}`, 'result-score'), element('p', score === total ? 'You got every question right. There’s a whole library waiting in the app.' : 'Every explanation is a chance to learn. Try again, or discover more in the app.'), actions);
  card.replaceChildren(result);
  heading.focus({ preventScroll: true });
}

topicSelect.addEventListener('change', () => start());
document.querySelectorAll('[data-topic]').forEach(button => button.addEventListener('click', () => {
  start(button.dataset.topic, true);
  document.querySelector('#try-a-quiz').scrollIntoView();
}));
document.querySelectorAll('a[href="#photo-credits"]').forEach(link => link.addEventListener('click', () => {
  document.querySelector('#photo-credits').open = true;
}));

async function loadQuestions() {
  try {
    const response = await fetch('assets/questions.json');
    if (!response.ok) throw new Error('Questions unavailable');
    library = await response.json();
    start();
  } catch {
    card.setAttribute('aria-busy', 'false');
    const retry = element('button', 'Try loading again', 'button');
    retry.addEventListener('click', loadQuestions);
    card.replaceChildren(element('p', 'The sample questions couldn’t load. Check your connection and try again.'), retry);
  }
}
loadQuestions();

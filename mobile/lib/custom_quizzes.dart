import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'history_categories.dart';
import 'language.dart';
import 'question_metadata.dart';
import 'material_questions.dart';
import 'material_scan.dart';

/// Personal quizzes stay local and are isolated by the active profile.
class CustomQuizStore {
  CustomQuizStore(this.prefs, {String? profile})
    : key = 'customQuizzesV1:${profile ?? 'guest'}';
  final SharedPreferences prefs;
  final String key;
  List<Map<String, dynamic>> quizzes = [];
  Future<void> _queue = Future.value();
  Future<void> _serial(Future<void> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  void restore() {
    final raw = prefs.getString(key);
    if (raw == null) return;
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw const FormatException('Invalid saved quizzes');
    final next = decoded
        .map((q) => Map<String, dynamic>.from(q as Map))
        .toList();
    for (final q in next) {
      validate(q, allowDrafts: true);
    }
    quizzes = next;
  }

  static void validate(Map<String, dynamic> quiz, {bool allowDrafts = false}) {
    final name = quiz['name'];
    if (quiz['id'] is! String ||
        name is! String ||
        name.trim().isEmpty ||
        name.length > 80) {
      throw const FormatException('Give the quiz a name of 1–80 characters.');
    }
    final ids = quiz['questionIds'], own = quiz['questions'];
    if (ids is! List ||
        ids.any((id) => id is! String) ||
        own is! List ||
        ids.length + own.length < 1 ||
        ids.length + own.length > 30 ||
        ids.toSet().length != ids.length) {
      throw const FormatException('A quiz needs 1–30 unique questions.');
    }
    for (final question in own) {
      if (!allowDrafts &&
          question is Map &&
          question['answerNeedsReview'] == true) {
        throw const FormatException(
          'Review and save each draft question before saving the quiz.',
        );
      }
      if (question is! Map ||
          question['id'] is! String ||
          question['category'] != 'custom' ||
          question['prompt'] is! String ||
          (question['prompt'] as String).trim().isEmpty ||
          (question['prompt'] as String).length > 500) {
        throw const FormatException('Enter a question of 1–500 characters.');
      }
      final choices = question['choices'], correct = question['correct'];
      for (final field in [
        'interestingFact',
        'yearDate',
        'relatedPerson',
        'relatedPlace',
        'hint',
      ]) {
        final value = question[field];
        if (value != null && (value is! String || value.length > 1000)) {
          throw const FormatException(
            'Question details must be text of at most 1000 characters.',
          );
        }
      }
      final difficulty = question['difficulty'] ?? 1;
      if (difficulty is! int ||
          difficulty < 1 ||
          difficulty > 5 ||
          (question['xpReward'] ?? 0) != 0) {
        throw const FormatException(
          'Choose difficulty 1–5. Personal questions award no XP.',
        );
      }
      if (choices is! List ||
          choices.length != 4 ||
          choices.any(
            (c) => c is! String || c.trim().isEmpty || c.length > 200,
          ) ||
          choices
                  .map((c) => (c as String).trim().toLowerCase())
                  .toSet()
                  .length !=
              4 ||
          correct is! int ||
          correct < 0 ||
          correct > 3) {
        throw const FormatException(
          'Enter four different answers and select the correct one.',
        );
      }
    }
  }

  Future<void> save(Map<String, dynamic> quiz) => _serial(() async {
    validate(quiz);
    final next = [...quizzes];
    final index = next.indexWhere((q) => q['id'] == quiz['id']);
    if (index == -1) {
      next.add(quiz);
    } else {
      next[index] = quiz;
    }
    if (next.length > 100) {
      throw const FormatException('You can save up to 100 quizzes.');
    }
    await _write(next);
  });

  Future<void> delete(String id) async =>
      _serial(() => _write(quizzes.where((q) => q['id'] != id).toList()));
  Future<void> _write(List<Map<String, dynamic>> next) async {
    if (!await prefs.setString(key, jsonEncode(next))) {
      throw StateError('Could not save the quiz on this device.');
    }
    quizzes = next;
  }

  static List<Map<String, dynamic>> resolve(
    Map<String, dynamic> quiz,
    List<Map<String, dynamic>> bank,
  ) {
    final byId = {for (final q in bank) q['id']: q};
    return [
      for (final id in quiz['questionIds'])
        if (byId[id] != null) byId[id]!,
      ...(quiz['questions'] as List).map(
        (q) => withQuestionMetadata(Map<String, dynamic>.from(q)),
      ),
    ];
  }
}

class CustomQuizCreator extends StatefulWidget {
  const CustomQuizCreator({
    super.key,
    required this.store,
    required this.topics,
    required this.questions,
    required this.chapters,
    required this.onPlay,
    this.startWithScan = false,
    this.scanner = scanMaterial,
  });
  final CustomQuizStore store;
  final bool startWithScan;
  final MaterialScanner scanner;
  final List<Map<String, dynamic>> topics, questions, chapters;
  final Future<void> Function(Map<String, dynamic>, List<Map<String, dynamic>>)
  onPlay;
  @override
  State<CustomQuizCreator> createState() => _CustomQuizCreatorState();
}

class _CustomQuizCreatorState extends State<CustomQuizCreator> {
  final scroll = ScrollController();
  final name = TextEditingController();
  final sourceText = TextEditingController();
  final selectedTopics = <String>{'nepal-history'};
  List<Map<String, dynamic>> authored = [];
  List<String>? savedIds;
  String? editing, error;
  String mode = 'From question bank';
  String aiMode = 'Both';
  String? scannedName;
  bool scanning = false;
  bool scanNepali = false;
  int count = 10;
  bool busy = false, loaded = false;
  @override
  void initState() {
    super.initState();
    if (widget.startWithScan) mode = 'From materials';
    try {
      widget.store.restore();
      loaded = true;
    } catch (_) {
      error = 'Saved quizzes could not be read. Restart the app to try again.';
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    name.dispose();
    sourceText.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get pool {
    final selected = <String, Map<String, dynamic>>{};
    for (final topic in widget.topics.where(
      (t) => selectedTopics.contains(t['id']),
    )) {
      for (final q in historySelection(
        topic,
        widget.questions,
        widget.chapters,
      )) {
        selected[q['id']] = q;
      }
    }
    return selected.values.toList();
  }

  void reset() => setState(() {
    editing = null;
    name.clear();
    authored = [];
    savedIds = null;
    selectedTopics
      ..clear()
      ..add('nepal-history');
    count = 10;
    error = null;
    sourceText.clear();
    scannedName = null;
    aiMode = 'Both';
  });

  void extractMaterial() {
    final text = sourceText.text.trim();
    if (text.isEmpty) {
      setState(
        () => error = 'Paste study material before extracting questions.',
      );
      return;
    }
    List<Map<String, dynamic>> extracted;
    try {
      extracted = draftMaterialQuestions(
        text,
        extract: aiMode != 'Generate only',
        generate: aiMode != 'Extract only',
      );
    } on FormatException catch (e) {
      setState(() => error = e.message);
      return;
    }
    setState(() {
      authored = extracted.take(30).toList();
      mode = 'Write questions';
      savedIds = null;
      error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: AppText(
          '${authored.length} question${authored.length == 1 ? '' : 's'} extracted. Review each answer before saving.',
        ),
      ),
    );
  }

  Future<void> importMaterial({bool camera = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      scanning = true;
      error = null;
    });
    try {
      final result = await widget.scanner(camera: camera, nepali: scanNepali);
      if (!mounted || result == null) return;
      setState(() {
        sourceText.text = result.text;
        scannedName = result.name;
        if (name.text.trim().isEmpty) {
          final title = result.name.replaceFirst(RegExp(r'\.[^.]+$'), '');
          name.text = title.length > 80 ? title.substring(0, 80) : title;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException ? e.message : 'Could not read the document or photo. Check camera access or choose another file and try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          scanning = false;
        });
      }
    }
  }

  Future<void> question([int? index]) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) =>
          _QuestionEditor(question: index == null ? null : authored[index]),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (index == null) {
        authored.add(result);
      } else {
        authored[index] = result;
      }
    });
  }

  void edit(Map<String, dynamic> quiz) => setState(() {
    editing = quiz['id'];
    name.text = quiz['name'];
    error = null;
    authored = (quiz['questions'] as List)
        .map((q) => Map<String, dynamic>.from(q))
        .toList();
    mode = authored.isEmpty ? 'From question bank' : 'Write questions';
    savedIds = (quiz['questionIds'] as List).cast<String>().toList();
    selectedTopics
      ..clear()
      ..addAll((quiz['topics'] as List? ?? ['nepal-history']).cast<String>());
    count = savedIds!.isEmpty ? 10 : savedIds!.length;
  });
  Future<void> save() async {
    if (busy || !loaded || mode == 'From materials') return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final candidates = pool..shuffle(Random());
      final ids = mode == 'Write questions'
          ? <String>[]
          : savedIds ??
                candidates.take(count).map((q) => q['id'] as String).toList();
      if (mode != 'Write questions' && ids.length < count) {
        throw FormatException(
          'Choose more topics or reduce the question count. ${ids.length} available.',
        );
      }
      final quiz = <String, dynamic>{
        'id': editing ?? 'quiz-${DateTime.now().microsecondsSinceEpoch}',
        'name': name.text.trim(),
        'questionIds': ids,
        'questions': mode == 'Write questions' ? authored : [],
        'topics': selectedTopics.toList(),
      };
      await widget.store.save(quiz);
      if (mounted) {
        reset();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Quiz saved on this device.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : 'Could not save on this device. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> play(Map<String, dynamic> quiz) async {
    if (busy) return;
    if ((quiz['questions'] as List).any(
      (q) => q['answerNeedsReview'] == true,
    )) {
      setState(
        () => error =
            'Review and save each draft question before saving the quiz.',
      );
      return;
    }
    final questions = CustomQuizStore.resolve(quiz, widget.questions);
    if (questions.length !=
        (quiz['questionIds'] as List).length +
            (quiz['questions'] as List).length) {
      setState(
        () => error = 'Some saved questions are unavailable. Edit the quiz and choose topics again.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      await widget.onPlay(quiz, questions);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(Map<String, dynamic> quiz) async {
    if (busy) return;
    // This local removal can be undone from the snackbar.
    setState(() => busy = true);
    try {
      await widget.store.delete(quiz['id']);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AppText('Quiz deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                await widget.store.save(quiz);
                if (mounted) setState(() {});
              } catch (_) {
                if (mounted) {
                  setState(() => error = 'Could not restore the quiz.');
                }
              }
            },
          ),
        ),
      );
      if (editing == quiz['id']) reset();
    } catch (_) {
      if (mounted) setState(() => error = 'Could not delete the quiz.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppHeader(
      title: AppText(
        widget.startWithScan ? 'Scan to quiz' : 'Custom quiz creator',
      ),
    ),
    body: SingleChildScrollView(
      controller: scroll,
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                widget.startWithScan
                    ? 'Turn a page into a quiz'
                    : 'Make it your quiz',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const AppText(
                'Scan study material, choose from the question bank, or write your own questions. Saved quizzes stay on this device for this profile.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 16),
              if (!loaded)
                AppText(error ?? '')
              else ...[
                TextField(
                  controller: name,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Quiz name'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final option in [
                      'From question bank',
                      'Write questions',
                      'From materials',
                    ])
                      ChoiceChip(
                        label: AppText(option),
                        selected: mode == option,
                        onSelected: busy
                            ? null
                            : (_) => setState(() {
                                mode = option;
                                savedIds = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (mode == 'From materials') ...[
                  const AppText(
                    'Turn notes, PDFs, or question papers into a playable draft.',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const AppText(
                    'Choose a PDF, photo, or TXT file, or take a photo of a printed page. Up to 10 MB and 10 PDF pages.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => importMaterial(),
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const AppText('Choose document or photo'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => importMaterial(camera: true),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const AppText('Take photo'),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const AppText('Scan Nepali and English'),
                    subtitle: const AppText('Turn on for Devanagari text.'),
                    value: scanNepali,
                    onChanged: busy
                        ? null
                        : (value) => setState(() => scanNepali = value),
                  ),
                  const AppText(
                    'Files are read on this device. Browser scanning needs internet to load recognition tools. Your document is not uploaded.',
                  ),
                  if (scanning) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: const AppText(
                        'Reading your material. This may take a moment…',
                      ),
                    ),
                  ],
                  if (scannedName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        scannedName!,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: sourceText,
                    enabled: !busy,
                    minLines: 6,
                    maxLines: 12,
                    maxLength: 12000,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Review or paste study material'),
                      hintText: tr(
                        context,
                        'Check the scanned text before creating questions.',
                      ),
                      border: const OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: aiMode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Create questions'),
                      border: const OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Extract only',
                        child: AppText('Extract existing questions'),
                      ),
                      DropdownMenuItem(
                        value: 'Generate only',
                        child: AppText('Generate fill-in-the-blank'),
                      ),
                      DropdownMenuItem(
                        value: 'Both',
                        child: AppText('Extract and generate'),
                      ),
                    ],
                    onChanged: busy
                        ? null
                        : (value) => setState(() => aiMode = value!),
                  ),
                  const SizedBox(height: 10),
                  const AppText(
                    'Extract A–D questions, or create fill-in-the-blank practice from at least four factual sentences. Review every draft and its correct answer.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: busy ? null : extractMaterial,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const AppText('Create quiz draft'),
                  ),
                ] else if (mode == 'From question bank') ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final topic in widget.topics)
                        FilterChip(
                          label: AppText(topic['name']),
                          selected: selectedTopics.contains(topic['id']),
                          onSelected: busy
                              ? null
                              : (value) => setState(() {
                                  savedIds = null;
                                  if (value) {
                                    selectedTopics.add(topic['id']);
                                  } else {
                                    selectedTopics.remove(topic['id']);
                                  }
                                }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppText('${pool.length} unique questions available'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    key: ValueKey(count),
                    initialValue: count,
                    decoration: const InputDecoration(
                      labelText: 'Question count',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (var n = 1; n <= 30; n++)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: busy
                        ? null
                        : (value) => setState(() {
                            count = value!;
                            savedIds = null;
                          }),
                  ),
                ] else ...[
                  const AppText(
                    'Your questions are personal content and do not earn progress XP.',
                  ),
                  for (var i = 0; i < authored.length; i++)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText('${i + 1}. ${authored[i]['prompt']}'),
                            if (authored[i]['answerNeedsReview'] == true)
                              const AppText(
                                'Answer needs your confirmation',
                                style: TextStyle(color: Colors.deepOrange),
                              ),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: busy ? null : () => question(i),
                                  child: const AppText('Edit question'),
                                ),
                                TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => setState(
                                          () => authored.removeAt(i),
                                        ),
                                  child: const AppText('Remove question'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: busy || authored.length >= 30
                        ? null
                        : () => question(),
                    icon: const Icon(Icons.add),
                    label: const AppText('Add question'),
                  ),
                ],
                const SizedBox(height: 16),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppText(
                      error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: busy || mode == 'From materials' ? null : save,
                      icon: const Icon(Icons.save_outlined),
                      label: AppText(
                        editing == null ? 'Save quiz' : 'Save changes',
                      ),
                    ),
                    if (editing != null)
                      TextButton(
                        onPressed: busy ? null : reset,
                        child: const AppText('Cancel editing'),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                const AppText(
                  'Saved quizzes',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                if (widget.store.quizzes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: AppText('Your saved quizzes will appear here.'),
                  ),
                for (final quiz in widget.store.quizzes)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quiz['name'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          AppText(
                            '${(quiz['questionIds'] as List).length + (quiz['questions'] as List).length} questions',
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton.tonal(
                                onPressed: busy ? null : () => play(quiz),
                                child: AppText('Play saved quiz'),
                              ),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () {
                                        edit(quiz);
                                        if (MediaQuery.disableAnimationsOf(
                                          context,
                                        )) {
                                          scroll.jumpTo(0);
                                        } else {
                                          scroll.animateTo(
                                            0,
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            curve: Curves.easeOut,
                                          );
                                        }
                                      },
                                child: const AppText('Edit quiz'),
                              ),
                              TextButton(
                                onPressed: busy ? null : () => remove(quiz),
                                child: const AppText('Delete quiz'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({this.question});
  final Map<String, dynamic>? question;
  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  static const detailLabels = {
    'interestingFact': 'Interesting fact',
    'yearDate': 'Year / date',
    'relatedPerson': 'Related person',
    'relatedPlace': 'Related place',
    'hint': 'Hint',
  };
  late final details = {
    for (final field in detailLabels.keys)
      field: TextEditingController(text: widget.question?[field]),
  };
  late int difficulty = widget.question?['difficulty'] ?? 1;
  late final prompt = TextEditingController(text: widget.question?['prompt']);
  late final options = List.generate(
    4,
    (i) => TextEditingController(text: widget.question?['choices'][i]),
  );
  late final explanation = TextEditingController(
    text: widget.question?['explanation'],
  );
  late int? correct = widget.question?['answerMissing'] == true
      ? null
      : widget.question?['correct'] ?? 0;
  String? error;
  @override
  void dispose() {
    prompt.dispose();
    explanation.dispose();
    for (final controller in details.values) {
      controller.dispose();
    }
    for (final c in options) {
      c.dispose();
    }
    super.dispose();
  }

  void save() {
    final question = <String, dynamic>{
      'id':
          widget.question?['id'] ??
          'custom-${DateTime.now().microsecondsSinceEpoch}',
      'category': 'custom',
      'prompt': prompt.text.trim(),
      'choices': options.map((c) => c.text.trim()).toList(),
      'correct': correct,
      'explanation': explanation.text.trim(),
      'source': 'Personal question',
      'kind': 'custom',
      'facts': <dynamic>[],
      'difficulty': difficulty,
      'xpReward': 0,
      'answerNeedsReview': false,
      for (final entry in details.entries)
        entry.key: entry.value.text.trim().isEmpty
            ? null
            : entry.value.text.trim(),
    };
    try {
      CustomQuizStore.validate({
        'id': 'draft',
        'name': 'Draft',
        'questionIds': [],
        'questions': [question],
      });
      Navigator.pop(context, question);
    } on FormatException catch (e) {
      setState(() => error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: AppText(widget.question == null ? 'Add question' : 'Edit question'),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: prompt,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            for (var i = 0; i < 4; i++)
              TextField(
                controller: options[i],
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: 'Answer ${String.fromCharCode(65 + i)}',
                ),
              ),
            DropdownButtonFormField<int>(
              initialValue: correct,
              decoration: const InputDecoration(labelText: 'Correct answer'),
              items: [
                for (var i = 0; i < 4; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text('Answer ${String.fromCharCode(65 + i)}'),
                  ),
              ],
              onChanged: (v) => setState(() => correct = v!),
            ),
            TextField(
              controller: explanation,
              maxLength: 1000,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Explanation (optional)',
              ),
            ),
            if (error != null)
              AppText(error!, style: const TextStyle(color: Colors.red)),
            ExpansionTile(
              title: const AppText('Extra question details'),
              tilePadding: EdgeInsets.zero,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: difficulty,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Difficulty'),
                  ),
                  items: [
                    for (var i = 1; i <= 5; i++)
                      DropdownMenuItem(value: i, child: Text('$i / 5')),
                  ],
                  onChanged: (value) => setState(() => difficulty = value!),
                ),
                for (final entry in details.entries)
                  TextField(
                    controller: entry.value,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: tr(context, detailLabels[entry.key]!),
                    ),
                  ),
                const AppText('XP reward: 0 · Personal questions'),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AppText('Cancel'),
      ),
      FilledButton(onPressed: save, child: const AppText('Save question')),
    ],
  );
}

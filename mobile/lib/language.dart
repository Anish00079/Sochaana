import 'design.dart';
import 'app_audio.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'translations_ne.dart';
import 'account_translations_ne.dart';
import 'leaderboard_translations_ne.dart';
import 'rooms_translations_ne.dart';
import 'guest_translations_ne.dart';
import 'journey_translations_ne.dart';
import 'calendar_dates.dart';
import 'history_translations_ne.dart';

/// Interface and bundled content translations share stable English lookup keys.
class AppLanguage extends ChangeNotifier {
  static Map<String, String> contentTranslations = {};
  static const preferenceKey = 'interfaceLanguage';
  String _code = 'en';
  String get code => _code;
  bool get isNepali => _code == 'ne';
  Locale get locale => Locale(_code);
  bool _saving = false;
  bool get saving => _saving;

  Future<void> restore() async {
    final saved = (await SharedPreferences.getInstance()).getString(
      preferenceKey,
    );
    _code = saved == 'ne' ? 'ne' : 'en';
    notifyListeners();
  }

  Future<void> select(String code) async {
    if (_saving || code == _code || !const ['en', 'ne'].contains(code)) return;
    _saving = true;
    notifyListeners();
    try {
      final saved = await (await SharedPreferences.getInstance()).setString(
        preferenceKey,
        code,
      );
      if (!saved) throw StateError('Could not save language');
      _code = code;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  static AppLanguage? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.notifier;
}

class LanguageScope extends InheritedNotifier<AppLanguage> {
  const LanguageScope({
    super.key,
    required AppLanguage language,
    required super.child,
  }) : super(notifier: language);
}

/// Keep date presentation local to a question, even when answer text is shared.
class HistoryDateScope extends InheritedWidget {
  const HistoryDateScope({
    super.key,
    required this.adOnly,
    required super.child,
  });
  final bool adOnly;
  @override
  bool updateShouldNotify(HistoryDateScope oldWidget) =>
      adOnly != oldWidget.adOnly;
}

String tr(BuildContext context, String text) {
  final translated = AppLanguage.of(context)?.isNepali == true
      ? translateNepali(text)
      : text;
  return context
              .dependOnInheritedWidgetOfExactType<HistoryDateScope>()
              ?.adOnly ==
          true
      ? translated
      : CalendarDates.display(translated);
}

class TranslationNote extends StatelessWidget {
  const TranslationNote({super.key});
  @override
  Widget build(BuildContext context) {
    if (AppLanguage.of(context)?.isNepali != true) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      icon: const Icon(Icons.info_outline, size: 16),
      label: const Text('अनुवादबारे'),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('नेपाली सामग्री'),
          content: const Text(
            'नेपाली पाठ मेसिनको सहयोगमा अनुवाद गरिएको हो। नाम, मिति र उत्तरहरूको जाँच तथा सम्पादकीय सुधार गरिएको छ, तर स्वतन्त्र नेपाली भाषा सम्पादकबाट सम्पूर्ण सामग्रीको समीक्षा भएको छैन। कुनै वाक्य अस्पष्ट भए ENG रोजेर मूल अङ्ग्रेजी पाठसँग तुलना गर्नुहोस्।',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ठीक छ'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Index both spellings so search remains useful when a reader changes language.
String bilingualSearchText(Iterable<String> parts) =>
    parts.expand((s) => [s, translateNepali(s)]).join(' ').toLowerCase();

String translateNepali(String text) {
  final exact =
      historyNepali[text] ??
      guestNepali[text] ??
      leaderboardNepali[text] ??
      roomsNepali[text] ??
      accountNepali[text] ??
      journeyNepali[text] ??
      nepaliStrings[text] ??
      AppLanguage.contentTranslations[text];
  if (exact != null) return exact;
  for (final entry in _patterns) {
    final match = entry.$1.firstMatch(text);
    if (match != null) return entry.$2(match);
  }
  return text;
}

final _patterns = <(RegExp, String Function(RegExpMatch))>[
  (RegExp(r'^Play (.+)$'), (m) => '${translateNepali(m[1]!)} खेल्नुहोस्'),
  (RegExp(r'^(\d+)\. (.+)$'), (m) => '${m[1]}. ${translateNepali(m[2]!)}'),

  (RegExp(r'^Section (\d+) of (\d+)$'), (m) => 'खण्ड ${m[1]} / ${m[2]}'),
  (
    RegExp(r'^(\d+) questions answered correctly$'),
    (m) => '${m[1]} प्रश्नको सही उत्तर',
  ),
  (
    RegExp(r'^(\d+) questions to revisit$'),
    (m) => '${m[1]} प्रश्न दोहोर्‍याउन बाँकी',
  ),
  (
    RegExp(r'^(\d+) of (\d+) answered correctly$'),
    (m) => '${m[2]} मध्ये ${m[1]} को सही उत्तर',
  ),
  (RegExp(r'^(\d+) to revisit$'), (m) => '${m[1]} दोहोर्‍याउन बाँकी'),
  (
    RegExp(r'^Your answer: (.+)$'),
    (m) => 'तपाईंको उत्तर: ${translateNepali(m[1]!)}',
  ),

  (
    RegExp(r'^(\d+) of (\d+) lessons read$'),
    (m) => '${m[2]} मध्ये ${m[1]} पाठ पढिसकियो',
  ),
  (RegExp(r'^(\d+) lessons$'), (m) => '${m[1]} पाठ'),
  (RegExp(r'^(\d+) min read$'), (m) => '${m[1]} मिनेटको पढाइ'),
  (
    RegExp(r'^(\d+) questions • (\d+) chapters • 60% to pass$'),
    (m) => '${m[1]} प्रश्न • ${m[2]} अध्याय • उत्तीर्ण हुन ६०%',
  ),
  (RegExp(r'^QUESTION (\d+) OF (\d+)$'), (m) => 'प्रश्न ${m[1]} / ${m[2]}'),
  (RegExp(r'^QUESTION (\d+)$'), (m) => 'प्रश्न ${m[1]}'),
  (
    RegExp(r'^QUESTION (\d+) · PERSONAL PRACTICE$'),
    (m) => 'प्रश्न ${m[1]} · व्यक्तिगत अभ्यास',
  ),
  (
    RegExp(r'^STUDY CARD (\d+) / (\d+)$'),
    (m) => 'अध्ययन कार्ड ${m[1]} / ${m[2]}',
  ),
  (
    RegExp(r'^Goal: 60% · (\d+) correct to pass$'),
    (m) => 'लक्ष्य: ६०% · उत्तीर्ण हुन ${m[1]} सही उत्तर',
  ),
  (RegExp(r'^(\d+) / (\d+) points$'), (m) => '${m[1]} / ${m[2]} अङ्क'),
  (RegExp(r'^(\d+) in a row!$'), (m) => 'लगातार ${m[1]} सही!'),
  (
    RegExp(r'^Practise (\d+) missed questions?$'),
    (m) => 'छुटेका ${m[1]} प्रश्नको अभ्यास गर्नुहोस्',
  ),
  (
    RegExp(r'^(\d+) of (\d+) correct\. (.+)$'),
    (m) =>
        '${m[2]} मध्ये ${m[1]} सही। ${m[3] == "Keep that curiosity going." ? "जिज्ञासा जगाइराख्नुहोस्।" : "हरेक गल्ती नयाँ कुरा सिक्ने अवसर हो।"}',
  ),
  (
    RegExp(r'^Pass mark: 60% · (\d+) of (\d+) correct$'),
    (m) => 'उत्तीर्णाङ्क: ६०% · ${m[2]} मध्ये ${m[1]} सही चाहिन्छ',
  ),
  (
    RegExp(r'^(\d+) questions · (\d+) mastered$'),
    (m) => '${m[1]} प्रश्न · ${m[2]} सिकिसकेको',
  ),
  (
    RegExp(r'^Show more chapters \((\d+) remaining\)$'),
    (m) => 'थप अध्याय हेर्नुहोस् (${m[1]} बाँकी)',
  ),
  (
    RegExp(r'^(\d+) chapters? · (\d+) questions$'),
    (m) => '${m[1]} अध्याय · ${m[2]} प्रश्न',
  ),
  (RegExp(r'^(\d+) / (\d+) mastered$'), (m) => '${m[1]} / ${m[2]} सिकिसकेको'),
  (RegExp(r'^Saved \((\d+)\)$'), (m) => 'सुरक्षित (${m[1]})'),
  (RegExp(r'^(\d+) facts? to explore$'), (m) => 'खोज्नका लागि ${m[1]} तथ्य'),
  (
    RegExp(r'^(\d+) questions available · No repeats in a round$'),
    (m) => '${m[1]} प्रश्न उपलब्ध · एउटै चरणमा प्रश्न दोहोरिँदैन',
  ),
  (
    RegExp(r'^Personal best: (\d+) correct$'),
    (m) => 'व्यक्तिगत उत्कृष्ट: ${m[1]} सही',
  ),

  (
    RegExp(r'^Try mistakes again \((\d+)\)$'),
    (m) => 'गल्तीहरू फेरि अभ्यास गर्नुहोस् (${m[1]})',
  ),
  (RegExp(r'^Question (\d+) of (\d+)$'), (m) => 'प्रश्न ${m[1]} / ${m[2]}'),
  (RegExp(r'^(\d+) questions$'), (m) => '${m[1]} प्रश्न'),
  (RegExp(r'^(\d+) answered$'), (m) => '${m[1]} उत्तर दिइएको'),
  (RegExp(r'^(\d+) correct$'), (m) => '${m[1]} सही'),
  (RegExp(r'^(\d+) mastered$'), (m) => '${m[1]} सिकिसकेको'),
  (
    RegExp(r'^Your answer: (.+)$'),
    (m) => 'तपाईंको उत्तर: ${translateNepali(m[1]!)}',
  ),
  (
    RegExp(r'^Correct answer: (.+)$'),
    (m) => 'सही उत्तर: ${translateNepali(m[1]!)}',
  ),
  (RegExp(r'^Read (.+)$'), (m) => '${m[1]} पढ्नुहोस्'),
  (
    RegExp(r'^Start (.+) challenge$'),
    (m) => '${translateNepali(m[1]!)} को चुनौती सुरु गर्नुहोस्',
  ),
  (RegExp(r'^(\d+) seconds$'), (m) => '${m[1]} सेकेन्ड'),
  (RegExp(r'^(\d+) minutes?$'), (m) => '${m[1]} मिनेट'),
];

/// A Text equivalent for interface copy. It subscribes directly to the locale,
/// so const widgets and already-open routes update without losing their state.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final translated = tr(context, data);
    final devanagari = RegExp(r'[\u0900-\u097F]').hasMatch(translated);
    return Text(
      translated,
      style: devanagari
          ? (style ?? const TextStyle()).copyWith(
              letterSpacing: 0,
              height: (style?.height ?? 1.5) < 1.4 ? 1.4 : style?.height,
            )
          : style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      semanticsLabel: semanticsLabel == null
          ? null
          : tr(context, semanticsLabel!),
    );
  }
}

/// Language controls share the toolbar with the page title or app logo.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.titleIsHomeLink = false,
  });
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool titleIsHomeLink;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final language = AppLanguage.of(context);
    return AppBar(
      excludeHeaderSemantics: titleIsHomeLink,
      titleSpacing: 12,
      title: title == null
          ? null
          : DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: title!,
            ),
      actions: [
        if (AppAudio.of(context) != null) const AudioButton(),
        if (language != null) LanguageSwitch(language: language),
        ...?actions,
        const SizedBox(width: 4),
      ],
      bottom: bottom,
    );
  }
}

class AudioButton extends StatelessWidget {
  const AudioButton({super.key});
  @override
  Widget build(BuildContext context) {
    final audio = AppAudio.of(context)!;
    return IconButton(
      tooltip: tr(context, 'Answer sounds'),
      icon: Icon(
        audio.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: AnimatedBuilder(
              animation: audio,
              builder: (context, _) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppText(
                            'Answer sounds',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: tr(context, 'Close'),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const AppText(
                      'Short beats for answers and quiet taps while exploring history.',
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const AppText('Play answer sounds'),
                      value: audio.effectsEnabled,
                      onChanged: (value) => audio.configure(effects: value),
                    ),
                    if (audio.error != null) AppText(audio.error!),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({
    super.key,
    required this.language,
    this.selectedColor = AppPalette.primary,
    this.unselectedColor = AppPalette.muted,
  });
  final AppLanguage language;
  final Color selectedColor, unselectedColor;

  Future<void> _select(BuildContext context, String code) async {
    try {
      await language.select(code);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save language. Please try again. / भाषा सुरक्षित भएन। फेरि प्रयास गर्नुहोस्।',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final option in const [
        ('en', 'ENG', 'English'),
        ('ne', 'NEP', 'नेपाली'),
      ]) ...[
        if (option.$1 == 'ne')
          const ExcludeSemantics(
            child: Text(
              '/',
              style: TextStyle(fontSize: 12, color: AppPalette.muted),
            ),
          ),
        Semantics(
          selected: language.code == option.$1,
          child: TextButton(
            key: ValueKey('language-${option.$1}'),
            onPressed: language.saving
                ? null
                : () => _select(context, option.$1),
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: language.code == option.$1
                  ? selectedColor
                  : unselectedColor,
              textStyle: TextStyle(
                fontFamily: 'NotoSans',
                fontSize: 11,
                fontWeight: language.code == option.$1
                    ? FontWeight.w700
                    : FontWeight.w400,
                decoration: language.code == option.$1
                    ? TextDecoration.underline
                    : TextDecoration.none,
                decorationColor: selectedColor,
                decorationThickness: 2,
              ),
            ),
            child: Text(
              option.$2,
              semanticsLabel: option.$3,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    ],
  );
}

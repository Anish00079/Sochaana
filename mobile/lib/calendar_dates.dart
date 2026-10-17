import 'package:nepali_utils/nepali_utils.dart';

/// Presentation only: original question keys, answer order and grading stay stable.
class CalendarDates {
  static final _content = <String>{};
  static final _cache = <String, String>{};
  static final _bsContent = <String>{};

  static void registerQuestions(
    Iterable<Map<String, dynamic>> questions,
    Map<String, String> translations,
  ) {
    _content.clear();
    _cache.clear();
    _bsContent.clear();
    void add(String text) {
      _content.add(text);
      final translated = translations[text];
      if (translated != null) _content.add(translated);
      // Some translations omit a repeated era marker. Preserve the source era.
      final years = RegExp(r'\b\d{4}\b').allMatches(text).toList();
      if (text.contains('BS timeline') ||
          (years.isNotEmpty &&
              years.every(
                (m) => RegExp(r'^\s+BS\b').hasMatch(text.substring(m.end)),
              ))) {
        _bsContent.add(text);
        if (translated != null) _bsContent.add(translated);
      }
    }

    for (final question in questions) {
      for (final field in ['prompt', 'explanation', 'lesson']) {
        final text = question[field];
        if (text is String) add(text);
      }
      final prompt = question['prompt'] as String? ?? '';
      final asksDate = RegExp(
        r'\b(year|date|when|century|period)\b',
        caseSensitive: false,
      ).hasMatch(prompt);
      for (final choice in question['choices'] as List? ?? []) {
        if (choice is! String) continue;
        // Counts, heights and durations are not calendar years.
        if (!asksDate && RegExp(r'^[\d,. ]+$').hasMatch(choice)) continue;
        add(choice);
      }
      for (final fact in question['facts'] as List? ?? []) {
        for (final field in ['text', 'surprise']) {
          final text = fact[field];
          if (text is String) add(text);
        }
      }
    }
  }

  static String display(String text) {
    for (final prefix in [
      'Correct answer: ',
      'Your answer: ',
      'सही उत्तर: ',
      'तपाईंको उत्तर: ',
    ]) {
      if (text.startsWith(prefix)) {
        return '$prefix${display(text.substring(prefix.length))}';
      }
    }
    if (!_content.contains(text)) return text;
    return _cache.putIfAbsent(
      text,
      () => format(text, defaultBs: _bsContent.contains(text)),
    );
  }

  static const _adMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _neMonths = [
    'जनवरी',
    'फेब्रुअरी',
    'मार्च',
    'अप्रिल',
    'मे',
    'जुन',
    'जुलाई',
    'अगस्ट',
    'सेप्टेम्बर',
    'अक्टोबर',
    'नोभेम्बर',
    'डिसेम्बर',
  ];
  static const _bsMonths = [
    'Baisakh',
    'Jestha',
    'Ashadh',
    'Shrawan',
    'Bhadra',
    'Ashwin',
    'Kartik',
    'Mangsir',
    'Poush',
    'Magh',
    'Falgun',
    'Chaitra',
  ];
  static const _bsMonthsNe = [
    'वैशाख',
    'जेठ',
    'असार',
    'साउन',
    'भदौ',
    'असोज',
    'कात्तिक',
    'मंसिर',
    'पुस',
    'माघ',
    'फागुन',
    'चैत',
  ];
  static const _era =
      r'AD|CE|BS|BCE|BC|बीएस|वि\.\s*सं\.?|विक्रम संवत्|ईस्वी|इस्वी|ई\.सं\.?|इसापूर्व|ईसापूर्व';

  static NepaliDateTime _toBs(int year, int month, int day) {
    // Civil dates are not instants. Use UTC day arithmetic with the library's
    // month table, avoiding historical time-zone offsets and DST corrections.
    var remaining = DateTime.utc(
      year,
      month,
      day,
    ).difference(DateTime.utc(1913, 4, 13)).inDays;
    var bsYear = 1970;
    var bsMonth = 1;
    while (remaining >= NepaliDateTime(bsYear).totalDaysInYear) {
      remaining -= NepaliDateTime(bsYear).totalDaysInYear;
      bsYear++;
    }
    while (remaining >= NepaliDateTime(bsYear, bsMonth).totalDays) {
      remaining -= NepaliDateTime(bsYear, bsMonth).totalDays;
      bsMonth++;
    }
    return NepaliDateTime(bsYear, bsMonth, remaining + 1);
  }

  /// Year-only dates deliberately retain a range in the other calendar.
  /// Day conversions use the library's table only for 1913–2043 AD;
  /// older dates retain their original day and an approximate BS year.
  static String format(String original, {bool defaultBs = false}) {
    final nepali = RegExp(r'[\u0900-\u097f]').hasMatch(original);
    final devanagari = RegExp(r'[०-९]').hasMatch(original);
    var text = original.replaceAllMapped(
      RegExp(r'[०-९]'),
      (m) => '${m[0]!.codeUnitAt(0) - 0x0966}',
    );
    final saved = <String>[];
    String hold(String value) {
      saved.add(value);
      // Private-use characters keep generated dates out of subsequent passes.
      return String.fromCharCode(0xe000 + saved.length - 1);
    }

    final adLabel = nepali ? 'ईस्वी (AD)' : 'AD';
    final bsLabel = nepali ? 'वि.सं. (BS)' : 'BS';
    text = text
        .replaceAllMapped(
          RegExp(r'वि\.\s*सं\.?\s*(\d{4})'),
          (m) => '${m[1]} BS',
        )
        .replaceAllMapped(RegExp(r'(\d{4}) सालको BS'), (m) => '${m[1]} BS');

    // Already paired dates must not grow on repeated rendering.
    text = text.replaceAllMapped(
      RegExp(r'\d[^\n;!?]*?\b(?:AD|CE)\s*[/（(][^\n;!?]*?\bBS[）)]?'),
      (m) => hold(m[0]!),
    );
    final months = [
      ..._adMonths,
      ..._neMonths,
      'अगष्ट',
      'सेप्टेम्वर',
    ].join('|');
    int monthNumber(String value) {
      var index = _adMonths.indexWhere(
        (m) => m.toLowerCase() == value.toLowerCase(),
      );
      if (index < 0) index = _neMonths.indexOf(value);
      if (value == 'अगष्ट') index = 7;
      if (value == 'सेप्टेम्वर') index = 8;
      return index + 1;
    }

    String datePair(String source, int year, int month, int day) {
      final date = DateTime(year, month, day);
      if (date.year != year || date.month != month || date.day != day) {
        return hold(source);
      }
      final clean = source.replaceFirst(
        RegExp(r'\s+(?:AD|CE|ईस्वी|इस्वी)$'),
        '',
      );
      if (!date.isBefore(DateTime(1913, 4, 13)) &&
          date.isBefore(DateTime(2044))) {
        final bs = _toBs(year, month, day);
        final names = nepali ? _bsMonthsNe : _bsMonths;
        return hold(
          '$clean $adLabel / ${bs.day} ${names[bs.month - 1]} ${bs.year} $bsLabel',
        );
      }
      // No fabricated historical month/day outside the conversion table.
      final yearText = month < 4
          ? '${year + 56}'
          : month > 4
          ? '${year + 57}'
          : '${year + 56}–${year + 57}';
      return hold(
        '$clean $adLabel / ${nepali ? 'करिब' : 'c.'} $yearText $bsLabel',
      );
    }

    text = text.replaceAllMapped(
      RegExp(
        '(?<![0-9])([0-9]{1,2}) ($months) ([0-9]{4})(?: (AD|CE|ईस्वी|इस्वी))?',
        caseSensitive: false,
      ),
      (m) => datePair(
        m[0]!,
        int.parse(m[3]!),
        monthNumber(m[2]!),
        int.parse(m[1]!),
      ),
    );
    text = text.replaceAllMapped(
      RegExp(
        '($months) ([0-9]{1,2}),? ([0-9]{4})(?: (AD|CE))?',
        caseSensitive: false,
      ),
      (m) => datePair(
        m[0]!,
        int.parse(m[3]!),
        monthNumber(m[1]!),
        int.parse(m[2]!),
      ),
    );
    // Protect BCE dates and quantities, including comma-separated populations.
    text = text.replaceAllMapped(
      RegExp(
        r'\d[\d,.]*(?:\s*[-–/]\s*\d+)?\s*(?:BCE|BC|इसापूर्व|ईसापूर्व|years\b|वर्ष|metres\b|meters\b|m\b|km\b|MW\b|people\b|rupees\b|मिटर|मेगावाट|रुपैयाँ|जना)|(?:इसापूर्व|ईसापूर्व)\s*\d+|\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+\.\d+',
      ),
      (m) => hold(m[0]!),
    );
    text = text.replaceAllMapped(
      RegExp(
        '($months) ([0-9]{4})(?: (AD|CE|ईस्वी|इस्वी))?',
        caseSensitive: false,
      ),
      (m) {
        final year = int.parse(m[2]!);
        final month = monthNumber(m[1]!);
        final bsYear = month < 4
            ? '${year + 56}'
            : month > 4
            ? '${year + 57}'
            : '${year + 56}–${year + 57}';
        return hold('${m[1]} $year $adLabel / $bsYear $bsLabel');
      },
    );
    text = text.replaceAllMapped(
      RegExp(r'सन्\s*(\d{3,4})'),
      (m) => '${m[1]} CE',
    );
    final bsContext = defaultBs || original.contains('BS timeline');
    text = text.replaceAllMapped(
      RegExp(
        '(?<![0-9A-Za-z])([0-9]{3,4})(?:\\s*([-–/])\\s*([0-9]{2,4}))?(?:\\s+($_era))?(?![0-9A-Za-z])',
      ),
      (m) {
        final year = int.parse(m[1]!);
        final era = m[4] ?? '';
        if (era.contains('पूर्व') || era == 'BC' || era == 'BCE') return m[0]!;
        if (era.isEmpty && (year < 1000 || year > 2199)) return m[0]!;
        // Do not interpret a four-digit measurement as a year.
        final before = text.substring(0, m.start);
        if (RegExp(r'(?:Rs\.?|NPR|रु\.?)\s*$').hasMatch(before)) return m[0]!;
        final isBs =
            era == 'BS' ||
            era == 'बीएस' ||
            era.startsWith('वि') ||
            (era.isEmpty && bsContext);
        var end = m[3] == null ? year : int.parse(m[3]!);
        if (m[3]?.length == 2) {
          end += (year ~/ 100) * 100;
          if (end < year) end += 100;
        }
        final yearText = end == year ? '$year' : '$year–$end';
        return isBs
            ? hold('${year - 57}–${end - 56} $adLabel / $yearText $bsLabel')
            : hold('$yearText $adLabel / ${year + 56}–${end + 57} $bsLabel');
      },
    );
    for (var i = 0; i < saved.length; i++) {
      text = text.replaceAll(String.fromCharCode(0xe000 + i), saved[i]);
    }
    if (devanagari) {
      text = text.replaceAllMapped(
        RegExp(r'[0-9]'),
        (m) => String.fromCharCode(0x0966 + int.parse(m[0]!)),
      );
    }
    return text;
  }
}

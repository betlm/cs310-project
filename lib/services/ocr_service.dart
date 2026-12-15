import 'dart:math';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/health_record.dart';

/// What could be read from a photo.
class OcrResult {
  const OcrResult({
    this.title,
    this.date,
    this.type,
    this.notes,
    required this.rawText,
  });

  final String? title;
  final DateTime? date;
  final HealthRecordType? type;
  final String? notes;
  final String rawText;

  bool get isEmpty => rawText.trim().isEmpty;
}

/// Reads text from a photo on the phone (ML Kit, no internet needed)
/// and guesses the date and the record type from it.
class OcrService {
  Future<OcrResult> scan(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final input = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(input);
      return parse(recognized.text);
    } finally {
      await recognizer.close();
    }
  }

  static OcrResult parse(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final folded = _fold(rawText);

    String? title;
    final rest = <String>[];
    for (final line in lines) {
      if (title == null && _letters.allMatches(line).length >= 3) {
        title = line.length > 60 ? line.substring(0, 60) : line;
      } else {
        rest.add(line);
      }
    }

    var notes = rest.join('\n');
    if (notes.length > 400) notes = notes.substring(0, 400);

    return OcrResult(
      title: title,
      date: _findDate(folded),
      type: _findType(folded),
      notes: notes.isEmpty ? null : notes,
      rawText: rawText,
    );
  }

  static final _letters = RegExp(r'\p{L}', unicode: true);

  // Turkish letters -> plain ASCII, then lowercase, so one set of
  // patterns works for both languages.
  static const _foldMap = {
    'İ': 'i',
    'I': 'i',
    'ı': 'i',
    'Ş': 's',
    'ş': 's',
    'Ğ': 'g',
    'ğ': 'g',
    'Ü': 'u',
    'ü': 'u',
    'Ö': 'o',
    'ö': 'o',
    'Ç': 'c',
    'ç': 'c',
    'Â': 'a',
    'â': 'a',
    'Î': 'i',
    'î': 'i',
    'Û': 'u',
    'û': 'u',
  };

  static String _fold(String text) {
    final buffer = StringBuffer();
    for (final ch in text.split('')) {
      buffer.write(_foldMap[ch] ?? ch);
    }
    return buffer.toString().toLowerCase();
  }

  // ---------------------------------------------------------------- date

  static const _months = <String, int>{
    'ocak': 1,
    'oca': 1,
    'january': 1,
    'jan': 1,
    'subat': 2,
    'sub': 2,
    'february': 2,
    'feb': 2,
    'mart': 3,
    'mar': 3,
    'march': 3,
    'nisan': 4,
    'nis': 4,
    'april': 4,
    'apr': 4,
    'mayis': 5,
    'may': 5,
    'haziran': 6,
    'haz': 6,
    'june': 6,
    'jun': 6,
    'temmuz': 7,
    'tem': 7,
    'july': 7,
    'jul': 7,
    'agustos': 8,
    'agu': 8,
    'august': 8,
    'aug': 8,
    'eylul': 9,
    'eyl': 9,
    'september': 9,
    'sept': 9,
    'sep': 9,
    'ekim': 10,
    'eki': 10,
    'october': 10,
    'oct': 10,
    'kasim': 11,
    'kas': 11,
    'november': 11,
    'nov': 11,
    'aralik': 12,
    'ara': 12,
    'december': 12,
    'dec': 12,
  };

  static DateTime? _findDate(String text) {
    final found = <DateTime>[];

    // 2026-03-12
    final iso = RegExp(r'(?<!\d)(\d{4})\s*-\s*(\d{1,2})\s*-\s*(\d{1,2})(?!\d)');
    for (final m in iso.allMatches(text)) {
      final d = _build(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        int.parse(m.group(3)!),
      );
      if (d != null) found.add(d);
    }

    // 12 Mart 2026 / 12 March 2026 (a one-letter OCR mistake is tolerated)
    final named = RegExp(
      r'(?<!\d)(\d{1,2})\.?\s*([a-z]{3,10})\.?\s*,?\s*(\d{4})(?!\d)',
    );
    for (final m in named.allMatches(text)) {
      final month = _monthFor(m.group(2)!);
      if (month == null) continue;
      final d = _build(
        int.parse(m.group(3)!),
        month,
        int.parse(m.group(1)!),
      );
      if (d != null) found.add(d);
    }

    // 12.03.2026 / 12/03/26 (day first)
    final numeric = RegExp(
      r'(?<!\d)(\d{1,2})\s*[./-]\s*(\d{1,2})\s*[./-]\s*(\d{4}|\d{2})(?!\d)',
    );
    for (final m in numeric.allMatches(text)) {
      var year = int.parse(m.group(3)!);
      if (year < 100) year += 2000;
      final d = _build(
        year,
        int.parse(m.group(2)!),
        int.parse(m.group(1)!),
      );
      if (d != null) found.add(d);
    }

    if (found.isEmpty) return null;

    // Vaccination cards also list the NEXT due date (in the future).
    // Use the most recent date that is not in the future.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final past = found.where((d) => !d.isAfter(today)).toList()..sort();
    if (past.isNotEmpty) return past.last;

    // Everything is in the future: take the nearest one.
    found.sort();
    return found.first;
  }

  static DateTime? _build(int year, int month, int day) {
    if (year < 2000 || year > 2100) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    // Rejects things like 31 February (DateTime would roll over)
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  static int? _monthFor(String word) {
    final exact = _months[word];
    if (exact != null) return exact;
    if (word.length < 4) return null;
    for (final entry in _months.entries) {
      final name = entry.key;
      if (name.length < 5) continue;
      if ((name.length - word.length).abs() > 1) continue;
      if (_distance(name, word) <= 1) return entry.value;
    }
    return null;
  }

  static int _distance(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0);
      current[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        current[j] = min(
          min(prev[j] + 1, current[j - 1] + 1),
          prev[j - 1] + cost,
        );
      }
      prev = current;
    }
    return prev[b.length];
  }

  // ---------------------------------------------------------------- type

  // The first type that matches wins, so the specific ones come first
  // and the generic "vet visit" comes last (every vet stamp says "vet").
  static final _typePatterns = <HealthRecordType, RegExp>{
    HealthRecordType.parasiteTreatment: RegExp(
      r'parazit|parasit|\bpire\b|\bkene\b|\btick\b|\bflea\b|deworm|kurt dusur',
    ),
    HealthRecordType.vaccination: RegExp(
      r'\basi(si|lama|lar)?\b|vaccin|kuduz|rabies|dhpp|bordetella|\bkarma\b',
    ),
    HealthRecordType.medication: RegExp(
      r'\bilac|tablet|\bmg\b|antibiyotik|surup|medication|\bdose\b|\bdoz\b',
    ),
    HealthRecordType.checkUp: RegExp(r'check-?up|kontrol|genel muayene'),
    HealthRecordType.feedingNote: RegExp(
      r'\bmama\b|beslen|diyet|\bfood\b|\bdiet\b',
    ),
    HealthRecordType.vetVisit: RegExp(
      r'veteriner|veterinar|klinik|muayene|\bvet\b|clinic|hastane',
    ),
  };

  static HealthRecordType? _findType(String text) {
    for (final entry in _typePatterns.entries) {
      if (entry.value.hasMatch(text)) return entry.key;
    }
    return null;
  }
}
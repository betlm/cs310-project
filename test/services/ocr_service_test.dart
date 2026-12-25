import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/health_record.dart';
import 'package:cs310_project/services/ocr_service.dart';

void main() {
  group('OcrService.parse', () {
    test('empty text gives an empty result and does not crash', () {
      final r = OcrService.parse('');

      expect(r.isEmpty, isTrue);
      expect(r.title, isNull);
      expect(r.date, isNull);
      expect(r.type, isNull);
      expect(r.notes, isNull);
    });

    test('first line with letters becomes the title, the rest the notes', () {
      final r = OcrService.parse('12\nHappy Paws Clinic\nBuddy the dog');

      expect(r.title, 'Happy Paws Clinic');
      expect(r.notes, '12\nBuddy the dog');
    });

    test('a very long title is cut to 60 characters', () {
      final r = OcrService.parse('A' * 100);

      expect(r.title!.length, 60);
    });

    test('reads a day.month.year date', () {
      final r = OcrService.parse('Vet card\n12.03.2026');

      expect(r.date, DateTime(2026, 3, 12));
    });

    test('reads an ISO date', () {
      final r = OcrService.parse('Vet card 2026-03-12');

      expect(r.date, DateTime(2026, 3, 12));
    });

    test('reads a Turkish month name', () {
      final r = OcrService.parse('Kontrol 12 Mart 2026');

      expect(r.date, DateTime(2026, 3, 12));
    });

    test('tolerates a one-letter OCR mistake in the month name', () {
      final r = OcrService.parse('Kontrol 12 Nisam 2026');

      expect(r.date, DateTime(2026, 4, 12));
    });

    test('rejects an impossible date', () {
      final r = OcrService.parse('Vet card 31.02.2026');

      expect(r.date, isNull);
    });

    test('with a past and a future date it picks the past one', () {
      final r = OcrService.parse('Son asi 12.03.2026\nSonraki asi 12.03.2099');

      expect(r.date, DateTime(2026, 3, 12));
    });

    test('recognises a vaccination with Turkish capital letters', () {
      final r = OcrService.parse('KUDUZ AŞISI');

      expect(r.type, HealthRecordType.vaccination);
    });

    test('parasite words win over the generic vet words', () {
      final r = OcrService.parse('Veteriner kliniği\nKene ve pire damlası');

      expect(r.type, HealthRecordType.parasiteTreatment);
    });

    test('a vet stamp alone is a vet visit', () {
      final r = OcrService.parse('Veteriner Kliniği');

      expect(r.type, HealthRecordType.vetVisit);
    });

    test('text with no known words has no type', () {
      final r = OcrService.parse('Hello world');

      expect(r.type, isNull);
    });
  });
}
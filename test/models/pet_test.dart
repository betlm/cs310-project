import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cs310_project/models/pet.dart';

void main() {
  group('Pet.fromMap', () {
    test('uses safe defaults when every field is missing', () {
      final pet = Pet.fromMap('p1', <String, dynamic>{});

      expect(pet.id, 'p1');
      expect(pet.name, '');
      expect(pet.species, PetSpecies.cat);
      expect(pet.sex, PetSex.unknown);
      expect(pet.breed, isNull);
      expect(pet.birthDate, isNull);
      expect(pet.weightKg, isNull);
      expect(pet.photoBytes, isNull);
    });

    test('falls back to defaults for unknown species and sex text', () {
      final pet = Pet.fromMap('p1', {
        'name': 'Casper',
        'species': 'dragon',
        'sex': 'other',
      });

      expect(pet.species, PetSpecies.cat);
      expect(pet.sex, PetSex.unknown);
    });

    test('accepts a weight stored as a whole number', () {
      final pet = Pet.fromMap('p1', {'name': 'Casper', 'weightKg': 5});

      expect(pet.weightKg, 5.0);
    });

    test('broken photo text means no photo instead of a crash', () {
      final pet = Pet.fromMap('p1', {
        'name': 'Casper',
        'photoData': 'this is not base64!!',
      });

      expect(pet.photoBytes, isNull);
    });
  });

  group('Pet toMap / fromMap', () {
    test('a saved pet comes back unchanged', () {
      final original = Pet(
        id: 'p1',
        name: 'Casper',
        species: PetSpecies.cat,
        breed: 'British Shorthair',
        birthDate: DateTime(2022, 4, 10),
        sex: PetSex.male,
        weightKg: 4.8,
        microchipNumber: '123456',
        tagInfo: 'Blue collar',
        photoBytes: Uint8List.fromList([1, 2, 3, 4]),
      );

      final map = original.toMap();
      expect(map['species'], 'cat');
      expect(map['sex'], 'male');
      expect(map['birthDate'], isA<Timestamp>());
      expect(map['photoData'], isA<String>());
      expect(map.containsKey('id'), isFalse);

      final copy = Pet.fromMap('p1', map);
      expect(copy.name, 'Casper');
      expect(copy.species, PetSpecies.cat);
      expect(copy.breed, 'British Shorthair');
      expect(copy.birthDate, DateTime(2022, 4, 10));
      expect(copy.sex, PetSex.male);
      expect(copy.weightKg, 4.8);
      expect(copy.microchipNumber, '123456');
      expect(copy.tagInfo, 'Blue collar');
      expect(copy.photoBytes, [1, 2, 3, 4]);
    });

    test('the approximate age year is saved and read back', () {
      const original = Pet(
        id: 'p1',
        name: 'Maviş',
        species: PetSpecies.bird,
        approximateAgeYears: 3,
        approximateAgeYear: 2026,
      );

      final copy = Pet.fromMap('p1', original.toMap());

      expect(copy.approximateAgeYears, 3);
      expect(copy.approximateAgeYear, 2026);
    });
  });

  group('Pet helpers', () {
    test('age comes from the approximate age when there is no birth date',
        () {
      const pet = Pet(
        id: 'p1',
        name: 'Maviş',
        species: PetSpecies.bird,
        approximateAgeYears: 2,
      );

      expect(pet.ageInYears, 2);
    });

    test('approximate age grows by one every year after it was entered', () {
      final pet = Pet(
        id: 'p1',
        name: 'Maviş',
        species: PetSpecies.bird,
        approximateAgeYears: 3,
        approximateAgeYear: DateTime.now().year - 2,
      );

      expect(pet.ageInYears, 5);
    });

    test('approximate age entered this year stays the same', () {
      final pet = Pet(
        id: 'p1',
        name: 'Maviş',
        species: PetSpecies.bird,
        approximateAgeYears: 3,
        approximateAgeYear: DateTime.now().year,
      );

      expect(pet.ageInYears, 3);
    });

    test('approximate age never goes down if the year is in the future', () {
      final pet = Pet(
        id: 'p1',
        name: 'Maviş',
        species: PetSpecies.bird,
        approximateAgeYears: 3,
        approximateAgeYear: DateTime.now().year + 1,
      );

      expect(pet.ageInYears, 3);
    });
    test('age is calculated from the birth date', () {
      // 1 January is never later than today, so the birthday has passed.
      final birth = DateTime(DateTime.now().year - 3, 1, 1);
      final pet = Pet(
        id: 'p1',
        name: 'Casper',
        species: PetSpecies.cat,
        birthDate: birth,
        approximateAgeYears: 10,
      );

      expect(pet.ageInYears, 3);
    });

    test('without a photo the default image of the species is used', () {
      const pet = Pet(id: 'p1', name: 'Rex', species: PetSpecies.dog);

      expect(pet.avatarPath, 'assets/images/default-dog.png');
      expect(pet.avatarImage, isA<AssetImage>());
    });

    test('with a photo the photo is used', () {
      final pet = Pet(
        id: 'p1',
        name: 'Rex',
        species: PetSpecies.dog,
        photoBytes: Uint8List.fromList([1, 2, 3]),
      );

      expect(pet.avatarImage, isA<MemoryImage>());
    });
  });
}
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
/// The species options shown as cards in the Create / edit pet form.
enum PetSpecies { cat, dog, bird, fish, rabbit, hamster }

/// Sex options for a pet and "unknown" is the default.
enum PetSex { male, female, unknown }

/// A single pet profile. stored at users/{uid}/pets/{id} in Firestore
///
/// Only name and species are required; every other field is optional,matching the wireframe's Create / edit pet form.
class Pet {
  final String id;
  final String name;
  final PetSpecies species;
  final String? breed;
  final DateTime? birthDate;
  final int? approximateAgeYears;
  /// The year the approximate age was entered. The age grows by one
  /// every 1 January after that. Null for pets saved before this field.
  final int? approximateAgeYear;
  final PetSex sex;
  final double? weightKg;
  final String? microchipNumber;
  final String? tagInfo;
  final String? avatarAsset; // local image, 
  /// Profile photo picked in the pet form (small JPEG bytes).
  /// Saved in Firestore as base64 text, so it shows on every device.
  final Uint8List? photoBytes;

  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.breed,
    this.birthDate,
    this.approximateAgeYears,
    this.approximateAgeYear,
    this.sex = PetSex.unknown,
    this.weightKg,
    this.microchipNumber,
    this.tagInfo,
    this.avatarAsset,
    this.photoBytes,
  });


  // ---------- Firestore ----------

  /// Converts the pet to a map for Firestore
  /// The id is not stored inside the map: it is the document id
  /// Enums are saved as text ('cat', 'female') and dates as Timestamp
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'species': species.name,
      'breed': breed,
      'birthDate': birthDate == null ? null : Timestamp.fromDate(birthDate!),
      'approximateAgeYears': approximateAgeYears,
      'approximateAgeYear': approximateAgeYear,
      'sex': sex.name,
      'weightKg': weightKg,
      'microchipNumber': microchipNumber,
      'tagInfo': tagInfo,
      'avatarAsset': avatarAsset,
      'photoData': photoBytes == null ? null : base64Encode(photoBytes!),
    };
  }
  /// Builds a pet from a Firestore document.
 factory Pet.fromMap(String id, Map<String, dynamic> map) {
    return Pet(
      id: id,
      name: map['name'] as String? ?? '',
      species: _speciesFrom(map['species']),
      breed: map['breed'] as String?,
      birthDate: (map['birthDate'] as Timestamp?)?.toDate(),
      approximateAgeYears: (map['approximateAgeYears'] as num?)?.toInt(),
      approximateAgeYear: (map['approximateAgeYear'] as num?)?.toInt(),
      sex: _sexFrom(map['sex']),
      // Firestore may return 5 (int) instead of 5.0 (double)
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      microchipNumber: map['microchipNumber'] as String?,
      tagInfo: map['tagInfo'] as String?,
      avatarAsset: map['avatarAsset'] as String?,
      photoBytes: _photoFrom(map['photoData']),
    );
  }

  /// Text from Firestore -> PetSpecies. Unknown text becomes cat.
  static PetSpecies _speciesFrom(Object? value) {
    return PetSpecies.values.firstWhere(
      (s) => s.name == value,
      orElse: () => PetSpecies.cat,
    );
  }
  /// Text from Firestore -> PetSex. Unknown text becomes unknown.
  static PetSex _sexFrom(Object? value) {
    return PetSex.values.firstWhere(
      (s) => s.name == value,
      orElse: () => PetSex.unknown,
    );
  }

  /// base64 text from Firestore -> photo bytes. Broken text = no photo.
  static Uint8List? _photoFrom(Object? value) {
    if (value is! String || value.isEmpty) return null;
    try {
      return base64Decode(value);
    } catch (e) {
      return null;
    }
  }
  // ---------- UI ----------

  /// Age in whole years, calculated from the birth date if it exists,
  /// otherwise taken from the approximate age
  int? get ageInYears {
    if (birthDate != null) {
      final now = DateTime.now();
      int age = now.year - birthDate!.year;
      // Subtract one year if this year's birthday hasn't happened yet
      if (now.month < birthDate!.month ||
          (now.month == birthDate!.month && now.day < birthDate!.day)) {
        age--;
      }
      return age;
    }
    final age = approximateAgeYears;
    if (age == null) return null;
    final enteredYear = approximateAgeYear;
    // Old pets without the year keep the number that was entered.
    if (enteredYear == null) return age;
    // One more year on every 1 January after the age was entered.
    final yearsPassed = DateTime.now().year - enteredYear;
    return yearsPassed > 0 ? age + yearsPassed : age;
  }

    /// Local image to show for this pet.
  ///
  /// Uses [avatarAsset] if one was chosen, otherwise the default image for
  /// the species (e.g. 'assets/images/default-cat.png').
  String get avatarPath =>
      avatarAsset ?? 'assets/images/default-${species.name}.png';

  
  /// Image to show in avatars: the picked photo if there is one otherwise the local avatar image.
  ImageProvider get avatarImage {
    if (photoBytes != null) {
      return MemoryImage(photoBytes!);
    }
    return AssetImage(avatarPath);
  }
}

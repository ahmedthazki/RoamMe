
import 'package:flutter/material.dart';
import 'database_helper.dart';

class SavedPlaces {
  static final ValueNotifier<List<Map<String, String>>> places =
  ValueNotifier([]);

  // LOAD SAVED PLACES FROM SQLITE
  static Future<void> loadPlaces() async {
    final savedData =
    await DatabaseHelper.instance.getSavedPlaces();

    places.value = savedData.map((place) {
      final imageUrl =
          place['image_url']?.toString() ?? '';

      return {
        'name': place['name']?.toString() ?? '',
        'district': place['district']?.toString() ?? '',
        'category': place['category']?.toString() ?? '',
        'description': place['description']?.toString() ?? '',
        'image_url': imageUrl,
      };
    }).toList();
  }

  // CHECK WHETHER A PLACE IS SAVED
  static bool isSaved(String name) {
    return places.value.any(
          (place) => place['name'] == name,
    );
  }

  // SAVE OR REMOVE A PLACE
  static Future<void> toggle(
      Map<String, String> place,
      ) async {
    final name = place['name'];

    if (name == null || name.trim().isEmpty) return;

    final updatedPlaces =
    List<Map<String, String>>.from(places.value);

    final index = updatedPlaces.indexWhere(
          (item) => item['name'] == name,
    );

    if (index >= 0) {
      // REMOVE SAVED PLACE
      await DatabaseHelper.instance.deletePlace(name);

      updatedPlaces.removeAt(index);
    } else {
      // SAVE PLACE INCLUDING IMAGE URL
      final imageUrl =
          place['image_url'] ??
              place['image'] ??
              '';

      final normalizedPlace = {
        'name': name,
        'district':
        place['district'] ?? place['location'] ?? '',
        'category': place['category'] ?? '',
        'description': place['description'] ?? '',
        'image_url': imageUrl,
      };

      await DatabaseHelper.instance.insertPlace(
        normalizedPlace,
      );

      updatedPlaces.add(normalizedPlace);
    }

    places.value = updatedPlaces;
  }

  // REMOVE PLACE
  static Future<void> remove(String name) async {
    await DatabaseHelper.instance.deletePlace(name);

    final updatedPlaces =
    List<Map<String, String>>.from(places.value);

    updatedPlaces.removeWhere(
          (place) => place['name'] == name,
    );

    places.value = updatedPlaces;
  }
}

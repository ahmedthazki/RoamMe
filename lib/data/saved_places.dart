import 'package:flutter/material.dart';
import 'database_helper.dart';

class SavedPlaces {
  static final ValueNotifier<List<Map<String, String>>> places =
  ValueNotifier<List<Map<String, String>>>([]);

  // ==========================================
  // LOAD SAVED PLACES FROM SQLITE
  // ==========================================

  static Future<void> loadPlaces() async {
    try {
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
          'image': imageUrl,
          'image_url': imageUrl,
        };
      }).toList();

      debugPrint('Saved Places loaded from SQLite.');
    } catch (e) {
      debugPrint('Saved Places loading error: $e');
    }
  }

  // ==========================================
  // CHECK WHETHER A PLACE IS SAVED
  // ==========================================

  static bool isSaved(String name) {
    return places.value.any(
          (place) => place['name'] == name,
    );
  }

  // ==========================================
  // SAVE OR REMOVE A PLACE
  // ==========================================

  static Future<void> toggle(
      Map<String, String> place,
      ) async {
    final name = place['name'];

    if (name == null || name.trim().isEmpty) {
      return;
    }

    final updatedPlaces =
    List<Map<String, String>>.from(places.value);

    final index = updatedPlaces.indexWhere(
          (item) => item['name'] == name,
    );

    try {
      if (index >= 0) {
        // REMOVE SAVED PLACE

        await DatabaseHelper.instance.deletePlace(name);

        updatedPlaces.removeAt(index);
      } else {
        // SAVE PLACE TO SQLITE

        final imageUrl =
            place['image_url'] ??
                place['image'] ??
                '';

        final normalizedPlace = <String, String>{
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

        updatedPlaces.add({
          ...normalizedPlace,
          'image': imageUrl,
        });
      }

      places.value = updatedPlaces;

      debugPrint('Saved Places updated successfully.');
    } catch (e) {
      debugPrint('Saved Places update error: $e');

      rethrow;
    }
  }

  // ==========================================
  // REMOVE PLACE
  // ==========================================

  static Future<void> remove(String name) async {
    try {
      await DatabaseHelper.instance.deletePlace(name);

      final updatedPlaces =
      List<Map<String, String>>.from(places.value);

      updatedPlaces.removeWhere(
            (place) => place['name'] == name,
      );

      places.value = updatedPlaces;

      debugPrint('$name removed from Saved Places.');
    } catch (e) {
      debugPrint('Remove Saved Place error: $e');

      rethrow;
    }
  }
}
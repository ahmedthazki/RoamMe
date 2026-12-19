import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance =
  DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  // ==========================================
  // INITIALISE DATABASE
  // ==========================================

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'roam_me.db');

    return openDatabase(
      path,
      version: 7,

      onCreate: (db, version) async {
        await _createSavedPlacesTable(db);
        await _createTripsTable(db);
        await _createReviewsTable(db);
        await _createDestinationsTable(db);
      },

      onUpgrade: (db, oldVersion, newVersion) async {

        // VERSION 2: Update Saved Places table
        if (oldVersion < 2) {
          final tables = await db.rawQuery(
            "SELECT name FROM sqlite_master "
                "WHERE type='table' AND name='saved_places'",
          );

          if (tables.isEmpty) {
            await _createSavedPlacesTable(db);
          } else {
            final columns = await db.rawQuery(
              'PRAGMA table_info(saved_places)',
            );

            final columnNames =
            columns.map((column) => column['name']).toList();

            if (columnNames.contains('location') &&
                !columnNames.contains('district')) {
              await db.execute(
                'ALTER TABLE saved_places '
                    'RENAME COLUMN location TO district',
              );
            }
          }
        }

        // VERSION 3: Create Trips table
        if (oldVersion < 3) {
          await _createTripsTable(db);
        }

        // VERSION 4: Add backend synchronisation fields
        if (oldVersion < 4) {
          final columns = await db.rawQuery(
            'PRAGMA table_info(trips)',
          );

          final columnNames =
          columns.map((column) => column['name']).toList();

          if (!columnNames.contains('server_id')) {
            await db.execute(
              'ALTER TABLE trips ADD COLUMN server_id TEXT',
            );
          }

          if (!columnNames.contains('is_deleted')) {
            await db.execute(
              'ALTER TABLE trips ADD COLUMN '
                  'is_deleted INTEGER NOT NULL DEFAULT 0',
            );
          }
        }

        // VERSION 5: Create Destination Reviews table
        if (oldVersion < 5) {
          await _createReviewsTable(db);
        }

        // VERSION 6: Add image URL to Saved Places
        if (oldVersion < 6) {
          final tables = await db.rawQuery(
            "SELECT name FROM sqlite_master "
                "WHERE type='table' AND name='saved_places'",
          );

          if (tables.isEmpty) {
            await _createSavedPlacesTable(db);
          } else {
            final columns = await db.rawQuery(
              'PRAGMA table_info(saved_places)',
            );

            final columnNames =
            columns.map((column) => column['name']).toList();

            if (!columnNames.contains('image_url')) {
              await db.execute(
                "ALTER TABLE saved_places "
                    "ADD COLUMN image_url TEXT NOT NULL DEFAULT ''",
              );
            }
          }
        }

        // VERSION 7: Create Offline Destinations Cache
        if (oldVersion < 7) {
          await _createDestinationsTable(db);
        }
      },
    );
  }

  // ==========================================
  // CREATE DATABASE TABLES
  // ==========================================

  // SAVED PLACES TABLE
  Future<void> _createSavedPlacesTable(Database db) async {
    await db.execute('''
      CREATE TABLE saved_places (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        district TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        image_url TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  // TRIPS TABLE
  Future<void> _createTripsTable(Database db) async {
    await db.execute('''
      CREATE TABLE trips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id TEXT,
        destination TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        budget REAL NOT NULL,
        activities TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
  }

  // DESTINATION REVIEWS TABLE
  Future<void> _createReviewsTable(Database db) async {
    await db.execute('''
      CREATE TABLE destination_reviews (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        destination_name TEXT NOT NULL,
        user_name TEXT NOT NULL DEFAULT 'Guest',
        rating INTEGER NOT NULL CHECK(rating >= 1 AND rating <= 5),
        review TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  // OFFLINE DESTINATIONS TABLE
  Future<void> _createDestinationsTable(Database db) async {
    await db.execute('''
      CREATE TABLE destinations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        district TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        image_url TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  // ==========================================
  // SAVED PLACES CRUD
  // ==========================================

  // CREATE
  Future<int> insertPlace(Map<String, String> place) async {
    final db = await database;

    return db.insert(
      'saved_places',
      place,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // READ
  Future<List<Map<String, dynamic>>> getSavedPlaces() async {
    final db = await database;

    return db.query(
      'saved_places',
      orderBy: 'id DESC',
    );
  }

  // DELETE
  Future<int> deletePlace(String name) async {
    final db = await database;

    return db.delete(
      'saved_places',
      where: 'name = ?',
      whereArgs: [name],
    );
  }

  // ==========================================
  // OFFLINE DESTINATIONS CACHE
  // ==========================================

  // SAVE DESTINATIONS LOCALLY
  Future<void> cacheDestinations(
      List<Map<String, dynamic>> destinations,
      ) async {
    final db = await database;

    final batch = db.batch();

    for (final destination in destinations) {
      batch.insert(
        'destinations',
        {
          'name': destination['name']?.toString() ?? '',
          'district': destination['district']?.toString() ??
              destination['location']?.toString() ??
              '',
          'category': destination['category']?.toString() ?? '',
          'description': destination['description']?.toString() ?? '',
          'image_url': destination['image_url']?.toString() ??
              destination['image']?.toString() ??
              '',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  // GET LOCALLY STORED DESTINATIONS
  Future<List<Map<String, dynamic>>> getCachedDestinations() async {
    final db = await database;

    return db.query(
      'destinations',
      orderBy: 'name ASC',
    );
  }

  // CHECK WHETHER DESTINATIONS ARE CACHED
  Future<bool> hasCachedDestinations() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM destinations',
    );

    final count = result.first['total'] as int;

    return count > 0;
  }

  // DELETE DESTINATION CACHE
  Future<int> clearCachedDestinations() async {
    final db = await database;

    return db.delete('destinations');
  }

  // ==========================================
  // TRIP PLANNER CRUD
  // ==========================================

  // CREATE TRIP
  Future<int> insertTrip(Map<String, dynamic> trip) async {
    final db = await database;

    return db.insert(
      'trips',
      {
        ...trip,
        'sync_status': 'pending',
        'is_deleted': 0,
      },
    );
  }

  // READ TRIPS
  Future<List<Map<String, dynamic>>> getTrips() async {
    final db = await database;

    return db.query(
      'trips',
      where: 'is_deleted = ?',
      whereArgs: [0],
      orderBy: 'start_date ASC',
    );
  }

  // UPDATE TRIP
  Future<int> updateTrip(
      int id,
      Map<String, dynamic> trip,
      ) async {
    final db = await database;

    return db.update(
      'trips',
      {
        ...trip,
        'sync_status': 'pending',
      },
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
  }

  // SOFT DELETE TRIP
  Future<int> deleteTrip(int id) async {
    final db = await database;

    return db.update(
      'trips',
      {
        'is_deleted': 1,
        'sync_status': 'pending_delete',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // BACKEND SYNCHRONISATION
  // ==========================================

  // GET PENDING TRIPS
  Future<List<Map<String, dynamic>>> getPendingTrips() async {
    final db = await database;

    return db.query(
      'trips',
      where: 'sync_status = ? AND is_deleted = ?',
      whereArgs: ['pending', 0],
    );
  }

  // GET PENDING DELETE TRIPS
  Future<List<Map<String, dynamic>>> getPendingDeleteTrips() async {
    final db = await database;

    return db.query(
      'trips',
      where: 'sync_status = ? AND is_deleted = ?',
      whereArgs: ['pending_delete', 1],
    );
  }

  // MARK TRIP AS SYNCED
  Future<int> markTripSynced(
      int id,
      String serverId,
      ) async {
    final db = await database;

    return db.update(
      'trips',
      {
        'server_id': serverId,
        'sync_status': 'synced',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // MARK TRIP FOR REMOTE DELETION
  Future<int> markTripPendingDelete(int id) async {
    final db = await database;

    return db.update(
      'trips',
      {
        'is_deleted': 1,
        'sync_status': 'pending_delete',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // REMOVE AFTER SUCCESSFUL REMOTE DELETION
  Future<int> removeSyncedDeletedTrip(int id) async {
    final db = await database;

    return db.delete(
      'trips',
      where: 'id = ? AND is_deleted = 1',
      whereArgs: [id],
    );
  }

  // ==========================================
  // DESTINATION REVIEWS CRUD
  // ==========================================

  // CREATE REVIEW
  Future<int> insertReview(Map<String, dynamic> review) async {
    final db = await database;

    return db.insert(
      'destination_reviews',
      {
        ...review,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  // READ REVIEWS BY DESTINATION
  Future<List<Map<String, dynamic>>> getReviewsByDestination(
      String destinationName,
      ) async {
    final db = await database;

    return db.query(
      'destination_reviews',
      where: 'destination_name = ?',
      whereArgs: [destinationName],
      orderBy: 'id DESC',
    );
  }

  // GET AVERAGE RATING
  Future<double> getAverageRating(String destinationName) async {
    final db = await database;

    final result = await db.rawQuery(
      '''
      SELECT AVG(rating) AS average_rating
      FROM destination_reviews
      WHERE destination_name = ?
      ''',
      [destinationName],
    );

    return (result.first['average_rating'] as num?)?.toDouble() ?? 0.0;
  }

  // UPDATE REVIEW
  Future<int> updateReview(
      int id,
      Map<String, dynamic> review,
      ) async {
    final db = await database;

    return db.update(
      'destination_reviews',
      review,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE REVIEW
  Future<int> deleteReview(int id) async {
    final db = await database;

    return db.delete(
      'destination_reviews',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
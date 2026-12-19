
import 'package:dio/dio.dart';

import '../data/database_helper.dart';
import 'api_service.dart';

class TripSyncService {
  final ApiService _api = ApiService();
  final DatabaseHelper _db = DatabaseHelper.instance;

  Future<void> syncAllTrips() async {
    final errors = <String>[];

    await _syncPendingTrips(errors);
    await _syncDeletedTrips(errors);

    if (errors.isNotEmpty) {
      throw Exception(
        'Some trips could not be synchronised:\n'
            '${errors.join('\n')}',
      );
    }
  }

  // Upload new trips and update existing trips.
  Future<void> _syncPendingTrips(List<String> errors) async {
    final pendingTrips = await _db.getPendingTrips();

    for (final trip in pendingTrips) {
      try {
        final localId = trip['id'] as int;
        final serverId = trip['server_id']?.toString();

        final tripData = <String, dynamic>{
          'destination': trip['destination'],
          'start_date': trip['start_date'],
          'end_date': trip['end_date'],
          'budget': trip['budget'],
          'activities': trip['activities'],
        };

        if (serverId == null || serverId.isEmpty) {
          // Create a new trip in MongoDB.
          final response = await _api.post(
            '/api/trips',
            tripData,
          );

          if (response.data is! Map) {
            throw Exception('Invalid server response.');
          }

          final responseData = response.data['data'];

          if (responseData is! Map ||
              responseData['_id'] == null) {
            throw Exception(
              'Server did not return a valid trip ID.',
            );
          }

          final newServerId =
          responseData['_id'].toString();

          await _db.markTripSynced(
            localId,
            newServerId,
          );
        } else {
          // Update an existing MongoDB trip.
          await _api.put(
            '/api/trips/$serverId',
            tripData,
          );

          await _db.markTripSynced(
            localId,
            serverId,
          );
        }
      } catch (e) {
        final message =
            'Trip "${trip['destination']}": $e';

        errors.add(message);
        print('TRIP SYNC ERROR: $message');
      }
    }
  }

  // Delete trips from MongoDB.
  Future<void> _syncDeletedTrips(List<String> errors) async {
    final deletedTrips = await _db.getPendingDeleteTrips();

    for (final trip in deletedTrips) {
      try {
        final localId = trip['id'] as int;
        final serverId = trip['server_id']?.toString();

        if (serverId != null && serverId.isNotEmpty) {
          await _api.delete('/api/trips/$serverId');
        }

        await _db.removeSyncedDeletedTrip(localId);
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          await _db.removeSyncedDeletedTrip(
            trip['id'] as int,
          );
        } else {
          final message =
              'Delete trip "${trip['destination']}": '
              '${e.response?.data ?? e.message}';

          errors.add(message);
          print('TRIP DELETE SYNC ERROR: $message');
        }
      } catch (e) {
        final message =
            'Delete trip "${trip['destination']}": $e';

        errors.add(message);
        print('TRIP DELETE SYNC ERROR: $message');
      }
    }
  }
}

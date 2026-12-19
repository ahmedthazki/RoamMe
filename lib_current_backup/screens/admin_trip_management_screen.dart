import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../services/api_service.dart';

class AdminTripManagementScreen extends StatefulWidget {
  const AdminTripManagementScreen({super.key});

  @override
  State<AdminTripManagementScreen> createState() =>
      _AdminTripManagementScreenState();
}

class _AdminTripManagementScreenState
    extends State<AdminTripManagementScreen> {
  final ApiService _apiService = ApiService();

  List<dynamic> trips = [];

  bool isLoading = true;
  String? errorMessage;

  static const Color primaryColor = Color(0xFF315BCE);
  static const Color darkColor = Color(0xFF1C2850);

  @override
  void initState() {
    super.initState();
    loadTrips();
  }

  // LOAD TRIPS
  Future<void> loadTrips() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await _apiService.get(
        '/api/admin/trips',
      );

      final responseData = response.data;

      List<dynamic> loadedTrips = [];

      if (responseData is List) {
        loadedTrips = responseData;
      } else if (responseData is Map) {
        final data = responseData['data'];

        if (data is List) {
          loadedTrips = data;
        } else if (data is Map && data['trips'] is List) {
          loadedTrips = data['trips'];
        } else if (responseData['trips'] is List) {
          loadedTrips = responseData['trips'];
        }
      }

      if (!mounted) return;

      setState(() {
        trips = loadedTrips;
        isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.response?.data is Map
            ? e.response?.data['message']?.toString()
            : 'Unable to load trips.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // DELETE TRIP
  Future<void> deleteTrip(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Trip'),
        content: const Text(
          'Are you sure you want to delete this trip?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _apiService.delete('/api/admin/trips/$id');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip deleted successfully.'),
        ),
      );

      await loadTrips();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete trip: $e'),
        ),
      );
    }
  }

  // STATUS COLOR
  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
        return Colors.green;

      case 'pending':
        return Colors.orange;

      case 'rejected':
      case 'cancelled':
        return Colors.red;

      default:
        return Colors.blueGrey;
    }
  }

  // TRIP CARD
  Widget buildTripCard(Map<String, dynamic> trip) {
    final id = trip['_id']?.toString() ?? '';

    final title = trip['title']?.toString() ??
        trip['destination']?.toString() ??
        'Untitled Trip';

    final destination =
        trip['destination']?.toString() ?? 'Not specified';

    final status =
        trip['status']?.toString() ?? 'Pending';

    final startDate =
        trip['startDate']?.toString() ?? 'Not specified';

    final budget = trip['budget']?.toString() ?? 'N/A';

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 45,
                  width: 45,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.flight_takeoff,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: darkColor,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: getStatusColor(status).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: getStatusColor(status),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            tripInfo(
              Icons.location_on_outlined,
              'Destination',
              destination,
            ),

            const SizedBox(height: 9),

            tripInfo(
              Icons.calendar_today_outlined,
              'Start Date',
              startDate,
            ),

            const SizedBox(height: 9),

            tripInfo(
              Icons.payments_outlined,
              'Budget',
              budget,
            ),

            const Divider(height: 25),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: id.isEmpty
                      ? null
                      : () => deleteTrip(id),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // TRIP INFORMATION
  Widget tripInfo(
      IconData icon,
      String label,
      String value,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.grey,
        ),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: darkColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),

      appBar: AppBar(
        title: const Text(
          'Trip Management',
          style: TextStyle(
            color: darkColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: darkColor,
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadTrips,
            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
            tooltip: 'Refresh',
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadTrips,
        color: primaryColor,
        child: isLoading
            ? const Center(
          child: CircularProgressIndicator(
            color: primaryColor,
          ),
        )
            : errorMessage != null
            ? ListView(
          children: [
            const SizedBox(height: 150),
            const Icon(
              Icons.error_outline,
              size: 55,
              color: Colors.red,
            ),
            const SizedBox(height: 15),
            Center(
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
            ),
            Center(
              child: TextButton(
                onPressed: loadTrips,
                child: const Text('Try Again'),
              ),
            ),
          ],
        )
            : trips.isEmpty
            ? ListView(
          children: const [
            SizedBox(height: 150),
            Icon(
              Icons.luggage_outlined,
              size: 65,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Center(
              child: Text(
                'No trips available.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        )
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Total Trips: ${trips.length}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkColor,
              ),
            ),
            const SizedBox(height: 18),

            ...trips.map((trip) {
              if (trip is Map) {
                return buildTripCard(
                  Map<String, dynamic>.from(trip),
                );
              }

              return const SizedBox.shrink();
            }),
          ],
        ),
      ),
    );
  }
}
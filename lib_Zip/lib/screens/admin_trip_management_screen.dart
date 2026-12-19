
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

class AdminTripManagementScreen extends StatefulWidget {
  const AdminTripManagementScreen({super.key});

  @override
  State<AdminTripManagementScreen> createState() =>
      _AdminTripManagementScreenState();
}

class _AdminTripManagementScreenState
    extends State<AdminTripManagementScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'http://10.0.2.2:3000',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _trips = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<Options> _authOptions() async {
    final token = await _storage.read(key: 'admin_token');

    if (token == null || token.isEmpty) {
      throw Exception('Admin token not found. Please login again.');
    }

    return Options(
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  Future<void> _loadTrips() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final options = await _authOptions();
      final response = await _dio.get(
        '/api/admin/trips',
        options: options,
      );

      final responseData = response.data;
      final tripsData = responseData is Map
          ? responseData['data']
          : null;

      if (tripsData is List) {
        setState(() {
          _trips = tripsData;
        });
      } else {
        throw Exception('Unexpected response from server.');
      }
    } on DioException catch (e) {
      setState(() {
        _errorMessage =
        e.response?.data is Map
            ? e.response?.data['message']?.toString()
            : 'Unable to connect to the server.';
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> get _filteredTrips {
    if (_searchQuery.isEmpty) return _trips;

    return _trips.where((trip) {
      final destination =
      (trip['destination'] ?? '').toString().toLowerCase();

      return destination.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Not available';

    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(value.toString()));
    } catch (_) {
      return value.toString();
    }
  }

  void _showTripDetails(dynamic trip) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Trip Details'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('Destination', trip['destination']),
                _detailRow('Start Date', _formatDate(trip['start_date'])),
                _detailRow('End Date', _formatDate(trip['end_date'])),
                _detailRow('Budget', 'LKR ${trip['budget'] ?? 0}'),
                _detailRow('Activities', trip['activities']),
                _detailRow('Sync Status', trip['sync_status']),
                _detailRow('User ID', trip['userId']),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 4),
          Text(value?.toString() ?? 'Not available'),
        ],
      ),
    );
  }

  Future<void> _editTrip(dynamic trip) async {
    final id = trip['_id']?.toString();

    if (id == null || id.isEmpty) return;

    final destinationController =
    TextEditingController(text: trip['destination']?.toString() ?? '');
    final startDateController =
    TextEditingController(text: _dateForInput(trip['start_date']));
    final endDateController =
    TextEditingController(text: _dateForInput(trip['end_date']));
    final budgetController =
    TextEditingController(text: trip['budget']?.toString() ?? '');
    final activitiesController =
    TextEditingController(text: trip['activities']?.toString() ?? '');

    final formKey = GlobalKey<FormState>();

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Trip'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _editField(destinationController, 'Destination'),
                  _editField(
                    startDateController,
                    'Start Date (YYYY-MM-DD)',
                  ),
                  _editField(
                    endDateController,
                    'End Date (YYYY-MM-DD)',
                  ),
                  _editField(
                    budgetController,
                    'Budget (LKR)',
                    isNumber: true,
                  ),
                  _editField(
                    activitiesController,
                    'Activities',
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );

    if (shouldSave == true) {
      try {
        final options = await _authOptions();

        await _dio.put(
          '/api/admin/trips/$id',
          data: {
            'destination': destinationController.text.trim(),
            'start_date': startDateController.text.trim(),
            'end_date': endDateController.text.trim(),
            'budget': double.parse(budgetController.text.trim()),
            'activities': activitiesController.text.trim(),
          },
          options: options,
        );

        if (!mounted) return;

        _showMessage('Trip updated successfully.');
        await _loadTrips();
      } on DioException catch (e) {
        if (!mounted) return;
        _showMessage(
          e.response?.data is Map
              ? e.response?.data['message']?.toString() ??
              'Unable to update trip.'
              : 'Unable to update trip.',
        );
      } catch (e) {
        if (!mounted) return;
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      }
    }

    destinationController.dispose();
    startDateController.dispose();
    endDateController.dispose();
    budgetController.dispose();
    activitiesController.dispose();
  }

  String _dateForInput(dynamic value) {
    if (value == null) return '';

    try {
      return DateFormat('yyyy-MM-dd').format(DateTime.parse(value.toString()));
    } catch (_) {
      return value.toString();
    }
  }

  Widget _editField(
      TextEditingController controller,
      String label, {
        bool isNumber = false,
        int maxLines = 1,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType:
        isNumber ? const TextInputType.numberWithOptions(decimal: true) : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }

          if (isNumber && double.tryParse(value.trim()) == null) {
            return 'Enter a valid amount';
          }

          if (label.contains('Date')) {
            try {
              DateTime.parse(value.trim());
            } catch (_) {
              return 'Use YYYY-MM-DD format';
            }
          }

          return null;
        },
      ),
    );
  }

  Future<void> _deleteTrip(dynamic trip) async {
    final id = trip['_id']?.toString();

    if (id == null || id.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Trip'),
          content: Text(
            'Are you sure you want to delete the trip to ${trip['destination']}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final options = await _authOptions();

      await _dio.delete(
        '/api/admin/trips/$id',
        options: options,
      );

      if (!mounted) return;

      _showMessage('Trip deleted successfully.');
      await _loadTrips();
    } on DioException catch (e) {
      if (!mounted) return;
      _showMessage(
        e.response?.data is Map
            ? e.response?.data['message']?.toString() ??
            'Unable to delete trip.'
            : 'Unable to delete trip.',
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trips = _filteredTrips;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Trip Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172B4D),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadTrips,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh trips',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by destination...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                      icon: const Icon(Icons.clear),
                    )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.card_travel,
                      color: Color(0xFF2457C5),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Total Trips',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_trips.length}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2457C5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? _buildError()
                : trips.isEmpty
                ? _buildEmpty()
                : RefreshIndicator(
              onRefresh: _loadTrips,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: trips.length,
                itemBuilder: (context, index) {
                  return _buildTripCard(trips[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(dynamic trip) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.location_on,
                    color: Color(0xFF2457C5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    trip['destination']?.toString() ?? 'Unknown destination',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _tripInfo(
              Icons.calendar_today,
              '${_formatDate(trip['start_date'])} - ${_formatDate(trip['end_date'])}',
            ),
            const SizedBox(height: 8),
            _tripInfo(
              Icons.account_balance_wallet,
              'LKR ${trip['budget'] ?? 0}',
            ),
            const SizedBox(height: 8),
            _tripInfo(
              Icons.person_outline,
              'User: ${trip['userId'] ?? 'guest'}',
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'View details',
                  onPressed: () => _showTripDetails(trip),
                  icon: const Icon(
                    Icons.visibility_outlined,
                    color: Colors.blue,
                  ),
                ),
                IconButton(
                  tooltip: 'Edit trip',
                  onPressed: () => _editTrip(trip),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Colors.orange,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete trip',
                  onPressed: () => _deleteTrip(trip),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tripInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 17, color: Colors.blueGrey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.black87),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadTrips,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.card_travel_outlined,
            size: 60,
            color: Colors.blueGrey,
          ),
          const SizedBox(height: 12),
          Text(
            _searchQuery.isEmpty
                ? 'No trips available'
                : 'No matching trips found',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.blueGrey,
            ),
          ),
        ],
      ),
    );
  }
}

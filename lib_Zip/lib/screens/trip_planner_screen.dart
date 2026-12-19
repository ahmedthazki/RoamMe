
import 'package:flutter/material.dart';

import '../services/trip_sync_service.dart';
import '../data/database_helper.dart';
import '../theme/app_colors.dart';

class TripPlannerScreen extends StatefulWidget {
  const TripPlannerScreen({super.key});

  @override
  State<TripPlannerScreen> createState() =>
      _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  List<Map<String, dynamic>> trips = [];

  bool isLoading = true;
  bool isSyncing = false;

  final TripSyncService _syncService = TripSyncService();

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  // LOAD TRIPS FROM SQLITE
  Future<void> _loadTrips() async {
    try {
      final data = await DatabaseHelper.instance.getTrips();

      if (!mounted) return;

      setState(() {
        trips = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load trips: $e'),
        ),
      );
    }
  }

  // SYNCHRONISE WITH MONGODB
  Future<void> _syncTrips() async {
    if (isSyncing || !mounted) return;

    setState(() {
      isSyncing = true;
    });

    try {
      await _syncService.syncAllTrips();

      if (!mounted) return;

      await _loadTrips();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip synchronisation completed.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synchronisation failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSyncing = false;
        });
      }
    }
  }

  // FORMAT DATE
  String _formatDate(String date) {
    final parsedDate = DateTime.parse(date);

    return '${parsedDate.day.toString().padLeft(2, '0')}/'
        '${parsedDate.month.toString().padLeft(2, '0')}/'
        '${parsedDate.year}';
  }

  // ADD / EDIT TRIP
  Future<void> _showTripForm({
    Map<String, dynamic>? trip,
  }) async {
    final isEditing = trip != null;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return TripFormDialog(
          trip: trip,
        );
      },
    );

    if (result == null || !mounted) return;

    try {
      if (isEditing) {
        await DatabaseHelper.instance.updateTrip(
          trip['id'] as int,
          result,
        );
      } else {
        await DatabaseHelper.instance.insertTrip(result);
      }

      if (!mounted) return;

      await _loadTrips();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Trip updated successfully!'
                : 'Trip saved successfully!',
          ),
        ),
      );

      // SYNCHRONISE AFTER LOCAL SAVE
      await _syncTrips();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save trip: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // DELETE TRIP
  Future<void> _deleteTrip(int id) async {
    final messenger = ScaffoldMessenger.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Trip?'),
          content: const Text(
            'Are you sure you want to delete this trip?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await DatabaseHelper.instance.deleteTrip(id);

      if (!mounted) return;

      await _loadTrips();

      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Trip deleted from this device.'),
        ),
      );

      await _syncTrips();
    } catch (e) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text('Unable to delete trip: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      // APP BAR
      appBar: AppBar(
        title: const Text(
          'My Trip Planner',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: AppColors.textDark,
        ),
        actions: [
          IconButton(
            tooltip: 'Synchronise trips',
            onPressed: isSyncing ? null : _syncTrips,
            icon: isSyncing
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.sync),
          ),
        ],
      ),

      // BODY
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : trips.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
        onRefresh: _syncTrips,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: trips.length,
          itemBuilder: (context, index) {
            return _buildTripCard(trips[index]);
          },
        ),
      ),

      // FLOATING ACTION BUTTON
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTripForm(),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Plan a Trip'),
      ),
    );
  }

  // EMPTY STATE
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.luggage_outlined,
              size: 85,
              color: AppColors.primaryBlue,
            ),
            const SizedBox(height: 18),
            const Text(
              'No Trips Planned Yet',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start planning your next Sri Lankan adventure!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showTripForm(),
              icon: const Icon(Icons.add),
              label: const Text('Create Your First Trip'),
            ),
          ],
        ),
      ),
    );
  }

  // TRIP CARD
  Widget _buildTripCard(Map<String, dynamic> trip) {
    final budget = (trip['budget'] as num).toDouble();

    final isSynced = trip['sync_status'] == 'synced';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // DESTINATION AND ACTIONS
            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trip['destination'].toString(),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Trip',
                  onPressed: () => _showTripForm(
                    trip: trip,
                  ),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primaryBlue,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete Trip',
                  onPressed: () => _deleteTrip(
                    trip['id'] as int,
                  ),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // TRAVEL DATES
            _tripDetail(
              Icons.calendar_month,
              '${_formatDate(trip['start_date'].toString())} - '
                  '${_formatDate(trip['end_date'].toString())}',
            ),

            const SizedBox(height: 8),

            // BUDGET
            _tripDetail(
              Icons.account_balance_wallet_outlined,
              'Budget: LKR ${budget.toStringAsFixed(2)}',
            ),

            const SizedBox(height: 8),

            // ACTIVITIES
            _tripDetail(
              Icons.checklist,
              'Activities: ${trip['activities']}',
            ),

            const SizedBox(height: 12),

            // SYNC STATUS
            Row(
              children: [
                Icon(
                  isSynced
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_upload_outlined,
                  size: 16,
                  color: isSynced ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 6),
                Text(
                  isSynced
                      ? 'Synced with server'
                      : 'Waiting for sync',
                  style: TextStyle(
                    fontSize: 12,
                    color: isSynced ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // TRIP DETAILS
  Widget _tripDetail(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: AppColors.textGrey,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textGrey,
            ),
          ),
        ),
      ],
    );
  }
}

// ======================================================
// SEPARATE TRIP FORM DIALOG
// ======================================================

class TripFormDialog extends StatefulWidget {
  final Map<String, dynamic>? trip;

  const TripFormDialog({
    super.key,
    this.trip,
  });

  @override
  State<TripFormDialog> createState() => _TripFormDialogState();
}

class _TripFormDialogState extends State<TripFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _destinationController;
  late final TextEditingController _budgetController;
  late final TextEditingController _activitiesController;

  DateTime? _startDate;
  DateTime? _endDate;

  bool _isSaving = false;

  bool get _isEditing => widget.trip != null;

  @override
  void initState() {
    super.initState();

    _destinationController = TextEditingController(
      text: widget.trip?['destination']?.toString() ?? '',
    );

    _budgetController = TextEditingController(
      text: widget.trip?['budget']?.toString() ?? '',
    );

    _activitiesController = TextEditingController(
      text: widget.trip?['activities']?.toString() ?? '',
    );

    if (widget.trip != null) {
      _startDate = DateTime.parse(
        widget.trip!['start_date'].toString(),
      );

      _endDate = DateTime.parse(
        widget.trip!['end_date'].toString(),
      );
    }
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _budgetController.dispose();
    _activitiesController.dispose();
    super.dispose();
  }

  // FORMAT DATE
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // SELECT START DATE
  Future<void> _selectStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected != null && mounted) {
      setState(() {
        _startDate = selected;

        if (_endDate != null &&
            _endDate!.isBefore(selected)) {
          _endDate = null;
        }
      });
    }
  }

  // SELECT END DATE
  Future<void> _selectEndDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (selected != null && mounted) {
      setState(() {
        _endDate = selected;
      });
    }
  }

  // SAVE TRIP DATA
  void _saveTrip() {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both travel dates.'),
        ),
      );
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'End date cannot be before start date.',
          ),
        ),
      );
      return;
    }

    final tripData = <String, dynamic>{
      'destination': _destinationController.text.trim(),
      'start_date':
      _startDate!.toIso8601String().split('T').first,
      'end_date':
      _endDate!.toIso8601String().split('T').first,
      'budget': double.parse(
        _budgetController.text.trim(),
      ),
      'activities': _activitiesController.text.trim(),
      'created_at': _isEditing
          ? widget.trip!['created_at']
          : DateTime.now().toIso8601String(),
      'sync_status': 'pending',
    };

    Navigator.pop(context, tripData);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing ? 'Edit Trip' : 'Create New Trip',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),

      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // DESTINATION
              TextFormField(
                controller: _destinationController,
                decoration: const InputDecoration(
                  labelText: 'Destination',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a destination';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 15),

              // START DATE
              OutlinedButton.icon(
                onPressed: _selectStartDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  _startDate == null
                      ? 'Select Start Date'
                      : 'Start: ${_formatDate(_startDate!)}',
                ),
              ),

              const SizedBox(height: 8),

              // END DATE
              OutlinedButton.icon(
                onPressed: _selectEndDate,
                icon: const Icon(Icons.event),
                label: Text(
                  _endDate == null
                      ? 'Select End Date'
                      : 'End: ${_formatDate(_endDate!)}',
                ),
              ),

              const SizedBox(height: 15),

              // BUDGET
              TextFormField(
                controller: _budgetController,
                keyboardType:
                const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Estimated Budget (LKR)',
                  prefixText: 'Rs. ',
                  prefixIcon:
                  Icon(Icons.account_balance_wallet),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final amount = double.tryParse(
                    value?.trim() ?? '',
                  );

                  if (amount == null || amount <= 0) {
                    return 'Enter a valid budget';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 15),

              // ACTIVITIES
              TextFormField(
                controller: _activitiesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Activities',
                  hintText: 'Example: Hiking, sightseeing...',
                  prefixIcon: Icon(Icons.checklist),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter at least one activity';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),

      // DIALOG ACTIONS
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: _isSaving ? null : _saveTrip,
          child: Text(
            _isEditing ? 'Update' : 'Save Trip',
          ),
        ),
      ],
    );
  }
}

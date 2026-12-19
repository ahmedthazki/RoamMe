import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../services/api_service.dart';

class AdminDestinationManagementScreen extends StatefulWidget {
  const AdminDestinationManagementScreen({super.key});

  @override
  State<AdminDestinationManagementScreen> createState() =>
      _AdminDestinationManagementScreenState();
}

class _AdminDestinationManagementScreenState
    extends State<AdminDestinationManagementScreen> {
  final ApiService _apiService = ApiService();

  final TextEditingController _nameController =
  TextEditingController();
  final TextEditingController _locationController =
  TextEditingController();
  final TextEditingController _descriptionController =
  TextEditingController();
  final TextEditingController _imageController =
  TextEditingController();
  final TextEditingController _categoryController =
  TextEditingController();
  final TextEditingController _provinceController =
  TextEditingController();

  List<dynamic> destinations = [];

  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  static const Color primaryColor = Color(0xFF315BCE);
  static const Color darkColor = Color(0xFF1C2850);

  @override
  void initState() {
    super.initState();
    loadDestinations();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _imageController.dispose();
    _categoryController.dispose();
    _provinceController.dispose();
    super.dispose();
  }

  // LOAD DESTINATIONS
  Future<void> loadDestinations() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await _apiService.get(
        '/api/admin/destinations',
      );

      final responseData = response.data;

      List<dynamic> loadedDestinations = [];

      if (responseData is List) {
        loadedDestinations = responseData;
      } else if (responseData is Map) {
        final data = responseData['data'];

        if (data is List) {
          loadedDestinations = data;
        } else if (data is Map &&
            data['destinations'] is List) {
          loadedDestinations = data['destinations'];
        } else if (responseData['destinations'] is List) {
          loadedDestinations = responseData['destinations'];
        }
      }

      if (!mounted) return;

      setState(() {
        destinations = loadedDestinations;
        isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.response?.data is Map
            ? e.response?.data['message']?.toString()
            : 'Unable to load destinations.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // CLEAR FORM
  void clearForm() {
    _nameController.clear();
    _locationController.clear();
    _descriptionController.clear();
    _imageController.clear();
    _categoryController.clear();
    _provinceController.clear();
  }

  // ADD DESTINATION
  Future<void> addDestination() async {
    if (_nameController.text.trim().isEmpty ||
        _locationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name and location are required.'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await _apiService.post(
        '/api/admin/destinations',
        {
          'name': _nameController.text.trim(),
          'location': _locationController.text.trim(),
          'description': _descriptionController.text.trim(),
          'imageUrl': _imageController.text.trim(),
          'category': _categoryController.text.trim(),
          'province': _provinceController.text.trim(),
          'rating': 0,
          'isActive': true,
        },
      );

      if (!mounted) return;

      Navigator.pop(context);
      clearForm();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Destination added successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      await loadDestinations();
    } on DioException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.response?.data is Map
                ? e.response?.data['message']?.toString() ??
                'Unable to add destination.'
                : 'Unable to add destination.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // DELETE DESTINATION
  Future<void> deleteDestination(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Destination'),
        content: const Text(
          'Are you sure you want to delete this destination?',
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
      await _apiService.delete(
        '/api/admin/destinations/$id',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Destination deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      await loadDestinations();
    } on DioException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.response?.data is Map
                ? e.response?.data['message']?.toString() ??
                'Unable to delete destination.'
                : 'Unable to delete destination.',
          ),
        ),
      );
    }
  }

  // FORM FIELD
  Widget formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ADD DESTINATION DIALOG
  void showAddDestinationDialog() {
    clearForm();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Add Destination',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      formField(
                        controller: _nameController,
                        label: 'Destination Name *',
                        icon: Icons.place_outlined,
                      ),
                      formField(
                        controller: _locationController,
                        label: 'Location *',
                        icon: Icons.location_on_outlined,
                      ),
                      formField(
                        controller: _descriptionController,
                        label: 'Description',
                        icon: Icons.description_outlined,
                        maxLines: 3,
                      ),
                      formField(
                        controller: _imageController,
                        label: 'Image URL',
                        icon: Icons.image_outlined,
                      ),
                      formField(
                        controller: _categoryController,
                        label: 'Category',
                        icon: Icons.category_outlined,
                      ),
                      formField(
                        controller: _provinceController,
                        label: 'Province',
                        icon: Icons.map_outlined,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () {
                    setDialogState(() {});
                    addDestination();
                  },
                  child: isSaving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text('Save Destination'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // DESTINATION CARD
  Widget buildDestinationCard(
      Map<String, dynamic> destination,
      ) {
    final id = destination['_id']?.toString() ?? '';

    final name =
        destination['name']?.toString() ?? 'Unnamed Destination';

    final location =
        destination['location']?.toString() ?? 'Unknown Location';

    final category =
        destination['category']?.toString() ?? 'General';

    final imageUrl =
        destination['imageUrl']?.toString() ?? '';

    final rating =
        destination['rating']?.toString() ?? '0';

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl.isNotEmpty)
            Image.network(
              imageUrl,
              height: 155,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return destinationPlaceholder();
              },
            )
          else
            destinationPlaceholder(),

          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: darkColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Colors.grey,
                      size: 17,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        location,
                        style: const TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.category_outlined,
                      color: primaryColor,
                      size: 17,
                    ),
                    const SizedBox(width: 5),
                    Text(category),
                    const Spacer(),
                    const Icon(
                      Icons.star,
                      color: Colors.orange,
                      size: 17,
                    ),
                    const SizedBox(width: 4),
                    Text(rating),
                  ],
                ),
                const Divider(height: 25),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: id.isEmpty
                        ? null
                        : () => deleteDestination(id),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    label: const Text(
                      'Delete',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // IMAGE PLACEHOLDER
  Widget destinationPlaceholder() {
    return Container(
      height: 155,
      width: double.infinity,
      color: const Color(0xFFE8ECF4),
      child: const Icon(
        Icons.landscape_outlined,
        size: 55,
        color: Colors.grey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),

      appBar: AppBar(
        title: const Text(
          'Destination Management',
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
            onPressed: isLoading ? null : loadDestinations,
            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
            tooltip: 'Refresh',
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: showAddDestinationDialog,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Destination'),
      ),

      body: RefreshIndicator(
        onRefresh: loadDestinations,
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
              color: Colors.red,
              size: 55,
            ),
            const SizedBox(height: 15),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: loadDestinations,
                child: const Text('Try Again'),
              ),
            ),
          ],
        )
            : destinations.isEmpty
            ? ListView(
          children: const [
            SizedBox(height: 150),
            Icon(
              Icons.location_off_outlined,
              size: 60,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Center(
              child: Text(
                'No destinations available.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        )
            : ListView(
          padding: const EdgeInsets.fromLTRB(
            16,
            16,
            16,
            90,
          ),
          children: [
            Text(
              'Total Destinations: ${destinations.length}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkColor,
              ),
            ),
            const SizedBox(height: 18),
            ...destinations.map((item) {
              if (item is Map) {
                return buildDestinationCard(
                  Map<String, dynamic>.from(item),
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
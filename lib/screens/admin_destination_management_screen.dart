
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminDestinationManagementScreen extends StatefulWidget {
  const AdminDestinationManagementScreen({super.key});

  @override
  State<AdminDestinationManagementScreen> createState() =>
      _AdminDestinationManagementScreenState();
}

class _AdminDestinationManagementScreenState
    extends State<AdminDestinationManagementScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'http://10.0.2.2:3000',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  final TextEditingController _searchController =
  TextEditingController();

  List<Map<String, dynamic>> destinations = [];

  bool isLoading = true;
  String? errorMessage;
  String searchQuery = '';

  final Color primaryColor = const Color(0xFF315BCE);
  final Color darkColor = const Color(0xFF1C2850);
  final Color backgroundColor = const Color(0xFFF5F7FC);

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // AUTHENTICATION

  Future<Options> _authOptions() async {
    final token = await _storage.read(key: 'admin_token');

    if (token == null || token.isEmpty) {
      throw Exception('Admin token not found. Please login again.');
    }

    return Options(
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
  }

  // API RESPONSE HANDLING

  List<Map<String, dynamic>> _parseDestinations(dynamic responseData) {
    dynamic data = responseData;

    if (data is Map) {
      data = data['data'];
    }

    while (data is Map) {
      if (data['destinations'] is List) {
        data = data['destinations'];
      } else if (data['data'] is List || data['data'] is Map) {
        data = data['data'];
      } else {
        return [];
      }
    }

    if (data is! List) {
      return [];
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // LOAD DESTINATIONS

  Future<void> _loadDestinations() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final options = await _authOptions();

      final response = await _dio.get(
        '/api/admin/destinations',
        options: options,
      );

      if (response.data is Map &&
          response.data['success'] == false) {
        throw Exception(
          response.data['message'] ?? 'Failed to load destinations.',
        );
      }

      final loadedDestinations =
      _parseDestinations(response.data);

      if (!mounted) return;

      setState(() {
        destinations = loadedDestinations;
        isLoading = false;
        errorMessage = null;
      });
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = _getErrorMessage(error);
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = error
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  String _getErrorMessage(DioException error) {
    if (error.response?.statusCode == 401) {
      return 'Session expired. Please login again.';
    }

    if (error.response?.statusCode == 403) {
      return 'Admin access denied.';
    }

    if (error.response?.statusCode == 404) {
      return 'Destination API endpoint not found.';
    }

    if (error.response?.data is Map) {
      return error.response?.data['message']?.toString() ??
          'Something went wrong.';
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Connection timed out. Please try again.';
    }

    if (error.type == DioExceptionType.connectionError) {
      return 'Unable to connect to the server. Check whether the backend is running.';
    }

    return error.message ?? 'Unable to connect to server.';
  }

  // SEARCH

  List<Map<String, dynamic>> get filteredDestinations {
    if (searchQuery.trim().isEmpty) {
      return destinations;
    }

    final query = searchQuery.toLowerCase().trim();

    return destinations.where((destination) {
      final name =
          destination['name']?.toString().toLowerCase() ?? '';

      final location =
          destination['location']?.toString().toLowerCase() ?? '';

      final category =
          destination['category']?.toString().toLowerCase() ?? '';

      return name.contains(query) ||
          location.contains(query) ||
          category.contains(query);
    }).toList();
  }

  // SAVE DESTINATION

  Future<bool> _saveDestination({
    String? id,
    required String name,
    required String location,
    required String description,
    required String category,
    required String imageUrl,
  }) async {
    try {
      final options = await _authOptions();

      final body = {
        'name': name.trim(),
        'location': location.trim(),
        'description': description.trim(),
        'category': category.trim(),
        'imageUrl': imageUrl.trim(),
      };

      final response = id == null
          ? await _dio.post(
        '/api/admin/destinations',
        data: body,
        options: options,
      )
          : await _dio.put(
        '/api/admin/destinations/$id',
        data: body,
        options: options,
      );

      if (response.data is Map &&
          response.data['success'] == false) {
        throw Exception(
          response.data['message'] ?? 'Unable to save destination.',
        );
      }

      if (!mounted) return false;

      await _loadDestinations();

      if (!mounted) return false;

      _showSnackBar(
        id == null
            ? 'Destination added successfully!'
            : 'Destination updated successfully!',
      );

      return true;
    } on DioException catch (error) {
      if (!mounted) return false;

      _showSnackBar(
        _getErrorMessage(error),
        isError: true,
      );

      return false;
    } catch (error) {
      if (!mounted) return false;

      _showSnackBar(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );

      return false;
    }
  }

  // DELETE DESTINATION

  Future<void> _deleteDestination(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Destination',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to delete this destination? '
                'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      final options = await _authOptions();

      final response = await _dio.delete(
        '/api/admin/destinations/$id',
        options: options,
      );

      if (response.data is Map &&
          response.data['success'] == false) {
        throw Exception(
          response.data['message'] ?? 'Unable to delete destination.',
        );
      }

      if (!mounted) return;

      await _loadDestinations();

      if (!mounted) return;

      _showSnackBar('Destination deleted successfully!');
    } on DioException catch (error) {
      if (!mounted) return;

      _showSnackBar(
        _getErrorMessage(error),
        isError: true,
      );
    } catch (error) {
      if (!mounted) return;

      _showSnackBar(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  // SNACKBAR

  void _showSnackBar(
      String message, {
        bool isError = false,
      }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ADD / EDIT FORM

  Future<void> _showDestinationForm({
    Map<String, dynamic>? destination,
  }) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _DestinationFormDialog(
          destination: destination,
          primaryColor: primaryColor,
          darkColor: darkColor,
          onSave: ({
            required String name,
            required String location,
            required String description,
            required String category,
            required String imageUrl,
          }) {
            return _saveDestination(
              id: destination?['_id']?.toString(),
              name: name,
              location: location,
              description: description,
              category: category,
              imageUrl: imageUrl,
            );
          },
        );
      },
    );
  }

  // DESTINATION IMAGE

  Widget _buildDestinationImage(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Container(
        height: 180,
        width: double.infinity,
        color: const Color(0xFFE8ECF4),
        child: Icon(
          Icons.location_on_outlined,
          size: 50,
          color: Colors.grey.shade500,
        ),
      );
    }

    return Image.network(
      imageUrl,
      height: 180,
      width: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;

        return Container(
          height: 180,
          color: const Color(0xFFE8ECF4),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return Container(
          height: 180,
          color: const Color(0xFFE8ECF4),
          child: Icon(
            Icons.image_not_supported_outlined,
            size: 50,
            color: Colors.grey.shade500,
          ),
        );
      },
    );
  }

  // DESTINATION CARD

  Widget _buildDestinationCard(
      Map<String, dynamic> destination,
      ) {
    final id = destination['_id']?.toString() ?? '';

    final name =
        destination['name']?.toString() ?? 'Unnamed Destination';

    final location =
        destination['location']?.toString() ?? '';

    final category =
        destination['category']?.toString() ?? '';

    final description =
        destination['description']?.toString() ?? '';

    final imageUrl =
        destination['imageUrl']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE8ECF4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(17),
            ),
            child: _buildDestinationImage(imageUrl),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: darkColor,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      color: primaryColor,
                      size: 18,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        location,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                if (category.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        _showDestinationForm(
                          destination:
                          Map<String, dynamic>.from(destination),
                        );
                      },
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 17,
                      ),
                      label: const Text('Edit'),
                    ),
                    const SizedBox(width: 9),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      onPressed: id.isEmpty
                          ? null
                          : () => _deleteDestination(id),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 17,
                      ),
                      label: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SEARCH BAR

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Search destinations...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
          onPressed: () {
            _searchController.clear();
            setState(() {
              searchQuery = '';
            });
          },
          icon: const Icon(Icons.close),
        )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: Color(0xFFE8ECF4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(
            color: Color(0xFFE8ECF4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: primaryColor),
        ),
      ),
    );
  }

  // LOADING BODY

  Widget _buildLoadingBody() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  // ERROR BODY

  Widget _buildErrorBody() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        const Icon(
          Icons.error_outline,
          color: Colors.red,
          size: 60,
        ),
        const SizedBox(height: 15),
        const Center(
          child: Text(
            'Unable to Load Destinations',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Text(
            errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: ElevatedButton.icon(
            onPressed: _loadDestinations,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // EMPTY BODY

  Widget _buildEmptyBody() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 130),
        Icon(
          Icons.location_off_outlined,
          size: 70,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            'No destinations available',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            'Add your first travel destination.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => _showDestinationForm(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Add Destination'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // NO SEARCH RESULTS

  Widget _buildNoSearchResults() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(
          Icons.search_off,
          size: 65,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 15),
        const Center(
          child: Text(
            'No matching destinations found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            'Try another destination name or location.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ],
    );
  }

  // MAIN BODY

  Widget _buildBody() {
    if (isLoading) {
      return _buildLoadingBody();
    }

    if (errorMessage != null) {
      return _buildErrorBody();
    }

    if (destinations.isEmpty) {
      return _buildEmptyBody();
    }

    final filtered = filteredDestinations;

    if (filtered.isEmpty) {
      return _buildNoSearchResults();
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        return _buildDestinationCard(filtered[index]);
      },
    );
  }

  // BUILD SCREEN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: darkColor),
        title: Text(
          'Destination Management',
          style: TextStyle(
            color: darkColor,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : _loadDestinations,
            icon: Icon(
              Icons.refresh_rounded,
              color: primaryColor,
            ),
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showDestinationForm(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add Destination'),
      ),
      body: Column(
        children: [
          if (!isLoading &&
              errorMessage == null &&
              destinations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Destinations',
                        style: TextStyle(
                          color: darkColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${filteredDestinations.length} of ${destinations.length}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadDestinations,
              color: primaryColor,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================
// SEPARATE ADD / EDIT DIALOG
// Controllers are owned and disposed by this dialog State.
// =============================================================

class _DestinationFormDialog extends StatefulWidget {
  final Map<String, dynamic>? destination;
  final Color primaryColor;
  final Color darkColor;

  final Future<bool> Function({
  required String name,
  required String location,
  required String description,
  required String category,
  required String imageUrl,
  }) onSave;

  const _DestinationFormDialog({
    required this.destination,
    required this.primaryColor,
    required this.darkColor,
    required this.onSave,
  });

  @override
  State<_DestinationFormDialog> createState() =>
      _DestinationFormDialogState();
}

class _DestinationFormDialogState
    extends State<_DestinationFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;
  late final TextEditingController _imageUrlController;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final destination = widget.destination;

    _nameController = TextEditingController(
      text: destination?['name']?.toString() ?? '',
    );

    _locationController = TextEditingController(
      text: destination?['location']?.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: destination?['description']?.toString() ?? '',
    );

    _categoryController = TextEditingController(
      text: destination?['category']?.toString() ?? '',
    );

    _imageUrlController = TextEditingController(
      text: destination?['imageUrl']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
    });

    final success = await widget.onSave(
      name: _nameController.text,
      location: _locationController.text,
      description: _descriptionController.text,
      category: _categoryController.text,
      imageUrl: _imageUrlController.text,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
      });
    }
  }

  Widget _formField(
      TextEditingController controller,
      String label,
      IconData icon, {
        int maxLines = 1,
        bool isImageUrl = false,
      }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType:
      isImageUrl ? TextInputType.url : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon,
          color: widget.primaryColor,
        ),
        filled: true,
        fillColor: const Color(0xFFFAFBFF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE8ECF4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: widget.primaryColor,
            width: 1.5,
          ),
        ),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (text.isEmpty) {
          return 'Please enter $label';
        }

        if (isImageUrl) {
          final uri = Uri.tryParse(text);

          if (uri == null ||
              !uri.hasAuthority ||
              (uri.scheme != 'http' && uri.scheme != 'https')) {
            return 'Please enter a valid HTTP or HTTPS URL';
          }
        }

        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.destination != null;

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          isEditing ? 'Edit Destination' : 'Add New Destination',
          style: TextStyle(
            color: widget.darkColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _formField(
                    _nameController,
                    'Destination Name',
                    Icons.place_outlined,
                  ),
                  const SizedBox(height: 14),
                  _formField(
                    _locationController,
                    'Location',
                    Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 14),
                  _formField(
                    _descriptionController,
                    'Description',
                    Icons.description_outlined,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  _formField(
                    _categoryController,
                    'Category',
                    Icons.category_outlined,
                  ),
                  const SizedBox(height: 14),
                  _formField(
                    _imageUrlController,
                    'Image URL',
                    Icons.image_outlined,
                    isImageUrl: true,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Enter a valid HTTP or HTTPS image URL.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : Text(isEditing ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }
}

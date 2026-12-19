import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key});

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  static const Color primary = Color(0xFF315BCE);
  static const Color dark = Color(0xFF1C2850);
  static const String baseUrl = 'http://10.0.2.2:3000';

  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  List<Map<String, dynamic>> _reviews = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<Options> _authOptions() async {
    final token = await _storage.read(key: 'admin_token');

    if (token == null || token.isEmpty) {
      throw Exception('Admin session expired. Please login again.');
    }

    return Options(
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  Future<void> _loadReviews() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Backend route: GET /api/reviews/admin/all
      final response = await _dio.get(
        '/api/reviews/admin/all',
        options: await _authOptions(),
      );

      final body = response.data;

      if (body is! Map ||
          body['success'] != true ||
          body['data'] is! List) {
        throw Exception(
          body is Map
              ? body['message']?.toString() ?? 'Invalid server response.'
              : 'Invalid server response.',
        );
      }

      final loaded = (body['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _reviews = loaded;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;

      String message = 'Unable to load reviews.';
      if (e.response?.statusCode == 401) {
        message = 'Admin session expired. Please login again.';
      } else if (e.response?.statusCode == 403) {
        message = 'You are not authorized to manage reviews.';
      } else if (e.response?.statusCode == 404) {
        message = 'Review API endpoint was not found.';
      } else if (e.response?.data is Map) {
        message = e.response?.data['message']?.toString() ?? message;
      } else if (e.type == DioExceptionType.connectionError) {
        message = 'Cannot connect to backend. Check node server.js.';
      }

      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });

      debugPrint('Admin Reviews API Error: ${e.response?.data ?? e.message}');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<Map<String, dynamic>> get _filteredReviews {
    switch (_filter) {
      case 'pending':
        return _reviews.where((r) => r['isApproved'] != true).toList();
      case 'approved':
        return _reviews.where((r) => r['isApproved'] == true).toList();
      case 'hidden':
        return _reviews.where((r) => r['isVisible'] == false).toList();
      default:
        return _reviews;
    }
  }

  String _reviewId(Map<String, dynamic> review) {
    return (review['_id'] ?? review['id'] ?? '').toString();
  }

  Future<void> _updateReviewStatus(
      Map<String, dynamic> review, {
        required bool isApproved,
        required bool isVisible,
        required String successMessage,
      }) async {
    final id = _reviewId(review);

    if (id.isEmpty) {
      _showMessage('Review ID is missing.', isError: true);
      return;
    }

    try {
      // Backend route: PATCH /api/reviews/:id/status
      await _dio.patch(
        '/api/reviews/$id/status',
        data: {
          'isApproved': isApproved,
          'isVisible': isVisible,
        },
        options: await _authOptions(),
      );

      _showMessage(successMessage);
      await _loadReviews();
    } catch (e) {
      _showMessage(_errorText(e), isError: true);
    }
  }

  Future<void> _deleteReview(Map<String, dynamic> review) async {
    final id = _reviewId(review);

    if (id.isEmpty) {
      _showMessage('Review ID is missing.', isError: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Review?'),
        content: const Text(
          'This review will be permanently deleted. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Backend route: DELETE /api/reviews/:id
      await _dio.delete(
        '/api/reviews/$id',
        options: await _authOptions(),
      );

      _showMessage('Review deleted successfully.');
      await _loadReviews();
    } catch (e) {
      _showMessage(_errorText(e), isError: true);
    }
  }

  String _errorText(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (error.response?.statusCode == 401) {
        return 'Admin session expired. Please login again.';
      }
      if (error.response?.statusCode == 403) {
        return 'Admin access denied.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'Cannot connect to backend. Check node server.js.';
      }
    }

    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primary,
      ),
    );
  }

  String _dateText(dynamic value) {
    if (value == null) return '';
    final date = DateTime.tryParse(value.toString());
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final approved = review['isApproved'] == true;
    final visible = review['isVisible'] != false;
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final name = review['userName']?.toString().trim();
    final destination = review['destinationName']?.toString() ?? '';
    final comment = review['comment']?.toString() ?? '';
    final createdAt = _dateText(review['createdAt']);

    final statusText = approved
        ? (visible ? 'Approved' : 'Hidden')
        : 'Pending';

    final statusColor = approved
        ? (visible ? Colors.green : Colors.orange)
        : Colors.deepOrange;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: primary.withOpacity(0.10),
                child: const Icon(Icons.person_outline, color: primary),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (name == null || name.isEmpty) ? 'Anonymous' : name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: dark,
                      ),
                    ),
                    if (destination.isNotEmpty)
                      Text(
                        destination,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(
              5,
                  (index) => Icon(
                index < rating.round() ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 19,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            comment,
            style: const TextStyle(
              color: Color(0xFF3D465B),
              height: 1.4,
            ),
          ),
          if (createdAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              createdAt,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 11,
              ),
            ),
          ],
          const Divider(height: 22),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 4,
            children: [
              if (!approved)
                TextButton.icon(
                  onPressed: () => _updateReviewStatus(
                    review,
                    isApproved: true,
                    isVisible: true,
                    successMessage: 'Review approved and published.',
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 17),
                  label: const Text('Approve'),
                ),
              if (approved && visible)
                TextButton.icon(
                  onPressed: () => _updateReviewStatus(
                    review,
                    isApproved: true,
                    isVisible: false,
                    successMessage: 'Review hidden from customers.',
                  ),
                  icon: const Icon(Icons.visibility_off_outlined, size: 17),
                  label: const Text('Hide'),
                ),
              if (!approved)
                TextButton.icon(
                  onPressed: () => _updateReviewStatus(
                    review,
                    isApproved: false,
                    isVisible: false,
                    successMessage: 'Review rejected.',
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('Reject'),
                ),
              if (approved && !visible)
                TextButton.icon(
                  onPressed: () => _updateReviewStatus(
                    review,
                    isApproved: true,
                    isVisible: true,
                    successMessage: 'Review is visible again.',
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('Show'),
                ),
              IconButton(
                tooltip: 'Delete review',
                onPressed: () => _deleteReview(review),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredReviews;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        title: const Text(
          'Reviews Management',
          style: TextStyle(
            color: dark,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadReviews,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_reviews.length} customer reviews',
                    style: const TextStyle(
                      color: dark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                DropdownButton<String>(
                  value: _filter,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All reviews')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'approved', child: Text('Approved')),
                    DropdownMenuItem(value: 'hidden', child: Text('Hidden')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _filter = value);
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(color: primary),
            )
                : _errorMessage != null
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off,
                      size: 44,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadReviews,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
                : filtered.isEmpty
                ? const Center(
              child: Text('No reviews found.'),
            )
                : RefreshIndicator(
              onRefresh: _loadReviews,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
                itemBuilder: (context, index) =>
                    _buildReviewCard(filtered[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

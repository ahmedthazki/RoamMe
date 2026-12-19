
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_colors.dart';

class DestinationReviewsScreen extends StatefulWidget {
  final String destinationName;

  const DestinationReviewsScreen({
    super.key,
    required this.destinationName,
  });

  @override
  State<DestinationReviewsScreen> createState() =>
      _DestinationReviewsScreenState();
}

class _DestinationReviewsScreenState
    extends State<DestinationReviewsScreen> {
  final ApiService _api = ApiService();

  final TextEditingController _nameController =
  TextEditingController();

  final TextEditingController _reviewController =
  TextEditingController();

  List<Map<String, dynamic>> _reviews = [];

  int _selectedRating = 5;
  String? _editingReviewId;

  double _averageRating = 0;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _hasSelectedRating = false;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  // LOAD REVIEWS FROM MONGODB
  Future<void> _loadReviews() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final response = await _api.get(
        '/api/reviews?destination=${Uri.encodeComponent(widget.destinationName)}',
      );

      final responseData =
      response.data as Map<String, dynamic>;

      final List<dynamic> reviewList =
      responseData['data'] as List<dynamic>;

      final reviews = reviewList
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      double totalRating = 0;

      for (final review in reviews) {
        totalRating += (review['rating'] as num).toDouble();
      }

      final average = reviews.isEmpty
          ? 0.0
          : totalRating / reviews.length;

      if (!mounted) return;

      setState(() {
        _reviews = reviews;
        _averageRating = average;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load reviews. Check your connection.'),
        ),
      );
    }
  }

  // DISPLAY SELECTED RATING OR ACTUAL AVERAGE
  double get _displayedAverageRating {
    if (_hasSelectedRating) {
      return _selectedRating.toDouble();
    }

    return _averageRating;
  }

  // STAR SELECTOR
  Widget _buildStarSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final starNumber = index + 1;

        return IconButton(
          onPressed: () {
            setState(() {
              _selectedRating = starNumber;
              _hasSelectedRating = true;
            });
          },
          icon: Icon(
            starNumber <= _selectedRating
                ? Icons.star
                : Icons.star_border,
            color: Colors.amber,
            size: 36,
          ),
        );
      }),
    );
  }

  // SAVE OR UPDATE REVIEW IN MONGODB
  Future<void> _saveReview() async {
    final name = _nameController.text.trim();
    final reviewText = _reviewController.text.trim();

    if (name.isEmpty || reviewText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name and review.'),
        ),
      );
      return;
    }

    if (_isSaving) return;

    final wasEditing = _editingReviewId != null;

    final reviewData = <String, dynamic>{
      'destination_name': widget.destinationName,
      'userId': 'guest',
      'user_name': name,
      'rating': _selectedRating,
      'review': reviewText,
    };

    setState(() {
      _isSaving = true;
    });

    try {
      if (!wasEditing) {
        await _api.post(
          '/api/reviews',
          reviewData,
        );
      } else {
        await _api.put(
          '/api/reviews/$_editingReviewId',
          reviewData,
        );
      }

      if (!mounted) return;

      _nameController.clear();
      _reviewController.clear();

      setState(() {
        _selectedRating = 5;
        _editingReviewId = null;
        _hasSelectedRating = false;
      });

      await _loadReviews();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasEditing
                ? 'Review updated successfully!'
                : 'Review submitted successfully!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasEditing
                ? 'Unable to update review: $e'
                : 'Unable to submit review: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // EDIT REVIEW
  void _editReview(Map<String, dynamic> review) {
    setState(() {
      _editingReviewId = review['_id'].toString();

      _nameController.text =
          review['user_name']?.toString() ?? '';

      _reviewController.text =
          review['review']?.toString() ?? '';

      _selectedRating =
          (review['rating'] as num).toInt();

      _hasSelectedRating = true;
    });
  }

  // CANCEL EDITING
  void _cancelEditing() {
    setState(() {
      _editingReviewId = null;
      _selectedRating = 5;
      _hasSelectedRating = false;
    });

    _nameController.clear();
    _reviewController.clear();
  }

  // DELETE REVIEW FROM MONGODB
  Future<void> _deleteReview(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Review'),
          content: const Text(
            'Are you sure you want to delete this review?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await _api.delete('/api/reviews/$id');

      if (!mounted) return;

      if (_editingReviewId == id) {
        _cancelEditing();
      }

      await _loadReviews();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete review: $e'),
        ),
      );
    }
  }

  // DISPLAY STARS
  Widget _displayStars(int rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < rating ? Icons.star : Icons.star_border,
          color: Colors.amber,
          size: 18,
        );
      }),
    );
  }

  // FORMAT REVIEW DATE
  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return '';

    try {
      final date = DateTime.parse(dateValue.toString());
      return date.toLocal().toString().split(' ').first;
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      appBar: AppBar(
        title: const Text(
          'Reviews & Ratings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),

      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh: _loadReviews,

        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // DESTINATION NAME
            Text(
              widget.destinationName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 20),

            // OVERALL RATING
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'Overall Rating',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    _displayedAverageRating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),

                  _displayStars(
                    _displayedAverageRating.round(),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    _hasSelectedRating
                        ? 'Your Selected Rating'
                        : '${_reviews.length} Reviews',
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // REVIEW FORM TITLE
            Text(
              _editingReviewId == null
                  ? 'Write a Review'
                  : 'Edit Your Review',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 15),

            // REVIEW FORM
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'Rate your experience',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  _buildStarSelector(),

                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Your Name',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: _reviewController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Write your experience',
                      alignLabelWithHint: true,
                      prefixIcon: const Icon(Icons.rate_review),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed:
                      _isSaving ? null : _saveReview,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : Text(
                        _editingReviewId == null
                            ? 'Submit Review'
                            : 'Update Review',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  if (_editingReviewId != null)
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : _cancelEditing,
                      child: const Text('Cancel Editing'),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // CUSTOMER REVIEWS
            const Text(
              'Customer Reviews',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 15),

            if (_reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.all(25),
                child: Column(
                  children: [
                    Icon(
                      Icons.rate_review_outlined,
                      size: 50,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'No reviews yet. Be the first to review!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),

            ..._reviews.map((review) {
              final rating =
              (review['rating'] as num).toInt();

              final id = review['_id'].toString();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: Colors.white,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor:
                            AppColors.iceBlue,
                            child: Icon(
                              Icons.person,
                              color: AppColors.primaryBlue,
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              review['user_name']?.toString() ??
                                  'Anonymous',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),

                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editReview(review);
                              } else if (value == 'delete') {
                                _deleteReview(id);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      _displayStars(rating),

                      const SizedBox(height: 10),

                      Text(
                        review['review']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.textGrey,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        _formatDate(review['created_at']),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/app_colors.dart';
import '../data/saved_places.dart';
import 'destination_reviews_screen.dart';

class DestinationDetailsScreen extends StatelessWidget {
  final Map<String, String> place;

  const DestinationDetailsScreen({
    super.key,
    required this.place,
  });

  // ==========================================
  // GET DESTINATION IMAGE
  // ==========================================

  String get destinationImage {
    return place['image'] ??
        place['image_url'] ??
        '';
  }

  // ==========================================
  // OPEN GOOGLE MAPS
  // ==========================================

  Future<void> _openGoogleMaps(BuildContext context) async {
    final destination =
        '${place['name']}, ${place['district']}, Sri Lanka';

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': destination,
      },
    );

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to open Google Maps. Check your Internet connection.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Google Maps error: $e');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Google Maps requires an Internet connection.',
            ),
          ),
        );
      }
    }
  }

  // ==========================================
  // SHARE DESTINATION
  // ==========================================

  Future<void> _shareDestination() async {
    final destination =
        '${place['name']}, ${place['district']}, Sri Lanka';

    final mapsUrl = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': destination,
      },
    );

    final shareText = '''
Explore ${place['name']}!

Location: ${place['district']} District, Sri Lanka

Category: ${place['category']}

${place['description']}

View on Google Maps:
$mapsUrl

Shared via RoamMe Travel App.
''';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Explore ${place['name']} with RoamMe',
        ),
      );
    } catch (e) {
      debugPrint('Destination sharing error: $e');
    }
  }

  // ==========================================
  // OPEN REVIEWS
  // ==========================================

  void _openReviews(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DestinationReviewsScreen(
          destinationName: place['name'] ?? 'Destination',
        ),
      ),
    );
  }

  // ==========================================
  // BUILD UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      body: ValueListenableBuilder<List<Map<String, String>>>(
        valueListenable: SavedPlaces.places,

        builder: (context, savedPlaces, child) {
          final isSaved = savedPlaces.any(
                (item) => item['name'] == place['name'],
          );

          return CustomScrollView(
            slivers: [
              // ==================================
              // DESTINATION HEADER
              // ==================================

              SliverAppBar(
                expandedHeight: 300,
                pinned: true,

                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,

                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    place['name'] ?? 'Destination',

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,

                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),

                  background: Stack(
                    fit: StackFit.expand,

                    children: [
                      // DESTINATION IMAGE

                      Image.network(
                        destinationImage,

                        fit: BoxFit.cover,

                        errorBuilder: (
                            context,
                            error,
                            stackTrace,
                            ) {
                          return Container(
                            color: AppColors.iceBlue,

                            child: const Icon(
                              Icons.landscape,
                              size: 100,
                              color: AppColors.primaryBlue,
                            ),
                          );
                        },
                      ),

                      // IMAGE GRADIENT

                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,

                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.65),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                actions: [
                  // SHARE BUTTON

                  IconButton(
                    tooltip: 'Share Destination',

                    icon: const Icon(
                      Icons.share,
                      color: Colors.white,
                    ),

                    onPressed: _shareDestination,
                  ),

                  // SAVE BUTTON

                  IconButton(
                    tooltip: 'Save Destination',

                    icon: Icon(
                      isSaved
                          ? Icons.favorite
                          : Icons.favorite_border,

                      color: isSaved
                          ? Colors.red
                          : Colors.white,

                      size: 28,
                    ),

                    onPressed: () async {
                      try {
                        await SavedPlaces.toggle(place);

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          SnackBar(
                            content: Text(
                              isSaved
                                  ? 'Removed from Saved'
                                  : 'Added to Saved',
                            ),

                            duration: const Duration(seconds: 1),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Unable to update Saved Places.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),

              // ==================================
              // DESTINATION INFORMATION
              // ==================================

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      // DESTINATION NAME

                      Text(
                        place['name'] ?? '',

                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // LOCATION

                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: AppColors.primaryBlue,
                          ),

                          const SizedBox(width: 6),

                          Expanded(
                            child: Text(
                              '${place['district']} District, Sri Lanka',

                              style: const TextStyle(
                                color: AppColors.textGrey,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // CATEGORY

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),

                        decoration: BoxDecoration(
                          color: AppColors.iceBlue,

                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: Text(
                          place['category'] ?? 'Destination',

                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // ABOUT DESTINATION

                      const Text(
                        'About Destination',

                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        place['description'] ?? '',

                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.7,
                          color: AppColors.textGrey,
                        ),
                      ),

                      const SizedBox(height: 25),

                      // ==================================
                      // GOOGLE MAPS BUTTON
                      // ==================================

                      SizedBox(
                        width: double.infinity,
                        height: 52,

                        child: ElevatedButton.icon(
                          onPressed: () {
                            _openGoogleMaps(context);
                          },

                          icon: const Icon(
                            Icons.directions,
                            color: Colors.white,
                          ),

                          label: const Text(
                            'View Location & Directions',

                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),

                            elevation: 0,
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // ==================================
                      // REVIEWS AND RATINGS
                      // ==================================

                      SizedBox(
                        width: double.infinity,
                        height: 52,

                        child: OutlinedButton.icon(
                          onPressed: () {
                            _openReviews(context);
                          },

                          icon: const Icon(
                            Icons.star_rate_rounded,
                            color: AppColors.primaryBlue,
                          ),

                          label: const Text(
                            'Reviews & Ratings',

                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: AppColors.primaryBlue,
                            ),

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // ==================================
                      // INFORMATION CARD
                      // ==================================

                      Container(
                        width: double.infinity,

                        padding: const EdgeInsets.all(16),

                        decoration: BoxDecoration(
                          color: Colors.white,

                          borderRadius: BorderRadius.circular(15),
                        ),

                        child: const Row(
                          children: [
                            Icon(
                              Icons.public,
                              color: AppColors.primaryBlue,
                              size: 28,
                            ),

                            SizedBox(width: 12),

                            Expanded(
                              child: Text(
                                'Explore the beauty of Sri Lanka.',

                                style: TextStyle(
                                  color: AppColors.textDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
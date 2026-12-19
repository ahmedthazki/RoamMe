import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../data/saved_places.dart';
import '../data/database_helper.dart';
import 'destination_details_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String selectedCategory = 'All';

  final TextEditingController _searchController =
  TextEditingController();

  String searchQuery = '';

  bool isLoading = true;

  // ==========================================
  // DEFAULT DESTINATIONS
  // ==========================================

  final List<Map<String, String>> defaultDestinations = [
    {
      'name': 'Ella',
      'district': 'Badulla',
      'category': 'Nature',
      'description': 'Beautiful mountains and scenic views.',
      'image':
      'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?w=800',
    },
    {
      'name': 'Sigiriya',
      'district': 'Matale',
      'category': 'Culture',
      'description': 'Explore the famous Lion Rock.',
      'image':
      'https://images.unsplash.com/photo-1470770841072-f978cf4d019e?w=800',
    },
    {
      'name': 'Mirissa',
      'district': 'Matara',
      'category': 'Beach',
      'description': 'Relax on beautiful sandy beaches.',
      'image':
      'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=800',
    },
    {
      'name': 'Nuwara Eliya',
      'district': 'Nuwara Eliya',
      'category': 'Nature',
      'description': 'Discover tea gardens and cool weather.',
      'image':
      'https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?w=800',
    },
    {
      'name': 'Galle Fort',
      'district': 'Galle',
      'category': 'Culture',
      'description': 'Experience Sri Lankan colonial heritage.',
      'image':
      'https://images.unsplash.com/photo-1518509562904-e7ef99cdcc86?w=800',
    },
    {
      'name': 'Yala',
      'district': 'Hambantota',
      'category': 'Wildlife',
      'description': 'Discover wildlife and national parks.',
      'image':
      'https://images.unsplash.com/photo-1549366021-9f761d450615?w=800',
    },
  ];

  // Destinations displayed in the application
  List<Map<String, String>> destinations = [];

  // ==========================================
  // INITIALISE SCREEN
  // ==========================================

  @override
  void initState() {
    super.initState();

    _loadDestinations();
  }

  // ==========================================
  // LOAD DESTINATIONS FROM SQLITE
  // ==========================================

  Future<void> _loadDestinations() async {
    try {
      final db = DatabaseHelper.instance;

      // Check whether destinations already exist locally.
      final hasCache = await db.hasCachedDestinations();

      if (!hasCache) {
        // First launch: save default destinations locally.
        await db.cacheDestinations(
          defaultDestinations.map((place) {
            return {
              'name': place['name']!,
              'district': place['district']!,
              'category': place['category']!,
              'description': place['description']!,
              'image_url': place['image']!,
            };
          }).toList(),
        );

        debugPrint('Default destinations saved to SQLite.');
      }

      // Load destinations from local database.
      final cachedPlaces = await db.getCachedDestinations();

      final List<Map<String, String>> loadedPlaces =
      cachedPlaces.map((place) {
        return {
          'name': place['name']?.toString() ?? '',
          'district': place['district']?.toString() ?? '',
          'category': place['category']?.toString() ?? '',
          'description': place['description']?.toString() ?? '',
          'image': place['image_url']?.toString() ?? '',
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        destinations = loadedPlaces;
        isLoading = false;
      });

      debugPrint(
        'Destinations loaded from SQLite: ${destinations.length}',
      );
    } catch (e) {
      debugPrint('SQLite destination loading error: $e');

      // Fallback: use default destinations if database loading fails.
      if (!mounted) return;

      setState(() {
        destinations = defaultDestinations;
        isLoading = false;
      });
    }
  }

  // ==========================================
  // SEARCH AND CATEGORY FILTER
  // ==========================================

  List<Map<String, String>> get filteredDestinations {
    return destinations.where((place) {
      final matchesCategory = selectedCategory == 'All' ||
          place['category'] == selectedCategory;

      final query = searchQuery.trim().toLowerCase();

      final matchesSearch =
          (place['name'] ?? '').toLowerCase().contains(query) ||
              (place['district'] ?? '').toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  // ==========================================
  // OPEN DESTINATION DETAILS
  // ==========================================

  void _openDestination(Map<String, String> place) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            DestinationDetailsScreen(place: place),
      ),
    );
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ==========================================
  // BUILD UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final categories = [
      'All',
      'Beach',
      'Nature',
      'Culture',
      'Wildlife',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Explore Sri Lanka',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Find Your Next Destination',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Discover amazing places across Sri Lanka.',
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 22),

            // ==================================
            // SEARCH FIELD
            // ==================================

            TextField(
              controller: _searchController,

              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },

              decoration: InputDecoration(
                hintText: 'Search destinations...',

                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.primaryBlue,
                ),

                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),

                  onPressed: () {
                    _searchController.clear();

                    setState(() {
                      searchQuery = '';
                    });
                  },
                )
                    : null,

                filled: true,
                fillColor: Colors.white,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // ==================================
            // CATEGORIES
            // ==================================

            const Text(
              'Categories',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 15),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,

              child: Row(
                children: categories.map((category) {
                  final isSelected =
                      selectedCategory == category;

                  return Padding(
                    padding: const EdgeInsets.only(right: 10),

                    child: ChoiceChip(
                      label: Text(category),

                      selected: isSelected,

                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: Colors.white,

                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textDark,
                        fontWeight: FontWeight.w600,
                      ),

                      onSelected: (_) {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 25),

            // ==================================
            // DESTINATION COUNT
            // ==================================

            Text(
              'Destinations (${filteredDestinations.length})',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 15),

            // ==================================
            // LOADING INDICATOR
            // ==================================

            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),

                  child: CircularProgressIndicator(
                    color: AppColors.primaryBlue,
                  ),
                ),
              )

            // ==================================
            // EMPTY DESTINATION MESSAGE
            // ==================================

            else if (filteredDestinations.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),

                  child: Text(
                    'No destinations found.',
                    style: TextStyle(
                      color: AppColors.textGrey,
                    ),
                  ),
                ),
              )

            // ==================================
            // DESTINATION LIST
            // ==================================

            else
              ListView.builder(
                shrinkWrap: true,

                physics: const NeverScrollableScrollPhysics(),

                itemCount: filteredDestinations.length,

                itemBuilder: (context, index) {
                  final place = filteredDestinations[index];

                  return Card(
                    color: Colors.white,
                    elevation: 1,

                    margin: const EdgeInsets.only(bottom: 15),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),

                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),

                      // DESTINATION IMAGE
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),

                        child: Image.network(
                          place['image'] ?? '',

                          width: 65,
                          height: 65,

                          fit: BoxFit.cover,

                          errorBuilder: (
                              context,
                              error,
                              stackTrace,
                              ) {
                            return Container(
                              width: 65,
                              height: 65,

                              color: AppColors.iceBlue,

                              child: const Icon(
                                Icons.location_on,
                                color: AppColors.primaryBlue,
                                size: 30,
                              ),
                            );
                          },
                        ),
                      ),

                      // DESTINATION NAME
                      title: Text(
                        place['name'] ?? '',

                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),

                      // DESTINATION INFORMATION
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),

                        child: Text(
                          '${place['district']} District\n'
                              '${place['description']}',

                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 12,
                          ),
                        ),
                      ),

                      isThreeLine: true,

                      // ==================================
                      // FAVOURITE BUTTON
                      // ==================================

                      trailing: ValueListenableBuilder<
                          List<Map<String, String>>>(
                        valueListenable: SavedPlaces.places,

                        builder: (context, savedPlaces, child) {
                          final isSaved = savedPlaces.any(
                                (item) =>
                            item['name'] == place['name'],
                          );

                          return IconButton(
                            icon: Icon(
                              isSaved
                                  ? Icons.favorite
                                  : Icons.favorite_border,

                              color: isSaved
                                  ? Colors.red
                                  : AppColors.textGrey,

                              size: 27,
                            ),

                            onPressed: () {
                              SavedPlaces.toggle(place);

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isSaved
                                        ? '${place['name']} removed from Saved.'
                                        : '${place['name']} added to Saved.',
                                  ),

                                  duration:
                                  const Duration(seconds: 1),
                                ),
                              );
                            },
                          );
                        },
                      ),

                      // OPEN DETAILS
                      onTap: () {
                        _openDestination(place);
                      },
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
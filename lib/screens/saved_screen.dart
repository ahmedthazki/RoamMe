
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../data/saved_places.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Saved Places',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Favourite Destinations ❤️',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Keep your favourite travel places in one place.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textGrey,
              ),
            ),

            const SizedBox(height: 22),

            Expanded(
              child: ValueListenableBuilder<
                  List<Map<String, String>>>(
                valueListenable: SavedPlaces.places,
                builder: (context, savedPlaces, child) {
                  if (savedPlaces.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bookmark_border_rounded,
                            size: 75,
                            color: AppColors.primaryBlue,
                          ),

                          SizedBox(height: 15),

                          Text(
                            'No Saved Places Yet',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),

                          SizedBox(height: 8),

                          Text(
                            'Explore destinations and save your favourites.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: savedPlaces.length,
                    itemBuilder: (context, index) {
                      final place = savedPlaces[index];

                      final imageUrl =
                          place['image_url'] ??
                              place['image'] ??
                              '';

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
                            child: imageUrl.isNotEmpty
                                ? Image.network(
                              imageUrl,
                              width: 65,
                              height: 65,
                              fit: BoxFit.cover,

                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) {
                                  return child;
                                }

                                return Container(
                                  width: 65,
                                  height: 65,
                                  color: AppColors.iceBlue,
                                  child: const Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                );
                              },

                              errorBuilder:
                                  (context, error, stackTrace) {
                                return _imagePlaceholder();
                              },
                            )
                                : _imagePlaceholder(),
                          ),

                          // DESTINATION NAME
                          title: Text(
                            place['name'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),

                          // DESTINATION DETAILS
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              '${place['district'] ?? ''} District\n'
                                  '${place['description'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ),

                          isThreeLine: true,

                          // REMOVE FROM SAVED
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.favorite,
                              color: Colors.red,
                              size: 25,
                            ),
                            onPressed: () async {
                              final name = place['name'] ?? '';

                              await SavedPlaces.remove(name);

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '$name removed from Saved.',
                                  ),
                                  duration:
                                  const Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FALLBACK IMAGE
  Widget _imagePlaceholder() {
    return Container(
      width: 65,
      height: 65,
      color: AppColors.iceBlue,
      child: const Icon(
        Icons.location_on_rounded,
        color: AppColors.primaryBlue,
        size: 30,
      ),
    );
  }
}

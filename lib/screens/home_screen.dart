
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/connectivity_service.dart';

import 'explore_screen.dart';
import 'saved_screen.dart';
import 'profile_screen.dart';
import 'trip_planner_screen.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<String> _userNameFuture;

  String? _profileImagePath;
  bool? _isOnline;

  StreamSubscription<bool>? _connectivitySubscription;

  static const String _photoKey = 'profile_photo_path';

  @override
  void initState() {
    super.initState();

    _loadHomeProfile();
    _initializeConnectivity();
  }

  // Load user name and profile photo
  Future<void> _loadHomeProfile() async {
    _userNameFuture = AuthService.getUserName();

    final prefs = await SharedPreferences.getInstance();
    final savedPath = prefs.getString(_photoKey);

    String? validPath;

    if (savedPath != null && await File(savedPath).exists()) {
      validPath = savedPath;
    }

    if (!mounted) return;

    setState(() {
      _profileImagePath = validPath;
    });
  }

  // Check internet connection
  Future<void> _initializeConnectivity() async {
    try {
      final isConnected =
      await ConnectivityService.checkConnection();

      if (!mounted) return;

      setState(() {
        _isOnline = isConnected;
      });

      _connectivitySubscription =
          ConnectivityService.connectionStream.listen(
                (isConnected) {
              if (!mounted) return;

              setState(() {
                _isOnline = isConnected;
              });
            },
          );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isOnline = false;
      });
    }
  }

  // Open profile and refresh Home Screen
  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProfileScreen(),
      ),
    );

    if (!mounted) return;

    await _loadHomeProfile();
  }

  // Show local notification
  Future<void> _showNotification() async {
    try {
      await NotificationService.showNotification(
        id: 1,
        title: 'Welcome to RoamMe! 🌍',
        body:
        'Discover beautiful destinations and plan your next adventure in Sri Lanka.',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to show notification: $e'),
        ),
      );
    }
  }

  // Network status indicator
  Widget _buildConnectionStatus() {
    if (_isOnline == null) {
      return const Row(
        children: [
          SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),
          SizedBox(width: 8),
          Text(
            'Checking connection...',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGrey,
            ),
          ),
        ],
      );
    }

    final Color statusColor =
    _isOnline! ? Colors.green : Colors.red;

    final String statusText =
    _isOnline! ? 'Online' : 'Offline';

    final IconData statusIcon =
    _isOnline! ? Icons.wifi : Icons.wifi_off;

    return Row(
      children: [
        Icon(
          statusIcon,
          size: 17,
          color: statusColor,
        ),
        const SizedBox(width: 6),
        Text(
          statusText,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: statusColor,
          ),
        ),
      ],
    );
  }

  // Open Trip Planner
  void _openTripPlanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TripPlannerScreen(),
      ),
    );
  }

  // Open Customer Support Chat
  void _openCustomerSupport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(),
      ),
    );
  }

  // Open Explore Screen
  void _openExplore() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ExploreScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(
              Icons.travel_explore,
              color: AppColors.primaryBlue,
              size: 30,
            ),
            SizedBox(width: 8),
            Text(
              'Roam Me',
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.bold,
                fontSize: 23,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _showNotification,
            tooltip: 'Notifications',
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textDark,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: GestureDetector(
              onTap: _openProfile,
              child: CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.iceBlue,
                backgroundImage: _profileImagePath != null
                    ? FileImage(File(_profileImagePath!))
                    : null,
                child: _profileImagePath == null
                    ? const Icon(
                  Icons.person,
                  color: AppColors.primaryBlue,
                  size: 23,
                )
                    : null,
              ),
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dynamic User Name
            FutureBuilder<String>(
              future: _userNameFuture,
              builder: (context, snapshot) {
                final userName = snapshot.data ?? 'Traveller';

                return Text(
                  'Hello, $userName! 👋',
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                );
              },
            ),

            const SizedBox(height: 8),

            const Text(
              'Discover beautiful places in Sri Lanka.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textGrey,
              ),
            ),

            const SizedBox(height: 12),

            _buildConnectionStatus(),

            const SizedBox(height: 20),

            // Trip Planner Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openTripPlanner,
                icon: const Icon(Icons.luggage_outlined),
                label: const Text(
                  'Plan Your Trip',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                  ),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Customer Support Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openCustomerSupport,
                icon: const Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.primaryBlue,
                ),
                label: const Text(
                  'Customer Support',
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                  side: const BorderSide(
                    color: AppColors.primaryBlue,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            // Search Bar
            TextField(
              onSubmitted: (value) {
                _openExplore();
              },
              decoration: InputDecoration(
                hintText: 'Where do you want to go?',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.primaryBlue,
                ),
                suffixIcon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primaryBlue,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Explore Categories
            const Text(
              'Explore Categories',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _categoryItem(
                    'Beaches',
                    'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=400',
                    Icons.beach_access,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _categoryItem(
                    'Mountains',
                    'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=400',
                    Icons.terrain,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _categoryItem(
                    'Culture',
                    'https://images.unsplash.com/photo-1548013146-72479768bada?w=400',
                    Icons.temple_buddhist,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _categoryItem(
                    'Nature',
                    'https://images.unsplash.com/photo-1448375240586-882707db888b?w=400',
                    Icons.forest,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // Popular Destinations Heading
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Popular Destinations',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                TextButton(
                  onPressed: _openExplore,
                  child: const Text('See All'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Destination Images
            SizedBox(
              height: 220,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _destinationCard(
                    'Ella',
                    'Badulla District',
                    'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?w=600',
                    Icons.landscape,
                  ),
                  _destinationCard(
                    'Sigiriya',
                    'Matale District',
                    'https://images.unsplash.com/photo-1606293926075-69a00dbfde81?w=600',
                    Icons.castle,
                  ),
                  _destinationCard(
                    'Galle',
                    'Southern Province',
                    'https://images.unsplash.com/photo-1519046904884-53103b34b206?w=600',
                    Icons.location_city,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // Clickable Travel Banner
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: _openExplore,
                borderRadius: BorderRadius.circular(20),
                child: Ink(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF2563EB),
                        Color(0xFF60A5FA),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Next Adventure Awaits!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Discover, explore and experience Sri Lanka.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 12),
                      Icon(
                        Icons.explore_rounded,
                        color: Colors.white,
                        size: 35,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),

      // Bottom Navigation
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primaryBlue,
        unselectedItemColor: AppColors.textGrey,
        onTap: (index) {
          if (index == 1) {
            _openExplore();
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SavedScreen(),
              ),
            );
          } else if (index == 3) {
            _openProfile();
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border),
            label: 'Saved',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // Image-based Category Card
  Widget _categoryItem(
      String title,
      String imageUrl,
      IconData fallbackIcon,
      ) {
    return GestureDetector(
      onTap: _openExplore,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 68,
              width: double.infinity,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.iceBlue,
                    child: Icon(
                      fallbackIcon,
                      color: AppColors.primaryBlue,
                      size: 30,
                    ),
                  );
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return Container(
                    color: AppColors.iceBlue,
                    child: const Center(
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // Image-based Destination Card
  Widget _destinationCard(
      String name,
      String location,
      String imageUrl,
      IconData fallbackIcon,
      ) {
    return Container(
      width: 175,
      margin: const EdgeInsets.only(right: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 135,
              width: double.infinity,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.iceBlue,
                    child: Icon(
                      fallbackIcon,
                      size: 55,
                      color: AppColors.primaryBlue,
                    ),
                  );
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return Container(
                    color: AppColors.iceBlue,
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

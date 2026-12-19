import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'admin_user_management_screen.dart';
import 'admin_trip_management_screen.dart';
import 'admin_login_screen.dart';
import 'admin_chat_screen.dart';
import 'admin_destination_management_screen.dart';
import 'admin_reviews_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState
    extends State<AdminDashboardScreen> {
  final FlutterSecureStorage _storage =
  const FlutterSecureStorage();

  static const String baseUrl = 'http://10.0.2.2:3000';

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  String adminName = 'System Owner';
  String adminEmail = '';

  int totalTrips = 0;
  int totalReviews = 0;
  int totalConversations = 0;
  int unreadMessages = 0;

  bool _isLoading = true;
  String? _errorMessage;

  static const Color primaryColor = Color(0xFF315BCE);
  static const Color darkColor = Color(0xFF1C2850);
  static const Color backgroundColor = Color(0xFFF5F7FC);

  @override
  void initState() {
    super.initState();
    _loadAdminDetails();
    _loadDashboardStats();
  }

  // ADMIN DETAILS
  Future<void> _loadAdminDetails() async {
    try {
      final name = await _storage.read(key: 'admin_name');
      final email = await _storage.read(key: 'admin_email');

      if (!mounted) return;

      setState(() {
        adminName = name ?? 'System Owner';
        adminEmail = email ?? '';
      });
    } catch (e) {
      debugPrint('Admin details error: $e');
    }
  }

  // DASHBOARD STATISTICS API
  Future<void> _loadDashboardStats() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _storage.read(key: 'admin_token');

      if (token == null || token.isEmpty) {
        throw Exception(
          'Admin token not found. Please login again.',
        );
      }

      final response = await _dio.get(
        '/api/admin/dashboard',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      final responseData = response.data;

      if (responseData is! Map ||
          responseData['success'] != true) {
        throw Exception(
          responseData is Map
              ? responseData['message']?.toString() ??
              'Unable to load dashboard.'
              : 'Invalid server response.',
        );
      }

      final data = responseData['data'];

      if (data is! Map) {
        throw Exception('Invalid dashboard data received.');
      }

      if (!mounted) return;

      setState(() {
        totalTrips =
            (data['totalTrips'] as num?)?.toInt() ?? 0;

        totalReviews =
            (data['totalReviews'] as num?)?.toInt() ?? 0;

        totalConversations =
            (data['totalConversations'] as num?)?.toInt() ?? 0;

        unreadMessages =
            (data['unreadMessages'] as num?)?.toInt() ?? 0;

        _isLoading = false;
        _errorMessage = null;
      });
    } on DioException catch (error) {
      String message = 'Unable to connect to the server.';

      if (error.response?.statusCode == 401) {
        message = 'Session expired. Please login again.';
      } else if (error.response?.statusCode == 403) {
        message = 'Admin access denied.';
      } else if (error.response?.statusCode == 404) {
        message = 'Dashboard API endpoint not found.';
      } else if (error.response != null) {
        final responseData = error.response?.data;

        if (responseData is Map) {
          message = responseData['message']?.toString() ??
              'Server returned an error.';
        } else {
          message =
          'Server error: ${error.response?.statusCode}';
        }
      } else if (
      error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        message = 'Connection timed out. Please try again.';
      } else if (
      error.type == DioExceptionType.connectionError) {
        message =
        'Cannot reach backend. Check server and API address.';
      }

      debugPrint('Dashboard API Error: $error');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
    } catch (error) {
      debugPrint('Dashboard Error: $error');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  // LOGOUT
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to logout?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _storage.delete(key: 'admin_token');
    await _storage.delete(key: 'admin_id');
    await _storage.delete(key: 'admin_name');
    await _storage.delete(key: 'admin_email');

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminLoginScreen(),
      ),
          (route) => false,
    );
  }

  // NAVIGATION
  Future<void> _openScreen(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );

    if (!mounted) return;

    await _loadDashboardStats();
  }

  // USER MANAGEMENT
  void _openUserManagement() {
    _openScreen(
      const AdminUserManagementScreen(),
    );
  }

  void _openDestinationManagement() {
    _openScreen(
      const AdminDestinationManagementScreen(),
    );
  }

  void _openTripManagement() {
    _openScreen(
      const AdminTripManagementScreen(),
    );
  }

  void _openCustomerSupport() {
    _openScreen(
      const AdminChatScreen(),
    );
  }

  // REVIEWS MANAGEMENT
  void _openReviewsManagement() {
    _openScreen(
      const AdminReviewsScreen(),
    );
  }

  // ADMIN PROFILE
  void _openAdminProfile() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.admin_panel_settings,
              color: primaryColor,
            ),
            SizedBox(width: 10),
            Text('Admin Profile'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _profileDetail('Name', adminName),
            const SizedBox(height: 14),
            _profileDetail(
              'Email',
              adminEmail.isEmpty
                  ? 'Not available'
                  : adminEmail,
            ),
            const SizedBox(height: 14),
            _profileDetail('Role', 'System Owner'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _profileDetail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: darkColor,
          ),
        ),
      ],
    );
  }

  // MODULE MESSAGE
  void _showModuleMessage(String module) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$module module is not connected yet.',
        ),
        backgroundColor: primaryColor,
      ),
    );
  }

  // STATISTICS CARD
  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE8ECF4),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isLoading ? '...' : value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: darkColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // MODULE CARD
  Widget _buildModuleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFE8ECF4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: primaryColor,
              size: 30,
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: darkColor,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ADMIN INFORMATION ROW
  Widget _infoRow(
      IconData icon,
      String title,
      String value,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: primaryColor,
          size: 20,
        ),
        const SizedBox(width: 10),
        Text(
          '$title: ',
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: darkColor,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.travel_explore,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'RoamMe Admin',
              style: TextStyle(
                color: darkColor,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _isLoading
                ? null
                : _loadDashboardStats,
            tooltip: 'Refresh Dashboard',
            icon: const Icon(
              Icons.refresh_rounded,
              color: primaryColor,
            ),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(
              Icons.logout_rounded,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _loadDashboardStats,
        color: primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // WELCOME SECTION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF315BCE),
                      Color(0xFF193B91),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ADMIN CONTROL PANEL',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Welcome back, $adminName!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Manage your RoamMe travel platform from one place.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Icon(
                          Icons.verified_user,
                          color: Colors.white,
                          size: 17,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'System Owner',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // DASHBOARD OVERVIEW
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Dashboard Overview',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: darkColor,
                    ),
                  ),
                  if (_isLoading)
                    const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: primaryColor,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 15),

              // API ERROR
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 15),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Dashboard Loading Failed',
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _loadDashboardStats,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),

              // STATISTICS GRID
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
                children: [
                  _buildStatCard(
                    title: 'Total Trips',
                    value: totalTrips.toString(),
                    icon: Icons.flight_takeoff,
                    color: Colors.green,
                  ),
                  _buildStatCard(
                    title: 'Total Reviews',
                    value: totalReviews.toString(),
                    icon: Icons.star_outline,
                    color: Colors.purple,
                  ),
                  _buildStatCard(
                    title: 'Conversations',
                    value: totalConversations.toString(),
                    icon: Icons.chat_bubble_outline,
                    color: Colors.blue,
                  ),
                  _buildStatCard(
                    title: 'Unread Messages',
                    value: unreadMessages.toString(),
                    icon: Icons.mark_chat_unread_outlined,
                    color: Colors.orange,
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // PLATFORM MANAGEMENT
              const Text(
                'Platform Management',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),

              const SizedBox(height: 15),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.15,
                children: [
                  _buildModuleCard(
                    title: 'User Management',
                    subtitle: 'Manage platform users',
                    icon: Icons.people_alt_outlined,
                    onTap: _openUserManagement,
                  ),
                  _buildModuleCard(
                    title: 'Destinations',
                    subtitle: 'Manage travel places',
                    icon: Icons.location_on_outlined,
                    onTap: _openDestinationManagement,
                  ),
                  _buildModuleCard(
                    title: 'Trip Management',
                    subtitle: 'Manage travel plans',
                    icon: Icons.luggage_outlined,
                    onTap: _openTripManagement,
                  ),
                  _buildModuleCard(
                    title: 'Reviews',
                    subtitle: 'Manage customer reviews',
                    icon: Icons.rate_review_outlined,
                    onTap: _openReviewsManagement,
                  ),
                  _buildModuleCard(
                    title: 'Customer Support',
                    subtitle: 'Customer live chat',
                    icon: Icons.chat_bubble_outline,
                    onTap: _openCustomerSupport,
                  ),
                  _buildModuleCard(
                    title: 'Admin Profile',
                    subtitle: 'View admin information',
                    icon: Icons.admin_panel_settings_outlined,
                    onTap: _openAdminProfile,
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // ADMINISTRATOR INFORMATION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE8ECF4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Administrator Information',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: darkColor,
                      ),
                    ),
                    const SizedBox(height: 15),
                    _infoRow(
                      Icons.person_outline,
                      'Name',
                      adminName,
                    ),
                    const SizedBox(height: 12),
                    _infoRow(
                      Icons.email_outlined,
                      'Email',
                      adminEmail.isEmpty
                          ? 'Not available'
                          : adminEmail,
                    ),
                    const SizedBox(height: 12),
                    _infoRow(
                      Icons.security_outlined,
                      'Role',
                      'System Owner',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              const Center(
                child: Text(
                  '© 2026 RoamMe. All Rights Reserved.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ),

              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}

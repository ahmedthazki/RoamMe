import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() => _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  static const Color primary = Color(0xFF315BCE);
  static const Color dark = Color(0xFF1C2850);
  static const String baseUrl = 'http://10.0.2.2:3000';
  static const FlutterSecureStorage storage = FlutterSecureStorage();

  final TextEditingController searchController = TextEditingController();
  late final Dio dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
  ));

  List<Map<String, dynamic>> users = [];
  bool loading = true;
  String? error;
  String statusFilter = 'all';
  int total = 0;

  @override
  void initState() {
    super.initState();
    loadUsers();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    loadUsers();
  }

  Future<Options> _authOptions() async {
    final token = await storage.read(key: 'admin_token');
    if (token == null || token.isEmpty) throw Exception('Admin session expired. Please login again.');
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Future<void> loadUsers() async {
    if (!mounted) return;
    setState(() { loading = true; error = null; });
    try {
      final response = await dio.get('/api/admin/users',
        queryParameters: {
          'search': searchController.text.trim(),
          if (statusFilter != 'all') 'status': statusFilter,
          'limit': 100,
        },
        options: await _authOptions(),
      );
      final body = response.data;
      if (body is! Map || body['success'] != true || body['data'] is! List) {
        throw Exception(body is Map ? body['message'] ?? 'Invalid server response.' : 'Invalid server response.');
      }
      if (!mounted) return;
      setState(() {
        users = (body['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        total = (body['total'] as num?)?.toInt() ?? users.length;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; error = _errorText(e); });
    }
  }

  String _errorText(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) return data['message'].toString();
      if (e.type == DioExceptionType.connectionError) return 'Cannot connect to backend. Check that node server.js is running.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
    final name = TextEditingController(text: user['name']?.toString() ?? '');
    final email = TextEditingController(text: user['email']?.toString() ?? '');
    final phone = TextEditingController(text: user['phone']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Edit Customer'),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Full name'), validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null),
        TextFormField(controller: email, decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress, validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? 'Enter a valid email' : null),
        TextFormField(controller: phone, decoration: const InputDecoration(labelText: 'Phone'), keyboardType: TextInputType.phone, validator: (v) => v == null || v.trim().isEmpty ? 'Phone is required' : null),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), ElevatedButton(onPressed: () { if (formKey.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('Save'))],
    ));
    if (save == true) {
      try {
        await dio.put('/api/admin/users/${user['id']}', data: {'name': name.text.trim(), 'email': email.text.trim(), 'phone': phone.text.trim()}, options: await _authOptions());
        _showMessage('Customer updated successfully.');
        await loadUsers();
      } catch (e) { _showMessage(_errorText(e), isError: true); }
    }
    name.dispose(); email.dispose(); phone.dispose();
  }

  Future<void> _changeStatus(Map<String, dynamic> user) async {
    final current = user['status']?.toString() ?? 'active';
    final next = current == 'active' ? 'inactive' : 'active';
    try {
      await dio.patch('/api/admin/users/${user['id']}/status', data: {'status': next}, options: await _authOptions());
      _showMessage('Customer account set to $next.');
      await loadUsers();
    } catch (e) { _showMessage(_errorText(e), isError: true); }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete Customer?'),
      content: Text('Delete ${user['name'] ?? 'this customer'} permanently? This action cannot be undone.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red)))],
    ));
    if (confirm != true) return;
    try {
      await dio.delete('/api/admin/users/${user['id']}', options: await _authOptions());
      _showMessage('Customer deleted.');
      await loadUsers();
    } catch (e) { _showMessage(_errorText(e), isError: true); }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: isError ? Colors.red : primary));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(title: const Text('User Management', style: TextStyle(color: dark, fontWeight: FontWeight.bold)), backgroundColor: Colors.white, foregroundColor: dark, elevation: 0, actions: [IconButton(onPressed: loadUsers, icon: const Icon(Icons.refresh))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Column(children: [
          TextField(controller: searchController, decoration: InputDecoration(hintText: 'Search name, email or phone', prefixIcon: const Icon(Icons.search, color: primary), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text('$total registered customers', style: const TextStyle(color: dark, fontWeight: FontWeight.w600))),
            DropdownButton<String>(value: statusFilter, underline: const SizedBox(), items: const [DropdownMenuItem(value: 'all', child: Text('All accounts')), DropdownMenuItem(value: 'active', child: Text('Active')), DropdownMenuItem(value: 'inactive', child: Text('Inactive'))], onChanged: (v) { if (v != null) setState(() { statusFilter = v; }); loadUsers(); }),
          ]),
        ])),
        Expanded(child: loading ? const Center(child: CircularProgressIndicator(color: primary)) : error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off, size: 44, color: Colors.red), const SizedBox(height: 12), Text(error!, textAlign: TextAlign.center), const SizedBox(height: 12), ElevatedButton(onPressed: loadUsers, child: const Text('Try Again'))]))) : users.isEmpty ? const Center(child: Text('No customers found.')) : RefreshIndicator(onRefresh: loadUsers, child: ListView.separated(padding: const EdgeInsets.all(16), itemCount: users.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (context, index) {
          final user = users[index];
          final active = user['status'] == 'active';
          return Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE8ECF4))), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [CircleAvatar(backgroundColor: primary.withOpacity(.1), child: const Icon(Icons.person_outline, color: primary)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(user['name']?.toString() ?? 'Unnamed', style: const TextStyle(fontWeight: FontWeight.bold, color: dark)), Text(user['email']?.toString() ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12))])), Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: active ? Colors.green.withOpacity(.1) : Colors.red.withOpacity(.1), borderRadius: BorderRadius.circular(20)), child: Text(active ? 'Active' : 'Inactive', style: TextStyle(color: active ? Colors.green : Colors.red, fontSize: 11, fontWeight: FontWeight.w600)))]),
            const SizedBox(height: 10), Text('Phone: ${user['phone'] ?? 'Not provided'}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
            const Divider(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [TextButton.icon(onPressed: () => _changeStatus(user), icon: Icon(active ? Icons.block : Icons.check_circle_outline, size: 17), label: Text(active ? 'Deactivate' : 'Activate')), IconButton(tooltip: 'Edit', onPressed: () => _editUser(user), icon: const Icon(Icons.edit_outlined, color: primary)), IconButton(tooltip: 'Delete', onPressed: () => _deleteUser(user), icon: const Icon(Icons.delete_outline, color: Colors.red))]),
          ])));
        }))),
      ]),
    );
  }
}

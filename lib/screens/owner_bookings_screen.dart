import 'package:flutter/material.dart';
import '../services/api_service.dart';

class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({super.key});

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> {
  final ApiService _api = ApiService();
  bool _loading = true;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.fetchOwnerBookings();
    setState(() => _loading = false);
    if (res['success'] == true && res['data'] != null) {
      final data = res['data'];
      final List<dynamic> list = (data is Map && data['data'] != null)
          ? (data['data'] as List<dynamic>)
          : (data is List ? data : []);
      setState(() => _items = list);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Failed to load bookings')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner bookings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('No bookings found'))
              : ListView.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, idx) {
                    final b = _items[idx] as Map<String, dynamic>;
                    final listing = b['listing'] != null
                        ? (b['listing']['title'] ?? b['listing']['id'])
                        : (b['listing_title'] ?? 'Listing');
                    final user = b['user'] != null
                        ? (b['user']['name'] ?? b['user']['email'])
                        : (b['user_name'] ?? 'Customer');
                    final status = b['status'] ?? 'unknown';
                    final dates =
                        (b['start_date'] != null && b['end_date'] != null)
                            ? '${b['start_date']} → ${b['end_date']}'
                            : '';
                    final amount = b['amount'] ?? '';
                    return ListTile(
                      title: Text('$listing'),
                      subtitle: Text('Customer: $user\n$dates'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Status: $status'),
                          const SizedBox(height: 6),
                          Text('TZS ${amount ?? ''}'),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'transaction_status_screen.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final ApiService _api = ApiService();
  bool _loading = true;
  List<dynamic> _items = [];
  int _page = 1;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      _hasMore = true;
      _items = [];
    }
    if (!_hasMore) return;
    setState(() => _loading = true);
    final res = await _api.fetchTransactions(page: _page);
    setState(() => _loading = false);
    if (res['success'] == true && res['data'] != null) {
      final data = res['data'];
      // Accept either { data: [...], meta: {...} } or a plain list
      final List<dynamic> list = (data is Map && data.containsKey('data'))
          ? (data['data'] as List<dynamic>)
          : (data is List ? data : []);
      setState(() {
        if (_page == 1) {
          _items = list;
        } else {
          _items.addAll(list);
        }
        // simple pagination check
        if (list.isEmpty) {
          _hasMore = false;
        } else {
          _page += 1;
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Failed to load')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        child: _loading && _items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                itemCount: _items.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= _items.length) {
                    // load more indicator
                    _load();
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final item = _items[i] as Map<String, dynamic>;
                  final status = item['status'] ?? 'unknown';
                  final amount = item['amount'] ?? '';
                  final ref = item['reference'] ?? item['id'].toString();
                  return ListTile(
                    title: Text('TZS $amount'),
                    subtitle: Text('Ref: $ref'),
                    trailing: Text(status.toString()),
                    onTap: () {
                      final id = item['id'] as int? ?? 0;
                      if (id > 0) {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                TransactionStatusScreen(transactionId: id)));
                      }
                    },
                  );
                },
              ),
      ),
    );
  }
}

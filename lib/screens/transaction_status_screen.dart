import 'dart:async';

import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TransactionStatusScreen extends StatefulWidget {
  final int transactionId;

  const TransactionStatusScreen({super.key, required this.transactionId});

  @override
  State<TransactionStatusScreen> createState() =>
      _TransactionStatusScreenState();
}

class _TransactionStatusScreenState extends State<TransactionStatusScreen> {
  final ApiService _api = ApiService();
  Timer? _timer;
  Map? _tx;
  bool _loading = true;
  String _status = 'pending';

  Future<void> _fetch() async {
    final res = await _api.getTransaction(widget.transactionId);
    if (res['success'] == true) {
      setState(() {
        _tx = res['data'] as Map?;
        _status = (_tx != null && _tx!['status'] != null)
            ? _tx!['status'].toString()
            : 'pending';
        _loading = false;
      });
    } else {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _fetch();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (_status == 'pending') await _fetch();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaction status')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Status: ${_status.isNotEmpty ? _status : 'unknown'}',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (_tx != null) ...[
                  Text('Reference: ${_tx!['reference'] ?? _tx!['id'] ?? ''}'),
                  const SizedBox(height: 8),
                  Text('Amount: ${_tx!['amount'] ?? ''}'),
                  const SizedBox(height: 8),
                  Text('Method: ${_tx!['payment_method'] ?? ''}'),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close')),
              ]),
      ),
    );
  }
}

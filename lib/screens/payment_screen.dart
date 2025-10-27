import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import 'transaction_status_screen.dart';

class PaymentScreen extends StatefulWidget {
  final int listingId;
  final double amount;
  final String method; // 'mobile' or 'bank'
  final String? ownerPhone;
  final String? ownerBankAccount;
  final String? ownerBankName;
  final String? ownerAccountName;
  final int? bookingId;

  const PaymentScreen({
    super.key,
    required this.listingId,
    required this.amount,
    required this.method,
    this.ownerPhone,
    this.ownerBankAccount,
    this.ownerBankName,
    this.ownerAccountName,
    this.bookingId,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _api = ApiService();
  bool _loading = false;

  // Mobile fields
  String _phone = '';
  String _provider = 'vodacom';

  // Bank fields
  String _accountName = '';
  String _accountNumber = '';
  String _bankName = '';

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    Map<String, dynamic> res;
    if (widget.method == 'mobile') {
      // prefer ownerPhone if provided
      final phoneToUse =
          widget.ownerPhone != null && widget.ownerPhone!.trim().isNotEmpty
              ? widget.ownerPhone!
              : _phone;
      res = await _api.initiateMobilePayment(
          listingId: widget.listingId,
          amount: widget.amount,
          phone: phoneToUse,
          provider: _provider,
          bookingId: widget.bookingId);
    } else {
      // prefer owner bank details when available
      final acctToUse = widget.ownerBankAccount != null &&
              widget.ownerBankAccount!.trim().isNotEmpty
          ? widget.ownerBankAccount!
          : _accountNumber;
      final nameToUse = widget.ownerAccountName != null &&
              widget.ownerAccountName!.trim().isNotEmpty
          ? widget.ownerAccountName!
          : _accountName;
      final bankToUse = widget.ownerBankName != null &&
              widget.ownerBankName!.trim().isNotEmpty
          ? widget.ownerBankName!
          : _bankName;
      res = await _api.initiateBankPayment(
          listingId: widget.listingId,
          amount: widget.amount,
          accountName: nameToUse,
          accountNumber: acctToUse,
          bankName: bankToUse,
          bookingId: widget.bookingId);
    }
    setState(() => _loading = false);
    if (res['success'] == true) {
      final data = res['data'];
      // Show success + server instructions if provided
      final msg = res['message'] ?? 'Payment initiated';

      // Try to resolve a transaction id from the response immediately
      final txId = await _resolveTransactionIdFromResponse(data);
      if (txId != null) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => TransactionStatusScreen(transactionId: txId)));
        return;
      }

      // No transaction id yet: attempt automatic polling for a short window while showing instructions
      bool found = false;
      int foundId = 0;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          // start background polling
          () async {
            // small initial delay to give backend time to create a transaction (if it will)
            await Future.delayed(const Duration(seconds: 2));
            const int attempts = 10; // ~30s with 3s interval
            for (int i = 0; i < attempts; i++) {
              final tryId = await _tryResolveTransactionAfterPush(data);
              if (tryId != null) {
                found = true;
                foundId = tryId;
                try {
                  Navigator.of(ctx).pop();
                } catch (_) {}
                break;
              }
              await Future.delayed(const Duration(seconds: 3));
            }
            if (!found) {
              try {
                Navigator.of(ctx).pop();
              } catch (_) {}
            }
          }();

          return AlertDialog(
            title: const Text('Payment'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((msg) +
                    (data != null &&
                            data is Map &&
                            data.containsKey('instructions')
                        ? '\n\n' + data['instructions']
                        : '\n\nA push has been sent to your phone. Enter your mobile money PIN to complete the payment.')),
                const SizedBox(height: 12),
                if (data is Map && data['reference'] != null) ...[
                  Text('Reference: ${data['reference']}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(children: [
                    ElevatedButton(
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: data['reference'].toString()));
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Reference copied')));
                      },
                      child: const Text('Copy reference'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Share'),
                    ),
                  ]),
                  const SizedBox(height: 12),
                ],
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 8),
                const Text('Waiting for confirmation...'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      );

      if (found && foundId > 0) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => TransactionStatusScreen(transactionId: foundId)));
        return;
      }

      // Polling didn't find a transaction; show fallback dialog with manual 'Check status'
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((msg) +
                  (data != null &&
                          data is Map &&
                          data.containsKey('instructions')
                      ? '\n\n' + data['instructions']
                      : '\n\nA push has been sent to your phone. Enter your mobile money PIN to complete the payment.')),
              const SizedBox(height: 8),
              if (data is Map && data['reference'] != null) ...[
                Text('Reference: ${data['reference']}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(children: [
                  ElevatedButton(
                    onPressed: () {
                      Clipboard.setData(
                          ClipboardData(text: data['reference'].toString()));
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Reference copied')));
                    },
                    child: const Text('Copy reference'),
                  ),
                ]),
                const SizedBox(height: 8),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final tryId = await _tryResolveTransactionAfterPush(data);
                if (tryId != null) {
                  Navigator.of(context).pushReplacement(MaterialPageRoute(
                      builder: (_) =>
                          TransactionStatusScreen(transactionId: tryId)));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                          'No transaction found yet. Please try again in a few seconds.')));
                }
              },
              child: const Text('Check status'),
            ),
          ],
        ),
      );
      Navigator.of(context).pop(true);
      return;
    }
    final message = res['message'] ?? 'Payment failed';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<int?> _resolveTransactionIdFromResponse(dynamic data) async {
    try {
      if (data == null) return null;
      if (data is Map) {
        // direct transaction object
        if (data['transaction'] is Map && data['transaction']['id'] != null) {
          return data['transaction']['id'] is int
              ? data['transaction']['id']
              : int.tryParse(data['transaction']['id'].toString());
        }
        // transaction_id or id
        if (data['transaction_id'] != null) {
          return data['transaction_id'] is int
              ? data['transaction_id']
              : int.tryParse(data['transaction_id'].toString());
        }
        if (data['id'] != null && data.containsKey('payment_method')) {
          // this might be a transaction object
          return data['id'] is int
              ? data['id']
              : int.tryParse(data['id'].toString());
        }
        // if we have a reference, try to look up the transaction by reference
        if (data['reference'] != null) {
          final ref = data['reference'].toString();
          final refRes = await _api.getTransactionByRef(ref);
          if (refRes['success'] == true && refRes['data'] != null) {
            final d = refRes['data'];
            // data could be an object or array or { data: [...] }
            if (d is Map && d.containsKey('data')) {
              final inner = d['data'];
              if (inner is List && inner.isNotEmpty) {
                final first = inner.first;
                if (first is Map && first['id'] != null) return first['id'];
              } else if (inner is Map && inner['id'] != null) {
                return inner['id'];
              }
            } else if (d is List && d.isNotEmpty) {
              final first = d.first;
              if (first is Map && first['id'] != null) return first['id'];
            } else if (d is Map && d['id'] != null) {
              return d['id'];
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<int?> _tryResolveTransactionAfterPush(dynamic data) async {
    // First try resolving directly from the original response
    final found = await _resolveTransactionIdFromResponse(data);
    if (found != null) return found;
    // If the response had a reference, try again after a short delay
    try {
      if (data is Map && data['reference'] != null) {
        await Future.delayed(const Duration(seconds: 2));
        final ref = data['reference'].toString();
        final refRes = await _api.getTransactionByRef(ref);
        if (refRes['success'] == true && refRes['data'] != null) {
          final d = refRes['data'];
          if (d is Map && d.containsKey('data')) {
            final inner = d['data'];
            if (inner is List && inner.isNotEmpty) {
              final first = inner.first;
              if (first is Map && first['id'] != null) return first['id'];
            } else if (inner is Map && inner['id'] != null) {
              return inner['id'];
            }
          } else if (d is List && d.isNotEmpty) {
            final first = d.first;
            if (first is Map && first['id'] != null) return first['id'];
          } else if (d is Map && d['id'] != null) {
            return d['id'];
          }
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.method == 'mobile' ? 'Mobile Payment' : 'Bank Payment')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Amount: TZS ${widget.amount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (widget.method == 'mobile') ...[
                // If owner phone is provided, show it as read-only info and skip phone input
                if (widget.ownerPhone != null &&
                    widget.ownerPhone!.trim().isNotEmpty) ...[
                  Text('Pay to owner mobile: ${widget.ownerPhone}'),
                  const SizedBox(height: 12),
                ] else ...[
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Phone'),
                    keyboardType: TextInputType.phone,
                    onChanged: (v) => _phone = v.trim(),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter phone' : null,
                  ),
                  const SizedBox(height: 12),
                ],
                DropdownButtonFormField<String>(
                  value: _provider,
                  items: ['vodacom', 'airtel', 'tigo']
                      .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(p[0].toUpperCase() + p.substring(1))))
                      .toList(),
                  onChanged: (v) => _provider = v ?? 'vodacom',
                  decoration: const InputDecoration(labelText: 'Provider'),
                ),
              ] else ...[
                if (widget.ownerBankAccount != null &&
                    widget.ownerBankAccount!.trim().isNotEmpty) ...[
                  Text(
                      'Pay to owner account: ${widget.ownerAccountName ?? ''} - ${widget.ownerBankAccount} (${widget.ownerBankName ?? ''})'),
                  const SizedBox(height: 12),
                ] else ...[
                  TextFormField(
                    decoration:
                        const InputDecoration(labelText: 'Account name'),
                    onChanged: (v) => _accountName = v.trim(),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter account name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration:
                        const InputDecoration(labelText: 'Account number'),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => _accountNumber = v.trim(),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter account number'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Bank name'),
                    onChanged: (v) => _bankName = v.trim(),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter bank name'
                        : null,
                  ),
                ],
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : const Text('Pay')),
            ],
          ),
        ),
      ),
    );
  }
}

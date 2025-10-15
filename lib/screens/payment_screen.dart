import 'package:flutter/material.dart';
import '../services/api_service.dart';

class PaymentScreen extends StatefulWidget {
  final int listingId;
  final double amount;
  final String method; // 'mobile' or 'bank'

  const PaymentScreen({super.key, required this.listingId, required this.amount, required this.method});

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
      res = await _api.initiateMobilePayment(listingId: widget.listingId, amount: widget.amount, phone: _phone, provider: _provider);
    } else {
      res = await _api.initiateBankPayment(listingId: widget.listingId, amount: widget.amount, accountName: _accountName, accountNumber: _accountNumber, bankName: _bankName);
    }
    setState(() => _loading = false);
    if (res['success'] == true) {
      final data = res['data'];
      // Show success + server instructions if provided
      final msg = res['message'] ?? 'Payment initiated';
      await showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Payment'), content: Text(msg + (data != null && data is Map && data.containsKey('instructions') ? '\n\n' + data['instructions'] : '')), actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))]));
      Navigator.of(context).pop(true);
      return;
    }
    final message = res['message'] ?? 'Payment failed';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.method == 'mobile' ? 'Mobile Payment' : 'Bank Payment')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Amount: TZS ${widget.amount.toStringAsFixed(2)}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (widget.method == 'mobile') ...[
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Phone'),
                  keyboardType: TextInputType.phone,
                  onChanged: (v) => _phone = v.trim(),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter phone' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _provider,
                  items: ['vodacom', 'airtel', 'tigo'].map((p) => DropdownMenuItem(value: p, child: Text(p[0].toUpperCase() + p.substring(1)))).toList(),
                  onChanged: (v) => _provider = v ?? 'vodacom',
                  decoration: const InputDecoration(labelText: 'Provider'),
                ),
              ] else ...[
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Account name'),
                  onChanged: (v) => _accountName = v.trim(),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter account name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Account number'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => _accountNumber = v.trim(),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter account number' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Bank name'),
                  onChanged: (v) => _bankName = v.trim(),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter bank name' : null,
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _loading ? null : _submit, child: _loading ? const CircularProgressIndicator() : const Text('Pay')),
            ],
          ),
        ),
      ),
    );
  }
}

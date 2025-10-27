import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/listing.dart';
import 'payment_screen.dart';
import 'transaction_status_screen.dart';

class BookingScreen extends StatefulWidget {
  final Listing listing;

  const BookingScreen({super.key, required this.listing});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime? _start;
  DateTime? _end;
  String _paymentMode = 'per_night';
  String _paymentMethod = 'card'; // 'card', 'mobile', 'bank'
  bool _loading = false;
  final ApiService _api = ApiService();

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now,
        lastDate: now.add(const Duration(days: 365)));
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final start = _start ?? DateTime.now();
    final picked = await showDatePicker(
        context: context,
        initialDate: start.add(const Duration(days: 1)),
        firstDate: start.add(const Duration(days: 1)),
        lastDate: start.add(const Duration(days: 366)));
    if (picked != null) setState(() => _end = picked);
  }

  // Note: booking creation is performed inline after payment flows (card/mobile/bank)

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final nights = (_start != null && _end != null && _end!.isAfter(_start!))
        ? _end!.difference(_start!).inDays
        : null;
    double? estimatedTotal;
    if (nights != null) {
      if (listing.propertyType == 'house' && _paymentMode == 'monthly') {
        // months approximate: nights / 30 (round up)
        final months = (nights / 30).ceil();
        estimatedTotal = months * listing.price;
      } else {
        // per night or other property types default to per-night pricing
        estimatedTotal = nights * listing.price;
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text('Book "${listing.title}"')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Price: TZS ${listing.price}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                            onPressed: _pickStart,
                            child: Text(_start == null
                                ? 'Pick start date'
                                : DateFormat.yMMMd().format(_start!))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                            onPressed: _pickEnd,
                            child: Text(_end == null
                                ? 'Pick end date'
                                : DateFormat.yMMMd().format(_end!))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (nights != null) ...[
                    Text('Nights: $nights'),
                    const SizedBox(height: 6),
                    Text(
                        'Estimated total: TZS ${estimatedTotal!.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  // property type is determined by the listing; customers cannot change it here
                  const SizedBox(height: 12),
                  // Payment mode (only relevant for house)
                  if (listing.propertyType == 'house') ...[
                    DropdownButtonFormField<String>(
                      value: _paymentMode,
                      items: const [
                        DropdownMenuItem(
                            value: 'per_night', child: Text('Per night')),
                        DropdownMenuItem(
                            value: 'monthly', child: Text('Monthly')),
                      ],
                      onChanged: (v) =>
                          setState(() => _paymentMode = v ?? 'per_night'),
                      decoration:
                          const InputDecoration(labelText: 'Payment mode'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _paymentMethod,
                    items: const [
                      DropdownMenuItem(value: 'card', child: Text('Card')),
                      DropdownMenuItem(
                          value: 'mobile', child: Text('Mobile money')),
                      DropdownMenuItem(
                          value: 'bank', child: Text('Bank transfer')),
                      DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    ],
                    onChanged: (v) =>
                        setState(() => _paymentMethod = v ?? 'card'),
                    decoration:
                        const InputDecoration(labelText: 'Payment method'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                      onPressed: _loading
                          ? null
                          : () async {
                              // if mobile or bank chosen, create booking first so we have a booking_id,
                              // then open PaymentScreen which will include booking_id in the payment initiation.
                              if (_paymentMethod == 'mobile' ||
                                  _paymentMethod == 'bank') {
                                setState(() => _loading = true);
                                final fmt = DateFormat('yyyy-MM-dd');
                                final res = await _api.createBooking(
                                  listingId: listing.id,
                                  startDate: fmt.format(_start!),
                                  endDate: fmt.format(_end!),
                                  paymentMethod: _paymentMethod,
                                  propertyType: listing.propertyType,
                                  paymentMode: _paymentMode,
                                );
                                setState(() => _loading = false);
                                if (res['success'] == true &&
                                    res['data'] != null) {
                                  // extract booking id from response shapes
                                  dynamic data = res['data'];
                                  int? bookingId;
                                  if (data is Map) {
                                    if (data['id'] != null) {
                                      bookingId = data['id'] as int?;
                                    }
                                    if (bookingId == null &&
                                        data['booking'] is Map) {
                                      bookingId = data['booking']['id'] as int?;
                                    }
                                    if (bookingId == null &&
                                        data['data'] is Map &&
                                        data['data']['booking'] is Map) {
                                      bookingId =
                                          data['data']['booking']['id'] as int?;
                                    }
                                  }
                                  if (bookingId != null) {
                                    final result = await Navigator.of(context)
                                        .push(MaterialPageRoute(
                                            builder: (_) => PaymentScreen(
                                                  listingId: listing.id,
                                                  amount: estimatedTotal ??
                                                      listing.price,
                                                  method: _paymentMethod,
                                                  ownerPhone: listing
                                                          .owner?.phoneNumber ??
                                                      listing.owner
                                                          ?.mobileMoneyNumber,
                                                  ownerBankAccount: listing
                                                      .owner?.bankAccountNumber,
                                                  ownerBankName: null,
                                                  ownerAccountName:
                                                      listing.owner?.name,
                                                  bookingId: bookingId,
                                                )));
                                    if (result == true) {
                                      // Payment initiated; server should create transaction and webhook will confirm
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content:
                                                  Text('Booking created')));
                                      Navigator.of(context).pop(true);
                                      return;
                                    }
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Booking created but booking id not returned by server')));
                                    return;
                                  }
                                }
                                final message =
                                    res['message'] ?? 'Booking failed';
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)));
                                return;
                              }

                              // card flow: proceed with booking creation (card processing happens server-side)
                              if (_paymentMethod == 'card') {
                                setState(() => _loading = true);
                                final fmt = DateFormat('yyyy-MM-dd');
                                final res = await _api.createBooking(
                                  listingId: listing.id,
                                  startDate: fmt.format(_start!),
                                  endDate: fmt.format(_end!),
                                  paymentMethod: 'card',
                                  propertyType: listing.propertyType,
                                  paymentMode: _paymentMode,
                                );
                                setState(() => _loading = false);
                                if (res['success'] == true) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Booking created')));
                                  Navigator.of(context).pop(true);
                                  return;
                                }
                                final message =
                                    res['message'] ?? 'Booking failed';
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)));
                                return;
                              }

                              // Cash flow: prefer server-side created transaction when available
                              if (_paymentMethod == 'cash') {
                                setState(() => _loading = true);
                                final fmt = DateFormat('yyyy-MM-dd');
                                final bookingRes = await _api.createBooking(
                                  listingId: listing.id,
                                  startDate: fmt.format(_start!),
                                  endDate: fmt.format(_end!),
                                  paymentMethod: 'cash',
                                  propertyType: listing.propertyType,
                                  paymentMode: _paymentMode,
                                );

                                if (bookingRes['success'] == true &&
                                    bookingRes['data'] != null) {
                                  final bookingData = bookingRes['data'];
                                  Map? bookingObj;
                                  Map? txObj;

                                  if (bookingData is Map) {
                                    // common shapes: { booking: {...}, transaction: {...} } or { data: { booking: ..., transaction: ... } }
                                    if (bookingData['booking'] != null) {
                                      bookingObj =
                                          bookingData['booking'] as Map?;
                                    }
                                    if (bookingData['transaction'] != null) {
                                      txObj =
                                          bookingData['transaction'] as Map?;
                                    }
                                    if (bookingData['data'] != null &&
                                        bookingData['data'] is Map) {
                                      final inner = bookingData['data'] as Map;
                                      if (inner['booking'] != null) {
                                        bookingObj = inner['booking'] as Map?;
                                      }
                                      if (inner['transaction'] != null) {
                                        txObj = inner['transaction'] as Map?;
                                      }
                                    }
                                    // fallback: bookingData itself might be the booking object
                                    if (bookingObj == null &&
                                        bookingData['id'] != null) {
                                      bookingObj = bookingData as Map?;
                                    }
                                  }

                                  // compute nights and amount for display
                                  final nights = (_start != null &&
                                          _end != null &&
                                          _end!.isAfter(_start!))
                                      ? _end!.difference(_start!).inDays
                                      : 1;
                                  final amount = nights * listing.price;

                                  // if server returned a transaction, use it
                                  if (txObj != null) {
                                    setState(() => _loading = false);
                                    final txData = txObj;
                                    await showDialog<void>(
                                      context: context,
                                      builder: (_) => AlertDialog(
                                        title: const Text(
                                            'Booking & Payment Pending'),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                                'Your booking was created and payment is pending.'),
                                            const SizedBox(height: 8),
                                            Text(
                                                'Transaction reference: ${txData['reference'] ?? txData['id'] ?? ''}'),
                                            const SizedBox(height: 8),
                                            Text(
                                                'Amount: TZS ${txData['amount'] ?? amount}'),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.of(context).pop(),
                                              child: const Text('Close')),
                                          TextButton(
                                            onPressed: () {
                                              Navigator.of(context).pop();
                                              final txId =
                                                  txData['id'] as int? ?? 0;
                                              if (txId > 0) {
                                                Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                        builder: (_) =>
                                                            TransactionStatusScreen(
                                                                transactionId:
                                                                    txId)));
                                              }
                                            },
                                            child: const Text('Track Payment'),
                                          ),
                                        ],
                                      ),
                                    );
                                    Navigator.of(context).pop(true);
                                    return;
                                  }

                                  // fallback: create transaction client-side if server didn't create one
                                  final bookingId = bookingObj != null &&
                                          bookingObj['id'] != null
                                      ? (bookingObj['id'] as int)
                                      : null;
                                  if (bookingId != null) {
                                    final txRes = await _api.createTransaction(
                                        bookingId: bookingId,
                                        amount: amount,
                                        paymentMethod: 'cash',
                                        status: 'pending');
                                    setState(() => _loading = false);
                                    if (txRes['success'] == true) {
                                      final txData = txRes['data'];
                                      await showDialog<void>(
                                        context: context,
                                        builder: (_) => AlertDialog(
                                          title: const Text(
                                              'Booking & Payment Pending'),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                  'Your booking was created and payment is pending.'),
                                              const SizedBox(height: 8),
                                              Text(
                                                  'Transaction reference: ${txData is Map ? (txData['reference'] ?? txData['id'] ?? '') : ''}'),
                                              const SizedBox(height: 8),
                                              Text(
                                                  'Amount: TZS ${txData is Map ? (txData['amount'] ?? amount) : amount}'),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.of(context).pop(),
                                                child: const Text('Close')),
                                            TextButton(
                                              onPressed: () {
                                                Navigator.of(context).pop();
                                                final txId = txData is Map
                                                    ? (txData['id'] as int? ??
                                                        0)
                                                    : 0;
                                                if (txId > 0) {
                                                  Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                          builder: (_) =>
                                                              TransactionStatusScreen(
                                                                  transactionId:
                                                                      txId)));
                                                }
                                              },
                                              child:
                                                  const Text('Track Payment'),
                                            ),
                                          ],
                                        ),
                                      );
                                      Navigator.of(context).pop(true);
                                      return;
                                    }
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(txRes['message'] ??
                                                'Transaction creation failed')));
                                    return;
                                  }
                                }

                                setState(() => _loading = false);
                                final message =
                                    bookingRes['message'] ?? 'Booking failed';
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)));
                                return;
                              }
                            },
                      child: _loading
                          ? const CircularProgressIndicator()
                          : const Text('Pay & Book')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

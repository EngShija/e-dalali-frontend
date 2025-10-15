import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/listing.dart';
import 'payment_screen.dart';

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
  int _guests = 1;
  String _propertyType = 'house';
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please pick start and end dates')));
      return;
    }
    if (!_end!.isAfter(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End date must be after start date')));
      return;
    }
    final nights = _end!.difference(_start!).inDays;
    if (nights <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking must be at least one night')));
      return;
    }
    setState(() => _loading = true);
    final fmt = DateFormat('yyyy-MM-dd');
    final res = await _api.createBooking(
      listingId: widget.listing.id,
      startDate: fmt.format(_start!),
      endDate: fmt.format(_end!),
      guests: _guests,
      paymentMethod: 'card',
      propertyType: _propertyType,
      paymentMode: _paymentMode,
    );
    setState(() => _loading = false);
    if (res['success'] == true) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Booking created')));
      Navigator.of(context).pop(true);
      return;
    }

    // Handle server responses with different status codes
    final status = res['statusCode'] as int?;
    final message = res['message'] ?? 'Booking failed';
    if (status == 422) {
      // show validation message or specific field errors
      final errors = res['errors'] as Map?;
      final first = errors != null && errors.isNotEmpty
          ? (errors.values.first is List
              ? errors.values.first.first
              : errors.values.first.toString())
          : message;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(first.toString())));
    }
    if (status == 409) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    if (status == 403 || status == 404) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final nights = (_start != null && _end != null && _end!.isAfter(_start!))
        ? _end!.difference(_start!).inDays
        : null;
    double? estimatedTotal;
    if (nights != null) {
      if (_propertyType == 'house' && _paymentMode == 'monthly') {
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
                  // Property type selector
                  DropdownButtonFormField<String>(
                    value: _propertyType,
                    items: ['house', 'apartment', 'land', 'commercial']
                        .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t[0].toUpperCase() + t.substring(1))))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _propertyType = v ?? 'house';
                      // reset payment mode when property type changes
                      if (_propertyType != 'house') _paymentMode = 'per_night';
                    }),
                    decoration:
                        const InputDecoration(labelText: 'Property type'),
                  ),
                  const SizedBox(height: 12),
                  // Payment mode (only relevant for house)
                  if (_propertyType == 'house') ...[
                    DropdownButtonFormField<String>(
                      value: _paymentMode,
                      items: [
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
                  DropdownButtonFormField<int>(
                    value: _guests,
                    items: List.generate(6, (i) => i + 1)
                        .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text('$g guest${g > 1 ? 's' : ''}')))
                        .toList(),
                    onChanged: (v) => setState(() => _guests = v ?? 1),
                    decoration: const InputDecoration(labelText: 'Guests'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _paymentMethod,
                    items: [
                      DropdownMenuItem(value: 'card', child: Text('Card')),
                      DropdownMenuItem(
                          value: 'mobile', child: Text('Mobile money')),
                      DropdownMenuItem(
                          value: 'bank', child: Text('Bank transfer')),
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
                              // if mobile or bank chosen, redirect to payment screen first
                              if (_paymentMethod == 'mobile' ||
                                  _paymentMethod == 'bank') {
                                final result = await Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => PaymentScreen(
                                            listingId: listing.id,
                                            amount:
                                                estimatedTotal ?? listing.price,
                                            method: _paymentMethod)));
                                if (result == true) {
                                  // After successful payment, create booking server-side with payment_method set
                                  setState(() => _loading = true);
                                  final fmt = DateFormat('yyyy-MM-dd');
                                  final res = await _api.createBooking(
                                    listingId: listing.id,
                                    startDate: fmt.format(_start!),
                                    endDate: fmt.format(_end!),
                                    guests: _guests,
                                    paymentMethod: _paymentMethod,
                                    propertyType: _propertyType,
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
                                }
                                return;
                              }

                              // card flow: proceed to create booking
                              // with card, we assume payment is immediate
                              await _submit();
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

import 'package:flutter/material.dart';
import '../models/listing.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';
import 'booking_screen.dart';
import '../models/user.dart';
import 'package:http/http.dart' as http;

class ListingDetailScreen extends StatefulWidget {
  final Listing listing;

  const ListingDetailScreen({super.key, required this.listing});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  final ApiService _api = ApiService();
  Listing? _listing;
  bool _loading = false;
  User? _owner;

  @override
  void initState() {
    super.initState();
    _listing = widget.listing;
    // If images are missing or owner info is missing, fetch fresh listing from API
    if ((_listing?.images.isEmpty ?? true) || _listing?.owner == null) {
      _fetchFullListing();
    }
  }

  Future<void> _fetchFullListing() async {
    setState(() => _loading = true);
    final fresh = await _api.getListing(_listing!.id);
    if (fresh != null) {
      setState(() {
        _listing = fresh;
        // if owner not embedded, try fetching by ownerId
        if (_listing?.owner == null && (_listing?.ownerId ?? 0) > 0) {
          _fetchOwnerById(_listing!.ownerId);
        } else {
          _owner = _listing?.owner;
        }
      });
    }
    setState(() => _loading = false);
  }

  Future<void> _fetchOwnerById(int ownerId) async {
    try {
      final u = await _api.fetchUserById(ownerId);
      if (u != null) setState(() => _owner = u);
    } catch (e) {
      print('Failed to fetch owner by id $ownerId: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final listing = _listing!;
    final ownerToShow = _owner ?? listing.owner;
    return Scaffold(
      appBar: AppBar(title: Text(listing.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image gallery (shows images stored in DB via listing.images)
                  if (listing.images.isNotEmpty)
                    SizedBox(
                      height: 260,
                      child: _ImageGallery(images: listing.images),
                    )
                  else
                    Container(
                      height: 200,
                      color: Colors.grey[300],
                      child: const Center(child: Text('No images available')),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(listing.title,
                            style: Theme.of(context).textTheme.headlineMedium),
                        Text('Price: TZS ${listing.price}',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        const SizedBox(height: 16),
                        Text(listing.description),
                        const SizedBox(height: 16),
                        if (ownerToShow != null) ...[
                          const SizedBox(height: 8),
                          Card(
                            elevation: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Owner',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 8),
                                  Text(ownerToShow.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text('Email: ${ownerToShow.email}'),
                                  if (ownerToShow.phoneNumber != null) ...[
                                    const SizedBox(height: 4),
                                    Text('Phone: ${ownerToShow.phoneNumber}'),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        const Text('Map View',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 8),
                        if (listing.latitude != null &&
                            listing.longitude != null) ...[
                          SizedBox(
                            height: 300,
                            child: FlutterMap(
                              options: MapOptions(
                                initialCenter: LatLng(
                                    listing.latitude!, listing.longitude!),
                                initialZoom: 15,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  subdomains: const ['a', 'b', 'c'],
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: LatLng(listing.latitude!,
                                          listing.longitude!),
                                      width: 40,
                                      height: 40,
                                      child: const Icon(Icons.location_on,
                                          color: Colors.red, size: 36),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Center(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.payment),
                              label: const Text('Book & Pay'),
                              onPressed: () async {
                                final booked = await Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            BookingScreen(listing: listing)));
                                if (booked == true) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Booking successful')));
                                }
                              },
                            ),
                          ),
                        ] else
                          const Text('Location not available.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ImageGallery extends StatefulWidget {
  final List images;
  const _ImageGallery({required this.images});

  @override
  State<_ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends State<_ImageGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Column(      
      children: [
        Expanded(
          child: PageView.builder(
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (ctx, i) {
              final img = widget.images[i];
              // try extracting URL from either Map or model object
              dynamic maybeUrl;
              if (img is Map) {
                maybeUrl = img['imageUrl'] ?? img['image_url'] ?? img['url'];
              } else {
                try {
                  maybeUrl = (img as dynamic).imageUrl ??
                      (img as dynamic)['image_url'];
                } catch (e) {
                  maybeUrl = null;
                }
              }

              String raw =
                  (maybeUrl != null) ? maybeUrl.toString() : img.toString();
              raw = raw.trim();
              // strip trailing dots (truncated values like '...')
              raw = raw.replaceAll(RegExp(r'\.{2,}$'), '');
              // remove any trailing dots
              raw = raw.replaceAll(RegExp(r'\.+$'), '');
              String url = raw;
              final origin = ApiService.defaultBaseUrl
                  .replaceFirst(RegExp(r'/api/?$'), '');

              if (!(url.startsWith('http://') || url.startsWith('https://'))) {
                if (!url.startsWith('/')) url = '/$url';
                url = '$origin$url';
              } else {
                // Normalize localhost URLs that may be missing port or have different host
                // Replace http(s)://localhost(:optionalPort) with our API origin
                url = url.replaceFirst(
                    RegExp(r'^https?://localhost(:\d+)?'), origin);
              }

              return GestureDetector(
                onTap: () async {
                  // Debug: print and show resolved URL so developer can verify in browser
                  final cleaned = _cleanUrl(url);
                  print('Resolved image URL: $cleaned');
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Image URL: $cleaned'),
                    duration: const Duration(seconds: 6),
                  ));

                  // Try a HEAD request to check server response (200/404/etc.)
                  try {
                    final resp = await http.head(Uri.parse(cleaned));
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('HTTP ${resp.statusCode}')));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('HEAD request failed: $e')));
                  }

                  showDialog(
                    context: context,
                    builder: (dctx) => Dialog(
                      child: InteractiveViewer(
                        child: Image.network(cleaned,
                            fit: BoxFit.contain,
                            errorBuilder: (c, e, s) => const SizedBox(
                                height: 200,
                                child:
                                    Center(child: Icon(Icons.broken_image)))),
                      ),
                    ),
                  );
                },
                child: Image.network(_cleanUrl(url),
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Container(
                        color: Colors.grey[300],
                        child: const Center(child: Icon(Icons.broken_image)))),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
              widget.images.length,
              (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _index == i ? 12 : 8,
                    height: _index == i ? 12 : 8,
                    decoration: BoxDecoration(
                      color: _index == i
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  )),
        ),
      ],
    );
  }

  String _cleanUrl(String input) {
    var s = input.trim();
    // Remove trailing semicolons, commas, quotes, whitespace, and control chars
    s = s.replaceAll(RegExp(r'[;,\s\x00-\x1F]+$'), '');
    // Remove any accidental trailing dots used as ellipsis
    s = s.replaceAll(RegExp(r'\.+$'), '');
    // Normalize origin: use ApiService origin (it already contains the API port if any)
    final origin =
        ApiService.defaultBaseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    // If backend returned an /api/storage URL, preserve the /api/storage path
    if (s.contains('/api/storage/')) {
      if (s.startsWith('http://') || s.startsWith('https://')) {
        // replace only the host part so the /api/storage path remains
        s = s.replaceFirst(RegExp(r'^https?://[^/]+'), origin);
      } else {
        // relative path like /api/storage/..., make it absolute with the API origin
        if (!s.startsWith('/')) s = '/$s';
        s = '$origin$s';
      }
    } else {
      if (!(s.startsWith('http://') || s.startsWith('https://'))) {
        if (!s.startsWith('/')) s = '/$s';
        s = '$origin$s';
      } else {
        // replace hostname-only localhost/127 occurrences with the configured origin
        s = s.replaceFirst(RegExp(r'^https?://localhost(:\d+)?'), origin);
        s = s.replaceFirst(RegExp(r'^https?://127\.0\.0\.1(:\d+)?'), origin);
      }
    }

    return s;
  }
}

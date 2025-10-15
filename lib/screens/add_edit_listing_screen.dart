import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dart:async';
import 'package:image_picker/image_picker.dart';
import '../models/listing_image.dart';
import 'package:flutter/foundation.dart' as foundation;
import 'dart:typed_data';
import 'dart:io' show File;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class AddEditListingScreen extends StatefulWidget {
  final int? listingId;
  const AddEditListingScreen({super.key, this.listingId});

  @override
  State<AddEditListingScreen> createState() => _AddEditListingScreenState();
}

class _AddEditListingScreenState extends State<AddEditListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _price = TextEditingController();
  String _propertyType = 'house';
  double? _latitude;
  double? _longitude;
  final List<XFile> _newImages = [];
  final List<Uint8List?> _newImageBytes = [];
  final List<ListingImage> _existingImages = [];
  final ApiService _api = ApiService();

  bool _loading = false;
  Map<String, dynamic>? _fieldErrors;

  @override
  void initState() {
    super.initState();
    if (widget.listingId != null) {
      _loadListing(widget.listingId!);
    }
  }

  Future<void> _loadListing(int id) async {
    final listing = await _api.getListing(id);
    if (listing != null) {
      _title.text = listing.title;
      _description.text = listing.description;
      _location.text = listing.locationAddress;
      _price.text = listing.price.toString();
      _propertyType = listing.propertyType.isNotEmpty ? listing.propertyType : 'house';
      _latitude = listing.latitude;
      _longitude = listing.longitude;
      // load existing images for edit mode
      _existingImages.clear();
      _existingImages.addAll(listing.images);
      setState(() {});
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    Map<String, dynamic> res;
    final payload = {
      'title': _title.text,
      'description': _description.text,
      'location_address': _location.text,
      'price': double.tryParse(_price.text) ?? 0,
      'property_type': _propertyType,
      'latitude': _latitude,
      'longitude': _longitude,
    };
    if (widget.listingId != null) {
      res = await _api.updateListing(widget.listingId!, payload);
    } else {
        res = await _api.createListing(
          title: _title.text,
          description: _description.text,
          locationAddress: _location.text,
          latitude: _latitude,
          longitude: _longitude,
          price: double.tryParse(_price.text) ?? 0,
          propertyType: _propertyType,
        );
    }
    setState(() => _loading = false);
    if (res['success'] == true) {
      // If there are new images selected, upload them for the saved listing
      int? savedId;
      final data = res['data'];
      if (data is Map) {
        savedId = data['id'] ?? (data['data'] is Map ? data['data']['id'] : null);
      }
      // If we updated an existing listing, use that id
      if (widget.listingId != null) savedId = widget.listingId!;
      if (savedId != null && _newImages.isNotEmpty) {
        final up = await _api.uploadListingImages(savedId, _newImages);
        if (up['success'] == true) {
          // Try to parse returned image data and add to existing images list so they display immediately
          final returned = up['data'];
          List<dynamic> imgs = [];
          if (returned is Map && returned.containsKey('images')) imgs = returned['images'];
          else if (returned is List) imgs = returned;
          final addedUrls = <String>[];
          for (final im in imgs) {
            try {
              final id = im['id'] ?? im['image_id'] ?? im['imageId'];
              final url = im['image_url'] ?? im['url'] ?? im['path'] ?? im['src'];
              if (id != null && url != null) {
                _existingImages.add(ListingImage(id: id is int ? id : int.parse(id.toString()), listingId: savedId, imageUrl: url.toString()));
                addedUrls.add(url.toString());
              }
            } catch (_) {}
          }
          // Clear new picks
          setState(() {
            _newImages.clear();
            _newImageBytes.clear();
          });
          if (addedUrls.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Uploaded ${addedUrls.length} images')));
            // Log full URLs for debugging
            for (final u in addedUrls) print('Uploaded image: $u');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Images uploaded')));
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Image upload failed: ${up['message']}')));
        }
      }
      Navigator.of(context).pop(true);
    } else {
      if (res.containsKey('errors')) {
        _fieldErrors = res['errors'] as Map<String, dynamic>;
        setState(() {});
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? 'Failed')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.listingId == null ? 'Add Listing' : 'Edit Listing')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.listingId == null ? 'Create a new listing' : 'Edit listing',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    // Images: existing (edit) and new picks
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.photo_library),
                                label: const Text('Pick images'),
                                onPressed: () async {
                                  final picker = ImagePicker();
                                  try {
                                    final picked = await picker.pickMultiImage();
                                    if (picked.isNotEmpty) {
                                      final added = <XFile>[];
                                      final addedBytes = <Uint8List?>[];
                                      for (final x in picked) {
                                        if (foundation.kIsWeb) {
                                          final b = await x.readAsBytes();
                                          added.add(x);
                                          addedBytes.add(b);
                                        } else {
                                          added.add(x);
                                          addedBytes.add(null);
                                        }
                                      }
                                      setState(() {
                                        _newImages.addAll(added);
                                        _newImageBytes.addAll(addedBytes);
                                      });
                                    }
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to pick images: $e')));
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_existingImages.isNotEmpty) ...[
                          const Text('Existing images', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 100,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _existingImages.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (ctx, i) {
                                final img = _existingImages[i];
                                return Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(img.imageUrl, width: 150, height: 100, fit: BoxFit.cover),
                                    ),
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: GestureDetector(
                                        onTap: () async {
                                          final ok = await showDialog<bool>(
                                            context: context,
                                            builder: (dctx) => AlertDialog(
                                              title: const Text('Delete image'),
                                              content: const Text('Are you sure you want to delete this image?'),
                                              actions: [
                                                TextButton(onPressed: () => Navigator.of(dctx).pop(false), child: const Text('Cancel')),
                                                TextButton(onPressed: () => Navigator.of(dctx).pop(true), child: const Text('Delete')),
                                              ],
                                            ),
                                          );
                                          if (ok == true) {
                                            final resp = await _api.deleteListingImage(img.id);
                                            if (resp['success'] == true) {
                                              setState(() => _existingImages.removeAt(i));
                                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image deleted')));
                                            } else {
                                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: ${resp['message']}')));
                                            }
                                          }
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                                          padding: const EdgeInsets.all(4),
                                          child: const Icon(Icons.delete, color: Colors.white, size: 18),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (_newImages.isNotEmpty) ...[
                          const Text('New images', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 100,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _newImages.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (ctx, i) {
                                final x = _newImages[i];
                                final bytes = _newImageBytes.length > i ? _newImageBytes[i] : null;
                                Widget imgWidget;
                                if (foundation.kIsWeb) {
                                  imgWidget = bytes != null ? Image.memory(bytes, width: 150, height: 100, fit: BoxFit.cover) : const SizedBox(width: 150, height: 100);
                                } else {
                                  imgWidget = Image.file(File(x.path), width: 150, height: 100, fit: BoxFit.cover);
                                }
                                return Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: imgWidget,
                                    ),
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: GestureDetector(
                                        onTap: () => setState(() {
                                          _newImages.removeAt(i);
                                          if (_newImageBytes.length > i) _newImageBytes.removeAt(i);
                                        }),
                                        child: Container(
                                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                                          padding: const EdgeInsets.all(4),
                                          child: const Icon(Icons.close, color: Colors.white, size: 18),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                    TextFormField(
                      controller: _title,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.06),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        errorText: _fieldErrors?['title']?.first?.toString(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _description,
                      maxLines: 4,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Description is required' : null,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.06),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        errorText: _fieldErrors?['description']?.first?.toString(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _location,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Location is required' : null,
                      decoration: InputDecoration(
                        labelText: 'Location',
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.06),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        errorText: _fieldErrors?['location_address']?.first?.toString(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final val = double.tryParse(v ?? '');
                        if (v == null || v.trim().isEmpty) return 'Price is required';
                        if (val == null || val <= 0) return 'Enter a valid price';
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Price',
                        prefixText: '\$ ',
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.06),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        errorText: _fieldErrors?['price']?.first?.toString(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _propertyType,
                      items: const [
                        DropdownMenuItem(value: 'house', child: Text('House')),
                        DropdownMenuItem(value: 'apartment', child: Text('Apartment')),
                        DropdownMenuItem(value: 'land', child: Text('Land')),
                        DropdownMenuItem(value: 'commercial', child: Text('Commercial')),
                      ],
                      onChanged: (v) => setState(() => _propertyType = v ?? 'house'),
                      decoration: InputDecoration(
                        labelText: 'Property type',
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.06),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(_latitude != null && _longitude != null ? 'Lat: ${_latitude!.toStringAsFixed(6)}, Lng: ${_longitude!.toStringAsFixed(6)}' : 'Location not set',
                              style: Theme.of(context).textTheme.bodyMedium),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.map),
                          label: const Text('Pick location'),
                          onPressed: () async {
                            final selected = await _pickLocation(context, initial: _latitude != null && _longitude != null ? LatLng(_latitude!, _longitude!) : null);
                            if (selected != null) {
                              setState(() {
                                _latitude = selected.latitude;
                                _longitude = selected.longitude;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
                            label: Text(_loading ? 'Saving...' : 'Save Listing'),
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                            onPressed: _loading ? null : _save,
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<LatLng?> _pickLocation(BuildContext context, {LatLng? initial}) async {
    // localSelected holds currently chosen point.
    final defaultCenter = LatLng(0, 0);
    LatLng selected = initial ?? defaultCenter;
    final mapController = MapController();

    // If no initial location provided, attempt to get device location and center map there
    if (initial == null) {
      try {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
          final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          selected = LatLng(pos.latitude, pos.longitude);
        }
      } catch (e) {
        // ignore; fallback to defaultCenter
        print('Could not get current location: $e');
      }
    }

    return showDialog<LatLng>(
      context: context,
      builder: (ctx) {
        LatLng localSelected = selected;
        return StatefulBuilder(builder: (ctx2, setState2) {
          // move map to initial selection (or detected position) once the controller is ready
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              if (localSelected.latitude != 0 || localSelected.longitude != 0) {
                mapController.move(localSelected, initial == null ? 15 : 15);
              }
            } catch (_) {}
          });

          return AlertDialog(
            title: const Text('Pick a location'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: FlutterMap(
                mapController: mapController,
                  options: MapOptions(
                    // flutter_map versions vary; use initialCenter/initialZoom for compatibility
                    initialCenter: localSelected,
                    initialZoom: localSelected.latitude == 0 && localSelected.longitude == 0 ? 2 : 15,
                    onTap: (tapPosition, latlng) {
                      setState2(() {
                        localSelected = latlng;
                        // animate the controller to the tapped location
                        try {
                          mapController.move(latlng, 15);
                        } catch (_) {}
                      });
                    },
                  ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    subdomains: const ['a', 'b', 'c'],
                  ),
                  MarkerLayer(
                    markers: localSelected.latitude == 0 && localSelected.longitude == 0
                        ? []
                        : [
                            Marker(
                              point: localSelected,
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_on, color: Colors.red, size: 36),
                            ),
                          ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.of(ctx).pop(localSelected), child: const Text('Select')),
            ],
          );
        });
      },
    );
  }
}

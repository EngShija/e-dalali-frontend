import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../services/api_service.dart';
import '../models/listing.dart';
import '../providers/auth_provider.dart';
import 'add_edit_listing_screen.dart';
import '../widgets/owner_drawer.dart';

class OwnerListingsScreen extends StatefulWidget {
  const OwnerListingsScreen({super.key});

  @override
  State<OwnerListingsScreen> createState() => _OwnerListingsScreenState();
}

class _OwnerListingsScreenState extends State<OwnerListingsScreen> {
  final ApiService _api = ApiService();
  List<Listing> _listings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final ownerId = auth.currentUser?.ownerId ?? auth.currentUser?.id;
      if (ownerId != null) {
        _listings = await _api.fetchListingsByOwner(ownerId);
        // fallback to owner-specific endpoint if query param returned nothing
        if (_listings.isEmpty) {
          final fallback = await _api.fetchOwnerListings();
          if (fallback.isNotEmpty) _listings = fallback;
        }
      } else {
        // no owner id available, try owner endpoint which uses token to determine owner
        _listings = await _api.fetchOwnerListings();
      }
    } catch (e) {
      print('OwnerListingsScreen _load error: $e');
      _listings = [];
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final currentOwnerId = auth.currentUser?.ownerId ?? auth.currentUser?.id;
    final displayed = currentOwnerId != null ? _listings.where((l) => l.ownerId == currentOwnerId).toList() : <Listing>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).listings),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              final created = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddEditListingScreen()));
              if (created == true) _load();
            },
          ),
        ],
      ),
      drawer: const OwnerDrawer(),
    body: _isLoading
      ? const Center(child: CircularProgressIndicator())
      : displayed.isEmpty
        ? Center(child: Text(AppLocalizations.of(context).noListingsYet))
              : ListView.builder(
                  itemCount: displayed.length,
                  itemBuilder: (context, index) {
                    final l = displayed[index];
                    final isOwnerListing = currentOwnerId != null && l.ownerId == currentOwnerId;
                    return ListTile(
                      title: Text(l.title),
                      subtitle: Text(l.locationAddress),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('\$${l.price}'),
                          if (isOwnerListing) ...[
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () async {
                                final updated = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddEditListingScreen(listingId: l.id)));
                                if (updated == true) _load();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(AppLocalizations.of(context).listings),
                                    content: Text(AppLocalizations.of(context).isSwahili ? 'Una uhakika unataka kufuta tangazo hili?' : 'Are you sure you want to delete this listing?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(AppLocalizations.of(context).isSwahili ? 'Ghairi' : 'Cancel')),
                                      TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(AppLocalizations.of(context).isSwahili ? 'Futa' : 'Delete')),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  final res = await _api.deleteListing(l.id);
                                  if (res['success'] == true) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).deleted)));
                                    _load();
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? AppLocalizations.of(context).deleteFailed)));
                                  }
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

import 'package:flutter/material.dart';
import '../widgets/owner_drawer.dart';
import 'owner_listings_screen.dart';
import 'add_edit_listing_screen.dart';
import 'listing_detail_screen.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import '../models/listing.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  final ApiService _api = ApiService();
  List<Listing> _listings = [];
  bool _loading = true;
  String _query = '';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    // If AuthProvider is still loading, wait for it to finish and retry
    if (auth.isLoading) {
      // listen once
      void listener() {
        if (!auth.isLoading) {
          auth.removeListener(listener);
          _load();
        }
      }
      auth.addListener(listener);
      setState(() => _loading = false);
      return;
    }

    if (auth.currentUser != null) {
      final ownerId = auth.currentUser!.ownerId ?? auth.currentUser!.id;
      print('OwnerDashboard: fetching listings for owner_id=$ownerId');
      final byOwner = await _api.fetchListingsByOwner(ownerId);
      print('OwnerDashboard: fetchListingsByOwner returned count=${byOwner.length}');
      if (byOwner.isNotEmpty) {
        _listings = byOwner;
      } else {
        print('OwnerDashboard: fetchListingsByOwner returned empty, trying fetchOwnerListings() fallback');
        final fallback = await _api.fetchOwnerListings();
        print('OwnerDashboard: fetchOwnerListings returned count=${fallback.length}');
        _listings = fallback;
      }

      // Ensure we only display listings that belong to the current owner.
      final before = _listings.length;
      _listings = _listings.where((l) => l.ownerId == ownerId).toList();
      final after = _listings.length;
      print('OwnerDashboard: filtered listings by owner_id=$ownerId (before=$before, after=$after)');
    } else {
      _listings = [];
    }
    setState(() => _loading = false);
  }

  List<Listing> get _filtered => _query.isEmpty
      ? _listings
      : _listings.where((l) => l.title.toLowerCase().contains(_query.toLowerCase()) || l.locationAddress.toLowerCase().contains(_query.toLowerCase())).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(hintText: AppLocalizations.of(context).isSwahili ? 'Tafuta orodha yako...' : 'Search your listings...', border: InputBorder.none),
                onChanged: (v) => setState(() => _query = v),
              )
            : Text(AppLocalizations.of(context).dashboard),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _query = '';
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // call logout on AuthProvider and navigate to login
              final auth = Provider.of<AuthProvider>(context, listen: false);
              auth.logout();
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
            },
          ),
        ],
      ),
      drawer: const OwnerDrawer(),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header: Owner name and role
                  Builder(builder: (ctx) {
                    final auth = Provider.of<AuthProvider>(context, listen: false);
                    final user = auth.currentUser;
                    return Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppLocalizations.of(context).dashboard, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            if (user != null) ...[
                              Text(user.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(user.role, style: const TextStyle(color: Colors.grey)),
                            ] else
                              const Text('Owner', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  // Stats card full width
                  Card(
                    elevation: 4,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(AppLocalizations.of(context).listings, style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('${_listings.length}', style: const TextStyle(fontSize: 24)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Column(children: [Text(AppLocalizations.of(context).active), const SizedBox(height: 4), Text('${_listings.where((l) => l.status == 'active').length}')]),
                              const SizedBox(width: 12),
                              Column(children: [Text(AppLocalizations.of(context).inactive), const SizedBox(height: 4), Text('${_listings.where((l) => l.status != 'active').length}')]),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OwnerListingsScreen())),
                            child: Text(AppLocalizations.of(context).manageListings),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Small preview list
                  Expanded(
                    child: _filtered.isEmpty
                        ? Center(child: Text(AppLocalizations.of(context).noListingsFound))
                        : ListView.separated(
                            itemCount: _filtered.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, idx) {
                              final l = _filtered[idx];
                              return Card(
                                margin: EdgeInsets.zero,
                                elevation: 2,
                                child: InkWell(
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(l.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                              const SizedBox(height: 6),
                                              Text(l.locationAddress, style: const TextStyle(color: Colors.grey)),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text('TZS ${l.price}'),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          final created = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddEditListingScreen()));
          if (created == true) _load();
        },
      ),
    );
  }
}

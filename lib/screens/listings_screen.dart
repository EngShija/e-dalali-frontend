import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../widgets/customer_drawer.dart';
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart';
import 'listing_detail_screen.dart';

class ListingsScreen extends StatefulWidget {
  const ListingsScreen({super.key});

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ListingProvider>(context, listen: false).fetchListings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const CustomerDrawer(),
      appBar: AppBar(
        leading: Builder(builder: (context) {
          return IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          );
        }),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(hintText: AppLocalizations.of(context).isSwahili ? 'Tafuta orodha...' : 'Search listings...'),
                onChanged: (v) => setState(() => _query = v),
              )
            : Text(AppLocalizations.of(context).listings),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              if (_isSearching) {
                setState(() {
                  _isSearching = false;
                  _query = '';
                  _searchController.clear();
                });
              } else {
                setState(() => _isSearching = true);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          ),
        ],
      ),
      body: Consumer<ListingProvider>(
        builder: (context, listingProvider, child) {
          if (listingProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = listingProvider.listings;
          final filtered = _query.isEmpty
              ? all
              : all.where((l) => l.title.toLowerCase().contains(_query.toLowerCase()) || l.locationAddress.toLowerCase().contains(_query.toLowerCase())).toList();

          if (filtered.isEmpty) {
            return Center(child: Text(AppLocalizations.of(context).isSwahili ? 'Hakuna orodha zilizopatikana.' : 'No listings found.'));
          }

          return ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final listing = filtered[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(listing.title),
                  subtitle: Text(listing.locationAddress),
                  trailing: Text('TZS ${listing.price}'),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ListingDetailScreen(listing: listing),
                    ));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../screens/owner_dashboard.dart';
import '../screens/owner_listings_screen.dart';
import '../screens/account_screen.dart';
import '../screens/owner_bookings_screen.dart';

class OwnerDrawer extends StatelessWidget {
  const OwnerDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(child: Text(AppLocalizations.of(context).ownerMenu)),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: Text(AppLocalizations.of(context).dashboard),
            onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const OwnerDashboard())),
          ),
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: Text(AppLocalizations.of(context).account),
            onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const AccountScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: Text(AppLocalizations.of(context).manageListings),
            onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const OwnerListingsScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long),
            title: const Text('Bookings'),
            onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const OwnerBookingsScreen())),
          ),
          ExpansionTile(
            leading: const Icon(Icons.settings),
            title: Text(AppLocalizations.of(context).settings),
            children: [
              Consumer<ThemeProvider>(builder: (context, theme, _) {
                return SwitchListTile(
                  title: const Text('Dark mode'),
                  value: theme.isDark,
                  onChanged: (_) => theme.toggle(),
                  secondary: const Icon(Icons.brightness_6),
                );
              }),
              Consumer<LocaleProvider>(builder: (context, locale, _) {
                return ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(locale.isSwahili ? 'Swahili' : 'English'),
                  subtitle: Text(
                      locale.isSwahili ? 'Swahili / Kiswahili' : 'English'),
                  trailing: Switch(
                    value: locale.isSwahili,
                    onChanged: (_) => locale.toggle(),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../screens/listings_screen.dart';
import '../screens/account_screen.dart';

class CustomerDrawer extends StatelessWidget {
  const CustomerDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(child: Text(AppLocalizations.of(context).customerMenu)),
          ListTile(
            leading: const Icon(Icons.home),
            title: Text(AppLocalizations.of(context).listings),
            onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ListingsScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: Text(AppLocalizations.of(context).account),
            onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AccountScreen())),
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
                  subtitle: Text(locale.isSwahili ? 'Swahili / Kiswahili' : 'English'),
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

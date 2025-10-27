import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../providers/locale_provider.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    // Listen to LocaleProvider so widgets using AppLocalizations.of(context)
    // rebuild when the locale changes.
    final prov = Provider.of<LocaleProvider>(context, listen: true);
    return AppLocalizations(prov.locale);
  }

  bool get isSwahili => locale.languageCode == 'sw';

  String get appTitle => 'Edalali App';
  String get ownerMenu => isSwahili ? 'Menyu ya Mmiliki' : 'Owner Menu';
  String get dashboard => isSwahili ? 'Dashibodi' : 'Dashboard';
  String get account => isSwahili ? 'Akaunti' : 'Account';
  String get manageListings =>
      isSwahili ? 'Sakinisha nyumba' : 'Manage Listings';
  String get settings => isSwahili ? 'Mipangilio' : 'Settings';
  String get darkMode => isSwahili ? 'Hali ya giza' : 'Dark mode';
  String get customerMenu => isSwahili ? 'Menyu ya Mteja' : 'Customer Menu';
  String get listings => isSwahili ? 'Orodha' : 'Listings';
  String get noListingsFound =>
      isSwahili ? 'Hakuna orodha zilizopatikana.' : 'No listings found.';
  String get noListingsYet =>
      isSwahili ? 'Hakuna orodha bado' : 'No listings yet';
  String get delete => isSwahili ? 'Futa' : 'Delete';
  String get cancel => isSwahili ? 'Ghairi' : 'Cancel';
  String get deleted => isSwahili ? 'Imefutwa' : 'Deleted';
  String get deleteFailed => isSwahili ? 'Imeshindwa kufuta' : 'Delete failed';
  String get profileUpdated =>
      isSwahili ? 'Profaili imesasishwa' : 'Profile updated';
  String get passwordChanged =>
      isSwahili ? 'Nenosiri limebadilishwa' : 'Password changed';
  String get saveProfile => isSwahili ? 'Hifadhi Profaili' : 'Save Profile';
  String get changePassword =>
      isSwahili ? 'Badilisha nenosiri' : 'Change Password';
  String get active => isSwahili ? 'Inafanya kazi' : 'Active';
  String get inactive => isSwahili ? 'Haifanyi kazi' : 'Inactive';
  String get english => isSwahili ? 'Kiingereza' : 'English';
  String get swahili => isSwahili ? 'Kiswahili' : 'Swahili';
  String get language => isSwahili ? 'Lugha' : 'Language';

  /// Small helper to pick English/Swahili text inline.
  String choose(String english, String swahili) =>
      isSwahili ? swahili : english;
}

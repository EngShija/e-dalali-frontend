import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../localization/app_localizations.dart';
import '../providers/auth_provider.dart';
import 'transaction_history_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context);
    if (auth.currentUser != null) {
      _nameController.text = auth.currentUser!.name;
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final res = await auth.updateProfile(name: _nameController.text);
    setState(() => _loading = false);
    if (res == true) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).profileUpdated)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res?.toString() ?? 'Update failed')));
    }
  }

  Future<void> _changePassword() async {
    if (_newPasswordController.text.isEmpty ||
        _currentPasswordController.text.isEmpty) {
      return;
    }
    setState(() => _loading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final res = await auth.changePassword(
        _currentPasswordController.text, _newPasswordController.text);
    setState(() => _loading = false);
    if (res == true) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).passwordChanged)));
      _currentPasswordController.clear();
      _newPasswordController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res?.toString() ?? 'Change failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).account)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                          labelText: AppLocalizations.of(context).isSwahili
                              ? 'Jina'
                              : 'Name'),
                      validator: (v) => v == null || v.isEmpty
                          ? (AppLocalizations.of(context).isSwahili
                              ? 'Tafadhali ingiza jina'
                              : 'Please enter name')
                          : null,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                        onPressed: _loading ? null : _saveProfile,
                        child: Text(AppLocalizations.of(context).isSwahili
                            ? 'Hifadhi Profaili'
                            : 'Save Profile')),
                  ],
                ),
              ),
              const Divider(height: 32),
              TextFormField(
                controller: _currentPasswordController,
                decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).isSwahili
                        ? 'Nenosiri la sasa'
                        : 'Current password'),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPasswordController,
                decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).isSwahili
                        ? 'Nenosiri jipya'
                        : 'New password'),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                  onPressed: _loading ? null : _changePassword,
                  child: Text(AppLocalizations.of(context).isSwahili
                      ? 'Badilisha nenosiri'
                      : 'Change Password')),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const TransactionHistoryScreen())),
                icon: const Icon(Icons.history),
                label: Text(AppLocalizations.of(context).isSwahili
                    ? 'Taarifa za Malipo'
                    : 'Transaction history'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

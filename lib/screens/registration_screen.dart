import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'owner_dashboard.dart';
import 'listings_screen.dart';
import '../providers/auth_provider.dart';
import '../widgets/fade_in_widget.dart';
import '../widgets/fade_on_hover_button.dart';
import '../localization/app_localizations.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmationController = TextEditingController();
  String _role = 'customer';
  final _bankAccountController = TextEditingController();
  final _mobileMoneyController = TextEditingController();
  Map<String, dynamic>? _fieldErrors;
  bool _isSubmitting = false;

  bool _showPassword = false;
  bool _showConfirmPassword = false;

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });
      final result =
          await Provider.of<AuthProvider>(context, listen: false).register(
        _nameController.text,
        _emailController.text,
        _passwordController.text,
        _passwordConfirmationController.text,
        _role,
        bankAccountNumber:
            _role == 'owner' ? _bankAccountController.text : null,
        mobileMoneyNumber:
            _role == 'owner' ? _mobileMoneyController.text : null,
      );
      if (mounted) {
        if (result == true) {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          if (auth.isOwner) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const OwnerDashboard()),
              (route) => false,
            );
          } else {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const ListingsScreen()),
              (route) => false,
            );
          }
        } else {
          if (result is Map && result.containsKey('errors')) {
            _fieldErrors = result['errors'] as Map<String, dynamic>;
            setState(() {});
          } else {
            final message = result is String ? result : 'Registration failed.';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message)),
            );
          }
        }
      }
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              AppLocalizations.of(context).choose('Register', 'Jisajili'))),
      body: Center(
          child: SingleChildScrollView(
        child: FadeInWidget(
          child: Container(
            padding: const EdgeInsets.all(24.0),
            margin:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFF9C4), Color(0xFFB3E5FC)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText:
                          AppLocalizations.of(context).choose('Name', 'Jina'),
                      prefixIcon: const Icon(Icons.person_outline),
                      border: const OutlineInputBorder(),
                      errorText: _fieldErrors?['name']?.first?.toString(),
                    ),
                    validator: (value) => value!.isEmpty
                        ? AppLocalizations.of(context).choose(
                            'Please enter your name', 'Tafadhali ingiza jina')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)
                          .choose('Email', 'Barua pepe'),
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: const OutlineInputBorder(),
                      errorText: _fieldErrors?['email']?.first?.toString(),
                    ),
                    validator: (value) => value!.isEmpty
                        ? AppLocalizations.of(context).choose(
                            'Please enter your email',
                            'Tafadhali ingiza barua pepe')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)
                          .choose('Password', 'Nenosiri'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_showPassword
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            _showPassword = !_showPassword;
                          });
                        },
                      ),
                    ),
                    obscureText: !_showPassword,
                    validator: (value) => value!.isEmpty
                        ? AppLocalizations.of(context).choose(
                            'Please enter your password',
                            'Tafadhali ingiza nenosiri')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordConfirmationController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)
                          .choose('Confirm Password', 'Thibitisha nenosiri'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_showConfirmPassword
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            _showConfirmPassword = !_showConfirmPassword;
                          });
                        },
                      ),
                    ),
                    obscureText: !_showConfirmPassword,
                    validator: (value) => value! != _passwordController.text
                        ? AppLocalizations.of(context).choose(
                            'Passwords do not match', 'Nenosiri hayalingani')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _role,
                    decoration: InputDecoration(
                      labelText:
                          AppLocalizations.of(context).choose('Role', 'Jukumu'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    items: [
                      DropdownMenuItem(
                          value: 'customer',
                          child: Text(AppLocalizations.of(context)
                              .choose('Customer', 'Mteja'))),
                      DropdownMenuItem(
                          value: 'owner',
                          child: Text(AppLocalizations.of(context)
                              .choose('Owner', 'Mmiliki'))),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _role = value!;
                      });
                    },
                  ),
                  if (_role == 'owner') ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _bankAccountController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context).choose(
                            'Bank Account Number',
                            'Nambari ya Akaunti ya Benki'),
                        prefixIcon: const Icon(Icons.account_balance_outlined),
                        border: const OutlineInputBorder(),
                        errorText: _fieldErrors?['bank_account_number']
                            ?.first
                            ?.toString(),
                      ),
                      validator: (value) => value!.isEmpty
                          ? AppLocalizations.of(context).choose(
                              'Please enter a bank account number',
                              'Tafadhali ingiza nambari ya akaunti')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _mobileMoneyController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context).choose(
                            'Mobile Money Number', 'Nambari ya Simu ya Malipo'),
                        prefixIcon: const Icon(Icons.phone_android_outlined),
                        border: const OutlineInputBorder(),
                        errorText: _fieldErrors?['mobile_money_number']
                            ?.first
                            ?.toString(),
                      ),
                      validator: (value) => value!.isEmpty
                          ? AppLocalizations.of(context).choose(
                              'Please enter a mobile money number',
                              'Tafadhali ingiza nambari ya simu ya malipo')
                          : null,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FadeOnHoverButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 4,
                    ),
                    onPressed: _isSubmitting ? null : _submitForm,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            AppLocalizations.of(context)
                                .choose('Register', 'Jisajili'),
                            style: const TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: Text(AppLocalizations.of(context).choose(
                        'Already have an account? Login',
                        'Tayari una akaunti? Ingia')),
                  ),
                ],
              ),
            ),
          ),
        ),
      )),
    );
  }
}

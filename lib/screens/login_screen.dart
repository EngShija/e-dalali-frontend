import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'registration_screen.dart';
import 'owner_dashboard.dart';
import 'listings_screen.dart';
import '../localization/app_localizations.dart';
import '../widgets/fade_in_widget.dart';
import '../widgets/fade_on_hover_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showPassword = false;
  Map<String, dynamic>? _fieldErrors;
  bool _isSubmitting = false;

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });
      final result =
          await Provider.of<AuthProvider>(context, listen: false).login(
        _emailController.text,
        _passwordController.text,
      );
      if (mounted) {
        if (result == true) {
          // After successful login, redirect based on user role.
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
            final message = (result is Map && result.containsKey('message'))
                ? result['message']
                : (result is String
                    ? result
                    : 'Login failed. Please check your credentials.');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message.toString())),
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
            title: Text(AppLocalizations.of(context).choose('Login', 'Ingia'))),
        body: Center(
          child: SingleChildScrollView(
            child: FadeInWidget(
              child: Container(
                padding: const EdgeInsets.all(24.0),
                margin: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 24.0),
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
                          errorText:
                              _fieldErrors?['password']?.first?.toString(),
                        ),
                        obscureText: !_showPassword,
                        validator: (value) => value!.isEmpty
                            ? 'Please enter your password'
                            : null,
                      ),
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
                                    .choose('Login', 'Ingia'),
                                style: const TextStyle(fontSize: 18)),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const RegistrationScreen()));
                        },
                        child: Text(AppLocalizations.of(context).choose(
                            "Don't have an account? Register",
                            'Bado huna akaunti? Jiandikishe')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ));
  }
}

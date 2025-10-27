import 'screens/registration_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/locale_provider.dart';
import 'screens/login_screen.dart';
import 'screens/listings_screen.dart';
import 'screens/owner_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final localeProvider = LocaleProvider();
  await localeProvider.init();
  runApp(MyApp(localeProvider: localeProvider));
}

class MyApp extends StatelessWidget {
  final LocaleProvider localeProvider;
  const MyApp({super.key, required this.localeProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ListingProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: localeProvider),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, theme, localeProv, child) {
          return MaterialApp(
            title: 'Edalali App',
            locale: localeProv.locale,
            supportedLocales: const [Locale('en'), Locale('sw')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            themeMode: theme.mode,
            theme: ThemeData(
              primaryColor: const Color(0xFFB3E5FC), // pale blue
              scaffoldBackgroundColor: const Color(0xFFFFF9C4), // pale yellow
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFFB3E5FC),
                foregroundColor: Colors.black,
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB3E5FC),
                  foregroundColor: Colors.black,
                ),
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF1976D2),
                ),
              ),
              inputDecorationTheme: const InputDecorationTheme(
                fillColor: Color(0xFFFFF9C4),
                filled: true,
                border: OutlineInputBorder(),
              ),
              visualDensity: VisualDensity.adaptivePlatformDensity,
            ),
            darkTheme: ThemeData.dark().copyWith(
              primaryColor: Colors.blueGrey,
              scaffoldBackgroundColor: Colors.grey[900],
              appBarTheme: const AppBarTheme(backgroundColor: Colors.black87, foregroundColor: Colors.white),
            ),
            home: const AuthWrapper(),
            routes: {
              '/login': (context) => const LoginScreen(),
              '/listings': (context) => const ListingsScreen(),
              '/register': (context) => const RegistrationScreen(),
            },
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        if (auth.isLoading) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (auth.isAuthenticated) {
          if (auth.isOwner) {
            return const OwnerDashboard();
          }
          return const ListingsScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}

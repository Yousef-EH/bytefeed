import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/news_provider.dart';
import 'screens/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize date formatting data for all supported locales.
  await initializeDateFormatting();

  // Initialize Firebase before starting the application.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    runApp(
      FirebaseInitErrorApp(
        error: e.toString(),
      ),
    );

    return;
  }

  runApp(const ByteFeedApp());
}

class ByteFeedApp extends StatelessWidget {
  const ByteFeedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // PROVIDER SLOT 1: Authentication
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),

        // PROVIDER SLOT 2: News
        ChangeNotifierProvider<NewsProvider>(
          create: (_) => NewsProvider(),
        ),

        // PROVIDER SLOT 3: Real-time Firestore Favorites
        ChangeNotifierProxyProvider<AuthProvider, FavoritesProvider>(
          lazy: false,
          create: (_) => FavoritesProvider(),
          update: (_, auth, previousFavorites) {
            final favorites = previousFavorites!;

            favorites.updateUser(
              auth.isLoggedIn ? auth.currentUser?.uid : null,
            );

            return favorites;
          },
        ),
      ],
      child: MaterialApp(
        title: 'ByteFeed',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AuthGate(),
      ),
    );
  }
}

class FirebaseInitErrorApp extends StatelessWidget {
  final String error;

  const FirebaseInitErrorApp({
    super.key,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Firebase failed to initialize.\n\n'
              'Check your firebase_options.dart values and that '
              'google-services.json is in android/app/.\n\n'
              '$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

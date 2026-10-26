import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/signup_screen.dart';
import 'features/home/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Toddl-AR',

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3A7BD5),
        ),
        scaffoldBackgroundColor: const Color(0xFFEAF6FF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF3A7BD5),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),

      initialRoute: '/login',

      routes: {
        '/login': (context) => LoginScreen(
          onGoToSignup: () {
            Navigator.of(context).pushNamed('/signup');
          },
          onLoginSuccess: () {
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/home',
                  (route) => false,
            );
          },
        ),

        '/signup': (context) => SignupScreen(
          onGoToLogin: () {
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/login',
                  (route) => false,
            );
          },
        ),

        '/home': (context) => HomeScreen(
          onLogout: () {
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/login',
                  (route) => false,
            );
          },
        ),
      },
    );
  }
}
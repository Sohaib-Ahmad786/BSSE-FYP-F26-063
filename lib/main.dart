import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/signup_screen.dart';

import 'features/learning/models/child_profile.dart';
import 'features/learning/screens/child_profiles_screen.dart';
import 'features/learning/screens/learning_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const ToddlArBackendApp());
}

class ToddlArBackendApp extends StatelessWidget {
  const ToddlArBackendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Toddl-AR',
      initialRoute: '/login',

      routes: {
        '/login': (context) => LoginScreen(
          onGoToSignup: () {
            Navigator.of(context).pushNamed('/signup');
          },
          onLoginSuccess: () {
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/home', (route) => false);
          },
        ),

        '/signup': (context) => SignupScreen(
          onGoToLogin: () {
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/login', (route) => false);
          },
        ),

        '/home': (context) => _buildChildProfilesScreen(context),
      },
    );
  }
}

// Opens the Child Profiles screen.
Widget _buildChildProfilesScreen(BuildContext context) {
  return ChildProfilesScreen(
    onChildSelected: (child) {
      _openLearningHome(context, child);
    },
  );
}

// Opens Learning Home with the selected child.
void _openLearningHome(BuildContext context, ChildProfile child) {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return LearningHomeScreen(
          child: child,

          // Switch Child: return to Child Profiles.
          onSwitchChild: (selectedChild) {
            _openChildProfiles(routeContext);
          },

          // Parent Area: return to Child Profiles.
          onNavigateToParentArea: (selectedChild) {
            _openChildProfiles(routeContext);
          },
        );
      },
    ),
  );
}

// Returns to Child Profiles and allows selecting another child.
void _openChildProfiles(BuildContext context) {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return ChildProfilesScreen(
          onChildSelected: (child) {
            _openLearningHome(routeContext, child);
          },
        );
      },
    ),
  );
}

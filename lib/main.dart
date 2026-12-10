import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/signup_screen.dart';

import 'features/learning/models/child_profile.dart';
import 'features/learning/screens/child_profiles_screen.dart';
import 'features/learning/screens/learning_home_screen.dart';
import 'features/learning/alphabet_learning_screen.dart';
import 'features/learning/progress/repositories/learning_progress_repository.dart';
import 'features/learning/tracing/screens/tracing_categories_screen.dart';
import 'features/learning/tracing/screens/english_alphabet_selection_screen.dart';
import 'features/learning/tracing/screens/letter_tracing_screen.dart';

import 'features/games/screens/alphabet_adventure_levels_screen.dart';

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

// -----------------------------------------------------------------------------
// Shared repository instance.
// -----------------------------------------------------------------------------

LearningProgressRepository? _sharedProgressRepository;

LearningProgressRepository _getOrCreateProgressRepository() {
  return _sharedProgressRepository ??= LearningProgressRepository();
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
  final repository = _getOrCreateProgressRepository();

  Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return LearningHomeScreen(
          child: child,

          // Shared progress repository.
          progressRepository: repository,

          // Alphabet Adventure navigation.
          onLearnAlphabets: (selectedChild) {
            _openAlphabetAdventure(routeContext, selectedChild, repository);
          },

          // Letter Tracing navigation.
          onLetterTracing: (selectedChild) {
            _openTracingCategories(routeContext, selectedChild, repository);
          },

          // Switch Child.
          onSwitchChild: (selectedChild) {
            _openChildProfiles(routeContext);
          },

          // Parent Area.
          onNavigateToParentArea: (selectedChild) {
            _openChildProfiles(routeContext);
          },
        );
      },
    ),
  );
}

// Opens Tracing Categories for the selected child.
void _openTracingCategories(
  BuildContext context,
  ChildProfile child,
  LearningProgressRepository repository,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return TracingCategoriesScreen(
          child: child,
          progressRepository: repository,

          // Category selection.
          // Only English Alphabets has a real destination today.
          onCategorySelected: (category) {
            switch (category) {
              case TracingCategory.englishAlphabets:
                _openEnglishAlphabetSelection(routeContext, child);
                break;

              case TracingCategory.counting:
              case TracingCategory.urdu:
                ScaffoldMessenger.of(routeContext)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        '${category.title} tracing is coming soon!',
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                break;
            }
          },
        );
      },
    ),
  );
}

// Opens the English Alphabet Selection screen for the selected child.
void _openEnglishAlphabetSelection(BuildContext context, ChildProfile child) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return EnglishAlphabetSelectionScreen(
          child: child,
          onLetterSelected: (letter) {
            // Letter A opens the actual tracing screen.
            if (letter == 'A') {
              Navigator.of(routeContext).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      LetterTracingScreen(child: child, letter: letter),
                ),
              );

              return;
            }

            // Other letters are not implemented yet.
            ScaffoldMessenger.of(routeContext)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('Tracing "$letter" is coming soon!'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
          },
        );
      },
    ),
  );
}

// Opens Alphabet Adventure for the selected child.
void _openAlphabetAdventure(
  BuildContext context,
  ChildProfile child,
  LearningProgressRepository repository,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return AlphabetAdventureLevelsScreen(
          child: child,
          learningProgressRepository: repository,
          onClassicPractice: () {
            _openAlphabetLearning(routeContext, child);
          },
        );
      },
    ),
  );
}

// Opens the existing Alphabet Learning (Classic Practice).
void _openAlphabetLearning(BuildContext context, ChildProfile child) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (routeContext) {
        return AlphabetLearningScreen(child: child);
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

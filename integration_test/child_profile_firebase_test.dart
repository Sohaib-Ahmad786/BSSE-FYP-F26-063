
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:toddl_ar/firebase_options.dart';
import 'package:toddl_ar/features/learning/models/child_profile.dart';
import 'package:toddl_ar/features/learning/repositories/child_profile_repository.dart';
import 'test_credentials.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Create, read and delete a real Firestore child profile',
        (tester) async {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      final auth = FirebaseAuth.instance;

      final credential = await auth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      );

      final user = credential.user;

      expect(user, isNotNull);

      await user!.reload();

      expect(auth.currentUser!.emailVerified, isTrue);

      final repository = ChildProfileRepository(
        firestore: FirebaseFirestore.instance,
        auth: auth,
      );

      String? childId;

      try {
        final created = await repository.createProfile(
          displayName: 'Integration Test Child',
          ageInYears: 3,
        );

        childId = created.id;

        expect(created.id, isNotEmpty);
        expect(created.displayName, 'Integration Test Child');
        expect(created.ageInYears, 3);
        expect(created.learningLevel, LearningLevel.levelOne);

        final fetched = await repository.getProfile(created.id);

        expect(fetched, isNotNull);
        expect(fetched!.displayName, 'Integration Test Child');
        expect(fetched.ageInYears, 3);

        final document = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('children')
            .doc(created.id)
            .get();

        expect(document.exists, isTrue);
      } finally {
        if (childId != null) {
          await repository.deleteProfile(childId);
        }

        await auth.signOut();
      }
    },
  );
}

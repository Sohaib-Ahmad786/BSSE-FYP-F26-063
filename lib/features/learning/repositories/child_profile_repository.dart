
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/child_profile.dart';

class ChildProfileRepository {
  ChildProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError(
        'A signed-in user is required to manage child profiles.',
      );
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _childrenCollection {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('children');
  }

  /// Creates and saves a child profile for the current user.
  Future<ChildProfile> createProfile({
    required String displayName,
    required int ageInYears,
  }) async {
    final document = _childrenCollection.doc();

    final profile = ChildProfile.create(
      id: document.id,
      displayName: displayName,
      ageInYears: ageInYears,
    );

    await document.set(profile.toMap());

    return profile;
  }

  /// Returns one child profile, or null if it does not exist.
  Future<ChildProfile?> getProfile(String childId) async {
    final snapshot = await _childrenCollection.doc(childId).get();

    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();

    if (data == null) {
      return null;
    }

    return ChildProfile.fromMap(snapshot.id, data);
  }

  /// Returns all child profiles belonging to the current user.
  Future<List<ChildProfile>> getProfiles() async {
    final snapshot = await _childrenCollection.get();

    return snapshot.docs
        .map(
          (document) => ChildProfile.fromMap(
        document.id,
        document.data(),
      ),
    )
        .toList(growable: false);
  }

  /// Updates an existing child profile.
  Future<ChildProfile> updateProfile(
      ChildProfile profile,
      ) async {
    final document = _childrenCollection.doc(profile.id);
    final existing = await document.get();

    if (!existing.exists) {
      throw StateError('Child profile does not exist.');
    }

    final updatedProfile = profile.copyWith(
      updatedAt: DateTime.now().toUtc(),
    );

    await document.update(updatedProfile.toMap());

    return updatedProfile;
  }

  /// Deletes a child profile belonging to the current user.
  Future<void> deleteProfile(String childId) async {
    final document = _childrenCollection.doc(childId);
    final existing = await document.get();

    if (!existing.exists) {
      throw StateError('Child profile does not exist.');
    }

    await document.delete();
  }
}

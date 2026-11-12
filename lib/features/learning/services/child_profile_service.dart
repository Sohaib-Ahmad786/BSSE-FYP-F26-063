import '../models/child_profile.dart';
import '../repositories/child_profile_repository.dart';

class ChildProfileService {
  ChildProfileService({required ChildProfileRepository repository})
    : _repository = repository;

  final ChildProfileRepository _repository;

  // Validates input before creating a profile.
  Future<ChildProfile> createProfile({
    required String displayName,
    required int ageInYears,
  }) async {
    final errors = ChildProfile.validate(
      displayName: displayName,
      ageInYears: ageInYears,
    );

    if (errors.isNotEmpty) {
      throw ArgumentError('Invalid child profile: $errors');
    }

    return _repository.createProfile(
      displayName: displayName.trim(),
      ageInYears: ageInYears,
    );
  }

  // Loads one child profile.
  Future<ChildProfile?> getProfile(String childId) {
    return _repository.getProfile(childId);
  }

  // Loads all child profiles for the current authenticated user.
  Future<List<ChildProfile>> getProfiles() {
    return _repository.getProfiles();
  }

  // Updates an existing child profile.
  Future<ChildProfile> updateProfile(ChildProfile profile) {
    return _repository.updateProfile(profile);
  }

  // Deletes a child profile.
  Future<void> deleteProfile(String childId) {
    return _repository.deleteProfile(childId);
  }
}

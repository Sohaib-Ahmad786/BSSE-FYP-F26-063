// lib/features/learning/screens/child_profiles_screen.dart

import 'package:flutter/material.dart';

import '../models/child_profile.dart';
import '../repositories/child_profile_repository.dart';
import '../services/child_profile_service.dart';

/// Child Profiles Management screen.
///
/// Shows every [ChildProfile] belonging to the signed-in parent, and allows
/// adding, editing, deleting, and selecting a child. All persistence goes
/// through [ChildProfileService]; this file never touches Firestore.
class ChildProfilesScreen extends StatefulWidget {
  const ChildProfilesScreen({
    super.key,
    this.service,
    this.onChildSelected,
  });

  /// Optional injection point for tests. When null, a production service is
  /// built from the real repository on first use.
  final ChildProfileService? service;

  /// Called with the actual [ChildProfile] the parent tapped. If null, the
  /// screen shows a friendly message rather than inventing a route.
  final ValueChanged<ChildProfile>? onChildSelected;

  @override
  State<ChildProfilesScreen> createState() => _ChildProfilesScreenState();
}

/// Local display label for [LearningLevel].
///
/// The model has no `label` getter (only `storageKey`, `fromAge`,
/// `fromStorageKey`). The text below mirrors the backend's actual
/// age→level mapping exactly:
///   • Level 1 — Ages 2–3
///   • Level 2 — Age 4
///   • Level 3 — Age 5
String _levelLabel(LearningLevel level) {
  switch (level) {
    case LearningLevel.levelOne:
      return 'Level 1 (Ages 2–3)';
    case LearningLevel.levelTwo:
      return 'Level 2 (Age 4)';
    case LearningLevel.levelThree:
      return 'Level 3 (Age 5)';
  }
}

class _ChildProfilesScreenState extends State<ChildProfilesScreen> {
  late final ChildProfileService _service;

  /// null = still loading the first time.
  /// empty list = loaded, no profiles.
  /// non-empty = loaded, at least one profile.
  List<ChildProfile>? _profiles;

  String? _loadError;
  bool _busy = false; // guards against overlapping create/update/delete

  @override
  void initState() {
    super.initState();
    // Matches ChildProfileService({required ChildProfileRepository repository}).
    _service = widget.service ??
        ChildProfileService(repository: ChildProfileRepository());
    _load();
  }

  // ------------------------------------------------------------------
  // Data
  // ------------------------------------------------------------------

  Future<void> _load() async {
    setState(() {
      _loadError = null;
    });
    try {
      final list = await _service.getProfiles();
      if (!mounted) return;
      setState(() => _profiles = list);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'We couldn\'t load the children right now.';
        _profiles ??= const []; // so empty-state can't appear during error
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  void _handleSelect(ChildProfile child) {
    final callback = widget.onChildSelected;
    if (callback == null) {
      _showSnack('Learning screens aren\'t connected yet.');
      return;
    }
    callback(child);
  }

  // ------------------------------------------------------------------
  // Add / edit / delete
  // ------------------------------------------------------------------

  Future<void> _openAddSheet() async {
    if (_busy) return;
    final result = await showModalBottomSheet<_ProfileFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ProfileFormSheet(
        title: 'Add a little learner',
        submitLabel: 'Add child',
      ),
    );
    if (!mounted || result == null) return;

    setState(() => _busy = true);
    try {
      await _service.createProfile(
        displayName: result.displayName,
        ageInYears: result.ageInYears,
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      _showSnack('${result.displayName} was added.');
    } catch (_) {
      if (!mounted) return;
      _showSnack('Could not add the child. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openEditSheet(ChildProfile child) async {
    if (_busy) return;
    final result = await showModalBottomSheet<_ProfileFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProfileFormSheet(
        title: 'Edit profile',
        submitLabel: 'Save changes',
        initialName: child.displayName,
        initialAge: child.ageInYears,
      ),
    );
    if (!mounted || result == null) return;

    // Nothing changed — skip a pointless round-trip.
    if (result.displayName == child.displayName &&
        result.ageInYears == child.ageInYears) {
      return;
    }

    setState(() => _busy = true);
    try {
      // Level is intentionally NOT recalculated here. The backend service
      // is the source of truth for deriving learningLevel from ageInYears.
      final updated = child.copyWith(
        displayName: result.displayName,
        ageInYears: result.ageInYears,
        updatedAt: DateTime.now().toUtc(),
      );
      await _service.updateProfile(updated);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      _showSnack('${result.displayName} was updated.');
    } catch (_) {
      if (!mounted) return;
      _showSnack('Could not update the child. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete(ChildProfile child) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Delete this profile?',
          style: TextStyle(
            color: _Palette.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          // Only the profile document is removed by the repository; do not
          // claim that learning progress is deleted.
          'This will remove ${child.displayName}\'s profile. '
              'This cannot be undone.',
          style: const TextStyle(
            color: _Palette.inkSoft,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFB3261E),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    // `id` is non-nullable per the backend model; only guard against empty.
    if (child.id.isEmpty) {
      _showSnack('This profile has no ID and cannot be deleted.');
      return;
    }

    setState(() => _busy = true);
    try {
      await _service.deleteProfile(child.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      _showSnack('${child.displayName} was deleted.');
    } catch (_) {
      if (!mounted) return;
      _showSnack('Could not delete the profile. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ------------------------------------------------------------------
  // Build
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.sky,
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (_loadError != null && (_profiles ?? const []).isEmpty) {
              return _ErrorState(
                message: _loadError!,
                onRetry: _load,
              );
            }
            if (_profiles == null) {
              return const _LoadingState();
            }
            if (_profiles!.isEmpty) {
              return _EmptyState(onAdd: _openAddSheet);
            }
            return _buildList();
          },
        ),
      ),
      floatingActionButton: (_profiles == null || _loadError != null)
          ? null
          : FloatingActionButton.extended(
        backgroundColor: _Palette.primary,
        foregroundColor: Colors.white,
        onPressed: _busy ? null : _openAddSheet,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Add child',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildList() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hp = constraints.maxWidth >= 600 ? 28.0 : 20.0;
        return RefreshIndicator(
          onRefresh: _load,
          color: _Palette.primary,
          child: ListView(
            padding: EdgeInsets.fromLTRB(hp, 20, hp, 96),
            children: [
              const _Header(),
              const SizedBox(height: 20),
              ..._profiles!.map(
                    (child) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ChildCard(
                    child: child,
                    enabled: !_busy,
                    onSelect: () => _handleSelect(child),
                    onEdit: () => _openEditSheet(child),
                    onDelete: () => _confirmDelete(child),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _AddCard(
                enabled: !_busy,
                onTap: _openAddSheet,
              ),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================================
// Palette
// =====================================================================

class _Palette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  static const mint = Color(0xFFA8E6CF);
  static const lavender = Color(0xFFCDB4F6);
  static const coral = Color(0xFFFFA69E);
  static const goldenYellow = Color(0xFFFFE29A);
  static const white = Colors.white;
}

// =====================================================================
// Private widgets
// =====================================================================

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Who\'s Learning Today?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _Palette.ink,
            height: 1.2,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Choose your little learner to continue.',
          style: TextStyle(
            fontSize: 14,
            color: _Palette.inkSoft,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.child,
    required this.enabled,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
  });

  final ChildProfile child;
  final bool enabled;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color get _avatarColor => switch (child.learningLevel) {
    LearningLevel.levelOne => _Palette.mint,
    LearningLevel.levelTwo => _Palette.goldenYellow,
    LearningLevel.levelThree => _Palette.lavender,
  };

  @override
  Widget build(BuildContext context) {
    final levelText = _levelLabel(child.learningLevel);
    return Semantics(
      button: true,
      label: '${child.displayName}, ${child.ageInYears} years old, '
          '$levelText. Tap to select.',
      child: Material(
        color: _Palette.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: enabled ? onSelect : null,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _Palette.skyDeep),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _avatarColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        _initial(child.displayName),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _Palette.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _Palette.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${child.ageInYears} years old · $levelText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: _Palette.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<_CardAction>(
                      enabled: enabled,
                      tooltip: 'Profile actions',
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onSelected: (action) => switch (action) {
                        _CardAction.edit => onEdit(),
                        _CardAction.delete => onDelete(),
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: _CardAction.edit,
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, size: 18),
                              SizedBox(width: 10),
                              Text('Edit profile'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: _CardAction.delete,
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded,
                                  size: 18, color: Color(0xFFB3261E)),
                              SizedBox(width: 10),
                              Text(
                                'Delete profile',
                                style: TextStyle(color: Color(0xFFB3261E)),
                              ),
                            ],
                          ),
                        ),
                      ],
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        color: _Palette.inkSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: enabled ? onSelect : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _Palette.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                      _Palette.primary.withValues(alpha: 0.5),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _initial(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }
}

enum _CardAction { edit, delete }

class _AddCard extends StatelessWidget {
  const _AddCard({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add another child',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _Palette.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _Palette.primary.withValues(alpha: 0.4),
                width: 1.4,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _Palette.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1_rounded,
                    color: _Palette.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Add Another Child',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _Palette.primary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _Palette.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: CircularProgressIndicator(color: _Palette.primary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 110,
                height: 110,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _Palette.mint.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.family_restroom_rounded,
                  size: 54,
                  color: _Palette.primary,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'No Child Profiles Yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _Palette.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add your first little learner to begin the adventure.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: _Palette.inkSoft,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                  label: const Text(
                    'Add Child',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _Palette.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _Palette.coral.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  size: 44,
                  color: Color(0xFFB3261E),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Something went wrong',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _Palette.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: _Palette.inkSoft,
                ),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _Palette.primary,
                  side: const BorderSide(color: _Palette.primary),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 22, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Add / Edit sheet
// =====================================================================

/// Tiny result type internal to this screen. The parent screen never sees
/// it; it only sees [ChildProfile] via [onChildSelected].
class _ProfileFormResult {
  const _ProfileFormResult({
    required this.displayName,
    required this.ageInYears,
  });

  final String displayName;
  final int ageInYears;
}

class _ProfileFormSheet extends StatefulWidget {
  const _ProfileFormSheet({
    required this.title,
    required this.submitLabel,
    this.initialName,
    this.initialAge,
  });

  final String title;
  final String submitLabel;
  final String? initialName;
  final int? initialAge;

  @override
  State<_ProfileFormSheet> createState() => _ProfileFormSheetState();
}

class _ProfileFormSheetState extends State<_ProfileFormSheet> {
  late final TextEditingController _nameCtrl;
  final _nameFocus = FocusNode();
  int? _age;
  String? _nameError;
  String? _ageError;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: (widget.initialName ?? '').trim(),
    );
    final initialAge = widget.initialAge;
    if (initialAge != null &&
        initialAge >= ChildProfile.minAge &&
        initialAge <= ChildProfile.maxAge) {
      _age = initialAge;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();

    final trimmed = _nameCtrl.text.trim();

    // The backend's validate() accepts ONLY displayName and ageInYears.
    // Age is non-nullable in that signature, so handle null locally.
    if (_age == null) {
      setState(() {
        _ageError = 'Please select an age.';
        _nameError = null;
      });
      return;
    }

    final errors = ChildProfile.validate(
      displayName: trimmed,
      ageInYears: _age!,
    );

    setState(() {
      _nameError = errors['displayName'];
      _ageError = errors['ageInYears'];
    });

    if (errors.containsKey('displayName') ||
        errors.containsKey('ageInYears')) {
      return;
    }

    Navigator.of(context).pop(
      _ProfileFormResult(
        displayName: trimmed,
        ageInYears: _age!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: _Palette.skyDeep,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _Palette.ink,
              ),
            ),
            const SizedBox(height: 18),
            const _SheetLabel(
              icon: Icons.badge_rounded,
              text: 'Child\'s name',
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              focusNode: _nameFocus,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.words,
              // If your model doesn't expose `maxDisplayNameLength`, drop
              // this line — the backend still validates length in validate().
              maxLength: ChildProfile.maxDisplayNameLength,
              decoration: InputDecoration(
                hintText: 'A nickname is perfect',
                hintStyle: TextStyle(
                  color: _Palette.inkSoft.withValues(alpha: 0.7),
                ),
                counterText: '',
                prefixIcon: const Icon(Icons.face_rounded,
                    color: _Palette.primary),
                filled: true,
                fillColor: const Color(0xFFF5F9FF),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _Palette.skyDeep),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                      color: _Palette.primary, width: 1.6),
                ),
              ),
            ),
            if (_nameError != null) ...[
              const SizedBox(height: 4),
              _SheetError(_nameError!),
            ],
            const SizedBox(height: 14),
            const _SheetLabel(
              icon: Icons.cake_rounded,
              text: 'Age',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var age = ChildProfile.minAge;
                age <= ChildProfile.maxAge;
                age++)
                  _AgeChip(
                    age: age,
                    selected: _age == age,
                    onTap: () => setState(() {
                      _age = age;
                      _ageError = null;
                    }),
                  ),
              ],
            ),
            if (_ageError != null) ...[
              const SizedBox(height: 6),
              _SheetError(_ageError!),
            ],
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _Palette.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  widget.submitLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _Palette.primary),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _Palette.ink,
          ),
        ),
      ],
    );
  }
}

class _SheetError extends StatelessWidget {
  const _SheetError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline_rounded,
            size: 16, color: Color(0xFFB3261E)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: Color(0xFFB3261E),
            ),
          ),
        ),
      ],
    );
  }
}

class _AgeChip extends StatelessWidget {
  const _AgeChip({
    required this.age,
    required this.selected,
    required this.onTap,
  });

  final int age;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$age years old',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? _Palette.primary.withValues(alpha: 0.1)
                : _Palette.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _Palette.primary : _Palette.skyDeep,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$age',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: selected ? _Palette.primary : _Palette.ink,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'years',
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? _Palette.primary : _Palette.inkSoft,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle_rounded,
                    size: 16, color: _Palette.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
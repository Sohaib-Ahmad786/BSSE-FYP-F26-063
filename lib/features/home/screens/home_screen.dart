// lib/features/home/screens/home_screen.dart

import 'package:flutter/material.dart';

import '../../auth/services/auth_service.dart';
import 'coming_soon_screen.dart';

/// Toddl-AR Home screen.
///
/// Shown after a verified login. The screen does NOT enforce authentication
/// — the caller (`main.dart`) decides when to show it. Logout uses
/// [AuthService.signOut] and, if no [onLogout] callback is supplied, falls
/// back to popping to the first route (which is expected to be Login).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.authService,
    this.onLogout,
  });

  /// Optional injection point for tests. Defaults to a real [AuthService].
  final AuthService? authService;

  /// Called after a successful sign-out. If null, [HomeScreen] pops back to
  /// the first route in the navigator (assumed to be Login).
  final VoidCallback? onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AuthService _auth;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
  }

  String _greetingName() {
    final user = _auth.currentUser;
    final displayName = user?.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) {
      // Use just the first token so "Asad Khan" → "Asad".
      final first = displayName.split(RegExp(r'\s+')).first;
      if (first.isNotEmpty) return first;
    }
    if (user?.email != null && user!.email!.contains('@')) {
      return user.email!.split('@').first;
    }
    return 'Little Explorer';
  }

  Future<void> _confirmLogout() async {
    if (_loggingOut) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Log out?',
          style: TextStyle(
            color: Color(0xFF1F2A44),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'You will need to log in again to continue learning.',
          style: TextStyle(
            color: Color(0xFF64708A),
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
              'Log out',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    await _performLogout();
  }

  Future<void> _performLogout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    try {
      await _auth.signOut();
      if (!mounted) return;
      final external = widget.onLogout;
      if (external != null) {
        external();
      } else {
        // Safe fallback: clear back history to the first route (Login).
        Navigator.of(context)
            .popUntil((route) => route.isFirst);
      }
    } on AuthFailure catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Could not log out. Please try again.');
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _openComingSoon({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComingSoonScreen(
          title: title,
          subtitle: subtitle,
          icon: icon,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _HomePalette.sky,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopBar(
                        greetingName: _greetingName(),
                        loggingOut: _loggingOut,
                        onLogout: _confirmLogout,
                        isWide: isWide,
                      ),
                      const SizedBox(height: 20),
                      _FeaturedCard(
                        onStart: () => _openComingSoon(
                          title: 'Learning Adventure',
                          subtitle:
                          'Our AR learning experience is being prepared '
                              'with care. It\'ll be here soon!',
                          icon: Icons.school_rounded,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _SectionTitle(title: 'Explore & Learn'),
                      const SizedBox(height: 12),
                      _CategoryGrid(
                        isWide: isWide,
                        onTap: (title, subtitle, icon) => _openComingSoon(
                          title: title,
                          subtitle: subtitle,
                          icon: icon,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _TipCard(),
                      const SizedBox(height: 24),
                      const _ParentsSection(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// =====================================================================
// Palette
// =====================================================================

class _HomePalette {
  static const sky = Color(0xFFEAF6FF);
  static const skyDeep = Color(0xFFCDE8FF);
  static const ink = Color(0xFF1F2A44);
  static const inkSoft = Color(0xFF64708A);
  static const primary = Color(0xFF3A7BD5);
  static const mint = Color(0xFFA8E6CF);
  static const lavender = Color(0xFFCDB4F6);
  // static const coral = Color(0xFFFFA69E);
  static const pastelYellow = Color(0xFFFFE29A);
}

// =====================================================================
// Private widgets
// =====================================================================

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.greetingName,
    required this.loggingOut,
    required this.onLogout,
    required this.isWide,
  });

  final String greetingName;
  final bool loggingOut;
  final VoidCallback onLogout;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Brand mark: overlapping pastel blocks with "AR" inside.
        SizedBox(
          width: 56,
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: -0.12,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _HomePalette.mint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(10, 8),
                child: Transform.rotate(
                  angle: 0.15,
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _HomePalette.lavender,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'AR',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Toddl-AR',
                style: TextStyle(
                  fontSize: isWide ? 22 : 20,
                  fontWeight: FontWeight.w800,
                  color: _HomePalette.ink,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Welcome, $greetingName!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: _HomePalette.inkSoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Log out',
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: loggingOut ? null : onLogout,
              child: SizedBox(
                width: 44,
                height: 44,
                child: loggingOut
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                )
                    : const Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: _HomePalette.primary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A7BD5), Color(0xFF6AA8FF)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _HomePalette.primary.withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Decorative floating blocks
          Positioned(
            top: -6,
            right: 4,
            child: Transform.rotate(
              angle: 0.18,
              child: _MiniBlock(color: _HomePalette.pastelYellow, label: 'A'),
            ),
          ),
          Positioned(
            top: 44,
            right: 40,
            child: Transform.rotate(
              angle: -0.14,
              child: _MiniBlock(color: _HomePalette.mint, label: '1'),
            ),
          ),
          Positioned(
            bottom: -4,
            right: 12,
            child: Icon(
              Icons.star_rounded,
              size: 22,
              color: _HomePalette.pastelYellow.withValues(alpha: 0.9),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Let\'s Learn Something New!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Discover letters, numbers, and exciting new things.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text(
                    'Start Learning',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _HomePalette.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBlock extends StatelessWidget {
  const _MiniBlock({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _HomePalette.ink,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 18,
          decoration: BoxDecoration(
            color: _HomePalette.primary,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _HomePalette.ink,
          ),
        ),
      ],
    );
  }
}

typedef _CategoryTap = void Function(
    String title, String subtitle, IconData icon);

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.isWide, required this.onTap});

  final bool isWide;
  final _CategoryTap onTap;

  @override
  Widget build(BuildContext context) {
    final items = <_CategoryData>[
      const _CategoryData(
        title: 'Alphabets',
        subtitle: 'Learn your ABCs',
        icon: Icons.abc_rounded,
        tileColor: Color(0xFFFFE29A),
        blockLabel: 'A',
      ),
      const _CategoryData(
        title: 'Numbers',
        subtitle: 'Count and discover',
        icon: Icons.looks_one_rounded,
        tileColor: Color(0xFFA8E6CF),
        blockLabel: '1',
      ),
      const _CategoryData(
        title: 'Shapes & Colors',
        subtitle: 'Explore the world',
        icon: Icons.category_rounded,
        tileColor: Color(0xFFCDB4F6),
        blockLabel: '★',
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Expanded(
              child: _CategoryCard(
                data: items[i],
                onTap: () => onTap(
                  items[i].title,
                  items[i].subtitle,
                  items[i].icon,
                ),
              ),
            ),
            if (i != items.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _CategoryCard(
            data: items[i],
            onTap: () => onTap(
              items[i].title,
              items[i].subtitle,
              items[i].icon,
            ),
          ),
          if (i != items.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _CategoryData {
  const _CategoryData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tileColor,
    required this.blockLabel,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tileColor;
  final String blockLabel;
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.data, required this.onTap});

  final _CategoryData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _HomePalette.skyDeep),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: data.tileColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  data.blockLabel,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _HomePalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _HomePalette.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      data.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _HomePalette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: _HomePalette.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _HomePalette.pastelYellow.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _HomePalette.pastelYellow),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              size: 22,
              color: Color(0xFFB07A00),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Little Tip of the Day',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _HomePalette.ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Learning a little every day helps big ideas grow!',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _HomePalette.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentsSection extends StatelessWidget {
  const _ParentsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(title: 'For Parents'),
        const SizedBox(height: 12),
        _ParentTile(
          icon: Icons.insights_rounded,
          title: 'Learning progress',
          subtitle: 'Coming soon',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Learning progress is coming soon.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _ParentTile(
          icon: Icons.settings_rounded,
          title: 'Learning settings',
          subtitle: 'Coming soon',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Learning settings are coming soon.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ParentTile extends StatelessWidget {
  const _ParentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _HomePalette.skyDeep),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: _HomePalette.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _HomePalette.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _HomePalette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: _HomePalette.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/state_view.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onOpenFavorites;

  // Optional injection point used only by automated tests.
  final AuthService? authService;

  const ProfileScreen({
    super.key,
    required this.onOpenFavorites,
    this.authService,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AuthService _authService;

  late final String _uid;
  late Stream<AppUser?> _profileStream;

  @override
  void initState() {
    super.initState();

    _authService = widget.authService ?? AuthService();
    _uid = context.read<AuthProvider>().currentUser!.uid;
    _profileStream = _authService.watchUserProfile(_uid);
  }

  void _retryProfileStream() {
    setState(() {
      _profileStream = _authService.watchUserProfile(_uid);
    });
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign out?'),
          content: const Text(
            'You can sign back in anytime with your email and password.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final auth = context.read<AuthProvider>();

    auth.clearError();

    await auth.signOut();

    // After a successful sign-out this screen is removed, so mounted is false.
    if (!mounted) {
      return;
    }

    final error = context.read<AuthProvider>().errorMessage;

    if (error != null) {
      _showSignOutError(error);

      context.read<AuthProvider>().clearError();
    }
  }

  // Visible feedback when sign-out fails. Previously this failure was silent.
  void _showSignOutError(String message) {
    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          backgroundColor: colors.errorContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: colors.onErrorContainer,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: colors.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    final favoritesCount = context.select(
      (FavoritesProvider provider) => provider.favoritesCount,
    );

    final fallbackEmail = auth.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        toolbarHeight: 64,
        scrolledUnderElevation: 0,
        backgroundColor: colors.surface,
        titleSpacing: AppConstants.screenPadding,
        title: Text(
          'Profile',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: colors.onSurface,
          ),
        ),
      ),
      body: StreamBuilder<AppUser?>(
        stream: _profileStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return StateView.error(
              title: 'Could not load your profile',
              message: 'Something went wrong while reading your account data.',
              onRetry: _retryProfileStream,
            );
          }

          final profile = snapshot.data;

          final email = (profile?.email.isNotEmpty ?? false)
              ? profile!.email
              : fallbackEmail;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenPadding,
              8,
              AppConstants.screenPadding,
              32,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppConstants.maxFormWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (auth.profileError != null) ...[
                        _ProfileErrorBanner(
                          message: auth.profileError!,
                          onRetry: auth.retryProfileCreation,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _ProfileHeader(
                        profile: profile,
                        email: email,
                      ),
                      const SizedBox(height: 24),
                      const _SectionLabel(label: 'Activity'),
                      const SizedBox(height: 8),
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.bookmark_border_rounded,
                          ),
                          title: const Text('Saved stories'),
                          subtitle: const Text('Open your bookmarked stories'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text('$favoritesCount'),
                                visualDensity: VisualDensity.compact,
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                              ),
                            ],
                          ),
                          onTap: widget.onOpenFavorites,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _SectionLabel(label: 'Account'),
                      const SizedBox(height: 8),
                      Card(
                        child: ListTile(
                          enabled: false,
                          leading: const Icon(
                            Icons.photo_camera_outlined,
                          ),
                          title: const Text('Change photo'),
                          subtitle: const Text('Coming soon'),
                          trailing: Icon(
                            Icons.lock_clock_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: TextButton.icon(
                          onPressed: auth.isLoading ? null : _confirmSignOut,
                          icon: auth.isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.logout_rounded),
                          label: Text(
                            auth.isLoading ? 'Signing out...' : 'Sign out',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: colors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Header card with avatar, email and membership date.
class _ProfileHeader extends StatelessWidget {
  final AppUser? profile;
  final String email;

  const _ProfileHeader({
    required this.profile,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    final createdAt = profile?.createdAt;

    final showMemberSince =
        createdAt != null && createdAt.millisecondsSinceEpoch > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant,
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          _Avatar(profile: profile),
          const SizedBox(height: 16),
          Text(
            email,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
          if (showMemberSince) ...[
            const SizedBox(height: 6),
            Text(
              'Member since ${DateFormat.yMMMd().format(createdAt)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final AppUser? profile;

  const _Avatar({required this.profile});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final photoUrl = profile?.photoUrl;

    final source = (profile?.displayName?.trim().isNotEmpty ?? false)
        ? profile!.displayName!.trim()
        : (profile?.email ?? '?');

    final letter = source.isEmpty ? '?' : source.characters.first.toUpperCase();

    // Gradient ring around the avatar, matching the app brand colors.
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            scheme.secondary,
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surfaceContainerLowest,
        ),
        child: CircleAvatar(
          radius: 50,
          backgroundColor: scheme.primaryContainer,
          child: (photoUrl != null && photoUrl.isNotEmpty)
              ? ClipOval(
                  child: Image.network(
                    photoUrl,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _AvatarLetter(letter: letter);
                    },
                  ),
                )
              : _AvatarLetter(letter: letter),
        ),
      ),
    );
  }
}

class _AvatarLetter extends StatelessWidget {
  final String letter;

  const _AvatarLetter({required this.letter});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Text(
      letter,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
    );
  }
}

class _ProfileErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProfileErrorBanner({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: scheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

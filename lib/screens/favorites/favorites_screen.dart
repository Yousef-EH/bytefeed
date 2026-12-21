import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/news_item.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/news_card.dart';
import '../../widgets/news_list_skeleton.dart';
import '../../widgets/state_view.dart';
import '../details/details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  final VoidCallback onBrowse;

  const FavoritesScreen({
    super.key,
    required this.onBrowse,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  bool _isOpeningStory = false;

  // A new key is assigned when a removed card is restored.
  // This prevents Flutter from reusing a dismissed widget.
  final Map<String, int> _dismissVersions = {};

  // Open a saved story using the same Details screen as Home.
  Future<void> _openStoryDetails({
    required NewsItem story,
    required String heroTag,
  }) async {
    if (_isOpeningStory) {
      return;
    }

    _isOpeningStory = true;

    FocusScope.of(context).unfocus();

    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          settings: RouteSettings(
            name: '/favorites/details/${story.id}',
          ),
          builder: (context) {
            return DetailsScreen(
              story: story,
              heroTag: heroTag,
            );
          },
        ),
      );
    } finally {
      _isOpeningStory = false;
    }
  }

  // Remove a story after the swipe animation finishes.
  Future<void> _removeStory({
    required NewsItem story,
    required FavoritesProvider favorites,
    required String? accountUid,
  }) async {
    if (!mounted) {
      return;
    }

    // A restored card must receive a fresh Dismissible key.
    setState(() {
      _dismissVersions[story.id] = (_dismissVersions[story.id] ?? 0) + 1;
    });

    if (accountUid == null ||
        favorites.currentUid != accountUid ||
        favorites.isProcessing(story.id) ||
        !favorites.isFavorite(story.id)) {
      return;
    }

    final success = await favorites.removeFavorite(
      story,
    );

    if (!mounted || favorites.currentUid != accountUid) {
      return;
    }

    if (success) {
      _showRemovalMessage(
        story: story,
        favorites: favorites,
        accountUid: accountUid,
      );
    } else {
      final message = favorites.operationError ??
          'Could not remove this story. Please try again.';

      _showErrorMessage(message);

      favorites.clearOperationError();
    }
  }

  // Restore a story after the user presses Undo.
  Future<void> _undoRemoval({
    required NewsItem story,
    required FavoritesProvider favorites,
    required String accountUid,
  }) async {
    if (!mounted ||
        favorites.currentUid != accountUid ||
        favorites.isProcessing(story.id)) {
      return;
    }

    if (favorites.isFavorite(story.id)) {
      return;
    }

    final success = await favorites.addFavorite(
      story,
    );

    if (!mounted || favorites.currentUid != accountUid) {
      return;
    }

    if (success) {
      _showSuccessMessage(
        'Story restored to favorites',
      );
    } else {
      final message = favorites.operationError ??
          'Could not restore this story. Please try again.';

      _showErrorMessage(message);

      favorites.clearOperationError();
    }
  }

  // Display an Undo action after a successful removal.
  void _showRemovalMessage({
    required NewsItem story,
    required FavoritesProvider favorites,
    required String accountUid,
  }) {
    if (!mounted) {
      return;
    }

    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          backgroundColor: colors.inverseSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              Icon(
                Icons.bookmark_remove_outlined,
                color: colors.onInverseSurface,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Removed from favorites',
                  style: TextStyle(
                    color: colors.onInverseSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Undo',
            textColor: colors.inversePrimary,
            onPressed: () {
              _undoRemoval(
                story: story,
                favorites: favorites,
                accountUid: accountUid,
              );
            },
          ),
        ),
      );
  }

  // Display feedback after a successful restore.
  void _showSuccessMessage(String message) {
    if (!mounted) {
      return;
    }

    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          backgroundColor: colors.inverseSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: colors.onInverseSurface,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: colors.onInverseSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // Display a readable error after a failed Firestore operation.
  void _showErrorMessage(String message) {
    if (!mounted) {
      return;
    }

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
    final favorites = context.watch<FavoritesProvider>();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        toolbarHeight: 64,
        scrolledUnderElevation: 0,
        backgroundColor: colors.surface,
        titleSpacing: AppConstants.screenPadding,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.primary,
                    colors.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.bookmark_rounded,
                color: colors.onPrimary,
                size: 23,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                'Favorites',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (favorites.hasPendingOperations)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: colors.primary,
                ),
              ),
            )
          else if (favorites.hasError)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                tooltip: 'Retry synchronization',
                onPressed: favorites.retry,
                icon: const Icon(
                  Icons.refresh_rounded,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: AppConstants.animationDuration,
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              fit: StackFit.expand,
              children: [
                for (final child in previousChildren)
                  IgnorePointer(
                    child: HeroMode(
                      enabled: false,
                      child: child,
                    ),
                  ),
                if (currentChild != null) currentChild,
              ],
            );
          },
          child: _buildContent(favorites),
        ),
      ),
    );
  }

  // Choose the correct interface for the provider's current state.
  Widget _buildContent(FavoritesProvider favorites) {
    if (favorites.hasFavorites) {
      return _buildFavoritesList(favorites);
    }

    switch (favorites.status) {
      case FavoritesStatus.initial:
      case FavoritesStatus.loading:
        return const StateView.loading(
          key: ValueKey('favorites-loading'),
          loadingWidget: NewsListSkeleton(
            itemCount: 4,
          ),
        );

      case FavoritesStatus.error:
        return StateView.error(
          key: const ValueKey('favorites-error'),
          title: 'Could not load favorites',
          message: favorites.errorMessage ??
              'We could not load your saved stories. Please try again.',
          onRetry: favorites.retry,
        );

      case FavoritesStatus.empty:
      case FavoritesStatus.success:
        return StateView.favoritesEmpty(
          key: const ValueKey('favorites-empty'),
          onBrowse: widget.onBrowse,
        );
    }
  }

  // Build a responsive Firestore-backed list.
  Widget _buildFavoritesList(
    FavoritesProvider favorites,
  ) {
    final stories = favorites.favorites;

    final accountUid = favorites.currentUid;

    final showBanner = favorites.showErrorBanner;

    return LayoutBuilder(
      key: ValueKey('favorites-list-$accountUid'),
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth >= AppConstants.wideScreenBreakpoint;

        final columns = isWide ? 2 : 1;

        final rowCount = (stories.length / columns).ceil();

        final headerCount = showBanner ? 2 : 1;

        return ListView.builder(
          key: PageStorageKey<String>(
            'saved-stories-$accountUid',
          ),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppConstants.screenPadding,
            8,
            AppConstants.screenPadding,
            28,
          ),
          itemCount: rowCount + headerCount,
          itemBuilder: (context, index) {
            // Keep previous articles visible if synchronization fails.
            if (showBanner && index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _FavoritesErrorBanner(
                  message: favorites.errorMessage ??
                      'Could not synchronize your saved stories.',
                  onRetry: favorites.retry,
                ),
              );
            }

            final headerIndex = showBanner ? 1 : 0;

            if (index == headerIndex) {
              return _FavoritesHeader(
                count: stories.length,
              );
            }

            final rowIndex = index - headerCount;

            final firstStoryIndex = rowIndex * columns;

            final firstStory = stories[firstStoryIndex];

            // Single-column layout for phones.
            if (!isWide) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildFavoriteCard(
                  story: firstStory,
                  favorites: favorites,
                  accountUid: accountUid,
                ),
              );
            }

            // Two-column layout. IntrinsicHeight gives both cards the same
            // height, which avoids unbounded constraints inside the list.
            final secondStoryIndex = firstStoryIndex + 1;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildFavoriteCard(
                        story: firstStory,
                        favorites: favorites,
                        accountUid: accountUid,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: secondStoryIndex < stories.length
                          ? _buildFavoriteCard(
                              story: stories[secondStoryIndex],
                              favorites: favorites,
                              accountUid: accountUid,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Build an individual saved story with swipe-to-remove.
  Widget _buildFavoriteCard({
    required NewsItem story,
    required FavoritesProvider favorites,
    required String? accountUid,
  }) {
    final heroTag = 'favorites-${story.id}';

    final version = _dismissVersions[story.id] ?? 0;

    final isProcessing = favorites.isProcessing(
      story.id,
    );

    final canDismiss = !isProcessing &&
        !favorites.hasError &&
        favorites.isReady &&
        accountUid != null;

    return Dismissible(
      key: ValueKey(
        'favorite-$accountUid-${story.id}-$version',
      ),
      direction:
          canDismiss ? DismissDirection.endToStart : DismissDirection.none,
      dismissThresholds: const {
        DismissDirection.endToStart: 0.45,
      },
      movementDuration: const Duration(milliseconds: 240),
      resizeDuration: const Duration(milliseconds: 220),
      background: const _DeleteBackground(),
      onDismissed: (_) {
        _removeStory(
          story: story,
          favorites: favorites,
          accountUid: accountUid,
        );
      },
      child: AnimatedOpacity(
        duration: AppConstants.animationDuration,
        opacity: isProcessing ? 0.65 : 1,
        child: NewsCard(
          key: ValueKey(heroTag),
          story: story,
          heroTag: heroTag,
          onTap: () {
            _openStoryDetails(
              story: story,
              heroTag: heroTag,
            );
          },
        ),
      ),
    );
  }
}

// Displays the saved stories title, count and swipe instructions.
class _FavoritesHeader extends StatelessWidget {
  final int count;

  const _FavoritesHeader({
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(
        top: 4,
        bottom: 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Saved stories',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: AnimatedSwitcher(
                    duration: AppConstants.animationDuration,
                    child: Text(
                      count == 1 ? '1 story' : '$count stories',
                      key: ValueKey(count),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.swipe_left_rounded,
                size: 17,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Swipe left to remove a saved story.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.4,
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

// Red background revealed while swiping a saved article.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
      ),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(
          AppConstants.cardRadius,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.delete_outline_rounded,
            color: colors.onErrorContainer,
            size: 28,
          ),
          const SizedBox(height: 6),
          Text(
            'Remove',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onErrorContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// Preserve cached favorites while offering synchronization retry.
class _FavoritesErrorBanner extends StatelessWidget {
  final String message;

  final VoidCallback onRetry;

  const _FavoritesErrorBanner({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            14,
            12,
            8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sync_problem_rounded,
                    color: colors.onErrorContainer,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onErrorContainer,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onErrorContainer,
                  ),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 19,
                  ),
                  label: const Text(
                    'Retry',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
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

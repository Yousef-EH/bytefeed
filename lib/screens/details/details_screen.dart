import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../models/news_item.dart';
import '../../providers/favorites_provider.dart';
import '../../services/news_service.dart';
import '../../widgets/state_view.dart';

class DetailsScreen extends StatefulWidget {
  final NewsItem story;
  final String heroTag;
  final NewsService? newsService;

  const DetailsScreen({
    super.key,
    required this.story,
    required this.heroTag,
    this.newsService,
  });

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late final NewsService _newsService;
  late NewsItem _story;

  bool _isRefreshing = false;
  bool _isUnavailable = false;
  bool _isOpeningLink = false;

  String? _refreshError;

  @override
  void initState() {
    super.initState();

    _story = widget.story;
    _newsService = widget.newsService ?? NewsService();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshStory();
      }
    });
  }

  @override
  void dispose() {
    if (widget.newsService == null) {
      _newsService.dispose();
    }

    super.dispose();
  }

  // Fetch the latest version of the selected story.
  Future<void> _refreshStory() async {
    if (_isRefreshing || _isUnavailable) {
      return;
    }

    setState(() {
      _isRefreshing = true;
      _refreshError = null;
    });

    NewsItem? updatedStory;
    String? errorMessage;

    try {
      updatedStory = await _newsService.fetchStory(_story.id);
    } on NoInternetException {
      errorMessage =
          'You are offline. Showing the last available story information.';
    } on TimeoutException {
      errorMessage =
          'The request timed out. Showing the last available information.';
    } on NewsException {
      errorMessage = 'We could not update this story. Please try again.';
    } catch (error) {
      debugPrint('ByteFeed story refresh error: $error');

      errorMessage = 'Something went wrong while updating this story.';
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isRefreshing = false;
      _refreshError = errorMessage;

      if (errorMessage == null) {
        if (updatedStory == null) {
          _isUnavailable = true;
        } else {
          _story = updatedStory;
        }
      }
    });
  }

  // Save or remove the current story.
  Future<void> _toggleFavorite(
    FavoritesProvider favorites,
  ) async {
    if (_isUnavailable || favorites.isProcessing(_story.id)) {
      return;
    }

    if (!favorites.isSignedIn) {
      _showMessage(
        'Please sign in to manage your saved stories.',
        isError: true,
      );

      return;
    }

    if (favorites.hasError) {
      _showFavoritesRetry(favorites);

      return;
    }

    if (!favorites.isReady) {
      _showMessage(
        'Your saved stories are still loading. Please try again.',
      );

      return;
    }

    final story = _story;
    final accountUid = favorites.currentUid;
    final wasSaved = favorites.isFavorite(story.id);

    final success = await favorites.toggleFavorite(story);

    if (!mounted ||
        favorites.currentUid != accountUid ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    if (success) {
      _showMessage(
        wasSaved ? 'Removed from favorites' : 'Added to favorites',
        icon: wasSaved
            ? Icons.bookmark_remove_outlined
            : Icons.bookmark_added_rounded,
      );
    } else {
      final message = favorites.operationError ??
          'Could not update your favorites. Please try again.';

      _showMessage(
        message,
        isError: true,
      );

      favorites.clearOperationError();
    }
  }

  // Offer a retry action when Firestore synchronization fails.
  void _showFavoritesRetry(
    FavoritesProvider favorites,
  ) {
    if (!mounted) {
      return;
    }

    final message =
        favorites.errorMessage ?? 'Could not synchronize your saved stories.';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: favorites.retry,
          ),
        ),
      );
  }

  // Display feedback for save, remove and error operations.
  void _showMessage(
    String message, {
    bool isError = false,
    IconData? icon,
  }) {
    if (!mounted) {
      return;
    }

    final colors = Theme.of(context).colorScheme;

    final backgroundColor =
        isError ? colors.errorContainer : colors.inverseSurface;

    final foregroundColor =
        isError ? colors.onErrorContainer : colors.onInverseSurface;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          duration: Duration(
            seconds: isError ? 4 : 2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              Icon(
                icon ??
                    (isError
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded),
                color: foregroundColor,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: foregroundColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // Open the article or Hacker News discussion externally.
  Future<void> _openLink(Uri uri) async {
    if (_isOpeningLink) {
      return;
    }

    if (uri.scheme != 'https' && uri.scheme != 'http') {
      _showLinkError();

      return;
    }

    setState(() {
      _isOpeningLink = true;
    });

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!mounted) {
        return;
      }

      if (!opened) {
        _showLinkError();
      }
    } catch (error) {
      debugPrint('ByteFeed link opening error: $error');

      if (mounted) {
        _showLinkError();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningLink = false;
        });
      }
    }
  }

  void _showLinkError() {
    _showMessage(
      'Could not open this link. Please check your browser.',
      isError: true,
    );
  }

  void _goBack() {
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Nullable lookup keeps the Details screen usable in isolated
    // widget tests that do not initialize Firebase.
    final favorites = context.watch<FavoritesProvider?>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        toolbarHeight: 64,
        leading: IconButton(
          onPressed: _goBack,
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_rounded,
          ),
        ),
        title: const Text(
          'Story details',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (!_isUnavailable) ...[
            if (_isRefreshing)
              SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: colors.primary,
                    ),
                  ),
                ),
              )
            else
              IconButton(
                onPressed: _refreshStory,
                tooltip: 'Refresh story',
                icon: const Icon(
                  Icons.refresh_rounded,
                ),
              ),
            if (favorites != null)
              _BookmarkButton(
                isSaved: favorites.isFavorite(_story.id),
                isProcessing: favorites.isProcessing(_story.id),
                isLoading: favorites.isLoading && !favorites.isReady,
                hasError: favorites.hasError,
                onPressed: () {
                  _toggleFavorite(favorites);
                },
              ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: AppConstants.animationDuration,
          child: _isUnavailable
              ? StateView.unavailable(
                  key: const ValueKey('story-unavailable'),
                  onBack: _goBack,
                )
              : _buildStoryContent(),
        ),
      ),
    );
  }

  Widget _buildStoryContent() {
    return RefreshIndicator(
      key: const ValueKey('story-content'),
      onRefresh: _refreshStory,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide =
              constraints.maxWidth >= AppConstants.wideScreenBreakpoint;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              isWide ? 32 : AppConstants.screenPadding,
              12,
              isWide ? 32 : AppConstants.screenPadding,
              32,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 760,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedSwitcher(
                        duration: AppConstants.animationDuration,
                        child: _refreshError == null
                            ? const SizedBox.shrink(
                                key: ValueKey('no-refresh-error'),
                              )
                            : Padding(
                                key: const ValueKey('refresh-error'),
                                padding: const EdgeInsets.only(
                                  bottom: 16,
                                ),
                                child: _StoryErrorBanner(
                                  message: _refreshError!,
                                  onRetry: _refreshStory,
                                ),
                              ),
                      ),
                      _StoryHeader(
                        story: _story,
                        heroTag: widget.heroTag,
                      ),
                      const SizedBox(height: 20),
                      _StoryStatistics(
                        story: _story,
                      ),
                      const SizedBox(height: 28),
                      _StoryInformation(
                        story: _story,
                      ),
                      const SizedBox(height: 28),
                      _StoryActions(
                        story: _story,
                        isOpeningLink: _isOpeningLink,
                        onOpenOriginal: () {
                          _openLink(_story.originalUri);
                        },
                        onOpenDiscussion: () {
                          _openLink(
                            AppConstants.discussionUri(_story.id),
                          );
                        },
                      ),
                      const SizedBox(height: 28),
                      const _StoryFooter(),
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

// Animated bookmark button connected to FavoritesProvider.
class _BookmarkButton extends StatelessWidget {
  final bool isSaved;
  final bool isProcessing;
  final bool isLoading;
  final bool hasError;
  final VoidCallback onPressed;

  const _BookmarkButton({
    required this.isSaved,
    required this.isProcessing,
    required this.isLoading,
    required this.hasError,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (isLoading && !hasError) {
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: colors.primary,
            ),
          ),
        ),
      );
    }

    final tooltip = hasError
        ? 'Retry favorites synchronization'
        : isProcessing
            ? 'Updating favorites'
            : isSaved
                ? 'Remove from favorites'
                : 'Add to favorites';

    return IconButton(
      key: const ValueKey('bookmark-button'),
      tooltip: tooltip,
      onPressed: isProcessing ? null : onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedSwitcher(
            duration: AppConstants.animationDuration,
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: child,
              );
            },
            child: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              key: ValueKey<bool>(isSaved),
              size: 28,
              color: isSaved ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
          if (isProcessing)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                width: 14,
                height: 14,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                ),
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: colors.primary,
                ),
              ),
            )
          else if (hasError)
            Positioned(
              right: -3,
              bottom: -3,
              child: Icon(
                Icons.error_rounded,
                size: 15,
                color: colors.error,
              ),
            ),
        ],
      ),
    );
  }
}

// Displays the article title, domain, author and age.
class _StoryHeader extends StatelessWidget {
  final NewsItem story;
  final String heroTag;

  const _StoryHeader({
    required this.story,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        // White card, matching the news cards on the feed.
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  story.hasUrl ? Icons.language_rounded : Icons.forum_outlined,
                  size: 22,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  story.domain,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Hero(
            tag: heroTag,
            child: Material(
              type: MaterialType.transparency,
              child: Text(
                story.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                  letterSpacing: -0.4,
                  color: colors.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 19,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'By ${story.author}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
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
                Icons.schedule_rounded,
                size: 19,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  story.timeAgo,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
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

// Displays points and comments using responsive cards.
class _StoryStatistics extends StatelessWidget {
  final NewsItem story;

  const _StoryStatistics({
    required this.story,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useVerticalLayout = constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(16) > 24;

        final points = _StatisticCard(
          icon: Icons.arrow_upward_rounded,
          value: story.score.toString(),
          label: 'Points',
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
        );

        final comments = _StatisticCard(
          icon: Icons.chat_bubble_outline_rounded,
          value: story.commentsCount.toString(),
          label: 'Comments',
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
        );

        if (useVerticalLayout) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              points,
              const SizedBox(height: 12),
              comments,
            ],
          );
        }

        // IntrinsicHeight gives the Row a finite height, so the cards can
        // stretch to equal height inside the scrollable list.
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: points,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: comments,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatisticCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  const _StatisticCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 24,
            color: foregroundColor,
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: AppConstants.animationDuration,
            child: Text(
              value,
              key: ValueKey(value),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// Displays additional article information.
class _StoryInformation extends StatelessWidget {
  final NewsItem story;

  const _StoryInformation({
    required this.story,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Story information',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: colors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.outlineVariant,
              width: 0.8,
            ),
          ),
          child: Column(
            children: [
              _InformationRow(
                icon: Icons.calendar_today_outlined,
                label: 'Published',
                value: story.time.millisecondsSinceEpoch == 0
                    ? 'Unknown date'
                    : AppUtils.formatDate(story.time),
              ),
              const Divider(height: 28),
              _InformationRow(
                icon: Icons.person_outline_rounded,
                label: 'Submitted by',
                value: story.author,
              ),
              const Divider(height: 28),
              _InformationRow(
                icon: Icons.public_rounded,
                label: 'Source',
                value: story.domain,
              ),
              const Divider(height: 28),
              _InformationRow(
                icon: Icons.tag_rounded,
                label: 'Hacker News ID',
                value: story.id,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InformationRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InformationRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 20,
            color: colors.primary,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Launch original articles or their Hacker News discussions.
class _StoryActions extends StatelessWidget {
  final NewsItem story;
  final bool isOpeningLink;
  final VoidCallback onOpenOriginal;
  final VoidCallback onOpenDiscussion;

  const _StoryActions({
    required this.story,
    required this.isOpeningLink,
    required this.onOpenOriginal,
    required this.onOpenDiscussion,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: isOpeningLink ? null : onOpenOriginal,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: Icon(
            story.hasUrl ? Icons.open_in_new_rounded : Icons.forum_outlined,
          ),
          label: Text(
            story.hasUrl
                ? 'Open original article'
                : 'Open Hacker News discussion',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (story.hasUrl) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isOpeningLink ? null : onOpenDiscussion,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(
              Icons.forum_outlined,
            ),
            label: const Text(
              'View discussion',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: 14),
          Text(
            'This story was published directly on Hacker News '
            'and has no external article link.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
        if (isOpeningLink) ...[
          const SizedBox(height: 16),
          Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: colors.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// Non-blocking refresh error with retry functionality.
class _StoryErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _StoryErrorBanner({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.error.withValues(alpha: 0.16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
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
    );
  }
}

class _StoryFooter extends StatelessWidget {
  const _StoryFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.dynamic_feed_rounded,
          size: 16,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Story data from Hacker News',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

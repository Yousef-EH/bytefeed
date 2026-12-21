import 'package:flutter/material.dart';

import '../core/constants.dart';

enum StateViewType {
  loading,
  empty,
  offline,
  timeout,
  error,
}

class StateView extends StatelessWidget {
  final StateViewType type;

  final String title;

  final String? message;

  final IconData? icon;

  final String? actionLabel;

  final IconData? actionIcon;

  final VoidCallback? onAction;

  final Widget? loadingWidget;

  const StateView._({
    super.key,
    required this.type,
    required this.title,
    this.message,
    this.icon,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.loadingWidget,
  });

  // Used while waiting for data.
  const StateView.loading({
    Key? key,
    String title = 'Loading stories...',
    Widget? loadingWidget,
  }) : this._(
          key: key,
          type: StateViewType.loading,
          title: title,
          loadingWidget: loadingWidget,
        );

  // Used when a request succeeds but returns no data.
  const StateView.empty({
    Key? key,
    String title = 'No stories yet',
    String message = 'There are no stories to display right now.',
    IconData icon = Icons.inbox_outlined,
    String actionLabel = 'Retry',
    IconData actionIcon = Icons.refresh_rounded,
    required VoidCallback onAction,
  }) : this._(
          key: key,
          type: StateViewType.empty,
          title: title,
          message: message,
          icon: icon,
          actionLabel: actionLabel,
          actionIcon: actionIcon,
          onAction: onAction,
        );

  // Used when the user has no internet connection.
  const StateView.offline({
    Key? key,
    String title = "You're offline",
    String message = 'Check your internet connection and try again.',
    required VoidCallback onRetry,
  }) : this._(
          key: key,
          type: StateViewType.offline,
          title: title,
          message: message,
          icon: Icons.wifi_off_rounded,
          actionLabel: 'Retry',
          actionIcon: Icons.refresh_rounded,
          onAction: onRetry,
        );

  // Used when a network request takes too long.
  const StateView.timeout({
    Key? key,
    String title = 'Request timed out',
    String message = 'The server took too long to respond. Please try again.',
    required VoidCallback onRetry,
  }) : this._(
          key: key,
          type: StateViewType.timeout,
          title: title,
          message: message,
          icon: Icons.timer_outlined,
          actionLabel: 'Retry',
          actionIcon: Icons.refresh_rounded,
          onAction: onRetry,
        );

  // Used for server errors and unexpected failures.
  const StateView.error({
    Key? key,
    String title = 'Something went wrong',
    String message = 'We could not load your stories. Please try again.',
    required VoidCallback onRetry,
  }) : this._(
          key: key,
          type: StateViewType.error,
          title: title,
          message: message,
          icon: Icons.error_outline_rounded,
          actionLabel: 'Retry',
          actionIcon: Icons.refresh_rounded,
          onAction: onRetry,
        );

  // Used when a search returns no matching stories.
  const StateView.searchEmpty({
    Key? key,
    required String query,
    required VoidCallback onClear,
  }) : this._(
          key: key,
          type: StateViewType.empty,
          title: 'No results found',
          message: 'We could not find any stories matching "$query".',
          icon: Icons.search_off_rounded,
          actionLabel: 'Clear search',
          actionIcon: Icons.close_rounded,
          onAction: onClear,
        );

  // Used when a user has not saved any articles.
  const StateView.favoritesEmpty({
    Key? key,
    required VoidCallback onBrowse,
  }) : this._(
          key: key,
          type: StateViewType.empty,
          title: 'No saved stories',
          message: 'Save interesting articles to read them later.',
          icon: Icons.bookmark_border_rounded,
          actionLabel: 'Browse stories',
          actionIcon: Icons.explore_outlined,
          onAction: onBrowse,
        );

  // Used when a story has been deleted or is unavailable.
  const StateView.unavailable({
    Key? key,
    required VoidCallback onBack,
  }) : this._(
          key: key,
          type: StateViewType.empty,
          title: 'Story not available',
          message:
              'This story may have been removed or is no longer available.',
          icon: Icons.article_outlined,
          actionLabel: 'Go back',
          actionIcon: Icons.arrow_back_rounded,
          onAction: onBack,
        );

  Color _iconBackground(ColorScheme scheme) {
    return switch (type) {
      StateViewType.loading => scheme.primaryContainer,
      StateViewType.empty => scheme.primaryContainer,
      StateViewType.offline => scheme.secondaryContainer,
      StateViewType.timeout => scheme.tertiaryContainer,
      StateViewType.error => scheme.errorContainer,
    };
  }

  Color _iconForeground(ColorScheme scheme) {
    return switch (type) {
      StateViewType.loading => scheme.onPrimaryContainer,
      StateViewType.empty => scheme.onPrimaryContainer,
      StateViewType.offline => scheme.onSecondaryContainer,
      StateViewType.timeout => scheme.onTertiaryContainer,
      StateViewType.error => scheme.onErrorContainer,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final scheme = theme.colorScheme;

    // Allow screens to provide their own skeleton loading widget.
    if (type == StateViewType.loading && loadingWidget != null) {
      return loadingWidget!;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 350;

        final iconContainerSize = compact ? 76.0 : 96.0;

        final iconSize = compact ? 36.0 : 46.0;

        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 20 : 32,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.maxFormWidth,
              ),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (type == StateViewType.loading)
                      const SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                        ),
                      )
                    else
                      Container(
                        width: iconContainerSize,
                        height: iconContainerSize,
                        decoration: BoxDecoration(
                          color: _iconBackground(scheme),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          size: iconSize,
                          color: _iconForeground(scheme),
                        ),
                      ),
                    SizedBox(
                      height: compact ? 20 : 24,
                    ),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        message!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (onAction != null && actionLabel != null) ...[
                      SizedBox(
                        height: compact ? 20 : 28,
                      ),
                      FilledButton.icon(
                        onPressed: onAction,
                        icon: Icon(
                          actionIcon,
                          size: 20,
                        ),
                        label: Text(
                          actionLabel!,
                          textAlign: TextAlign.center,
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

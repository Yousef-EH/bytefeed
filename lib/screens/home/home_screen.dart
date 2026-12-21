import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/news_item.dart';
import '../../providers/news_provider.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/news_card.dart';
import '../../widgets/news_list_skeleton.dart';
import '../../widgets/state_view.dart';
import '../details/details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _searchController;

  bool _isOpeningStory = false;

  @override
  void initState() {
    super.initState();

    final news = context.read<NewsProvider>();

    _searchController = TextEditingController(
      text: news.searchQuery,
    );

    // Start loading only after the first frame is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<NewsProvider>().loadInitialStories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();

    super.dispose();
  }

  // Clear the search field and return to the original feed.
  void _clearSearch() {
    _searchController.clear();

    FocusScope.of(context).unfocus();

    context.read<NewsProvider>().clearSearch();
  }

  // Refresh whichever content is currently visible.
  Future<void> _refresh() async {
    FocusScope.of(context).unfocus();

    await context.read<NewsProvider>().refresh();
  }

  // Retry a failed feed or search request.
  Future<void> _retry() async {
    await context.read<NewsProvider>().retry();
  }

  // Open the full Details screen using the selected story.
  Future<void> _openStoryDetails({
    required NewsItem story,
    required String heroTag,
  }) async {
    if (_isOpeningStory) return;

    _isOpeningStory = true;

    FocusScope.of(context).unfocus();

    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          settings: RouteSettings(
            name: '/details/${story.id}',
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

  @override
  Widget build(BuildContext context) {
    final news = context.watch<NewsProvider>();

    final theme = Theme.of(context);

    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        scrolledUnderElevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
        toolbarHeight: keyboardVisible ? 0 : 68,
        titleSpacing: AppConstants.screenPadding,
        title: keyboardVisible ? null : const _HomeBrand(),
        actions: keyboardVisible
            ? null
            : [
                if (news.isRefreshing)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                    ),
                    child: SizedBox(
                      width: 21,
                      height: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  )
                else
                  IconButton(
                    tooltip: 'Refresh stories',
                    onPressed: news.isInitialLoading || news.isSearchLoading
                        ? null
                        : _refresh,
                    icon: const Icon(
                      Icons.refresh_rounded,
                    ),
                  ),
                const SizedBox(width: 6),
              ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(76),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenPadding,
              4,
              AppConstants.screenPadding,
              12,
            ),
            child: AppSearchField(
              controller: _searchController,
              isLoading: news.isSearchLoading,
              onChanged: news.updateSearchQuery,
              onClear: _clearSearch,
            ),
          ),
        ),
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
          child: _buildContent(news),
        ),
      ),
    );
  }

  // Choose the correct interface for the provider's current state.
  Widget _buildContent(NewsProvider news) {
    if (news.hasVisibleStories) {
      return _buildNewsList(news);
    }

    switch (news.visibleStatus) {
      case NewsStatus.initial:
      case NewsStatus.loading:
        return const StateView.loading(
          key: ValueKey('news-loading'),
          loadingWidget: NewsListSkeleton(),
        );

      case NewsStatus.empty:
        if (news.isSearching) {
          return StateView.searchEmpty(
            key: const ValueKey('search-empty'),
            query: news.searchQuery,
            onClear: _clearSearch,
          );
        }

        return StateView.empty(
          key: const ValueKey('feed-empty'),
          title: 'No stories available',
          message: 'There are no stories to display right now.',
          onAction: _retry,
        );

      case NewsStatus.offline:
        return StateView.offline(
          key: const ValueKey('news-offline'),
          title: news.isSearching ? 'Search is offline' : "You're offline",
          message: news.isSearching
              ? 'Connect to the internet to search for stories.'
              : 'Check your internet connection and try again.',
          onRetry: _retry,
        );

      case NewsStatus.timeout:
        return StateView.timeout(
          key: const ValueKey('news-timeout'),
          onRetry: _retry,
        );

      case NewsStatus.error:
        return StateView.error(
          key: const ValueKey('news-error'),
          title: news.isSearching ? 'Search failed' : 'Could not load stories',
          message: 'Something went wrong. Please try again.',
          onRetry: _retry,
        );

      case NewsStatus.success:
        return StateView.empty(
          key: const ValueKey('news-empty-fallback'),
          onAction: _retry,
        );
    }
  }

  // Build the responsive list of stories.
  Widget _buildNewsList(NewsProvider news) {
    final stories = news.visibleStories;

    final isSearching = news.isSearching;

    final listKey = isSearching ? 'search-results' : 'top-stories';

    final showBanner = news.showErrorBanner;

    final headerCount = showBanner ? 2 : 1;

    return LayoutBuilder(
      key: ValueKey(listKey),
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth >= AppConstants.wideScreenBreakpoint;

        final columns = isWide ? 2 : 1;

        final rowCount = (stories.length / columns).ceil();

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            key: PageStorageKey<String>(listKey),
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenPadding,
              0,
              AppConstants.screenPadding,
              24,
            ),
            itemCount: rowCount + headerCount,
            itemBuilder: (context, index) {
              if (showBanner && index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _FeedErrorBanner(
                    status: news.visibleStatus,
                    onRetry: _retry,
                  ),
                );
              }

              final headerIndex = showBanner ? 1 : 0;

              if (index == headerIndex) {
                return _FeedSectionHeader(
                  title: isSearching ? 'Search results' : 'Top Stories',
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
                  child: _buildStoryCard(
                    story: firstStory,
                    isSearching: isSearching,
                    index: firstStoryIndex,
                  ),
                );
              }

              // Two-column layout for tablets and wide screens.
              // IntrinsicHeight gives both cards in a row the same height.
              final secondStoryIndex = firstStoryIndex + 1;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildStoryCard(
                          story: firstStory,
                          isSearching: isSearching,
                          index: firstStoryIndex,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: secondStoryIndex < stories.length
                            ? _buildStoryCard(
                                story: stories[secondStoryIndex],
                                isSearching: isSearching,
                                index: secondStoryIndex,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // Build a news card with a unique Hero animation identifier.
  Widget _buildStoryCard({
    required NewsItem story,
    required bool isSearching,
    required int index,
  }) {
    final source = isSearching ? 'search' : 'home';

    final heroTag = '$source-${story.id}-$index';

    return NewsCard(
      key: ValueKey(heroTag),
      story: story,
      heroTag: heroTag,
      onTap: () {
        _openStoryDetails(
          story: story,
          heroTag: heroTag,
        );
      },
    );
  }
}

// Brand mark shown at the top of the feed. Uses the same gradient as the login screen.
class _HomeBrand extends StatelessWidget {
  const _HomeBrand();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primary,
                scheme.onPrimaryContainer,
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.dynamic_feed_rounded,
            color: scheme.onPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            AppConstants.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

// Displays the feed section title and result count.
class _FeedSectionHeader extends StatelessWidget {
  final String title;

  final int count;

  const _FeedSectionHeader({
    required this.title,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(
        top: 4,
        bottom: 16,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: scheme.onSurface,
                ),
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
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                count == 1 ? '1 story' : '$count stories',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Displays a non-blocking error when previous stories are available.
class _FeedErrorBanner extends StatelessWidget {
  final NewsStatus status;

  final VoidCallback onRetry;

  const _FeedErrorBanner({
    required this.status,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final scheme = theme.colorScheme;

    final isOffline = status == NewsStatus.offline;

    final message = switch (status) {
      NewsStatus.offline =>
        'You are offline. Showing previously loaded stories.',
      NewsStatus.timeout => 'Refresh timed out. Showing previous stories.',
      _ => 'Could not refresh. Showing previous stories.',
    };

    final backgroundColor =
        isOffline ? scheme.secondaryContainer : scheme.errorContainer;

    final foregroundColor =
        isOffline ? scheme.onSecondaryContainer : scheme.onErrorContainer;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.wifi_off_rounded : Icons.warning_amber_rounded,
              color: foregroundColor,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: foregroundColor,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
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

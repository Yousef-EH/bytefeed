import 'dart:async' as async;

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/news_item.dart';
import '../services/news_service.dart';

enum NewsStatus {
  initial,
  loading,
  success,
  empty,
  offline,
  timeout,
  error,
}

class NewsProvider extends ChangeNotifier {
  final NewsService _newsService;
  final bool _ownsService;

  NewsProvider({
    NewsService? newsService,
  })  : _newsService = newsService ?? NewsService(),
        _ownsService = newsService == null;

  // Main feed data.
  List<NewsItem> _stories = const [];

  NewsStatus _feedStatus = NewsStatus.initial;

  String? _feedError;

  bool _isRefreshing = false;

  DateTime? _lastUpdated;

  // Search data.
  List<NewsItem> _searchResults = const [];

  NewsStatus _searchStatus = NewsStatus.initial;

  String? _searchError;

  String _searchQuery = '';

  async.Timer? _searchDebounce;

  // Request identifiers prevent outdated responses from being applied.
  int _feedRequestId = 0;

  int _searchRequestId = 0;

  bool _disposed = false;

  // Main feed getters.
  List<NewsItem> get stories => _stories;

  NewsStatus get feedStatus => _feedStatus;

  String? get feedError => _feedError;

  bool get isRefreshing => _isRefreshing;

  DateTime? get lastUpdated => _lastUpdated;

  bool get hasStories => _stories.isNotEmpty;

  bool get isInitialLoading =>
      _feedStatus == NewsStatus.loading && _stories.isEmpty;

  // Search getters.
  List<NewsItem> get searchResults => _searchResults;

  NewsStatus get searchStatus => _searchStatus;

  String? get searchError => _searchError;

  String get searchQuery => _searchQuery;

  bool get isSearching =>
      _searchQuery.length >= AppConstants.minimumSearchLength;

  bool get isSearchLoading =>
      isSearching && _searchStatus == NewsStatus.loading;

  // Return the appropriate data for the active screen state.
  List<NewsItem> get visibleStories => isSearching ? _searchResults : _stories;

  NewsStatus get visibleStatus => isSearching ? _searchStatus : _feedStatus;

  String? get visibleError => isSearching ? _searchError : _feedError;

  bool get hasVisibleStories => visibleStories.isNotEmpty;

  bool get showOfflineBanner =>
      visibleStatus == NewsStatus.offline && hasVisibleStories;

  bool get showErrorBanner =>
      hasVisibleStories &&
      (visibleStatus == NewsStatus.error ||
          visibleStatus == NewsStatus.timeout ||
          visibleStatus == NewsStatus.offline);

  // Load the initial feed only when it has not been loaded before.
  Future<void> loadInitialStories() async {
    if (_disposed || _feedStatus != NewsStatus.initial) {
      return;
    }

    await fetchTopStories();
  }

  // Fetch the top Hacker News stories.
  Future<void> fetchTopStories() async {
    if (_disposed || _isRefreshing || _feedStatus == NewsStatus.loading) {
      return;
    }

    final requestId = ++_feedRequestId;

    _feedError = null;

    if (_stories.isEmpty) {
      _feedStatus = NewsStatus.loading;
    } else {
      _isRefreshing = true;
      _feedStatus = NewsStatus.success;
    }

    _notify();

    try {
      final results = await _newsService.fetchTopStories(
        limit: AppConstants.defaultNewsLimit,
      );

      if (!_isCurrentFeedRequest(requestId)) {
        return;
      }

      _stories = List<NewsItem>.unmodifiable(results);

      _feedStatus = results.isEmpty ? NewsStatus.empty : NewsStatus.success;

      _feedError = null;
      _lastUpdated = DateTime.now();
    } on NewsException catch (error) {
      if (!_isCurrentFeedRequest(requestId)) {
        return;
      }

      _feedStatus = _statusFromException(error);

      _feedError = error.message;

      debugPrint('ByteFeed feed error: ${error.message}');
    } catch (error) {
      if (!_isCurrentFeedRequest(requestId)) {
        return;
      }

      _feedStatus = NewsStatus.error;

      _feedError = const ServerException().message;

      debugPrint('Unexpected feed error: $error');
    } finally {
      if (_isCurrentFeedRequest(requestId)) {
        _isRefreshing = false;

        _notify();
      }
    }
  }

  // Refresh the currently visible content.
  Future<void> refresh() async {
    if (_disposed) return;

    if (isSearching) {
      await _runSearchImmediately();
      return;
    }

    await fetchTopStories();
  }

  // Called whenever the user changes the search text.
  void updateSearchQuery(String value) {
    if (_disposed) return;

    final query = value.trim();

    if (query == _searchQuery) {
      return;
    }

    _searchDebounce?.cancel();

    // Immediately invalidate any previous search request.
    final requestId = ++_searchRequestId;

    _searchQuery = query;
    _searchError = null;
    _searchResults = const [];

    if (query.length < AppConstants.minimumSearchLength) {
      _searchStatus = NewsStatus.initial;

      _notify();
      return;
    }

    _searchStatus = NewsStatus.loading;

    _notify();

    // Wait for the user to finish typing before sending a request.
    _searchDebounce = async.Timer(
      AppConstants.searchDebounce,
      () {
        async.unawaited(
          _performSearch(
            query: query,
            requestId: requestId,
          ),
        );
      },
    );
  }

  // Immediately repeat the current search without waiting for debounce.
  Future<void> _runSearchImmediately() async {
    if (_disposed || !isSearching) {
      return;
    }

    _searchDebounce?.cancel();

    final requestId = ++_searchRequestId;

    _searchStatus = NewsStatus.loading;
    _searchError = null;

    _notify();

    await _performSearch(
      query: _searchQuery,
      requestId: requestId,
    );
  }

  // Perform a search while protecting against stale responses.
  Future<void> _performSearch({
    required String query,
    required int requestId,
  }) async {
    if (!_isCurrentSearchRequest(requestId, query)) {
      return;
    }

    try {
      final results = await _newsService.searchStories(query);

      if (!_isCurrentSearchRequest(requestId, query)) {
        return;
      }

      _searchResults = List<NewsItem>.unmodifiable(results);

      _searchStatus = results.isEmpty ? NewsStatus.empty : NewsStatus.success;

      _searchError = null;
    } on NewsException catch (error) {
      if (!_isCurrentSearchRequest(requestId, query)) {
        return;
      }

      _searchStatus = _statusFromException(error);

      _searchError = error.message;

      debugPrint('ByteFeed search error: ${error.message}');
    } catch (error) {
      if (!_isCurrentSearchRequest(requestId, query)) {
        return;
      }

      _searchStatus = NewsStatus.error;

      _searchError = const ServerException().message;

      debugPrint('Unexpected search error: $error');
    } finally {
      if (_isCurrentSearchRequest(requestId, query)) {
        _notify();
      }
    }
  }

  // Clear search and restore the main feed.
  void clearSearch() {
    if (_disposed) return;

    _searchDebounce?.cancel();

    _searchRequestId++;

    _searchQuery = '';
    _searchResults = const [];
    _searchStatus = NewsStatus.initial;
    _searchError = null;

    _notify();
  }

  // Retry the current operation after an error.
  Future<void> retry() async {
    if (_disposed) return;

    if (isSearching) {
      await _runSearchImmediately();
      return;
    }

    await fetchTopStories();
  }

  // Convert service exceptions into UI states.
  NewsStatus _statusFromException(NewsException exception) {
    if (exception is NoInternetException) {
      return NewsStatus.offline;
    }

    if (exception is TimeoutException) {
      return NewsStatus.timeout;
    }

    return NewsStatus.error;
  }

  // Check whether a feed response is still relevant.
  bool _isCurrentFeedRequest(int requestId) {
    return !_disposed && requestId == _feedRequestId;
  }

  // Check whether a search response belongs to the latest query.
  bool _isCurrentSearchRequest(
    int requestId,
    String query,
  ) {
    return !_disposed && requestId == _searchRequestId && query == _searchQuery;
  }

  // Notify listening screens only while the provider is active.
  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;

    _feedRequestId++;
    _searchRequestId++;

    _searchDebounce?.cancel();

    if (_ownsService) {
      _newsService.dispose();
    }

    super.dispose();
  }
}

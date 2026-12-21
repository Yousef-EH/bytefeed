import 'dart:async' as async;

import 'package:bytefeed/models/news_item.dart';
import 'package:bytefeed/providers/news_provider.dart';
import 'package:bytefeed/services/news_service.dart';
import 'package:flutter_test/flutter_test.dart';

// A controlled news service used only inside automated tests.
class FakeNewsService extends NewsService {
  List<NewsItem> feedData = [];

  List<NewsItem> searchData = [];

  NewsException? feedException;

  NewsException? searchException;

  int feedRequestCount = 0;

  int searchRequestCount = 0;

  String? lastSearchQuery;

  async.Completer<List<NewsItem>>? pendingFeed;

  final Map<String, async.Completer<List<NewsItem>>> pendingSearches = {};

  @override
  Future<List<NewsItem>> fetchTopStories({
    int limit = 30,
  }) async {
    feedRequestCount++;

    final pending = pendingFeed;

    if (pending != null) {
      return pending.future;
    }

    final exception = feedException;

    if (exception != null) {
      throw exception;
    }

    return feedData.take(limit).toList();
  }

  @override
  Future<List<NewsItem>> searchStories(String query) async {
    searchRequestCount++;

    lastSearchQuery = query;

    final pending = pendingSearches[query];

    if (pending != null) {
      return pending.future;
    }

    final exception = searchException;

    if (exception != null) {
      throw exception;
    }

    return List<NewsItem>.of(searchData);
  }
}

// Generates predictable story data for testing.
NewsItem createTestStory({
  required String id,
  required String title,
}) {
  return NewsItem(
    id: id,
    title: title,
    url: 'https://example.com/story/$id',
    author: 'ByteFeed Tester',
    time: DateTime.utc(2025, 1, 1),
    score: 100,
    commentsCount: 20,
    type: 'story',
  );
}

void main() {
  late FakeNewsService service;

  late NewsProvider provider;

  setUp(() {
    service = FakeNewsService();

    provider = NewsProvider(
      newsService: service,
    );
  });

  tearDown(() {
    provider.dispose();
    service.dispose();
  });

  group('NewsProvider feed tests', () {
    test('Starts with the correct initial state', () {
      expect(provider.feedStatus, NewsStatus.initial);
      expect(provider.searchStatus, NewsStatus.initial);
      expect(provider.stories, isEmpty);
      expect(provider.searchResults, isEmpty);
      expect(provider.isSearching, isFalse);
      expect(provider.isRefreshing, isFalse);
      expect(provider.feedError, isNull);
      expect(provider.lastUpdated, isNull);
    });

    test('Loads the initial news feed successfully', () async {
      service.feedData = [
        createTestStory(
          id: '101',
          title: 'Learning Flutter',
        ),
        createTestStory(
          id: '102',
          title: 'Understanding Firebase',
        ),
      ];

      await provider.loadInitialStories();

      expect(provider.feedStatus, NewsStatus.success);
      expect(provider.stories.length, 2);
      expect(provider.stories.first.title, 'Learning Flutter');
      expect(provider.hasStories, isTrue);
      expect(provider.lastUpdated, isNotNull);
      expect(service.feedRequestCount, 1);
    });

    test('Shows loading state while fetching the first feed', () async {
      final pending = async.Completer<List<NewsItem>>();

      service.pendingFeed = pending;

      final request = provider.loadInitialStories();

      expect(provider.feedStatus, NewsStatus.loading);
      expect(provider.isInitialLoading, isTrue);
      expect(provider.stories, isEmpty);

      pending.complete([
        createTestStory(
          id: '101',
          title: 'First story',
        ),
      ]);

      await request;

      expect(provider.feedStatus, NewsStatus.success);
      expect(provider.isInitialLoading, isFalse);
      expect(provider.stories.length, 1);
    });

    test('Does not repeat the initial request unnecessarily', () async {
      service.feedData = [
        createTestStory(
          id: '101',
          title: 'Initial story',
        ),
      ];

      await provider.loadInitialStories();
      await provider.loadInitialStories();
      await provider.loadInitialStories();

      expect(service.feedRequestCount, 1);
    });

    test('Displays the empty state when no stories exist', () async {
      service.feedData = [];

      await provider.fetchTopStories();

      expect(provider.feedStatus, NewsStatus.empty);
      expect(provider.stories, isEmpty);
      expect(provider.hasStories, isFalse);
    });

    test('Displays offline state when internet is unavailable', () async {
      service.feedException = const NoInternetException();

      await provider.fetchTopStories();

      expect(provider.feedStatus, NewsStatus.offline);
      expect(provider.feedError, isNotNull);
      expect(provider.hasStories, isFalse);
      expect(provider.showOfflineBanner, isFalse);
    });

    test('Displays timeout state when requests time out', () async {
      service.feedException = const TimeoutException();

      await provider.fetchTopStories();

      expect(provider.feedStatus, NewsStatus.timeout);
      expect(provider.feedError, isNotNull);
      expect(provider.stories, isEmpty);
    });

    test('Displays error state when the server fails', () async {
      service.feedException = const ServerException();

      await provider.fetchTopStories();

      expect(provider.feedStatus, NewsStatus.error);
      expect(provider.feedError, isNotNull);
      expect(provider.stories, isEmpty);
    });

    test('Retry successfully recovers from an offline error', () async {
      service.feedException = const NoInternetException();

      await provider.fetchTopStories();

      expect(provider.feedStatus, NewsStatus.offline);

      service.feedException = null;

      service.feedData = [
        createTestStory(
          id: '101',
          title: 'Connection restored',
        ),
      ];

      await provider.retry();

      expect(provider.feedStatus, NewsStatus.success);
      expect(provider.stories.length, 1);
      expect(provider.feedError, isNull);
      expect(service.feedRequestCount, 2);
    });

    test('Keeps previous stories visible during refresh', () async {
      service.feedData = [
        createTestStory(
          id: '101',
          title: 'Original story',
        ),
      ];

      await provider.fetchTopStories();

      final pending = async.Completer<List<NewsItem>>();

      service.pendingFeed = pending;

      final refreshRequest = provider.refresh();

      expect(provider.isRefreshing, isTrue);
      expect(provider.stories.length, 1);
      expect(provider.stories.first.title, 'Original story');
      expect(provider.isInitialLoading, isFalse);

      pending.complete([
        createTestStory(
          id: '102',
          title: 'Updated story',
        ),
      ]);

      await refreshRequest;

      expect(provider.isRefreshing, isFalse);
      expect(provider.stories.first.title, 'Updated story');
      expect(provider.feedStatus, NewsStatus.success);
    });

    test('Preserves cached stories after an offline refresh', () async {
      service.feedData = [
        createTestStory(
          id: '101',
          title: 'Cached story',
        ),
      ];

      await provider.fetchTopStories();

      service.feedException = const NoInternetException();

      await provider.refresh();

      expect(provider.feedStatus, NewsStatus.offline);
      expect(provider.stories.length, 1);
      expect(provider.stories.first.title, 'Cached story');
      expect(provider.showOfflineBanner, isTrue);
      expect(provider.showErrorBanner, isTrue);
      expect(provider.isRefreshing, isFalse);
    });

    test('Preserves cached stories after a server error', () async {
      service.feedData = [
        createTestStory(
          id: '101',
          title: 'Saved in memory',
        ),
      ];

      await provider.fetchTopStories();

      service.feedException = const ServerException();

      await provider.refresh();

      expect(provider.feedStatus, NewsStatus.error);
      expect(provider.stories.length, 1);
      expect(provider.showErrorBanner, isTrue);
      expect(provider.showOfflineBanner, isFalse);
    });

    test('Prevents duplicate simultaneous feed requests', () async {
      final pending = async.Completer<List<NewsItem>>();

      service.pendingFeed = pending;

      final firstRequest = provider.fetchTopStories();

      await provider.fetchTopStories();

      expect(service.feedRequestCount, 1);

      pending.complete([
        createTestStory(
          id: '101',
          title: 'Single request',
        ),
      ]);

      await firstRequest;

      expect(provider.feedStatus, NewsStatus.success);
      expect(provider.stories.length, 1);
    });
  });

  group('NewsProvider search tests', () {
    testWidgets(
      'Does not search for fewer than two characters',
      (WidgetTester tester) async {
        provider.updateSearchQuery('F');

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(provider.isSearching, isFalse);
        expect(service.searchRequestCount, 0);
        expect(provider.searchStatus, NewsStatus.initial);
      },
    );

    testWidgets(
      'Waits 400 milliseconds before searching',
      (WidgetTester tester) async {
        service.searchData = [
          createTestStory(
            id: '201',
            title: 'Flutter search result',
          ),
        ];

        provider.updateSearchQuery('Flutter');

        expect(provider.isSearchLoading, isTrue);

        await tester.pump(
          const Duration(milliseconds: 399),
        );

        expect(service.searchRequestCount, 0);

        await tester.pump(
          const Duration(milliseconds: 1),
        );

        expect(service.searchRequestCount, 1);
        expect(service.lastSearchQuery, 'Flutter');
        expect(provider.searchResults.length, 1);
        expect(provider.searchStatus, NewsStatus.success);
      },
    );

    testWidgets(
      'Rapid typing produces only one search request',
      (WidgetTester tester) async {
        provider.updateSearchQuery('Fl');

        await tester.pump(
          const Duration(milliseconds: 100),
        );

        provider.updateSearchQuery('Flu');

        await tester.pump(
          const Duration(milliseconds: 100),
        );

        provider.updateSearchQuery('Flutt');

        await tester.pump(
          const Duration(milliseconds: 100),
        );

        provider.updateSearchQuery('Flutter');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        expect(service.searchRequestCount, 1);
        expect(service.lastSearchQuery, 'Flutter');
      },
    );

    testWidgets(
      'Shows an empty state when search returns no results',
      (WidgetTester tester) async {
        service.searchData = [];

        provider.updateSearchQuery('Unknown story');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        expect(provider.isSearching, isTrue);
        expect(provider.searchStatus, NewsStatus.empty);
        expect(provider.visibleStories, isEmpty);
      },
    );

    testWidgets(
      'Handles offline errors during search',
      (WidgetTester tester) async {
        service.searchException = const NoInternetException();

        provider.updateSearchQuery('Flutter');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        expect(provider.searchStatus, NewsStatus.offline);
        expect(provider.visibleStatus, NewsStatus.offline);
        expect(provider.searchError, isNotNull);
        expect(provider.searchResults, isEmpty);
      },
    );

    testWidgets(
      'Clearing search restores the original feed',
      (WidgetTester tester) async {
        service.feedData = [
          createTestStory(
            id: '101',
            title: 'Original feed story',
          ),
        ];

        service.searchData = [
          createTestStory(
            id: '201',
            title: 'Search result',
          ),
        ];

        await provider.fetchTopStories();

        provider.updateSearchQuery('Flutter');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        expect(provider.visibleStories.first.id, '201');

        provider.clearSearch();

        expect(provider.isSearching, isFalse);
        expect(provider.searchResults, isEmpty);
        expect(provider.visibleStories.first.id, '101');
        expect(provider.visibleStatus, NewsStatus.success);
      },
    );

    testWidgets(
      'Ignores an outdated search response',
      (WidgetTester tester) async {
        final flutterRequest = async.Completer<List<NewsItem>>();

        final firebaseRequest = async.Completer<List<NewsItem>>();

        service.pendingSearches['Flutter'] = flutterRequest;

        service.pendingSearches['Firebase'] = firebaseRequest;

        provider.updateSearchQuery('Flutter');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        provider.updateSearchQuery('Firebase');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        expect(service.searchRequestCount, 2);

        firebaseRequest.complete([
          createTestStory(
            id: '202',
            title: 'Latest Firebase result',
          ),
        ]);

        await tester.pump();

        expect(provider.searchQuery, 'Firebase');
        expect(
          provider.searchResults.first.title,
          'Latest Firebase result',
        );

        flutterRequest.complete([
          createTestStory(
            id: '201',
            title: 'Outdated Flutter result',
          ),
        ]);

        await tester.pump();

        expect(provider.searchQuery, 'Firebase');
        expect(provider.searchResults.length, 1);

        expect(
          provider.searchResults.first.title,
          'Latest Firebase result',
        );
      },
    );

    testWidgets(
      'Clearing search cancels a pending debounce',
      (WidgetTester tester) async {
        provider.updateSearchQuery('Flutter');

        await tester.pump(
          const Duration(milliseconds: 200),
        );

        provider.clearSearch();

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(service.searchRequestCount, 0);
        expect(provider.isSearching, isFalse);
        expect(provider.searchStatus, NewsStatus.initial);
      },
    );

    testWidgets(
      'Retry successfully recovers a failed search',
      (WidgetTester tester) async {
        service.searchException = const ServerException();

        provider.updateSearchQuery('Flutter');

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        expect(provider.searchStatus, NewsStatus.error);

        service.searchException = null;

        service.searchData = [
          createTestStory(
            id: '301',
            title: 'Recovered search result',
          ),
        ];

        await provider.retry();

        expect(provider.searchStatus, NewsStatus.success);
        expect(provider.searchResults.length, 1);
        expect(provider.searchError, isNull);
        expect(service.searchRequestCount, 2);
      },
    );
  });
}

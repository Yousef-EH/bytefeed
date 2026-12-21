import 'dart:async' show Completer;

import 'package:bytefeed/core/utils.dart';
import 'package:bytefeed/models/news_item.dart';
import 'package:bytefeed/screens/details/details_screen.dart';
import 'package:bytefeed/services/news_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  final testStory = NewsItem(
    id: '12345',
    title: 'Flutter 4 release notes',
    author: 'alice',
    type: 'story',
    url: 'https://flutter.dev/releases',
    time: DateTime(2026, 12, 20, 11, 30),
    score: 120,
    commentsCount: 42,
  );

  final askStory = NewsItem(
    id: '99999',
    title: 'Ask HN: Best Flutter architecture?',
    author: 'bob',
    type: 'story',
    url: null,
    time: DateTime(2026, 12, 20, 11, 30),
    score: 10,
    commentsCount: 5,
  );

  setUpAll(() async {
    await initializeDateFormatting();
  });

  // Build a test application without Firebase or live API requests.
  Widget buildTestApp({
    required NewsItem story,
    required NewsService service,
    String heroTag = 'test-hero',
  }) {
    return MaterialApp(
      home: DetailsScreen(
        story: story,
        heroTag: heroTag,
        newsService: service,
      ),
    );
  }

  // Build a test application with a previous navigation route.
  Widget buildNavigationApp({
    required NewsItem story,
    required NewsService service,
  }) {
    return MaterialApp(
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => DetailsScreen(
                        story: story,
                        heroTag: 'test-hero',
                        newsService: service,
                      ),
                    ),
                  );
                },
                child: const Text('Open details'),
              ),
            ),
          );
        },
      ),
    );
  }

  group('DetailsScreen tests', () {
    // Test 1: Immediate story display.
    testWidgets(
      'Displays story details immediately while refreshing',
      (tester) async {
        final completer = Completer<NewsItem?>();

        final service = _FakeNewsService(
          onFetchStory: (_) => completer.future,
        );

        addTearDown(service.dispose);

        // Ensure the complete story information fits in the test viewport.
        tester.view.physicalSize = const Size(800, 1800);
        tester.view.devicePixelRatio = 1.0;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pump();

        expect(
          find.text('Story details'),
          findsOneWidget,
        );

        expect(
          find.text('Flutter 4 release notes'),
          findsOneWidget,
        );

        expect(
          find.text('By alice'),
          findsOneWidget,
        );

        // The domain appears in both the header and source information.
        expect(
          find.text(testStory.domain),
          findsNWidgets(2),
        );

        expect(
          find.text('120'),
          findsOneWidget,
        );

        expect(
          find.text('42'),
          findsOneWidget,
        );

        expect(
          find.text('12345'),
          findsOneWidget,
        );

        expect(
          find.text(AppUtils.formatDate(testStory.time)),
          findsOneWidget,
        );

        expect(
          find.text('Open original article'),
          findsOneWidget,
        );

        expect(
          find.text('View discussion'),
          findsOneWidget,
        );

        expect(service.fetchStoryCalls, 1);
        expect(service.lastStoryId, '12345');

        expect(
          find.byIcon(Icons.refresh_rounded),
          findsNothing,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        completer.complete(testStory);

        await tester.pumpAndSettle();

        expect(
          find.byIcon(Icons.refresh_rounded),
          findsOneWidget,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );
      },
    );

    // Test 2: Updated story statistics.
    testWidgets(
      'Updates the story when refresh returns newer data',
      (tester) async {
        final updatedStory = NewsItem(
          id: testStory.id,
          title: testStory.title,
          author: testStory.author,
          type: testStory.type,
          url: testStory.url,
          time: testStory.time,
          score: 555,
          commentsCount: 99,
        );

        final service = _FakeNewsService(
          onFetchStory: (_) async => updatedStory,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('555'), findsOneWidget);
        expect(find.text('99'), findsOneWidget);

        expect(find.text('120'), findsNothing);
        expect(find.text('42'), findsNothing);

        expect(service.fetchStoryCalls, 1);
      },
    );

    // Test 3: Offline handling.
    testWidgets(
      'Shows an offline banner but keeps the story when refresh fails',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async {
            throw NoInternetException();
          },
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Flutter 4 release notes'),
          findsOneWidget,
        );

        expect(
          find.text('By alice'),
          findsOneWidget,
        );

        expect(
          find.text(
            'You are offline. Showing the last available story information.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Retry'),
          findsOneWidget,
        );

        expect(service.fetchStoryCalls, 1);
      },
    );

    // Test 4: Timeout handling.
    testWidgets(
      'Shows a timeout banner when refreshing takes too long',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async {
            throw TimeoutException();
          },
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Flutter 4 release notes'),
          findsOneWidget,
        );

        expect(
          find.text(
            'The request timed out. Showing the last available information.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Retry'),
          findsOneWidget,
        );
      },
    );

    // Test 5: Server error handling.
    testWidgets(
      'Shows an error banner when the server request fails',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async {
            throw ServerException();
          },
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Flutter 4 release notes'),
          findsOneWidget,
        );

        expect(
          find.text(
            'We could not update this story. Please try again.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Retry'),
          findsOneWidget,
        );
      },
    );

    // Test 6: Unexpected exceptions.
    testWidgets(
      'Shows a generic banner for unexpected refresh errors',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async {
            throw Exception('Unexpected failure');
          },
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Flutter 4 release notes'),
          findsOneWidget,
        );

        expect(
          find.text(
            'Something went wrong while updating this story.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Retry'),
          findsOneWidget,
        );
      },
    );

    // Test 7: Successful retry after an offline error.
    testWidgets(
      'Retry loads the latest story after a failure',
      (tester) async {
        var shouldFail = true;

        final updatedStory = NewsItem(
          id: testStory.id,
          title: testStory.title,
          author: testStory.author,
          type: testStory.type,
          url: testStory.url,
          time: testStory.time,
          score: 999,
          commentsCount: 88,
        );

        final service = _FakeNewsService(
          onFetchStory: (_) async {
            if (shouldFail) {
              throw NoInternetException();
            }

            return updatedStory;
          },
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            'You are offline. Showing the last available story information.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('120'),
          findsOneWidget,
        );

        expect(service.fetchStoryCalls, 1);

        shouldFail = false;

        await tester.tap(find.text('Retry'));

        await tester.pumpAndSettle();

        expect(
          find.text(
            'You are offline. Showing the last available story information.',
          ),
          findsNothing,
        );

        expect(find.text('999'), findsOneWidget);
        expect(find.text('88'), findsOneWidget);

        expect(find.text('Retry'), findsNothing);

        expect(service.fetchStoryCalls, 2);
      },
    );

    // Test 8: Deleted or unavailable story.
    testWidgets(
      'Shows unavailable state when the story is deleted',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => null,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey('story-unavailable'),
          ),
          findsOneWidget,
        );

        expect(
          find.byKey(
            const ValueKey('story-content'),
          ),
          findsNothing,
        );

        expect(
          find.byIcon(Icons.refresh_rounded),
          findsNothing,
        );

        expect(service.fetchStoryCalls, 1);
      },
    );

    // Test 9: Standard back navigation.
    testWidgets(
      'Back button returns to the previous screen',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => testStory,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildNavigationApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.tap(find.text('Open details'));

        await tester.pumpAndSettle();

        expect(
          find.text('Story details'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Back'));

        await tester.pumpAndSettle();

        expect(
          find.text('Open details'),
          findsOneWidget,
        );

        expect(
          find.text('Story details'),
          findsNothing,
        );
      },
    );

    // Test 10: Back navigation from unavailable stories.
    testWidgets(
      'Unavailable state back button returns to the previous screen',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => null,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildNavigationApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.tap(find.text('Open details'));

        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey('story-unavailable'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Back'));

        await tester.pumpAndSettle();

        expect(
          find.text('Open details'),
          findsOneWidget,
        );

        expect(
          find.byKey(
            const ValueKey('story-unavailable'),
          ),
          findsNothing,
        );
      },
    );

    // Test 11: Hacker News discussion fallback.
    testWidgets(
      'Shows discussion fallback for a story without an external URL',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => askStory,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: askStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Open Hacker News discussion'),
          findsOneWidget,
        );

        expect(
          find.text('View discussion'),
          findsNothing,
        );

        expect(
          find.text('Open original article'),
          findsNothing,
        );

        expect(
          find.text(
            'This story was published directly on Hacker News '
            'and has no external article link.',
          ),
          findsOneWidget,
        );
      },
    );

    // Test 12: External article actions.
    testWidgets(
      'Shows original and discussion actions for an external story',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => testStory,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Open original article'),
          findsOneWidget,
        );

        expect(
          find.text('View discussion'),
          findsOneWidget,
        );

        expect(
          find.text('Open Hacker News discussion'),
          findsNothing,
        );

        expect(
          find.text(
            'This story was published directly on Hacker News '
            'and has no external article link.',
          ),
          findsNothing,
        );
      },
    );

    // Test 13: Hero animation configuration.
    testWidgets(
      'Uses the provided hero tag for the story title',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => testStory,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
            heroTag: 'home-12345-0',
          ),
        );

        await tester.pumpAndSettle();

        final heroFinder = find.byWidgetPredicate(
          (widget) => widget is Hero && widget.tag == 'home-12345-0',
        );

        expect(heroFinder, findsOneWidget);

        expect(
          find.descendant(
            of: heroFinder,
            matching: find.text(testStory.title),
          ),
          findsOneWidget,
        );
      },
    );

    // Test 14: Prevent simultaneous refresh requests.
    testWidgets(
      'Prevents duplicate refresh requests while loading',
      (tester) async {
        final completer = Completer<NewsItem?>();

        final service = _FakeNewsService(
          onFetchStory: (_) => completer.future,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pump();

        // The initial background request is still running.
        expect(service.fetchStoryCalls, 1);

        expect(
          find.byIcon(Icons.refresh_rounded),
          findsNothing,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        final refreshIndicator = tester.widget<RefreshIndicator>(
          find.byType(RefreshIndicator),
        );

        // Trigger refresh requests while the first request is pending.
        final secondRequest = refreshIndicator.onRefresh();
        final thirdRequest = refreshIndicator.onRefresh();

        await tester.pump();

        // No overlapping requests should reach the service.
        expect(service.fetchStoryCalls, 1);
        expect(completer.isCompleted, isFalse);

        // Complete the original request.
        completer.complete(testStory);

        await tester.pumpAndSettle();

        await secondRequest;
        await thirdRequest;

        expect(service.fetchStoryCalls, 1);

        expect(
          find.byIcon(Icons.refresh_rounded),
          findsOneWidget,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );

        expect(
          find.text(testStory.title),
          findsOneWidget,
        );
      },
    );

    // Test 15: Manual refresh using the app bar.
    testWidgets(
      'Refresh button reloads the story',
      (tester) async {
        final service = _FakeNewsService(
          onFetchStory: (_) async => testStory,
        );

        addTearDown(service.dispose);

        await tester.pumpWidget(
          buildTestApp(
            story: testStory,
            service: service,
          ),
        );

        await tester.pumpAndSettle();

        expect(service.fetchStoryCalls, 1);

        await tester.tap(
          find.byTooltip('Refresh story'),
        );

        await tester.pumpAndSettle();

        expect(service.fetchStoryCalls, 2);
        expect(service.lastStoryId, '12345');

        expect(
          find.text(testStory.title),
          findsOneWidget,
        );
      },
    );
  });
}

// A controlled news service that never uses the live API.
class _FakeNewsService extends NewsService {
  _FakeNewsService({
    required this.onFetchStory,
  }) : super(
          client: MockClient(
            (request) async {
              return http.Response(
                'Unexpected HTTP request during widget test.',
                500,
              );
            },
          ),
        );

  final Future<NewsItem?> Function(String id) onFetchStory;

  int fetchStoryCalls = 0;

  String? lastStoryId;

  @override
  Future<NewsItem?> fetchStory(String id) async {
    fetchStoryCalls++;

    lastStoryId = id;

    return onFetchStory(id);
  }
}

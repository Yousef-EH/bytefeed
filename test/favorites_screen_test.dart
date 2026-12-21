import 'dart:async';

import 'package:bytefeed/models/news_item.dart';
import 'package:bytefeed/providers/favorites_provider.dart';
import 'package:bytefeed/screens/favorites/favorites_screen.dart';
import 'package:bytefeed/services/favorites_service.dart';
import 'package:bytefeed/widgets/news_card.dart';
import 'package:bytefeed/widgets/news_list_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

void main() {
  late _FakeFavoritesService service;
  late FavoritesProvider provider;

  final firstStory = NewsItem(
    id: '2001',
    title: 'Building a Flutter news application',
    author: 'alice',
    type: 'story',
    url: 'https://flutter.dev/news',
    time: DateTime(2026, 12, 20, 10),
    score: 150,
    commentsCount: 32,
  );

  final secondStory = NewsItem(
    id: '2002',
    title: 'Understanding Dart collections',
    author: 'bob',
    type: 'story',
    url: 'https://dart.dev/collections',
    time: DateTime(2026, 12, 20, 11),
    score: 245,
    commentsCount: 52,
  );

  final thirdStory = NewsItem(
    id: '2003',
    title: 'Exploring modern database design',
    author: 'charlie',
    type: 'story',
    url: 'https://firebase.google.com',
    time: DateTime(2026, 12, 20, 12),
    score: 320,
    commentsCount: 75,
  );

  setUpAll(() async {
    await initializeDateFormatting();
  });

  setUp(() {
    service = _FakeFavoritesService();

    provider = FavoritesProvider(
      favoritesService: service,
    );

    provider.updateUser('test-user');
  });

  tearDown(() async {
    provider.dispose();

    await service.close();
  });

  // Build the Favorites screen without Firebase initialization.
  Widget buildTestApp({
    VoidCallback? onBrowse,
  }) {
    return ChangeNotifierProvider<FavoritesProvider>.value(
      value: provider,
      child: MaterialApp(
        home: FavoritesScreen(
          onBrowse: onBrowse ?? () {},
        ),
      ),
    );
  }

  // Configure a predictable phone or tablet test viewport.
  void configureScreen(
    WidgetTester tester, {
    double width = 400,
    double height = 900,
  }) {
    tester.view.physicalSize = Size(
      width,
      height,
    );

    tester.view.devicePixelRatio = 1.0;

    addTearDown(
      tester.view.resetPhysicalSize,
    );

    addTearDown(
      tester.view.resetDevicePixelRatio,
    );
  }

  // Display an initial collection of saved articles.
  Future<void> showFavorites(
    WidgetTester tester,
    List<NewsItem> stories, {
    VoidCallback? onBrowse,
    double width = 400,
    double height = 900,
  }) async {
    configureScreen(
      tester,
      width: width,
      height: height,
    );

    service.emit(stories);

    await tester.pumpWidget(
      buildTestApp(
        onBrowse: onBrowse,
      ),
    );

    await tester.pumpAndSettle();
  }

  group('FavoritesScreen interface tests', () {
    // Test 1.
    testWidgets(
      'Displays the Favorites app bar',
      (tester) async {
        await showFavorites(
          tester,
          [firstStory],
        );

        expect(
          find.text('Favorites'),
          findsOneWidget,
        );

        expect(
          find.byType(AppBar),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.bookmark_rounded),
          findsOneWidget,
        );

        expect(
          tester.takeException(),
          isNull,
        );
      },
    );

    // Test 2.
    testWidgets(
      'Displays a loading skeleton before the first snapshot',
      (tester) async {
        configureScreen(tester);

        // Do not emit a snapshot yet.
        await tester.pumpWidget(
          buildTestApp(),
        );

        await tester.pump();

        expect(
          find.byKey(
            const ValueKey('favorites-loading'),
          ),
          findsOneWidget,
        );

        expect(
          find.byType(NewsListSkeleton),
          findsOneWidget,
        );

        expect(
          find.byType(NewsCard),
          findsNothing,
        );

        expect(
          provider.isLoading,
          isTrue,
        );

        // Complete loading before settling the animation.
        service.emit([]);

        await tester.pumpAndSettle();

        expect(
          find.byType(NewsListSkeleton),
          findsNothing,
        );

        expect(
          provider.isLoading,
          isFalse,
        );
      },
    );

    // Test 3.
    testWidgets(
      'Displays the empty favorites state',
      (tester) async {
        await showFavorites(
          tester,
          [],
        );

        expect(
          find.byKey(
            const ValueKey('favorites-empty'),
          ),
          findsOneWidget,
        );

        expect(
          find.byType(NewsCard),
          findsNothing,
        );

        expect(
          find.text('Saved stories'),
          findsNothing,
        );

        expect(
          provider.favoritesCount,
          0,
        );

        expect(
          provider.isEmpty,
          isTrue,
        );
      },
    );

    // Test 4.
    testWidgets(
      'Browse stories button invokes its navigation callback',
      (tester) async {
        var browseCalls = 0;

        await showFavorites(
          tester,
          [],
          onBrowse: () {
            browseCalls++;
          },
        );

        final emptyState = find.byKey(
          const ValueKey('favorites-empty'),
        );

        final browseButton = find.descendant(
          of: emptyState,
          matching: find.byWidgetPredicate(
            (widget) => widget is ButtonStyleButton,
          ),
        );

        expect(
          browseButton,
          findsWidgets,
        );

        await tester.ensureVisible(
          browseButton.first,
        );

        await tester.tap(
          browseButton.first,
        );

        await tester.pumpAndSettle();

        expect(
          browseCalls,
          1,
        );
      },
    );

    // Test 5.
    testWidgets(
      'Displays the saved articles using NewsCard',
      (tester) async {
        await showFavorites(
          tester,
          [
            firstStory,
            secondStory,
          ],
        );

        expect(
          find.text('Saved stories'),
          findsOneWidget,
        );

        expect(
          find.byType(NewsCard),
          findsNWidgets(2),
        );

        expect(
          find.text(firstStory.title),
          findsOneWidget,
        );

        expect(
          find.text(secondStory.title),
          findsOneWidget,
        );

        expect(
          find.text(firstStory.domain),
          findsOneWidget,
        );

        expect(
          find.text(secondStory.domain),
          findsOneWidget,
        );

        expect(
          find.byType(Dismissible),
          findsNWidgets(2),
        );
      },
    );

    // Test 6.
    testWidgets(
      'Displays the correct favorites counter',
      (tester) async {
        await showFavorites(
          tester,
          [
            firstStory,
            secondStory,
            thirdStory,
          ],
        );

        expect(
          find.text('3 stories'),
          findsOneWidget,
        );

        expect(
          provider.favoritesCount,
          3,
        );

        service.emit([
          firstStory,
          secondStory,
        ]);

        await tester.pumpAndSettle();

        expect(
          find.text('2 stories'),
          findsOneWidget,
        );

        expect(
          find.text('3 stories'),
          findsNothing,
        );

        expect(
          provider.favoritesCount,
          2,
        );
      },
    );

    // Test 7.
    testWidgets(
      'Displays a singular counter for one saved story',
      (tester) async {
        await showFavorites(
          tester,
          [firstStory],
        );

        expect(
          find.text('1 story'),
          findsOneWidget,
        );

        expect(
          find.text('1 stories'),
          findsNothing,
        );

        expect(
          provider.favoritesCount,
          1,
        );
      },
    );

    // Test 8.
    testWidgets(
      'Updates the interface when new snapshots arrive',
      (tester) async {
        await showFavorites(
          tester,
          [firstStory],
        );

        expect(
          find.text(firstStory.title),
          findsOneWidget,
        );

        expect(
          find.text(secondStory.title),
          findsNothing,
        );

        service.emit([
          secondStory,
          firstStory,
        ]);

        await tester.pumpAndSettle();

        expect(
          find.text(secondStory.title),
          findsOneWidget,
        );

        expect(
          find.text('2 stories'),
          findsOneWidget,
        );

        // The newest saved story should appear first.
        final firstPosition = tester.getTopLeft(
          find.text(firstStory.title),
        );

        final secondPosition = tester.getTopLeft(
          find.text(secondStory.title),
        );

        expect(
          secondPosition.dy,
          lessThan(firstPosition.dy),
        );

        service.emit([
          secondStory,
        ]);

        await tester.pumpAndSettle();

        expect(
          find.text(firstStory.title),
          findsNothing,
        );

        expect(
          find.text(secondStory.title),
          findsOneWidget,
        );

        expect(
          find.text('1 story'),
          findsOneWidget,
        );
      },
    );

    // Test 9.
    testWidgets(
      'Displays swipe instructions for saved stories',
      (tester) async {
        await showFavorites(
          tester,
          [firstStory],
        );

        expect(
          find.text(
            'Swipe left to remove a saved story.',
          ),
          findsOneWidget,
        );

        expect(
          find.byIcon(
            Icons.swipe_left_rounded,
          ),
          findsOneWidget,
        );

        final dismissible = tester.widget<Dismissible>(
          find.byType(Dismissible),
        );

        expect(
          dismissible.direction,
          DismissDirection.endToStart,
        );
      },
    );
  });

  group('FavoritesScreen interaction tests', () {
    // Test 10.
    testWidgets(
      'Swiping left removes a saved article',
      (tester) async {
        await showFavorites(
          tester,
          [
            firstStory,
            secondStory,
          ],
        );

        expect(
          provider.favoritesCount,
          2,
        );

        final firstCard = find.byKey(
          const ValueKey('favorites-2001'),
        );

        expect(
          firstCard,
          findsOneWidget,
        );

        await tester.drag(
          firstCard,
          const Offset(-350, 0),
        );

        await tester.pumpAndSettle();

        expect(
          service.removeCalls,
          1,
        );

        expect(
          service.lastRemovedId,
          firstStory.id,
        );

        expect(
          provider.favoritesCount,
          1,
        );

        expect(
          provider.isFavorite(firstStory.id),
          isFalse,
        );

        expect(
          find.text(firstStory.title),
          findsNothing,
        );

        expect(
          find.text(secondStory.title),
          findsOneWidget,
        );

        expect(
          find.text('Removed from favorites'),
          findsOneWidget,
        );

        expect(
          find.text('Undo'),
          findsOneWidget,
        );

        expect(
          tester.takeException(),
          isNull,
        );
      },
    );

    // Test 11.
    testWidgets(
      'Undo restores a removed article',
      (tester) async {
        await showFavorites(
          tester,
          [
            firstStory,
            secondStory,
          ],
        );

        final firstCard = find.byKey(
          const ValueKey('favorites-2001'),
        );

        await tester.drag(
          firstCard,
          const Offset(-350, 0),
        );

        await tester.pumpAndSettle();

        expect(
          provider.favoritesCount,
          1,
        );

        expect(
          find.text('Undo'),
          findsOneWidget,
        );

        await tester.tap(
          find.text('Undo'),
        );

        await tester.pumpAndSettle();

        expect(
          service.removeCalls,
          1,
        );

        expect(
          service.addCalls,
          1,
        );

        expect(
          service.lastAddedId,
          firstStory.id,
        );

        expect(
          provider.favoritesCount,
          2,
        );

        expect(
          provider.isFavorite(firstStory.id),
          isTrue,
        );

        expect(
          find.text(firstStory.title),
          findsOneWidget,
        );

        expect(
          find.text('Story restored to favorites'),
          findsOneWidget,
        );

        expect(
          tester.takeException(),
          isNull,
        );
      },
    );
  });

  group('FavoritesScreen error handling tests', () {
    // Test 12.
    testWidgets(
      'Displays an error state when synchronization fails',
      (tester) async {
        configureScreen(tester);

        service.emitError(
          const FavoritesException(
            'Could not connect to Firestore.',
          ),
        );

        await tester.pumpWidget(
          buildTestApp(),
        );

        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey('favorites-error'),
          ),
          findsOneWidget,
        );

        expect(
          find.text('Could not load favorites'),
          findsOneWidget,
        );

        expect(
          find.text('Could not connect to Firestore.'),
          findsOneWidget,
        );

        expect(
          provider.hasError,
          isTrue,
        );

        expect(
          find.byType(NewsCard),
          findsNothing,
        );
      },
    );

    // Test 13.
    testWidgets(
      'Preserves saved articles when synchronization fails',
      (tester) async {
        await showFavorites(
          tester,
          [
            firstStory,
            secondStory,
          ],
        );

        service.emitError(
          const FavoritesException(
            'Favorites synchronization interrupted.',
          ),
        );

        await tester.pumpAndSettle();

        expect(
          provider.hasError,
          isTrue,
        );

        expect(
          provider.showErrorBanner,
          isTrue,
        );

        expect(
          find.text(
            'Favorites synchronization interrupted.',
          ),
          findsOneWidget,
        );

        expect(
          find.text(firstStory.title),
          findsOneWidget,
        );

        expect(
          find.text(secondStory.title),
          findsOneWidget,
        );

        expect(
          find.text('Retry'),
          findsOneWidget,
        );

        expect(
          provider.favoritesCount,
          2,
        );

        final dismissibles = tester.widgetList<Dismissible>(
          find.byType(Dismissible),
        );

        for (final dismissible in dismissibles) {
          expect(
            dismissible.direction,
            DismissDirection.none,
          );
        }
      },
    );

    // Test 14.
    testWidgets(
      'Retry restores synchronization after an error',
      (tester) async {
        await showFavorites(
          tester,
          [firstStory],
        );

        service.emitError(
          const FavoritesException(
            'Synchronization failed.',
          ),
        );

        await tester.pumpAndSettle();

        expect(
          provider.hasError,
          isTrue,
        );

        expect(
          service.watchCalls,
          1,
        );

        await tester.tap(
          find.byTooltip('Retry synchronization'),
        );

        await tester.pump();

        expect(
          service.watchCalls,
          2,
        );

        service.emit([
          secondStory,
          firstStory,
        ]);

        await tester.pumpAndSettle();

        expect(
          provider.hasError,
          isFalse,
        );

        expect(
          provider.favoritesCount,
          2,
        );

        expect(
          find.text('Synchronization failed.'),
          findsNothing,
        );

        expect(
          find.text(secondStory.title),
          findsOneWidget,
        );

        expect(
          find.text('2 stories'),
          findsOneWidget,
        );
      },
    );
  });

  group('FavoritesScreen responsive layout tests', () {
    // Test 15.
    testWidgets(
      'Displays two columns on a wide screen',
      (tester) async {
        await showFavorites(
          tester,
          [
            firstStory,
            secondStory,
            thirdStory,
          ],
          width: 1000,
          height: 900,
        );

        expect(
          find.byType(NewsCard),
          findsNWidgets(3),
        );

        final firstPosition = tester.getTopLeft(
          find.byKey(
            const ValueKey('favorites-2001'),
          ),
        );

        final secondPosition = tester.getTopLeft(
          find.byKey(
            const ValueKey('favorites-2002'),
          ),
        );

        final thirdPosition = tester.getTopLeft(
          find.byKey(
            const ValueKey('favorites-2003'),
          ),
        );

        // The first two cards share the same row.
        expect(
          firstPosition.dy,
          closeTo(secondPosition.dy, 1),
        );

        // The second card is to the right of the first.
        expect(
          secondPosition.dx,
          greaterThan(firstPosition.dx),
        );

        // The third card starts a new row.
        expect(
          thirdPosition.dy,
          greaterThan(firstPosition.dy),
        );

        expect(
          tester.takeException(),
          isNull,
        );
      },
    );
  });
}

// A simulated Firestore service for Favorites screen widget tests.
//
// No Firebase initialization, real database writes or internet
// connection are required.
class _FakeFavoritesService implements FavoritesService {
  final StreamController<List<NewsItem>> _controller =
      StreamController<List<NewsItem>>.broadcast(
    sync: true,
  );

  int watchCalls = 0;
  int addCalls = 0;
  int removeCalls = 0;

  String? lastAddedId;
  String? lastRemovedId;

  @override
  Stream<List<NewsItem>> watchFavorites(String uid) {
    watchCalls++;

    return _controller.stream;
  }

  // Simulate a real-time favorites snapshot.
  void emit(List<NewsItem> stories) {
    _controller.add(
      List<NewsItem>.unmodifiable(stories),
    );
  }

  // Simulate a synchronization failure.
  void emitError(Object error) {
    _controller.addError(error);
  }

  @override
  Future<bool> addFavorite({
    required String uid,
    required NewsItem story,
  }) async {
    addCalls++;

    lastAddedId = story.id;

    return true;
  }

  @override
  Future<bool> removeFavorite({
    required String uid,
    required String storyId,
  }) async {
    removeCalls++;

    lastRemovedId = storyId;

    return true;
  }

  @override
  Future<bool> isFavorite({
    required String uid,
    required String storyId,
  }) async {
    throw UnsupportedError(
      'Widget tests use simulated real-time snapshots.',
    );
  }

  Future<void> close() async {
    await _controller.close();
  }
}

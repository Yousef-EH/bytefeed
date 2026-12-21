import 'dart:async';

import 'package:bytefeed/models/news_item.dart';
import 'package:bytefeed/providers/favorites_provider.dart';
import 'package:bytefeed/services/favorites_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _FakeFavoritesService service;
  late FavoritesProvider provider;

  final firstStory = NewsItem(
    id: '1001',
    title: 'Building responsive Flutter applications',
    author: 'alice',
    type: 'story',
    url: 'https://flutter.dev',
    time: DateTime(2026, 12, 20, 10),
    score: 150,
    commentsCount: 32,
  );

  final secondStory = NewsItem(
    id: '1002',
    title: 'Understanding Dart asynchronous programming',
    author: 'bob',
    type: 'story',
    url: 'https://dart.dev',
    time: DateTime(2026, 12, 20, 11),
    score: 245,
    commentsCount: 52,
  );

  setUp(() {
    service = _FakeFavoritesService();

    provider = FavoritesProvider(
      favoritesService: service,
    );
  });

  tearDown(() async {
    provider.dispose();

    await service.close();
  });

  // Simulate an authenticated account receiving its first snapshot.
  void connectUser({
    String uid = 'user-a',
    List<NewsItem> stories = const [],
  }) {
    provider.updateUser(uid);

    service.emit(
      uid,
      stories,
    );
  }

  group('FavoritesProvider state tests', () {
    // Test 1.
    test('Starts with an empty initial state', () {
      expect(
        provider.status,
        FavoritesStatus.initial,
      );

      expect(provider.favorites, isEmpty);
      expect(provider.favoritesCount, 0);
      expect(provider.hasFavorites, isFalse);
      expect(provider.isSignedIn, isFalse);
      expect(provider.isReady, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isFalse);
      expect(provider.currentUid, isNull);
      expect(provider.errorMessage, isNull);
      expect(provider.operationError, isNull);
    });

    // Test 2.
    test('Enters loading state after authentication', () {
      provider.updateUser('user-a');

      expect(provider.currentUid, 'user-a');
      expect(provider.isSignedIn, isTrue);
      expect(provider.isLoading, isTrue);
      expect(provider.isReady, isFalse);

      expect(
        provider.status,
        FavoritesStatus.loading,
      );

      expect(service.watchCalls, 1);
    });

    // Test 3.
    test('Displays empty state for an empty collection', () {
      connectUser();

      expect(
        provider.status,
        FavoritesStatus.empty,
      );

      expect(provider.isReady, isTrue);
      expect(provider.isEmpty, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.favoritesCount, 0);
      expect(provider.hasFavorites, isFalse);
    });

    // Test 4.
    test('Synchronizes favorites from real-time snapshots', () {
      connectUser(
        stories: [firstStory],
      );

      expect(provider.favoritesCount, 1);
      expect(provider.isFavorite(firstStory.id), isTrue);

      service.emit(
        'user-a',
        [secondStory, firstStory],
      );

      expect(provider.favoritesCount, 2);
      expect(provider.favorites.first.id, secondStory.id);
      expect(provider.favorites.last.id, firstStory.id);

      expect(
        provider.status,
        FavoritesStatus.success,
      );

      service.emit(
        'user-a',
        [secondStory],
      );

      expect(provider.favoritesCount, 1);
      expect(provider.isFavorite(firstStory.id), isFalse);
      expect(provider.isFavorite(secondStory.id), isTrue);
    });
  });

  group('FavoritesProvider save and remove tests', () {
    // Test 5.
    test('Successfully saves an article', () async {
      connectUser();

      final result = await provider.addFavorite(
        firstStory,
      );

      expect(result, isTrue);
      expect(provider.favoritesCount, 1);
      expect(provider.hasFavorites, isTrue);
      expect(provider.isFavorite(firstStory.id), isTrue);

      expect(
        provider.status,
        FavoritesStatus.success,
      );

      expect(service.addCalls, 1);
      expect(service.lastUid, 'user-a');
      expect(service.lastStoryId, firstStory.id);

      expect(provider.operationError, isNull);
      expect(provider.hasPendingOperations, isFalse);
    });

    // Test 6.
    test('Successfully removes an article', () async {
      connectUser(
        stories: [firstStory],
      );

      final result = await provider.removeFavorite(
        firstStory,
      );

      expect(result, isTrue);
      expect(provider.favoritesCount, 0);
      expect(provider.isFavorite(firstStory.id), isFalse);
      expect(provider.hasFavorites, isFalse);

      expect(
        provider.status,
        FavoritesStatus.empty,
      );

      expect(service.removeCalls, 1);
      expect(service.lastUid, 'user-a');
      expect(service.lastStoryId, firstStory.id);
    });

    // Test 7.
    test('Does not save an already saved article twice', () async {
      connectUser(
        stories: [firstStory],
      );

      final result = await provider.addFavorite(
        firstStory,
      );

      expect(result, isTrue);
      expect(provider.favoritesCount, 1);

      // No unnecessary database write should occur.
      expect(service.addCalls, 0);
    });

    // Test 8.
    test(
      'Prevents simultaneous save operations for the same story',
      () async {
        connectUser();

        final completer = Completer<bool>();

        service.addHandler = (uid, story) {
          return completer.future;
        };

        final firstRequest = provider.addFavorite(
          firstStory,
        );

        expect(
          provider.isProcessing(firstStory.id),
          isTrue,
        );

        final secondResult = await provider.addFavorite(
          firstStory,
        );

        expect(secondResult, isFalse);
        expect(service.addCalls, 1);
        expect(provider.favoritesCount, 1);

        completer.complete(true);

        final firstResult = await firstRequest;

        expect(firstResult, isTrue);
        expect(provider.hasPendingOperations, isFalse);
        expect(service.addCalls, 1);
      },
    );

    // Test 9.
    test(
      'Displays an optimistic favorite before Firestore responds',
      () async {
        connectUser();

        final completer = Completer<bool>();

        service.addHandler = (uid, story) {
          return completer.future;
        };

        final request = provider.addFavorite(firstStory);

        // The article should appear before the request finishes.
        expect(provider.favoritesCount, 1);
        expect(provider.isFavorite(firstStory.id), isTrue);

        expect(
          provider.isProcessing(firstStory.id),
          isTrue,
        );

        expect(provider.hasPendingOperations, isTrue);

        // An older snapshot must not remove the pending favorite.
        service.emit('user-a', []);

        expect(provider.isFavorite(firstStory.id), isTrue);

        completer.complete(true);

        final result = await request;

        expect(result, isTrue);
        expect(provider.favoritesCount, 1);

        expect(
          provider.isProcessing(firstStory.id),
          isFalse,
        );

        expect(provider.hasPendingOperations, isFalse);
      },
    );

    // Test 10.
    test('Restores previous state after a failed save', () async {
      connectUser();

      final completer = Completer<bool>();

      service.addHandler = (uid, story) {
        return completer.future;
      };

      final request = provider.addFavorite(firstStory);

      expect(provider.favoritesCount, 1);
      expect(provider.isFavorite(firstStory.id), isTrue);

      completer.completeError(
        const FavoritesException(
          'Cannot reach Firebase. Check your internet connection.',
        ),
      );

      final result = await request;

      expect(result, isFalse);
      expect(provider.favoritesCount, 0);
      expect(provider.isFavorite(firstStory.id), isFalse);
      expect(provider.hasPendingOperations, isFalse);

      expect(
        provider.status,
        FavoritesStatus.empty,
      );

      expect(
        provider.operationError,
        'Cannot reach Firebase. Check your internet connection.',
      );

      provider.clearOperationError();

      expect(provider.operationError, isNull);
    });

    // Test 11.
    test(
      'Restores a removed article when Firestore rejects deletion',
      () async {
        connectUser(
          stories: [firstStory],
        );

        final completer = Completer<bool>();

        service.removeHandler = (uid, storyId) {
          return completer.future;
        };

        final request = provider.removeFavorite(
          firstStory,
        );

        // Optimistic removal.
        expect(provider.favoritesCount, 0);
        expect(provider.isFavorite(firstStory.id), isFalse);

        completer.completeError(
          const FavoritesException(
            'Could not remove this story.',
          ),
        );

        final result = await request;

        expect(result, isFalse);

        // Restore the original confirmed article.
        expect(provider.favoritesCount, 1);
        expect(provider.isFavorite(firstStory.id), isTrue);

        expect(
          provider.operationError,
          'Could not remove this story.',
        );

        expect(
          provider.status,
          FavoritesStatus.success,
        );

        expect(provider.hasPendingOperations, isFalse);
      },
    );

    // Test 12.
    test('Updates the favorites counter correctly', () async {
      connectUser();

      expect(provider.favoritesCount, 0);

      await provider.addFavorite(firstStory);

      expect(provider.favoritesCount, 1);

      await provider.addFavorite(secondStory);

      expect(provider.favoritesCount, 2);

      await provider.addFavorite(firstStory);

      expect(provider.favoritesCount, 2);

      await provider.removeFavorite(firstStory);

      expect(provider.favoritesCount, 1);

      await provider.removeFavorite(secondStory);

      expect(provider.favoritesCount, 0);

      await provider.removeFavorite(secondStory);

      expect(provider.favoritesCount, 0);
      expect(service.addCalls, 2);
      expect(service.removeCalls, 2);
    });
  });

  group('FavoritesProvider synchronization tests', () {
    // Test 13.
    test('Handles a Firestore stream error', () {
      provider.updateUser('user-a');

      service.emitError(
        'user-a',
        const FavoritesException(
          'Could not load your saved stories.',
        ),
      );

      expect(
        provider.status,
        FavoritesStatus.error,
      );

      expect(provider.hasError, isTrue);

      expect(
        provider.errorMessage,
        'Could not load your saved stories.',
      );

      expect(provider.hasFavorites, isFalse);
      expect(provider.isLoading, isFalse);
    });

    // Test 14.
    test('Retry restores synchronization after failure', () {
      provider.updateUser('user-a');

      service.emitError(
        'user-a',
        const FavoritesException(
          'Synchronization failed.',
        ),
      );

      expect(provider.hasError, isTrue);
      expect(service.watchCalls, 1);

      provider.retry();

      expect(provider.isLoading, isTrue);
      expect(service.watchCalls, 2);

      service.emit(
        'user-a',
        [firstStory],
      );

      expect(provider.hasError, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.favoritesCount, 1);
      expect(provider.isFavorite(firstStory.id), isTrue);

      expect(
        provider.status,
        FavoritesStatus.success,
      );
    });

    // Test 15.
    test(
      'Preserves previously loaded favorites after a stream error',
      () {
        connectUser(
          stories: [firstStory, secondStory],
        );

        service.emitError(
          'user-a',
          const FavoritesException(
            'Firebase connection interrupted.',
          ),
        );

        expect(provider.hasError, isTrue);
        expect(provider.showErrorBanner, isTrue);
        expect(provider.favoritesCount, 2);
        expect(provider.isFavorite(firstStory.id), isTrue);
        expect(provider.isFavorite(secondStory.id), isTrue);

        expect(
          provider.errorMessage,
          'Firebase connection interrupted.',
        );
      },
    );
  });

  group('FavoritesProvider account tests', () {
    // Test 16.
    test('Clears favorites after logout', () {
      connectUser(
        stories: [firstStory, secondStory],
      );

      expect(provider.favoritesCount, 2);

      provider.updateUser(null);

      expect(provider.currentUid, isNull);
      expect(provider.isSignedIn, isFalse);
      expect(provider.isReady, isFalse);
      expect(provider.favoritesCount, 0);
      expect(provider.favorites, isEmpty);

      expect(
        provider.status,
        FavoritesStatus.initial,
      );

      expect(provider.errorMessage, isNull);
      expect(provider.operationError, isNull);
    });

    // Test 17.
    test('Keeps favorites separate between accounts', () {
      connectUser(
        uid: 'user-a',
        stories: [firstStory],
      );

      expect(provider.isFavorite(firstStory.id), isTrue);

      provider.updateUser('user-b');

      expect(provider.currentUid, 'user-b');
      expect(provider.favoritesCount, 0);
      expect(provider.isFavorite(firstStory.id), isFalse);
      expect(provider.isLoading, isTrue);

      service.emit(
        'user-b',
        [secondStory],
      );

      expect(provider.favoritesCount, 1);
      expect(provider.isFavorite(secondStory.id), isTrue);
      expect(provider.isFavorite(firstStory.id), isFalse);

      // A later snapshot from the previous account must be ignored.
      service.emit(
        'user-a',
        [firstStory],
      );

      expect(provider.currentUid, 'user-b');
      expect(provider.favoritesCount, 1);
      expect(provider.isFavorite(secondStory.id), isTrue);
      expect(provider.isFavorite(firstStory.id), isFalse);
    });

    // Test 18.
    test(
      'Ignores delayed save responses from previous accounts',
      () async {
        connectUser(
          uid: 'user-a',
        );

        final completer = Completer<bool>();

        service.addHandler = (uid, story) {
          return completer.future;
        };

        final request = provider.addFavorite(firstStory);

        expect(provider.favoritesCount, 1);

        // Switch accounts before the save finishes.
        provider.updateUser('user-b');

        service.emit(
          'user-b',
          [secondStory],
        );

        completer.complete(true);

        final result = await request;

        expect(result, isFalse);
        expect(provider.currentUid, 'user-b');
        expect(provider.favoritesCount, 1);
        expect(provider.isFavorite(firstStory.id), isFalse);
        expect(provider.isFavorite(secondStory.id), isTrue);
        expect(provider.hasPendingOperations, isFalse);
      },
    );

    // Test 19.
    test('Rejects favorites operations while signed out', () async {
      final result = await provider.addFavorite(
        firstStory,
      );

      expect(result, isFalse);
      expect(provider.favoritesCount, 0);
      expect(service.addCalls, 0);

      expect(
        provider.operationError,
        'Please sign in to manage your saved stories.',
      );
    });

    // Test 20.
    test('Disposes safely while a request is pending', () async {
      final temporaryService = _FakeFavoritesService();

      final temporaryProvider = FavoritesProvider(
        favoritesService: temporaryService,
      );

      temporaryProvider.updateUser('temporary-user');

      temporaryService.emit(
        'temporary-user',
        [],
      );

      final completer = Completer<bool>();

      temporaryService.addHandler = (uid, story) {
        return completer.future;
      };

      final request = temporaryProvider.addFavorite(
        firstStory,
      );

      temporaryProvider.dispose();

      completer.complete(true);

      final result = await request;

      expect(result, isFalse);
      expect(temporaryProvider.favoritesCount, 0);

      await temporaryService.close();
    });
  });

  group('FavoritesProvider additional behavior tests', () {
    // Test 21.
    test('Toggles a favorite on and off', () async {
      connectUser();

      final saveResult = await provider.toggleFavorite(
        firstStory,
      );

      expect(saveResult, isTrue);
      expect(provider.isFavorite(firstStory.id), isTrue);
      expect(provider.favoritesCount, 1);

      final removeResult = await provider.toggleFavorite(
        firstStory,
      );

      expect(removeResult, isTrue);
      expect(provider.isFavorite(firstStory.id), isFalse);
      expect(provider.favoritesCount, 0);

      expect(service.addCalls, 1);
      expect(service.removeCalls, 1);
    });

    // Test 22.
    test(
      'Does not restart the subscription for the same account',
      () {
        connectUser(
          stories: [firstStory],
        );

        provider.updateUser('user-a');
        provider.updateUser('user-a');
        provider.updateUser('user-a');

        expect(service.watchCalls, 1);
        expect(provider.favoritesCount, 1);
        expect(provider.isFavorite(firstStory.id), isTrue);

        expect(
          provider.status,
          FavoritesStatus.success,
        );
      },
    );
  });
}

// A controlled favorites service for testing without Firebase.
//
// Implementing the service interface prevents the real
// FirebaseFirestore instance from being created during tests.
class _FakeFavoritesService implements FavoritesService {
  final Map<String, StreamController<List<NewsItem>>> _controllers = {};

  int watchCalls = 0;
  int addCalls = 0;
  int removeCalls = 0;

  String? lastUid;
  String? lastStoryId;

  Future<bool> Function(
    String uid,
    NewsItem story,
  )? addHandler;

  Future<bool> Function(
    String uid,
    String storyId,
  )? removeHandler;

  StreamController<List<NewsItem>> _controllerFor(
    String uid,
  ) {
    return _controllers.putIfAbsent(
      uid,
      () => StreamController<List<NewsItem>>.broadcast(
        sync: true,
      ),
    );
  }

  @override
  Stream<List<NewsItem>> watchFavorites(String uid) {
    watchCalls++;

    return _controllerFor(uid).stream;
  }

  // Simulate a new real-time Firestore snapshot.
  void emit(
    String uid,
    List<NewsItem> stories,
  ) {
    _controllerFor(uid).add(
      List<NewsItem>.unmodifiable(stories),
    );
  }

  // Simulate a Firestore synchronization error.
  void emitError(
    String uid,
    Object error,
  ) {
    _controllerFor(uid).addError(error);
  }

  @override
  Future<bool> addFavorite({
    required String uid,
    required NewsItem story,
  }) async {
    addCalls++;

    lastUid = uid;
    lastStoryId = story.id;

    final handler = addHandler;

    if (handler != null) {
      return handler(uid, story);
    }

    return true;
  }

  @override
  Future<bool> removeFavorite({
    required String uid,
    required String storyId,
  }) async {
    removeCalls++;

    lastUid = uid;
    lastStoryId = storyId;

    final handler = removeHandler;

    if (handler != null) {
      return handler(uid, storyId);
    }

    return true;
  }

  @override
  Future<bool> isFavorite({
    required String uid,
    required String storyId,
  }) async {
    throw UnsupportedError(
      'These provider tests use real-time snapshots '
      'instead of individual Firestore reads.',
    );
  }

  // Close all simulated Firestore subscriptions.
  Future<void> close() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }

    _controllers.clear();
  }
}

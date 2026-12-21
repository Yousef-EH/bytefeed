import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/news_item.dart';
import '../services/favorites_service.dart';

/// Represents the current state of the user's saved stories.
enum FavoritesStatus {
  initial,
  loading,
  success,
  empty,
  error,
}

/// Manages real-time favorites, account changes and optimistic updates.
class FavoritesProvider extends ChangeNotifier {
  final FavoritesService _favoritesService;

  FavoritesProvider({
    FavoritesService? favoritesService,
  }) : _favoritesService = favoritesService ?? FavoritesService();

  StreamSubscription<List<NewsItem>>? _subscription;

  String? _uid;

  FavoritesStatus _status = FavoritesStatus.initial;

  // The most recently received favorites from Firestore.
  List<NewsItem> _confirmedFavorites = const [];

  // The list currently displayed by the interface.
  List<NewsItem> _favorites = const [];

  // Local changes that are waiting for Firestore confirmation.
  final Map<String, _PendingFavorite> _pendingOperations = {};

  String? _errorMessage;
  String? _operationError;

  bool _disposed = false;
  bool _hasReceivedSnapshot = false;

  // Account changes invalidate old asynchronous operations.
  int _sessionId = 0;

  // Subscription changes invalidate old Firestore callbacks.
  int _subscriptionId = 0;

  // Public read-only state.
  FavoritesStatus get status => _status;

  List<NewsItem> get favorites => _favorites;

  String? get currentUid => _uid;

  String? get errorMessage => _errorMessage;

  String? get operationError => _operationError;

  int get favoritesCount => _favorites.length;

  bool get hasFavorites => _favorites.isNotEmpty;

  bool get isLoading => _status == FavoritesStatus.loading;

  bool get isEmpty => _status == FavoritesStatus.empty && _favorites.isEmpty;

  bool get hasError => _status == FavoritesStatus.error;

  bool get isSignedIn => _uid != null;

  bool get isReady => _uid != null && _hasReceivedSnapshot;

  bool get hasPendingOperations => _pendingOperations.isNotEmpty;

  bool get showErrorBanner => hasError && hasFavorites;

  // Check whether a particular story is currently saved.
  bool isFavorite(String storyId) {
    return _favorites.any(
      (story) => story.id == storyId,
    );
  }

  // Check whether a particular story is being saved or removed.
  bool isProcessing(String storyId) {
    return _pendingOperations.containsKey(storyId);
  }

  /// Connect the provider to the authenticated Firebase account.
  ///
  /// Called automatically by ChangeNotifierProxyProvider.
  void updateUser(String? uid) {
    if (_disposed) return;

    final normalizedUid = uid == null || uid.trim().isEmpty ? null : uid;

    // Authentication may notify listeners more than once.
    // Do not restart Firestore when the account has not changed.
    if (_uid == normalizedUid) {
      return;
    }

    _sessionId++;

    _cancelSubscription();

    _uid = normalizedUid;

    // Never retain another account's saved stories.
    _confirmedFavorites = const [];
    _favorites = const [];

    _pendingOperations.clear();

    _errorMessage = null;
    _operationError = null;

    _hasReceivedSnapshot = false;

    if (_uid == null) {
      _status = FavoritesStatus.initial;

      _notify();

      return;
    }

    _status = FavoritesStatus.loading;

    _notify();

    _startListening();
  }

  /// Start listening to real-time Firestore updates.
  void _startListening() {
    final uid = _uid;

    if (_disposed || uid == null) {
      return;
    }

    _cancelSubscription();

    final currentSubscriptionId = _subscriptionId;
    final currentSessionId = _sessionId;

    try {
      _subscription = _favoritesService.watchFavorites(uid).listen(
        (stories) {
          if (!_isCurrentSubscription(
            currentSessionId,
            currentSubscriptionId,
          )) {
            return;
          }

          _hasReceivedSnapshot = true;

          _confirmedFavorites = List<NewsItem>.unmodifiable(stories);

          _errorMessage = null;

          _rebuildVisibleFavorites();

          _updateContentStatus();

          _notify();
        },
        onError: (Object error) {
          if (!_isCurrentSubscription(
            currentSessionId,
            currentSubscriptionId,
          )) {
            return;
          }

          _handleStreamError(error);
        },
        onDone: () {
          if (!_isCurrentSubscription(
            currentSessionId,
            currentSubscriptionId,
          )) {
            return;
          }

          // Preserve a more specific error received by onError.
          if (_status == FavoritesStatus.error) {
            return;
          }

          _status = FavoritesStatus.error;

          _errorMessage = 'Favorites synchronization stopped. Please retry.';

          _notify();
        },
        cancelOnError: false,
      );
    } catch (error) {
      if (!_isCurrentSubscription(
        currentSessionId,
        currentSubscriptionId,
      )) {
        return;
      }

      _handleStreamError(error);
    }
  }

  /// Check whether a Firestore callback belongs to the active account.
  bool _isCurrentSubscription(
    int sessionId,
    int subscriptionId,
  ) {
    return !_disposed &&
        sessionId == _sessionId &&
        subscriptionId == _subscriptionId &&
        _uid != null;
  }

  /// Convert stream failures into a readable interface state.
  void _handleStreamError(Object error) {
    if (_disposed) return;

    _status = FavoritesStatus.error;

    if (error is FavoritesException) {
      _errorMessage = error.message;
    } else {
      _errorMessage = 'Could not load your saved stories. Please try again.';
    }

    debugPrint(
      'ByteFeed favorites stream error: $error',
    );

    // Existing stories remain visible during synchronization errors.
    _notify();
  }

  /// Retry a failed Firestore subscription.
  void retry() {
    if (_disposed || _uid == null) {
      return;
    }

    _errorMessage = null;

    if (_favorites.isEmpty) {
      _status = FavoritesStatus.loading;
    } else {
      _status = FavoritesStatus.success;
    }

    _notify();

    _startListening();
  }

  /// Add or remove a story depending on its current saved state.
  Future<bool> toggleFavorite(NewsItem story) {
    if (isFavorite(story.id)) {
      return removeFavorite(story);
    }

    return addFavorite(story);
  }

  /// Save an article using an optimistic interface update.
  Future<bool> addFavorite(NewsItem story) {
    return _changeFavorite(
      story: story,
      shouldSave: true,
    );
  }

  /// Remove an article using an optimistic interface update.
  Future<bool> removeFavorite(NewsItem story) {
    return _changeFavorite(
      story: story,
      shouldSave: false,
    );
  }

  /// Perform a favorites operation and restore the previous visible
  /// state if Firestore rejects the operation.
  Future<bool> _changeFavorite({
    required NewsItem story,
    required bool shouldSave,
  }) async {
    if (_disposed) {
      return false;
    }

    final uid = _uid;

    if (uid == null) {
      _operationError = 'Please sign in to manage your saved stories.';

      _notify();

      return false;
    }

    if (!_hasReceivedSnapshot) {
      _operationError = 'Your saved stories are not ready. Please try again.';

      _notify();

      return false;
    }

    if (!story.isValid) {
      _operationError =
          'This story cannot be saved because its information is incomplete.';

      _notify();

      return false;
    }

    // Prevent multiple writes for the same article.
    if (isProcessing(story.id)) {
      return false;
    }

    final alreadySaved = isFavorite(story.id);

    // The desired state has already been reached.
    if (alreadySaved == shouldSave) {
      return true;
    }

    final currentSessionId = _sessionId;

    _operationError = null;

    // Apply the requested change immediately.
    _pendingOperations[story.id] = _PendingFavorite(
      story: story,
      shouldSave: shouldSave,
    );

    _rebuildVisibleFavorites();

    if (!hasError) {
      _updateContentStatus();
    }

    _notify();

    try {
      if (shouldSave) {
        await _favoritesService.addFavorite(
          uid: uid,
          story: story,
        );
      } else {
        await _favoritesService.removeFavorite(
          uid: uid,
          storyId: story.id,
        );
      }

      // Ignore a completed request from an old account.
      if (!_isCurrentSession(currentSessionId)) {
        return false;
      }

      // Keep the confirmed change visible while waiting for
      // Firestore's next real-time snapshot.
      _applyConfirmedChange(
        story: story,
        shouldSave: shouldSave,
      );

      return true;
    } on FavoritesException catch (error) {
      if (!_isCurrentSession(currentSessionId)) {
        return false;
      }

      _operationError = error.message;

      debugPrint(
        'ByteFeed favorites operation error: ${error.message}',
      );

      return false;
    } catch (error) {
      if (!_isCurrentSession(currentSessionId)) {
        return false;
      }

      _operationError = shouldSave
          ? 'Could not save this story. Please try again.'
          : 'Could not remove this story. Please try again.';

      debugPrint(
        'ByteFeed unexpected favorites error: $error',
      );

      return false;
    } finally {
      if (_isCurrentSession(currentSessionId)) {
        // On failure, removing the pending change restores the
        // most recently confirmed Firestore state.
        _pendingOperations.remove(story.id);

        _rebuildVisibleFavorites();

        if (!hasError) {
          _updateContentStatus();
        }

        _notify();
      }
    }
  }

  /// Verify that an asynchronous operation still belongs to
  /// the currently signed-in account.
  bool _isCurrentSession(int sessionId) {
    return !_disposed && sessionId == _sessionId && _uid != null;
  }

  /// Reflect a successfully completed transaction locally.
  void _applyConfirmedChange({
    required NewsItem story,
    required bool shouldSave,
  }) {
    final updatedStories = List<NewsItem>.of(
      _confirmedFavorites,
    );

    final existingIndex = updatedStories.indexWhere(
      (item) => item.id == story.id,
    );

    if (shouldSave) {
      if (existingIndex == -1) {
        updatedStories.insert(0, story);
      }
    } else {
      updatedStories.removeWhere(
        (item) => item.id == story.id,
      );
    }

    _confirmedFavorites = List<NewsItem>.unmodifiable(updatedStories);
  }

  /// Combine confirmed Firestore stories with pending local changes.
  ///
  /// This prevents incoming snapshots from accidentally removing
  /// an optimistic update that is still waiting for confirmation.
  void _rebuildVisibleFavorites() {
    final visibleStories = List<NewsItem>.of(
      _confirmedFavorites,
    );

    for (final operation in _pendingOperations.values) {
      final story = operation.story;

      final existingIndex = visibleStories.indexWhere(
        (item) => item.id == story.id,
      );

      if (operation.shouldSave) {
        if (existingIndex == -1) {
          visibleStories.insert(0, story);
        }
      } else {
        visibleStories.removeWhere(
          (item) => item.id == story.id,
        );
      }
    }

    _favorites = List<NewsItem>.unmodifiable(
      visibleStories,
    );
  }

  /// Select the correct content state after synchronization.
  void _updateContentStatus() {
    if (!_hasReceivedSnapshot) {
      _status = FavoritesStatus.loading;

      return;
    }

    _status =
        _favorites.isEmpty ? FavoritesStatus.empty : FavoritesStatus.success;
  }

  /// Clear an operation error after it has been displayed.
  void clearOperationError() {
    if (_disposed || _operationError == null) {
      return;
    }

    _operationError = null;

    _notify();
  }

  /// Stop the previous Firestore subscription.
  void _cancelSubscription() {
    _subscriptionId++;

    final oldSubscription = _subscription;

    _subscription = null;

    if (oldSubscription != null) {
      unawaited(
        oldSubscription.cancel().catchError(
          (Object error) {
            debugPrint(
              'ByteFeed favorites cancellation error: $error',
            );
          },
        ),
      );
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;

    _sessionId++;

    _cancelSubscription();

    _pendingOperations.clear();

    _confirmedFavorites = const [];
    _favorites = const [];

    super.dispose();
  }
}

/// Represents an optimistic change waiting for Firestore.
class _PendingFavorite {
  final NewsItem story;
  final bool shouldSave;

  const _PendingFavorite({
    required this.story,
    required this.shouldSave,
  });
}

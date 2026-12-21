import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/news_item.dart';

/// Handles all Firestore operations related to saved news stories.
class FavoritesService {
  final FirebaseFirestore _firestore;

  FavoritesService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // Return the authenticated user's profile document.
  DocumentReference<Map<String, dynamic>> _userDocument(
    String uid,
  ) {
    _validateUid(uid);

    return _firestore.collection(AppConstants.usersCollection).doc(uid);
  }

  // Return the user's personal favorites collection.
  CollectionReference<Map<String, dynamic>> _favoritesCollection(
    String uid,
  ) {
    return _userDocument(uid).collection(
      AppConstants.favoritesCollection,
    );
  }

  // Use the original story ID to prevent duplicate documents.
  DocumentReference<Map<String, dynamic>> _favoriteDocument({
    required String uid,
    required String storyId,
  }) {
    _validateStoryId(storyId);

    return _favoritesCollection(uid).doc(storyId);
  }

  // Validate the user identifier before accessing Firestore.
  void _validateUid(String uid) {
    if (uid.trim().isEmpty || uid.contains('/')) {
      throw const FavoritesException(
        'Your account is unavailable. Please sign in again.',
      );
    }
  }

  // Validate the Hacker News story identifier.
  void _validateStoryId(String storyId) {
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(storyId)) {
      throw const FavoritesException(
        'This story has an invalid identifier.',
      );
    }
  }

  // Read the favorites counter safely from an existing profile.
  int _readFavoritesCount(Map<String, dynamic>? data) {
    final value = data?['favoritesCount'];

    if (value is int && value >= 0) {
      return value;
    }

    return 0;
  }

  // Convert a saved Firestore document into a NewsItem.
  NewsItem? _parseFavorite(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    try {
      final data = document.data();

      final story = NewsItem.fromMap({
        ...data,
        'id': document.id,
      });

      if (!story.isValid) {
        return null;
      }

      return story;
    } catch (error) {
      debugPrint(
        'ByteFeed skipped an unreadable favorite '
        '${document.id}: $error',
      );

      return null;
    }
  }

  /// Listen to the user's saved articles in real time.
  ///
  /// Firestore automatically sends updated snapshots when stories
  /// are added or removed.
  Stream<List<NewsItem>> watchFavorites(String uid) async* {
    try {
      final snapshots = _favoritesCollection(uid)
          .orderBy('savedAt', descending: true)
          .snapshots();

      await for (final snapshot in snapshots) {
        final stories = <NewsItem>[];

        for (final document in snapshot.docs) {
          final story = _parseFavorite(document);

          if (story != null) {
            stories.add(story);
          }
        }

        yield List<NewsItem>.unmodifiable(stories);
      }
    } on FavoritesException {
      rethrow;
    } on FirebaseException catch (error) {
      throw _mapFirebaseException(error);
    } catch (error) {
      debugPrint('ByteFeed favorites stream error: $error');

      throw const FavoritesException(
        'Could not load your saved stories. Please try again.',
      );
    }
  }

  /// Save an article and update the user's favorites counter.
  ///
  /// A transaction ensures both changes succeed together.
  /// Returns true when a new favorite is created.
  /// Returns false when the article is already saved.
  Future<bool> addFavorite({
    required String uid,
    required NewsItem story,
  }) async {
    try {
      _validateUid(uid);
      _validateStoryId(story.id);

      if (!story.isValid) {
        throw const FavoritesException(
          'This story cannot be saved because its information is incomplete.',
        );
      }

      final userReference = _userDocument(uid);

      final favoriteReference = _favoriteDocument(
        uid: uid,
        storyId: story.id,
      );

      return await _firestore.runTransaction<bool>(
        (transaction) async {
          // All transaction reads must happen before writes.
          final userSnapshot = await transaction.get(
            userReference,
          );

          final favoriteSnapshot = await transaction.get(
            favoriteReference,
          );

          if (!userSnapshot.exists) {
            throw const FavoritesException(
              'Your profile is not ready. Please try again.',
            );
          }

          // The article is already saved.
          // Do not create a duplicate or increase the counter.
          if (favoriteSnapshot.exists) {
            return false;
          }

          final currentCount = _readFavoritesCount(
            userSnapshot.data(),
          );

          final favoriteData = <String, dynamic>{
            ...story.toMap(),
            'savedAt': FieldValue.serverTimestamp(),
          };

          transaction.set(
            favoriteReference,
            favoriteData,
          );

          transaction.update(
            userReference,
            {
              'favoritesCount': currentCount + 1,
            },
          );

          return true;
        },
      );
    } on FavoritesException {
      rethrow;
    } on FirebaseException catch (error) {
      throw _mapFirebaseException(error);
    } catch (error) {
      debugPrint('ByteFeed add favorite error: $error');

      throw const FavoritesException(
        'Could not save this story. Please try again.',
      );
    }
  }

  /// Remove a saved article and update the favorites counter.
  ///
  /// Returns true when a favorite is removed.
  /// Returns false when it was already removed.
  Future<bool> removeFavorite({
    required String uid,
    required String storyId,
  }) async {
    try {
      _validateUid(uid);
      _validateStoryId(storyId);

      final userReference = _userDocument(uid);

      final favoriteReference = _favoriteDocument(
        uid: uid,
        storyId: storyId,
      );

      return await _firestore.runTransaction<bool>(
        (transaction) async {
          final userSnapshot = await transaction.get(
            userReference,
          );

          final favoriteSnapshot = await transaction.get(
            favoriteReference,
          );

          if (!userSnapshot.exists) {
            throw const FavoritesException(
              'Your profile is not ready. Please try again.',
            );
          }

          // Do not decrease the counter for a missing favorite.
          if (!favoriteSnapshot.exists) {
            return false;
          }

          final currentCount = _readFavoritesCount(
            userSnapshot.data(),
          );

          final updatedCount = currentCount > 0 ? currentCount - 1 : 0;

          transaction.delete(
            favoriteReference,
          );

          transaction.update(
            userReference,
            {
              'favoritesCount': updatedCount,
            },
          );

          return true;
        },
      );
    } on FavoritesException {
      rethrow;
    } on FirebaseException catch (error) {
      throw _mapFirebaseException(error);
    } catch (error) {
      debugPrint('ByteFeed remove favorite error: $error');

      throw const FavoritesException(
        'Could not remove this story. Please try again.',
      );
    }
  }

  /// Check whether one specific article is already saved.
  Future<bool> isFavorite({
    required String uid,
    required String storyId,
  }) async {
    try {
      final document = await _favoriteDocument(
        uid: uid,
        storyId: storyId,
      ).get();

      return document.exists;
    } on FavoritesException {
      rethrow;
    } on FirebaseException catch (error) {
      throw _mapFirebaseException(error);
    } catch (error) {
      debugPrint('ByteFeed favorite status error: $error');

      throw const FavoritesException(
        'Could not check whether this story is saved.',
      );
    }
  }

  /// Convert technical Firebase exceptions into readable messages.
  FavoritesException _mapFirebaseException(
    FirebaseException error,
  ) {
    debugPrint(
      'ByteFeed Firestore favorites error: ${error.code}',
    );

    switch (error.code) {
      case 'permission-denied':
        return const FavoritesException(
          'You do not have permission to access these saved stories.',
        );

      case 'unauthenticated':
        return const FavoritesException(
          'Your session has expired. Please sign in again.',
        );

      case 'unavailable':
      case 'network-request-failed':
        return const FavoritesException(
          'Cannot reach Firebase. Check your internet connection.',
        );

      case 'deadline-exceeded':
        return const FavoritesException(
          'The request timed out. Please try again.',
        );

      case 'aborted':
        return const FavoritesException(
          'Your saved stories changed during this request. Please try again.',
        );

      case 'not-found':
        return const FavoritesException(
          'The requested account or saved story was not found.',
        );

      case 'resource-exhausted':
        return const FavoritesException(
          'The service is temporarily busy. Please try again later.',
        );

      case 'failed-precondition':
        return const FavoritesException(
          'The database could not complete this request. Please try again.',
        );

      case 'cancelled':
        return const FavoritesException(
          'The request was cancelled. Please try again.',
        );

      default:
        return const FavoritesException(
          'Something went wrong with your saved stories. Please try again.',
        );
    }
  }
}

/// A readable exception for favorites operations.
class FavoritesException implements Exception {
  final String message;

  const FavoritesException(this.message);

  @override
  String toString() => message;
}

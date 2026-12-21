import 'dart:async' as async;
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/news_item.dart';

// Base exception for all news-related errors.
abstract class NewsException implements Exception {
  final String message;

  const NewsException(this.message);

  @override
  String toString() => message;
}

// Thrown when the remote server cannot be reached.
class NoInternetException extends NewsException {
  const NoInternetException()
      : super(
          'لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.',
        );
}

// Thrown when a request exceeds the allowed duration.
class TimeoutException extends NewsException {
  const TimeoutException()
      : super(
          'انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى.',
        );
}

// Thrown when the server returns an invalid response.
class ServerException extends NewsException {
  const ServerException()
      : super(
          'حدث خطأ أثناء تحميل الأخبار. يرجى المحاولة مرة أخرى.',
        );
}

// Represents the list of IDs returned by Hacker News.
class _TopStoriesResponse {
  final List<String> ids;

  const _TopStoriesResponse({
    required this.ids,
  });

  factory _TopStoriesResponse.fromJson(Object? json) {
    if (json is! List) {
      throw const ServerException();
    }

    final ids = <String>[];

    for (final value in json) {
      if (value is int && value > 0) {
        ids.add(value.toString());
      } else if (value is String) {
        final id = value.trim();
        final numericId = int.tryParse(id);

        if (numericId != null &&
            numericId > 0 &&
            RegExp(r'^[0-9]+$').hasMatch(id)) {
          ids.add(id);
        }
      }
    }

    if (json.isNotEmpty && ids.isEmpty) {
      throw const ServerException();
    }

    return _TopStoriesResponse(ids: ids);
  }
}

// Represents the search response returned by Algolia.
class _SearchStoriesResponse {
  final List<NewsItem> stories;

  const _SearchStoriesResponse({
    required this.stories,
  });

  factory _SearchStoriesResponse.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const ServerException();
    }

    final hits = json['hits'];

    if (hits is! List) {
      throw const ServerException();
    }

    final stories = <NewsItem>[];
    final seenIds = <String>{};

    for (final hit in hits) {
      if (hit is! Map<String, dynamic>) {
        continue;
      }

      final story = NewsItem.fromJson(hit);

      if (!story.isValid) {
        continue;
      }

      if (seenIds.add(story.id)) {
        stories.add(story);
      }
    }

    if (hits.isNotEmpty && stories.isEmpty) {
      throw const ServerException();
    }

    return _SearchStoriesResponse(
      stories: stories,
    );
  }
}

// Stores the outcome of one parallel story request.
class _StoryResult {
  final NewsItem? story;
  final NewsException? error;

  const _StoryResult({
    this.story,
    this.error,
  });
}

// Handles communication with Hacker News and Algolia.
class NewsService {
  final http.Client _client;

  final bool _ownsClient;

  NewsService({
    http.Client? client,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null;

  // Fetch the top Hacker News stories.
  Future<List<NewsItem>> fetchTopStories({
    int limit = 30,
  }) async {
    if (limit <= 0) {
      return const <NewsItem>[];
    }

    final response = await _getJson(
      Uri.parse(AppConstants.topStoriesUrl),
    );

    final topStories = _TopStoriesResponse.fromJson(response);

    final selectedIds = topStories.ids.take(limit).toList();

    if (selectedIds.isEmpty) {
      return const <NewsItem>[];
    }

    // Start all selected story requests in parallel.
    final results = await Future.wait<_StoryResult>(
      selectedIds.map(_fetchStorySafely),
    );

    final stories = <NewsItem>[];
    final failures = <NewsException>[];

    for (final result in results) {
      final story = result.story;
      final error = result.error;

      if (story != null) {
        stories.add(story);
      }

      if (error != null) {
        failures.add(error);
      }
    }

    // Return successful stories even if some requests failed.
    if (stories.isNotEmpty) {
      return stories;
    }

    // Do not display an empty feed when requests actually failed.
    if (failures.isNotEmpty) {
      if (failures.every(
        (error) => error is NoInternetException,
      )) {
        throw const NoInternetException();
      }

      if (failures.any(
        (error) => error is TimeoutException,
      )) {
        throw const TimeoutException();
      }

      throw const ServerException();
    }

    // All requested stories were unavailable or deleted.
    return const <NewsItem>[];
  }

  // Fetch an individual Hacker News story.
  Future<NewsItem?> fetchStory(String id) async {
    final cleanId = id.trim();

    final numericId = int.tryParse(cleanId);

    if (numericId == null ||
        numericId <= 0 ||
        !RegExp(r'^[0-9]+$').hasMatch(cleanId)) {
      return null;
    }

    final response = await _getJson(
      AppConstants.storyUri(cleanId),
    );

    // Hacker News returns null for unavailable items.
    if (response == null) {
      return null;
    }

    if (response is! Map<String, dynamic>) {
      throw const ServerException();
    }

    // Ignore deleted and dead stories.
    if (response['deleted'] == true || response['dead'] == true) {
      return null;
    }

    // Do not display comments, jobs or polls as news stories.
    if (response['type'] != null && response['type'] != 'story') {
      return null;
    }

    final story = NewsItem.fromJson(response);

    if (!story.isValid || story.id != cleanId) {
      throw const ServerException();
    }

    return story;
  }

  // Search for Hacker News stories through Algolia.
  Future<List<NewsItem>> searchStories(String query) async {
    final cleanQuery = query.trim();

    if (cleanQuery.length < AppConstants.minimumSearchLength) {
      return const <NewsItem>[];
    }

    final response = await _getJson(
      AppConstants.searchUri(cleanQuery),
    );

    final searchResponse = _SearchStoriesResponse.fromJson(
      response,
    );

    return searchResponse.stories;
  }

  // Fetch one story without breaking the remaining parallel requests.
  Future<_StoryResult> _fetchStorySafely(String id) async {
    try {
      final story = await fetchStory(id);

      return _StoryResult(
        story: story,
      );
    } on NewsException catch (error) {
      return _StoryResult(
        error: error,
      );
    }
  }

  // Shared HTTP request and response handling.
  Future<Object?> _getJson(Uri uri) async {
    try {
      final response = await _client.get(
        uri,
        headers: const {
          'Accept': 'application/json',
        },
      ).timeout(AppConstants.requestTimeout);

      if (response.statusCode != HttpStatus.ok) {
        throw const ServerException();
      }

      final body = utf8.decode(response.bodyBytes);

      if (body.trim().isEmpty) {
        throw const ServerException();
      }

      return jsonDecode(body);
    } on NewsException {
      rethrow;
    } on async.TimeoutException {
      throw const TimeoutException();
    } on SocketException {
      throw const NoInternetException();
    } on HandshakeException {
      throw const ServerException();
    } on http.ClientException {
      throw const ServerException();
    } on HttpException {
      throw const ServerException();
    } on FormatException {
      throw const ServerException();
    }
  }

  // Release the network client when it is no longer needed.
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

import 'dart:async' as async;
import 'dart:convert';
import 'dart:io';

import 'package:bytefeed/core/constants.dart';
import 'package:bytefeed/models/news_item.dart';
import 'package:bytefeed/services/news_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('NewsItem model tests', () {
    test('Parses a Hacker News story correctly', () {
      final json = <String, dynamic>{
        'id': 12345,
        'title': 'Understanding Flutter',
        'url': 'https://www.example.com/flutter',
        'by': 'developer',
        'time': 1700000000,
        'score': 150,
        'descendants': 42,
        'type': 'story',
      };

      final story = NewsItem.fromJson(json);

      expect(story.id, '12345');
      expect(story.title, 'Understanding Flutter');
      expect(story.author, 'developer');
      expect(story.score, 150);
      expect(story.commentsCount, 42);
      expect(story.domain, 'example.com');
      expect(story.type, 'story');
      expect(story.hasUrl, isTrue);
      expect(story.isValid, isTrue);

      expect(
        story.time.millisecondsSinceEpoch,
        1700000000000,
      );
    });

    test('Parses an Algolia search result correctly', () {
      final json = <String, dynamic>{
        'objectID': '98765',
        'title': 'Dart programming',
        'url': 'https://dart.dev',
        'author': 'flutter_user',
        'created_at_i': 1700000000,
        'points': 220,
        'num_comments': 35,
      };

      final story = NewsItem.fromJson(json);

      expect(story.id, '98765');
      expect(story.title, 'Dart programming');
      expect(story.author, 'flutter_user');
      expect(story.score, 220);
      expect(story.commentsCount, 35);
      expect(story.type, 'story');
      expect(story.domain, 'dart.dev');
      expect(story.isValid, isTrue);
    });

    test('Handles missing and null fields safely', () {
      final json = <String, dynamic>{
        'id': 123,
        'title': null,
        'url': null,
        'by': null,
        'score': null,
        'descendants': null,
        'time': null,
      };

      final story = NewsItem.fromJson(json);

      expect(story.title, 'Untitled story');
      expect(story.author, 'Unknown author');
      expect(story.url, isNull);
      expect(story.score, 0);
      expect(story.commentsCount, 0);
      expect(story.hasUrl, isFalse);
      expect(story.timeAgo, 'Unknown time');
    });

    test('Uses the discussion page when an article has no URL', () {
      final story = NewsItem.fromJson({
        'id': 12345,
        'title': 'Ask HN: How do you learn Flutter?',
        'url': null,
        'type': 'story',
      });

      expect(
        story.originalUri.toString(),
        'https://news.ycombinator.com/item?id=12345',
      );

      expect(
        story.domain,
        'news.ycombinator.com',
      );
    });

    test('Converts a story to Firestore and back', () {
      final original = NewsItem(
        id: '12345',
        title: 'Firebase and Flutter',
        url: 'https://firebase.google.com',
        author: 'developer',
        time: DateTime.utc(2025, 1, 15),
        score: 100,
        commentsCount: 12,
        type: 'story',
      );

      final map = original.toMap();

      expect(map['time'], isA<Timestamp>());

      final restored = NewsItem.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.url, original.url);
      expect(restored.author, original.author);
      expect(restored.time, original.time);
      expect(restored.score, original.score);
      expect(restored.commentsCount, original.commentsCount);
      expect(restored.type, original.type);
    });

    test('Rejects invalid story IDs', () {
      final story = NewsItem.fromJson({
        'id': 'invalid-id',
        'title': 'Invalid story',
      });

      expect(story.isValid, isFalse);
    });
  });

  group('NewsService tests', () {
    test('Fetches stories in their original ranking order', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('topstories.json')) {
          return http.Response(
            jsonEncode([101, 102, 103]),
            200,
          );
        }

        final id = request.url.pathSegments.last.split('.').first;

        return http.Response(
          jsonEncode({
            'id': int.parse(id),
            'title': 'Story $id',
            'type': 'story',
            'score': 100,
          }),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final stories = await service.fetchTopStories();

      expect(stories.length, 3);
      expect(stories[0].id, '101');
      expect(stories[1].id, '102');
      expect(stories[2].id, '103');
    });

    test('Respects the requested story limit', () async {
      int itemRequests = 0;

      final client = MockClient((request) async {
        if (request.url.path.endsWith('topstories.json')) {
          return http.Response(
            jsonEncode([101, 102, 103, 104, 105]),
            200,
          );
        }

        itemRequests++;

        final id = request.url.pathSegments.last.split('.').first;

        return http.Response(
          jsonEncode({
            'id': int.parse(id),
            'title': 'Story $id',
            'type': 'story',
          }),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final stories = await service.fetchTopStories(limit: 2);

      expect(stories.length, 2);
      expect(itemRequests, 2);
    });

    test('Skips individual failed stories', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('topstories.json')) {
          return http.Response(
            jsonEncode([101, 102, 103]),
            200,
          );
        }

        if (request.url.path.endsWith('102.json')) {
          return http.Response('Server error', 500);
        }

        final id = request.url.pathSegments.last.split('.').first;

        return http.Response(
          jsonEncode({
            'id': int.parse(id),
            'title': 'Story $id',
            'type': 'story',
          }),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final stories = await service.fetchTopStories();

      expect(stories.length, 2);
      expect(stories.first.id, '101');
      expect(stories.last.id, '103');
    });

    test('Returns an empty list for an empty feed', () async {
      final client = MockClient((request) async {
        return http.Response('[]', 200);
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final stories = await service.fetchTopStories();

      expect(stories, isEmpty);
    });

    test('Returns null for an unavailable story', () async {
      final client = MockClient((request) async {
        return http.Response('null', 200);
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final story = await service.fetchStory('12345');

      expect(story, isNull);
    });

    test('Ignores deleted stories', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'id': 12345,
            'deleted': true,
            'type': 'story',
          }),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final story = await service.fetchStory('12345');

      expect(story, isNull);
    });

    test('Searches Algolia and parses the response', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'hn.algolia.com');

        expect(
          request.url.queryParameters['query'],
          'Flutter',
        );

        expect(
          request.url.queryParameters['tags'],
          'story',
        );

        expect(
          request.url.queryParameters['hitsPerPage'],
          '30',
        );

        return http.Response(
          jsonEncode({
            'hits': [
              {
                'objectID': '555',
                'title': 'Flutter mobile development',
                'author': 'developer',
                'points': 250,
                'num_comments': 15,
                'created_at_i': 1700000000,
              },
            ],
          }),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final results = await service.searchStories('Flutter');

      expect(results.length, 1);
      expect(results.first.id, '555');
      expect(results.first.score, 250);
      expect(results.first.commentsCount, 15);
    });

    test('Does not request searches shorter than two characters', () async {
      int requests = 0;

      final client = MockClient((request) async {
        requests++;

        return http.Response(
          jsonEncode({'hits': []}),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final results = await service.searchStories('F');

      expect(results, isEmpty);
      expect(requests, 0);
    });

    test('Returns an empty list when search has no matches', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'hits': []}),
          200,
        );
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      final results = await service.searchStories('No matching results');

      expect(results, isEmpty);
    });

    test('Handles offline socket errors', () async {
      final client = MockClient((request) async {
        throw const SocketException('No internet connection');
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      await expectLater(
        service.fetchTopStories(),
        throwsA(isA<NoInternetException>()),
      );
    });

    test('Handles request timeout errors', () async {
      final client = MockClient((request) async {
        throw async.TimeoutException('Request timed out');
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      await expectLater(
        service.fetchTopStories(),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('Handles HTTP server errors', () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      await expectLater(
        service.fetchTopStories(),
        throwsA(isA<ServerException>()),
      );
    });

    test('Handles malformed JSON responses', () async {
      final client = MockClient((request) async {
        return http.Response('Invalid JSON response', 200);
      });

      addTearDown(client.close);

      final service = NewsService(client: client);

      await expectLater(
        service.fetchTopStories(),
        throwsA(isA<ServerException>()),
      );
    });

    test('Uses the required ten-second timeout configuration', () {
      expect(
        AppConstants.requestTimeout,
        const Duration(seconds: 10),
      );
    });
  });
}

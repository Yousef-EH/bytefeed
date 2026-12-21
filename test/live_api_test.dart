import 'package:bytefeed/services/news_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const runLiveTests = bool.fromEnvironment(
    'RUN_LIVE_TESTS',
    defaultValue: false,
  );

  group(
    'ByteFeed live API verification',
    () {
      late NewsService service;

      setUp(() {
        service = NewsService();
      });

      tearDown(() {
        service.dispose();
      });

      test(
        'Fetches real top Hacker News stories',
        () async {
          final stopwatch = Stopwatch()..start();

          final stories = await service.fetchTopStories();

          stopwatch.stop();

          expect(stories, isNotEmpty);
          expect(stories.length, lessThanOrEqualTo(30));

          debugPrint('');
          debugPrint('========================================');
          debugPrint('BYTEFEED - LIVE TOP STORIES');
          debugPrint('========================================');
          debugPrint('Stories received: ${stories.length}');
          debugPrint(
            'Request time: ${stopwatch.elapsedMilliseconds} ms',
          );

          for (final story in stories.take(5)) {
            expect(story.isValid, isTrue);
            expect(story.title, isNotEmpty);

            debugPrint('');
            debugPrint('Title: ${story.title}');
            debugPrint('Author: ${story.author}');
            debugPrint('Domain: ${story.domain}');
            debugPrint('Score: ${story.score}');
            debugPrint('Comments: ${story.commentsCount}');
            debugPrint('Published: ${story.timeAgo}');
            debugPrint('URL: ${story.originalUri}');
          }

          debugPrint('========================================');
        },
        timeout: const Timeout(Duration(seconds: 45)),
      );

      test(
        'Searches real Algolia results for Flutter',
        () async {
          final stopwatch = Stopwatch()..start();

          final results = await service.searchStories('Flutter');

          stopwatch.stop();

          expect(results, isNotEmpty);
          expect(results.length, lessThanOrEqualTo(30));

          debugPrint('');
          debugPrint('========================================');
          debugPrint('BYTEFEED - LIVE SEARCH');
          debugPrint('========================================');
          debugPrint('Search query: Flutter');
          debugPrint('Results received: ${results.length}');
          debugPrint(
            'Request time: ${stopwatch.elapsedMilliseconds} ms',
          );

          for (final story in results.take(5)) {
            expect(story.isValid, isTrue);

            debugPrint('');
            debugPrint('Title: ${story.title}');
            debugPrint('Author: ${story.author}');
            debugPrint('Score: ${story.score}');
          }

          debugPrint('========================================');
        },
        timeout: const Timeout(Duration(seconds: 30)),
      );

      test(
        'Fetches an individual real Hacker News story',
        () async {
          final stories = await service.fetchTopStories(limit: 5);

          expect(stories, isNotEmpty);

          final selectedStory = stories.first;

          final details = await service.fetchStory(
            selectedStory.id,
          );

          expect(details, isNotNull);

          final story = details!;

          expect(story.id, selectedStory.id);
          expect(story.isValid, isTrue);

          debugPrint('');
          debugPrint('========================================');
          debugPrint('BYTEFEED - LIVE STORY DETAILS');
          debugPrint('========================================');
          debugPrint('ID: ${story.id}');
          debugPrint('Title: ${story.title}');
          debugPrint('Author: ${story.author}');
          debugPrint('Domain: ${story.domain}');
          debugPrint('Score: ${story.score}');
          debugPrint('Comments: ${story.commentsCount}');
          debugPrint('Original URL: ${story.originalUri}');
          debugPrint('========================================');
        },
        timeout: const Timeout(Duration(seconds: 45)),
      );
    },
    skip: !runLiveTests,
  );
}

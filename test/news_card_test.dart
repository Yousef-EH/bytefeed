import 'package:bytefeed/core/theme.dart';
import 'package:bytefeed/models/news_item.dart';
import 'package:bytefeed/widgets/news_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

NewsItem createCardStory({
  String id = '12345',
  String title = 'Flutter development',
  String? url = 'https://www.example.com/flutter',
  int score = 150,
  int commentsCount = 42,
  DateTime? time,
}) {
  return NewsItem(
    id: id,
    title: title,
    url: url,
    author: 'ByteFeed Tester',
    time: time ??
        DateTime.now().subtract(
          const Duration(hours: 2),
        ),
    score: score,
    commentsCount: commentsCount,
    type: 'story',
  );
}

Widget buildNewsCardApp({
  required NewsItem story,
  VoidCallback? onTap,
  String heroTag = 'home-story-12345',
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            NewsCard(
              story: story,
              heroTag: heroTag,
              onTap: onTap ?? () {},
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  group('NewsCard widget tests', () {
    testWidgets(
      'Displays the article title',
      (WidgetTester tester) async {
        final story = createCardStory(
          title: 'Understanding Flutter widgets',
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(
          find.text('Understanding Flutter widgets'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Displays the website domain without www',
      (WidgetTester tester) async {
        final story = createCardStory(
          url: 'https://www.github.com/flutter/flutter',
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(find.text('github.com'), findsOneWidget);

        expect(find.text('www.github.com'), findsNothing);
      },
    );

    testWidgets(
      'Displays the story score and comment count',
      (WidgetTester tester) async {
        final story = createCardStory(
          score: 342,
          commentsCount: 86,
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(find.text('342'), findsOneWidget);
        expect(find.text('86'), findsOneWidget);

        expect(
          find.byIcon(Icons.arrow_upward_rounded),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.mode_comment_outlined),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Displays the relative publication time',
      (WidgetTester tester) async {
        final story = createCardStory(
          time: DateTime.now().subtract(
            const Duration(hours: 2, minutes: 10),
          ),
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(find.text('2 hours ago'), findsOneWidget);
      },
    );

    testWidgets(
      'Displays a website icon for an external article',
      (WidgetTester tester) async {
        final story = createCardStory();

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(
          find.byIcon(Icons.language_rounded),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.forum_outlined),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Displays a discussion icon when URL is missing',
      (WidgetTester tester) async {
        final story = createCardStory(
          url: null,
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(
          find.text('news.ycombinator.com'),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.forum_outlined),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.language_rounded),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Executes the callback when the card is pressed',
      (WidgetTester tester) async {
        int tapCount = 0;

        final story = createCardStory();

        await tester.pumpWidget(
          buildNewsCardApp(
            story: story,
            onTap: () {
              tapCount++;
            },
          ),
        );

        await tester.tap(
          find.text('Flutter development'),
        );

        await tester.pumpAndSettle();

        expect(tapCount, 1);
      },
    );

    testWidgets(
      'Provides a Hero animation with the correct tag',
      (WidgetTester tester) async {
        final story = createCardStory();

        await tester.pumpWidget(
          buildNewsCardApp(
            story: story,
            heroTag: 'home-story-12345',
          ),
        );

        expect(find.byType(Hero), findsOneWidget);

        final hero = tester.widget<Hero>(
          find.byType(Hero),
        );

        expect(hero.tag, 'home-story-12345');
      },
    );

    testWidgets(
      'Limits long titles to three lines',
      (WidgetTester tester) async {
        const longTitle = 'Building an extremely long article title to verify '
            'that the ByteFeed news card remains responsive '
            'and correctly handles very long technology headlines '
            'without causing a layout overflow';

        final story = createCardStory(
          title: longTitle,
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        final titleWidget = tester.widget<Text>(
          find.text(longTitle),
        );

        expect(titleWidget.maxLines, 3);

        expect(
          titleWidget.overflow,
          TextOverflow.ellipsis,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Formats large scores and comment counts',
      (WidgetTester tester) async {
        final story = createCardStory(
          score: 1500,
          commentsCount: 2500,
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(find.text('1.5K'), findsOneWidget);
        expect(find.text('2.5K'), findsOneWidget);
      },
    );

    testWidgets(
      'Handles zero scores and comments',
      (WidgetTester tester) async {
        final story = createCardStory(
          score: 0,
          commentsCount: 0,
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        expect(find.text('0'), findsNWidgets(2));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Adapts to a small phone without layout overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);

        tester.view.devicePixelRatio = 1;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final story = createCardStory(
          title: 'A very long technology article title designed '
              'to test the responsive layout of ByteFeed '
              'on smaller Android devices',
          url: 'https://very-long-subdomain.example.com/article',
          score: 150000,
          commentsCount: 25000,
        );

        await tester.pumpWidget(
          buildNewsCardApp(story: story),
        );

        await tester.pump();

        expect(find.byType(NewsCard), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Supports multiple cards with different Hero tags',
      (WidgetTester tester) async {
        final firstStory = createCardStory(
          id: '101',
          title: 'First article',
        );

        final secondStory = createCardStory(
          id: '102',
          title: 'Second article',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ListView(
                children: [
                  NewsCard(
                    story: firstStory,
                    heroTag: 'home-101',
                    onTap: () {},
                  ),
                  NewsCard(
                    story: secondStory,
                    heroTag: 'home-102',
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.byType(NewsCard), findsNWidgets(2));

        final heroes = tester.widgetList<Hero>(
          find.byType(Hero),
        );

        final tags = heroes.map((hero) => hero.tag).toSet();

        expect(tags.length, 2);
        expect(tags.contains('home-101'), isTrue);
        expect(tags.contains('home-102'), isTrue);

        expect(tester.takeException(), isNull);
      },
    );
  });
}

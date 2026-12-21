import 'package:bytefeed/core/theme.dart';
import 'package:bytefeed/widgets/state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildStateViewApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SafeArea(
        child: child,
      ),
    ),
  );
}

void main() {
  group('StateView widget tests', () {
    testWidgets(
      'Loading state displays a progress indicator',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildStateViewApp(
            const StateView.loading(),
          ),
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        expect(find.text('Loading stories...'), findsOneWidget);

        expect(find.text('Retry'), findsNothing);
      },
    );

    testWidgets(
      'Loading state supports a custom skeleton widget',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildStateViewApp(
            const StateView.loading(
              loadingWidget: Text('Custom skeleton'),
            ),
          ),
        );

        expect(find.text('Custom skeleton'), findsOneWidget);

        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Empty state displays the correct title and action',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildStateViewApp(
            StateView.empty(
              onAction: () {},
            ),
          ),
        );

        expect(find.text('No stories yet'), findsOneWidget);

        expect(find.text('Retry'), findsOneWidget);

        expect(
          find.byIcon(Icons.inbox_outlined),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Offline state executes the retry action',
      (WidgetTester tester) async {
        int retryCount = 0;

        await tester.pumpWidget(
          buildStateViewApp(
            StateView.offline(
              onRetry: () {
                retryCount++;
              },
            ),
          ),
        );

        expect(find.text("You're offline"), findsOneWidget);

        expect(
          find.byIcon(Icons.wifi_off_rounded),
          findsOneWidget,
        );

        await tester.tap(find.text('Retry'));

        await tester.pump();

        expect(retryCount, 1);
      },
    );

    testWidgets(
      'Timeout state displays a retry button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildStateViewApp(
            StateView.timeout(
              onRetry: () {},
            ),
          ),
        );

        expect(find.text('Request timed out'), findsOneWidget);

        expect(find.text('Retry'), findsOneWidget);

        expect(
          find.byIcon(Icons.timer_outlined),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Error state displays a custom error message',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildStateViewApp(
            StateView.error(
              message: 'The news server is unavailable.',
              onRetry: () {},
            ),
          ),
        );

        expect(
          find.text('Something went wrong'),
          findsOneWidget,
        );

        expect(
          find.text('The news server is unavailable.'),
          findsOneWidget,
        );

        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets(
      'Search empty state clears the search',
      (WidgetTester tester) async {
        bool cleared = false;

        await tester.pumpWidget(
          buildStateViewApp(
            StateView.searchEmpty(
              query: 'Flutter',
              onClear: () {
                cleared = true;
              },
            ),
          ),
        );

        expect(find.text('No results found'), findsOneWidget);

        expect(
          find.text('We could not find any stories matching "Flutter".'),
          findsOneWidget,
        );

        await tester.tap(find.text('Clear search'));

        await tester.pump();

        expect(cleared, isTrue);
      },
    );

    testWidgets(
      'Empty favorites state executes browse action',
      (WidgetTester tester) async {
        bool openedFeed = false;

        await tester.pumpWidget(
          buildStateViewApp(
            StateView.favoritesEmpty(
              onBrowse: () {
                openedFeed = true;
              },
            ),
          ),
        );

        expect(find.text('No saved stories'), findsOneWidget);

        expect(
          find.byIcon(Icons.bookmark_border_rounded),
          findsOneWidget,
        );

        await tester.tap(find.text('Browse stories'));

        await tester.pump();

        expect(openedFeed, isTrue);
      },
    );

    testWidgets(
      'Unavailable story state supports back navigation',
      (WidgetTester tester) async {
        bool returned = false;

        await tester.pumpWidget(
          buildStateViewApp(
            StateView.unavailable(
              onBack: () {
                returned = true;
              },
            ),
          ),
        );

        expect(
          find.text('Story not available'),
          findsOneWidget,
        );

        await tester.tap(find.text('Go back'));

        await tester.pump();

        expect(returned, isTrue);
      },
    );

    testWidgets(
      'StateView adapts to a small screen without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 360);

        tester.view.devicePixelRatio = 1;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildStateViewApp(
            StateView.offline(
              onRetry: () {},
            ),
          ),
        );

        await tester.pump();

        expect(find.text("You're offline"), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}

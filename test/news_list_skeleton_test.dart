import 'package:bytefeed/core/theme.dart';
import 'package:bytefeed/widgets/news_list_skeleton.dart';
import 'package:bytefeed/widgets/state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildSkeletonApp({
  int itemCount = 6,
  bool disableAnimations = false,
  bool useStateView = false,
}) {
  final skeleton = NewsListSkeleton(
    itemCount: itemCount,
  );

  return MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (context) {
        final mediaQuery = MediaQuery.of(context);

        return MediaQuery(
          data: mediaQuery.copyWith(
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(
            body: SafeArea(
              child: useStateView
                  ? StateView.loading(
                      loadingWidget: skeleton,
                    )
                  : skeleton,
            ),
          ),
        );
      },
    ),
  );
}

void configureScreen(
  WidgetTester tester, {
  required double width,
  required double height,
}) {
  tester.view.physicalSize = Size(width, height);

  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('NewsListSkeleton widget tests', () {
    testWidgets(
      'Displays a single-column list on mobile screens',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 390,
          height: 844,
        );

        await tester.pumpWidget(
          buildSkeletonApp(),
        );

        expect(find.byType(ListView), findsOneWidget);
        expect(find.byType(GridView), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Displays a two-column grid on wide screens',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 900,
          height: 1000,
        );

        await tester.pumpWidget(
          buildSkeletonApp(),
        );

        expect(find.byType(GridView), findsOneWidget);
        expect(find.byType(ListView), findsNothing);

        final grid = tester.widget<GridView>(
          find.byType(GridView),
        );

        final delegate =
            grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;

        expect(delegate.crossAxisCount, 2);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Displays the requested number of skeleton cards',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 390,
          height: 1000,
        );

        await tester.pumpWidget(
          buildSkeletonApp(
            itemCount: 3,
          ),
        );

        expect(find.byType(Card), findsNWidgets(3));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Displays shimmer masks while animations are enabled',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 390,
          height: 844,
        );

        await tester.pumpWidget(
          buildSkeletonApp(
            itemCount: 2,
          ),
        );

        expect(find.byType(ShaderMask), findsNWidgets(2));

        await tester.pump(
          const Duration(milliseconds: 750),
        );

        expect(find.byType(ShaderMask), findsNWidgets(2));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Disables shimmer when reduced motion is enabled',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 390,
          height: 844,
        );

        await tester.pumpWidget(
          buildSkeletonApp(
            itemCount: 2,
            disableAnimations: true,
          ),
        );

        expect(find.byType(Card), findsNWidgets(2));
        expect(find.byType(ShaderMask), findsNothing);

        await tester.pump(
          const Duration(seconds: 2),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Works inside the shared StateView loading widget',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 390,
          height: 844,
        );

        await tester.pumpWidget(
          buildSkeletonApp(
            itemCount: 2,
            useStateView: true,
          ),
        );

        expect(find.byType(StateView), findsOneWidget);

        expect(
          find.byType(NewsListSkeleton),
          findsOneWidget,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );

        expect(find.byType(Card), findsNWidgets(2));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Handles a small phone screen without overflow',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 320,
          height: 568,
        );

        await tester.pumpWidget(
          buildSkeletonApp(),
        );

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(find.byType(ListView), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Handles an empty skeleton list',
      (WidgetTester tester) async {
        configureScreen(
          tester,
          width: 390,
          height: 844,
        );

        await tester.pumpWidget(
          buildSkeletonApp(
            itemCount: 0,
          ),
        );

        expect(find.byType(Card), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Releases animation resources when removed',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSkeletonApp(),
        );

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SizedBox.shrink(),
            ),
          ),
        );

        await tester.pump(
          const Duration(seconds: 2),
        );

        expect(find.byType(NewsListSkeleton), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}

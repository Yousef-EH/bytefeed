import 'package:bytefeed/core/theme.dart';
import 'package:bytefeed/widgets/app_search_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildSearchFieldApp({
  required TextEditingController controller,
  ValueChanged<String>? onChanged,
  VoidCallback? onClear,
  ValueChanged<String>? onSubmitted,
  bool isLoading = false,
  String hintText = 'Search tech stories...',
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppSearchField(
            controller: controller,
            onChanged: onChanged ?? (_) {},
            onClear: onClear ?? () {},
            onSubmitted: onSubmitted,
            isLoading: isLoading,
            hintText: hintText,
          ),
        ),
      ),
    ),
  );
}

void main() {
  late TextEditingController controller;

  setUp(() {
    controller = TextEditingController();
  });

  tearDown(() {
    controller.dispose();
  });

  group('AppSearchField widget tests', () {
    testWidgets(
      'Displays the default search hint',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
          ),
        );

        expect(
          find.text('Search tech stories...'),
          findsOneWidget,
        );

        expect(
          find.byType(TextField),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Displays the search icon when idle',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
          ),
        );

        expect(
          find.byIcon(Icons.search_rounded),
          findsOneWidget,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Hides the clear button when the field is empty',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
          ),
        );

        expect(
          find.byIcon(Icons.close_rounded),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Sends typed text through the onChanged callback',
      (WidgetTester tester) async {
        String receivedQuery = '';

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            onChanged: (value) {
              receivedQuery = value;
            },
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Flutter',
        );

        await tester.pump();

        expect(controller.text, 'Flutter');

        expect(receivedQuery, 'Flutter');
      },
    );

    testWidgets(
      'Displays the clear button after entering text',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Firebase',
        );

        await tester.pump();

        expect(
          find.byIcon(Icons.close_rounded),
          findsOneWidget,
        );

        expect(
          find.byTooltip('Clear search'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Clears the search text and executes the callback',
      (WidgetTester tester) async {
        int clearCount = 0;

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            onClear: () {
              clearCount++;
            },
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Flutter',
        );

        await tester.pump();

        await tester.tap(
          find.byIcon(Icons.close_rounded),
        );

        await tester.pumpAndSettle();

        expect(controller.text, isEmpty);

        expect(clearCount, 1);

        expect(
          find.byIcon(Icons.close_rounded),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Displays a loading indicator while searching',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            isLoading: true,
          ),
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.search_rounded),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Remains editable while a search is loading',
      (WidgetTester tester) async {
        String receivedQuery = '';

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            isLoading: true,
            onChanged: (value) {
              receivedQuery = value;
            },
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Artificial intelligence',
        );

        await tester.pump();

        expect(
          controller.text,
          'Artificial intelligence',
        );

        expect(
          receivedQuery,
          'Artificial intelligence',
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Supports keyboard search submission',
      (WidgetTester tester) async {
        String submittedQuery = '';

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            onSubmitted: (value) {
              submittedQuery = value;
            },
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Flutter',
        );

        await tester.testTextInput.receiveAction(
          TextInputAction.search,
        );

        await tester.pump();

        expect(submittedQuery, 'Flutter');
      },
    );

    testWidgets(
      'Removes surrounding whitespace on submission',
      (WidgetTester tester) async {
        String submittedQuery = '';

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            onSubmitted: (value) {
              submittedQuery = value;
            },
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          '   Firebase   ',
        );

        await tester.testTextInput.receiveAction(
          TextInputAction.search,
        );

        await tester.pump();

        expect(submittedQuery, 'Firebase');
      },
    );

    testWidgets(
      'Supports a custom hint text',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            hintText: 'Find technology articles...',
          ),
        );

        expect(
          find.text('Find technology articles...'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Updates the clear button after programmatic text changes',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
          ),
        );

        controller.text = 'Programming';

        await tester.pump();

        expect(
          find.byIcon(Icons.close_rounded),
          findsOneWidget,
        );

        controller.clear();

        await tester.pump();

        expect(
          find.byIcon(Icons.close_rounded),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Switches from loading back to the search icon',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            isLoading: true,
          ),
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
            isLoading: false,
          ),
        );

        await tester.pump(
          const Duration(milliseconds: 300),
        );

        await tester.pump();

        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );

        expect(
          find.byIcon(Icons.search_rounded),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Handles long search text on a small screen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);

        tester.view.devicePixelRatio = 1;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildSearchFieldApp(
            controller: controller,
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Flutter Firebase mobile application development '
          'with responsive user interfaces and state management',
        );

        await tester.pump();

        expect(
          find.byType(AppSearchField),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.close_rounded),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}

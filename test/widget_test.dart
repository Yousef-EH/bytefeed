import 'package:bytefeed/core/theme.dart';
import 'package:bytefeed/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget buildTestApp({required Widget child}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  group('PrimaryButton tests', () {
    testWidgets(
      'Displays the correct button label',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            child: PrimaryButton(
              label: 'Sign in',
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Sign in'), findsOneWidget);
        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Executes its callback when pressed',
      (WidgetTester tester) async {
        int pressCount = 0;

        await tester.pumpWidget(
          buildTestApp(
            child: PrimaryButton(
              label: 'Sign in',
              onPressed: () {
                pressCount++;
              },
            ),
          ),
        );

        await tester.tap(find.text('Sign in'));
        await tester.pump();

        expect(pressCount, 1);
      },
    );

    testWidgets(
      'Displays a spinner and disables the button while loading',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            child: PrimaryButton(
              label: 'Sign in',
              isLoading: true,
              onPressed: () {},
            ),
          ),
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        final button = tester.widget<FilledButton>(
          find.byWidgetPredicate(
            (widget) => widget is FilledButton,
          ),
        );

        expect(button.onPressed, isNull);
      },
    );

    testWidgets(
      'Displays a custom icon',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            child: PrimaryButton(
              label: 'Create account',
              icon: Icons.person_add_alt,
              onPressed: () {},
            ),
          ),
        );

        expect(
          find.byIcon(Icons.person_add_alt),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Remains disabled without a callback',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            child: const PrimaryButton(
              label: 'Sign in',
            ),
          ),
        );

        final button = tester.widget<FilledButton>(
          find.byWidgetPredicate(
            (widget) => widget is FilledButton,
          ),
        );

        expect(button.onPressed, isNull);
      },
    );
  });
}

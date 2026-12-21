import 'package:bytefeed/providers/auth_provider.dart';
import 'package:bytefeed/screens/auth/login_screen.dart';
import 'package:bytefeed/screens/auth/register_screen.dart';
import 'package:bytefeed/widgets/auth_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => false;

  @override
  bool get isLoggedIn => false;

  @override
  String? get errorMessage => null;

  @override
  void clearError() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

bool _isObscured(WidgetTester tester, Finder formField) {
  final textField = tester.widget<TextField>(
    find.descendant(
      of: formField,
      matching: find.byType(TextField),
    ),
  );

  return textField.obscureText;
}

void main() {
  late _FakeAuthProvider auth;

  setUp(() {
    auth = _FakeAuthProvider();
  });

  tearDown(() {
    auth.dispose();
  });

  Future<void> showScreen(
    WidgetTester tester,
    Widget screen,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          home: screen,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('Authentication screen UI', () {
    testWidgets('Login shows branding and fields', (tester) async {
      await showScreen(tester, const LoginScreen());

      expect(find.text('ByteFeed'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-email-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-password-field')), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('Login validates empty fields in English', (tester) async {
      await showScreen(tester, const LoginScreen());

      final form = tester.state<FormState>(find.byType(Form));
      expect(form.validate(), isFalse);
      await tester.pump();

      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);
    });

    testWidgets('Login password visibility can be toggled', (tester) async {
      await showScreen(tester, const LoginScreen());

      final passwordField = find.byKey(
        const ValueKey('auth-password-field'),
      );

      expect(_isObscured(tester, passwordField), isTrue);

      await tester.tap(
        find.byKey(const ValueKey('toggle-password-visibility')),
      );
      await tester.pump();

      expect(_isObscured(tester, passwordField), isFalse);

      await tester.tap(
        find.byKey(const ValueKey('toggle-password-visibility')),
      );
      await tester.pump();

      expect(_isObscured(tester, passwordField), isTrue);
    });

    testWidgets('Create account opens registration', (tester) async {
      await showScreen(tester, const LoginScreen());

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.text('Create your account'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('auth-confirm-password-field')),
        findsOneWidget,
      );
    });

    testWidgets('Registration rejects mismatched passwords', (tester) async {
      await showScreen(tester, const RegisterScreen());

      await tester.enterText(
        find.byKey(const ValueKey('auth-email-field')),
        'student@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('auth-password-field')),
        'Testing123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('auth-confirm-password-field')),
        'Testing456',
      );

      final form = tester.state<FormState>(find.byType(Form));
      expect(form.validate(), isFalse);
      await tester.pump();

      expect(find.text('Passwords do not match.'), findsOneWidget);
    });

    testWidgets('Registration password controls are independent', (
      tester,
    ) async {
      await showScreen(tester, const RegisterScreen());

      final passwordField = find.byKey(
        const ValueKey('auth-password-field'),
      );
      final confirmationField = find.byKey(
        const ValueKey('auth-confirm-password-field'),
      );

      await tester.tap(
        find.byKey(const ValueKey('toggle-password-visibility')),
      );
      await tester.pump();

      expect(_isObscured(tester, passwordField), isFalse);
      expect(_isObscured(tester, confirmationField), isTrue);

      await tester.tap(
        find.byKey(const ValueKey('toggle-confirm-password-visibility')),
      );
      await tester.pump();

      expect(_isObscured(tester, passwordField), isFalse);
      expect(_isObscured(tester, confirmationField), isFalse);
    });

    testWidgets('Shared form uses registration mode', (tester) async {
      await showScreen(tester, const RegisterScreen());

      final form = tester.widget<AuthForm>(find.byType(AuthForm));
      expect(form.mode, AuthFormMode.register);
      expect(find.text('At least 6 characters'), findsOneWidget);
    });
  });
}

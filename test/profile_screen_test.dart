import 'dart:async';

import 'package:bytefeed/models/app_user.dart';
import 'package:bytefeed/providers/auth_provider.dart';
import 'package:bytefeed/providers/favorites_provider.dart';
import 'package:bytefeed/screens/profile/profile_screen.dart';
import 'package:bytefeed/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

const _testEmail = 'alex@example.com';
const _testUid = 'profile-test-user';

class _FakeUser extends Fake implements User {
  @override
  String? get email => _testEmail;

  @override
  String get uid => _testUid;
}

class _FakeAuthService extends Fake implements AuthService {
  final List<StreamController<AppUser?>> _controllers = [];

  int watchCalls = 0;

  String? lastWatchedUid;

  @override
  Stream<AppUser?> watchUserProfile(String uid) {
    watchCalls++;

    lastWatchedUid = uid;

    final controller = StreamController<AppUser?>.broadcast(sync: true);

    _controllers.add(controller);

    return controller.stream;
  }

  void emit(AppUser? profile) {
    final controller = _controllers.last;

    if (!controller.hasListener) {
      throw StateError('The profile stream has no active listener.');
    }

    controller.add(profile);
  }

  void emitError(Object error) {
    final controller = _controllers.last;

    if (!controller.hasListener) {
      throw StateError('The profile stream has no active listener.');
    }

    controller.addError(error);
  }

  Future<void> dispose() async {
    for (final controller in _controllers) {
      await controller.close();
    }

    _controllers.clear();
  }
}

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  User? _user = _FakeUser();

  bool _loading = false;

  String? _error;

  String? _profileError;

  int signOutCalls = 0;

  int retryProfileCreationCalls = 0;

  bool shouldFailSignOut = false;

  Completer<void>? signOutCompleter;

  @override
  User? get currentUser => _user;

  @override
  bool get isLoggedIn => _user != null;

  @override
  bool get isLoading => _loading;

  @override
  String? get errorMessage => _error;

  @override
  String? get profileError => _profileError;

  @override
  AuthStatus get status {
    return isLoggedIn ? AuthStatus.loggedIn : AuthStatus.loggedOut;
  }

  @override
  void clearError() {
    _error = null;

    notifyListeners();
  }

  void setProfileError(String? message) {
    _profileError = message;

    notifyListeners();
  }

  @override
  Future<void> retryProfileCreation() async {
    retryProfileCreationCalls++;

    _profileError = null;

    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    if (_loading) {
      return;
    }

    signOutCalls++;

    _loading = true;
    _error = null;

    notifyListeners();

    try {
      final completer = signOutCompleter;

      if (completer != null) {
        await completer.future;
      }

      if (shouldFailSignOut) {
        _error = 'Could not sign out. Please try again.';
        return;
      }

      _user = null;
    } finally {
      _loading = false;

      notifyListeners();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

class _FakeFavoritesProvider extends ChangeNotifier
    implements FavoritesProvider {
  int _count = 5;

  @override
  int get favoritesCount => _count;

  void updateCount(int count) {
    _count = count;

    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  late _FakeAuthProvider authProvider;
  late _FakeFavoritesProvider favoritesProvider;
  late _FakeAuthService authService;

  int openFavoritesCalls = 0;

  setUp(() {
    authProvider = _FakeAuthProvider();

    favoritesProvider = _FakeFavoritesProvider();

    authService = _FakeAuthService();

    openFavoritesCalls = 0;
  });

  tearDown(() async {
    await authService.dispose();

    authProvider.dispose();

    favoritesProvider.dispose();
  });

  Future<void> pumpProfile(
    WidgetTester tester, {
    Size size = const Size(400, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(
            value: authProvider,
          ),
          ChangeNotifierProvider<FavoritesProvider>.value(
            value: favoritesProvider,
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF3563E9),
          ),
          home: ProfileScreen(
            authService: authService,
            onOpenFavorites: () {
              openFavoritesCalls++;
            },
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(authService.watchCalls, 1);
    expect(authService.lastWatchedUid, _testUid);
  }

  Future<void> emitProfile(
    WidgetTester tester, {
    String email = _testEmail,
    String? displayName = 'Alex',
  }) async {
    authService.emit(
      AppUser(
        uid: _testUid,
        email: email,
        displayName: displayName,
        createdAt: DateTime(2025, 3, 15),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> openSignOutDialog(WidgetTester tester) async {
    final button = find.widgetWithText(
      TextButton,
      'Sign out',
    );

    expect(button, findsOneWidget);

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Finder dialogSignOutButton() {
    return find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Sign out'),
    );
  }

  group('ProfileScreen - Profile display', () {
    testWidgets(
      'Displays the profile and main account options',
      (tester) async {
        await pumpProfile(tester);

        await emitProfile(tester);

        expect(
          find.text('Profile'),
          findsOneWidget,
        );

        expect(
          find.text(_testEmail),
          findsOneWidget,
        );

        expect(
          find.text('Member since Mar 15, 2025'),
          findsOneWidget,
        );

        expect(
          find.text('Saved stories'),
          findsOneWidget,
        );

        expect(
          find.text('Change photo'),
          findsOneWidget,
        );

        expect(
          find.text('Sign out'),
          findsOneWidget,
        );

        expect(find.text('5'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Displays the avatar letter from the display name',
      (tester) async {
        await pumpProfile(tester);

        await emitProfile(
          tester,
          email: 'maria@example.com',
          displayName: 'Alex',
        );

        expect(
          find.byType(CircleAvatar),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: find.byType(CircleAvatar),
            matching: find.text('A'),
          ),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: find.byType(CircleAvatar),
            matching: find.text('M'),
          ),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Uses the email initial when no display name exists',
      (tester) async {
        await pumpProfile(tester);

        await emitProfile(
          tester,
          email: 'maria@example.com',
          displayName: null,
        );

        expect(
          find.text('maria@example.com'),
          findsOneWidget,
        );

        expect(
          find.text(_testEmail),
          findsNothing,
        );

        expect(
          find.descendant(
            of: find.byType(CircleAvatar),
            matching: find.text('M'),
          ),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Falls back to the account email before the profile loads',
      (tester) async {
        await pumpProfile(tester);

        expect(
          find.text(_testEmail),
          findsOneWidget,
        );

        expect(
          find.textContaining('Member since'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Shows an error state and retry reloads the profile',
      (tester) async {
        await pumpProfile(tester);

        await emitProfile(
          tester,
          email: 'first@example.com',
        );

        expect(
          find.text('first@example.com'),
          findsOneWidget,
        );

        authService.emitError(
          Exception('Firestore unavailable'),
        );

        await tester.pump();
        await tester.pumpAndSettle();

        expect(
          find.text('Could not load your profile'),
          findsOneWidget,
        );

        final retryButton = find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        );

        expect(retryButton, findsOneWidget);

        await tester.tap(retryButton);

        await tester.pump();
        await tester.pumpAndSettle();

        expect(authService.watchCalls, 2);

        expect(authService.lastWatchedUid, _testUid);

        await emitProfile(
          tester,
          email: 'recovered@example.com',
        );

        expect(
          find.text('recovered@example.com'),
          findsOneWidget,
        );

        expect(
          find.text('Could not load your profile'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ProfileScreen - Saved stories', () {
    testWidgets(
      'Updates the saved stories count when favorites change',
      (tester) async {
        await pumpProfile(tester);

        expect(find.text('5'), findsOneWidget);

        favoritesProvider.updateCount(8);

        await tester.pumpAndSettle();

        expect(find.text('8'), findsOneWidget);
        expect(find.text('5'), findsNothing);

        favoritesProvider.updateCount(3);

        await tester.pumpAndSettle();

        expect(find.text('3'), findsOneWidget);
        expect(find.text('8'), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Displays zero when no stories are saved',
      (tester) async {
        favoritesProvider.updateCount(0);

        await pumpProfile(tester);

        expect(find.text('0'), findsOneWidget);

        expect(
          find.text('Saved stories'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tapping saved stories calls the favorites navigation callback',
      (tester) async {
        await pumpProfile(tester);

        expect(openFavoritesCalls, 0);

        await tester.tap(find.text('Saved stories'));

        await tester.pumpAndSettle();

        expect(openFavoritesCalls, 1);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Change photo is disabled and shows Coming soon',
      (tester) async {
        await pumpProfile(tester);

        expect(
          find.text('Coming soon'),
          findsOneWidget,
        );

        final changePhotoTile = tester.widget<ListTile>(
          find.widgetWithText(ListTile, 'Change photo'),
        );

        expect(changePhotoTile.enabled, isFalse);

        await tester.tap(find.text('Change photo'));

        await tester.pump();

        expect(find.byType(SnackBar), findsNothing);

        expect(
          find.text('Photo upload arrives in the next step.'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ProfileScreen - Sign out', () {
    testWidgets(
      'Shows a confirmation dialog before signing out',
      (tester) async {
        await pumpProfile(tester);

        expect(find.byType(AlertDialog), findsNothing);

        await openSignOutDialog(tester);

        expect(
          find.byType(AlertDialog),
          findsOneWidget,
        );

        expect(
          find.text('Sign out?'),
          findsOneWidget,
        );

        expect(
          find.text(
            'You can sign back in anytime with your email and password.',
          ),
          findsOneWidget,
        );

        expect(find.text('Cancel'), findsOneWidget);

        expect(dialogSignOutButton(), findsOneWidget);

        expect(authProvider.signOutCalls, 0);
      },
    );

    testWidgets(
      'Canceling keeps the account signed in',
      (tester) async {
        await pumpProfile(tester);

        await openSignOutDialog(tester);

        await tester.tap(find.text('Cancel'));

        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);

        expect(authProvider.signOutCalls, 0);

        expect(authProvider.isLoggedIn, isTrue);

        expect(
          find.text('Sign out'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Confirming signs the account out once',
      (tester) async {
        await pumpProfile(tester);

        await openSignOutDialog(tester);

        await tester.tap(dialogSignOutButton());

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(authProvider.signOutCalls, 1);

        expect(authProvider.isLoggedIn, isFalse);

        expect(authProvider.currentUser, isNull);

        expect(
          find.byType(AlertDialog),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Shows loading and prevents duplicate sign-out actions',
      (tester) async {
        final completer = Completer<void>();

        authProvider.signOutCompleter = completer;

        await pumpProfile(tester);

        await openSignOutDialog(tester);

        await tester.tap(dialogSignOutButton());

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(authProvider.signOutCalls, 1);

        expect(authProvider.isLoading, isTrue);

        expect(
          find.text('Signing out...'),
          findsOneWidget,
        );

        final loadingButton = tester.widget<TextButton>(
          find.widgetWithText(
            TextButton,
            'Signing out...',
          ),
        );

        expect(loadingButton.onPressed, isNull);

        expect(
          find.byType(AlertDialog),
          findsNothing,
        );

        completer.complete();

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(authProvider.signOutCalls, 1);

        expect(authProvider.isLoggedIn, isFalse);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Keeps the account signed in and shows the error when sign-out fails',
      (tester) async {
        authProvider.shouldFailSignOut = true;

        await pumpProfile(tester);

        await openSignOutDialog(tester);

        await tester.tap(dialogSignOutButton());

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 500),
        );

        expect(authProvider.signOutCalls, 1);

        expect(authProvider.isLoggedIn, isTrue);

        expect(
          find.byType(AlertDialog),
          findsNothing,
        );

        expect(
          find.text('Could not sign out. Please try again.'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ProfileScreen - Profile sync error', () {
    testWidgets(
      'Shows the profile error banner and retry clears it',
      (tester) async {
        authProvider.setProfileError(
          'Profile could not sync. Check your internet connection.',
        );

        await pumpProfile(tester);

        expect(
          find.text(
            'Profile could not sync. Check your internet connection.',
          ),
          findsOneWidget,
        );

        expect(find.text('Retry'), findsOneWidget);

        await tester.tap(find.text('Retry'));

        await tester.pumpAndSettle();

        expect(
          authProvider.retryProfileCreationCalls,
          1,
        );

        expect(
          find.text(
            'Profile could not sync. Check your internet connection.',
          ),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ProfileScreen - Responsive layout', () {
    testWidgets(
      'Works on a small phone screen without overflow',
      (tester) async {
        await pumpProfile(
          tester,
          size: const Size(320, 568),
        );

        await emitProfile(tester);

        expect(find.text('Profile'), findsOneWidget);

        expect(find.byType(ListView), findsOneWidget);

        expect(
          find.text(_testEmail),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Works on a wide tablet screen without overflow',
      (tester) async {
        await pumpProfile(
          tester,
          size: const Size(1000, 900),
        );

        await emitProfile(tester);

        expect(find.text('Profile'), findsOneWidget);

        expect(
          find.text('Saved stories'),
          findsOneWidget,
        );

        expect(find.text('Sign out'), findsOneWidget);

        expect(
          find.text(_testEmail),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}

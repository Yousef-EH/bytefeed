ByteFeed
ByteFeed is a Flutter app that shows live Hacker News stories with search, story details, cloud-synced favorites, and a user profile. It was built for the Mobile Programming (Flutter and Dart) course at the Faculty of Computer and Information, Alexandria National University.

Features
Email and password sign-up and sign-in with Firebase Authentication
Top 30 live stories from the Hacker News API, with pull-to-refresh
Search with a 400 ms debounce and a 2-character minimum. Stale responses are ignored.
Story details, with "Open original" in the external browser and a discussion fallback
Favorites saved to Cloud Firestore in real time, with swipe-to-remove and Undo
Profile with favorites count and sign-out confirmation
Skeleton loading, and empty, error, timeout, and offline states with Retry
Responsive layouts: two columns on wide screens and in landscape
Material 3 theme, Hero transitions, and AnimatedSwitcher between states
Screens
AuthGate (checks the local sign-in state)
LoginScreen and RegisterScreen
HomeScreen (Home tab, with search)
DetailsScreen (story details)
FavoritesScreen (Favorites tab)
ProfileScreen (Profile tab)
Tech Stack
Flutter 3.47.8 (stable) and Dart 3.13.7
Provider for state management
firebase_core, firebase_auth, cloud_firestore
http for the Hacker News API
url_launcher to open original articles
intl for date formatting
Project Structure
lib/core: theme, constants, and utility functions
lib/models: NewsItem and AppUser, with typed fromJson, fromMap, and toMap
lib/services: AuthService, NewsService, and FavoritesService (the data layer)
lib/providers: AuthProvider, NewsProvider, and FavoritesProvider (state)
lib/screens: auth, home, details, favorites, and profile screens
lib/widgets: shared widgets, including StateView, NewsCard, and the search field
test: unit, provider, and widget tests
Setup
Install Flutter (3.47.8 or newer) and set up an Android emulator or device.
Clone this repository and open the bytefeed folder.
Run: flutter pub get
Create a Firebase project at https://console.firebase.google.com
Authentication: enable the Email/Password provider.
Firestore Database: create a database.
Add an Android app with the package name com.example.bytefeed.
Download google-services.json and place it in android/app/.
Generate lib/firebase_options.dart with the FlutterFire CLI:
dart pub global activate flutterfire_cli
flutterfire configure
Set the Firestore security rules so each user can read and write only their own data (see Data Model below). Do not use test mode.
Run the app: flutter run
The files google-services.json and lib/firebase_options.dart contain project keys. They are excluded in .gitignore and must not be committed.

Running Tests
Standard test suite: flutter test
Live Hacker News API tests (they call the real API and are skipped by default): flutter test --dart-define=RUN_LIVE_TESTS=true test/live_api_test.dart
The last full run passed 169 tests and skipped 3 live API tests.

Manual Testing
Manual checks were run on an Android emulator. They covered sign-up and sign-in errors, multi-account favorites, offline behavior, layouts on phone, landscape, and tablet sizes, large text, keyboard handling, and tab navigation.

Data Model
users/{uid}: email, displayName, photoUrl, createdAt, favoritesCount
users/{uid}/favorites/{storyId}: id, title, url, author, time, score, commentsCount, type, savedAt
The story ID is the document ID, which prevents duplicate favorites. Security rules limit each user to their own profile and favorites.

Known Limitations
Profile photo upload is not implemented yet. The "Change photo" option is disabled.
The Home cache is kept in memory, so it refreshes when the app restarts.
Sign-in and favorites need an internet connection. Favorites already loaded can be viewed offline.
The app depends on the public Hacker News API being available.
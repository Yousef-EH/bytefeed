class AppConstants {
  AppConstants._();

  // Application information.
  static const String appName = 'ByteFeed';

  // Hacker News API.
  static const String hackerNewsBaseUrl =
      'https://hacker-news.firebaseio.com/v0';

  static const String topStoriesUrl = '$hackerNewsBaseUrl/topstories.json';

  static const String searchBaseUrl = 'https://hn.algolia.com/api/v1/search';

  static const String discussionBaseUrl = 'https://news.ycombinator.com/item';

  // Network configuration.
  static const int defaultNewsLimit = 30;

  static const Duration requestTimeout = Duration(seconds: 10);

  static const Duration authTimeout = Duration(seconds: 15);

  // Search configuration.
  static const Duration searchDebounce = Duration(milliseconds: 400);

  static const int minimumSearchLength = 2;

  // Firestore collections.
  static const String usersCollection = 'users';

  static const String favoritesCollection = 'favorites';

  // Profile image configuration.
  static const double avatarMaxWidth = 800;

  static const int avatarImageQuality = 75;

  // Responsive layout configuration.
  static const double wideScreenBreakpoint = 700;

  static const double maxFormWidth = 420;

  static const double screenPadding = 16;

  static const double cardRadius = 16;

  // Animation configuration.
  static const Duration animationDuration = Duration(
    milliseconds: 300,
  );

  // Generates the endpoint for an individual Hacker News story.
  static Uri storyUri(String id) {
    final encodedId = Uri.encodeComponent(id);

    return Uri.parse(
      '$hackerNewsBaseUrl/item/$encodedId.json',
    );
  }

  // Generates a properly encoded search URL.
  static Uri searchUri(String query) {
    return Uri.parse(searchBaseUrl).replace(
      queryParameters: {
        'query': query.trim(),
        'tags': 'story',
        'hitsPerPage': defaultNewsLimit.toString(),
      },
    );
  }

  // Generates the Hacker News discussion page.
  static Uri discussionUri(String id) {
    return Uri.parse(discussionBaseUrl).replace(
      queryParameters: {
        'id': id,
      },
    );
  }

  // Generates the Firebase Storage path for a user avatar.
  static String avatarPath(String uid) {
    return 'users/$uid/avatar.jpg';
  }
}

import 'package:intl/intl.dart';

import 'constants.dart';

class AppUtils {
  AppUtils._();

  // Converts a publication date into a readable relative time.
  static String timeAgo(DateTime dateTime, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();

    final difference = currentTime.difference(dateTime);

    if (difference.isNegative || difference.inSeconds < 60) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;

      return minutes == 1 ? '1 minute ago' : '$minutes minutes ago';
    }

    if (difference.inHours < 24) {
      final hours = difference.inHours;

      return hours == 1 ? '1 hour ago' : '$hours hours ago';
    }

    if (difference.inDays < 7) {
      final days = difference.inDays;

      return days == 1 ? '1 day ago' : '$days days ago';
    }

    if (difference.inDays < 30) {
      final weeks = difference.inDays ~/ 7;

      return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    }

    return DateFormat('MMM d, yyyy', 'en').format(
      dateTime.toLocal(),
    );
  }

  // Converts a date into a full publication date.
  static String formatDate(DateTime dateTime) {
    return DateFormat(
      'MMM d, yyyy • h:mm a',
      'en',
    ).format(dateTime.toLocal());
  }

  // Accepts only valid HTTP and HTTPS website URLs.
  static Uri? parseWebUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      return null;
    }

    final uri = Uri.tryParse(url.trim());

    if (uri == null) {
      return null;
    }

    final isWebScheme = uri.scheme == 'https' || uri.scheme == 'http';

    if (!isWebScheme || uri.host.isEmpty) {
      return null;
    }

    return uri;
  }

  // Extracts a clean website domain from a story URL.
  static String extractDomain(String? url) {
    final uri = parseWebUrl(url);

    if (uri == null) {
      return 'news.ycombinator.com';
    }

    final host = uri.host.toLowerCase();

    if (host.startsWith('www.')) {
      return host.substring(4);
    }

    return host;
  }

  // Returns the original article URL or its Hacker News discussion.
  static Uri storyLink({
    required String id,
    required String? url,
  }) {
    return parseWebUrl(url) ?? AppConstants.discussionUri(id);
  }

  // Converts large numbers into a compact format.
  static String formatNumber(int number) {
    return NumberFormat.compact(
      locale: 'en',
    ).format(number);
  }

  // Generates a fallback avatar letter from the user's email.
  static String avatarLetter(String? email) {
    final value = email?.trim() ?? '';

    if (value.isEmpty) {
      return 'B';
    }

    return String.fromCharCode(
      value.runes.first,
    ).toUpperCase();
  }

  // Checks whether an email has a reasonable basic format.
  static bool isValidEmail(String email) {
    final pattern = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    return pattern.hasMatch(email.trim());
  }
}

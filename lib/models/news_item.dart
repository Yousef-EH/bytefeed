import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils.dart';

class NewsItem {
  final String id;
  final String title;
  final String? url;
  final String author;
  final DateTime time;
  final int score;
  final int commentsCount;
  final String type;

  const NewsItem({
    required this.id,
    required this.title,
    required this.url,
    required this.author,
    required this.time,
    required this.score,
    required this.commentsCount,
    required this.type,
  });

  // Converts both Hacker News and Algolia JSON into a NewsItem.
  factory NewsItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['objectID'];

    final rawAuthor = json['by'] ?? json['author'];

    final rawTime = json['time'] ?? json['created_at_i'];

    final rawScore = json['score'] ?? json['points'];

    final rawComments = json['descendants'] ?? json['num_comments'];

    return NewsItem(
      id: _readId(rawId),
      title: _readString(
        json['title'],
        fallback: 'Untitled story',
      ),
      url: _readUrl(json['url']),
      author: _readString(
        rawAuthor,
        fallback: 'Unknown author',
      ),
      time: _readTime(rawTime),
      score: _readInteger(rawScore),
      commentsCount: _readInteger(rawComments),
      type: _readString(
        json['type'],
        fallback: 'story',
      ),
    );
  }

  // Converts a Firestore favorites document into a NewsItem.
  factory NewsItem.fromMap(Map<String, dynamic> map) {
    return NewsItem(
      id: _readId(map['id']),
      title: _readString(
        map['title'],
        fallback: 'Untitled story',
      ),
      url: _readUrl(map['url']),
      author: _readString(
        map['author'],
        fallback: 'Unknown author',
      ),
      time: _readTime(map['time']),
      score: _readInteger(map['score']),
      commentsCount: _readInteger(map['commentsCount']),
      type: _readString(
        map['type'],
        fallback: 'story',
      ),
    );
  }

  // Converts this story into a Firestore-compatible document.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'author': author,
      'time': Timestamp.fromDate(time),
      'score': score,
      'commentsCount': commentsCount,
      'type': type,
    };
  }

  // Website domain displayed on news cards.
  String get domain => AppUtils.extractDomain(url);

  // Human-readable publication time.
  String get timeAgo {
    if (time.millisecondsSinceEpoch == 0) {
      return 'Unknown time';
    }

    return AppUtils.timeAgo(time);
  }

  // Original URL or Hacker News discussion fallback.
  Uri get originalUri => AppUtils.storyLink(
        id: id,
        url: url,
      );

  // Whether this story has an external article.
  bool get hasUrl => AppUtils.parseWebUrl(url) != null;

  // Whether this item has a valid numeric Hacker News story ID.
  bool get isValid {
    final numericId = int.tryParse(id);

    return RegExp(r'^[0-9]+$').hasMatch(id) &&
        numericId != null &&
        numericId > 0 &&
        type == 'story';
  }

  // Converts an integer or string ID safely.
  static String _readId(dynamic value) {
    if (value is int) {
      return value.toString();
    }

    if (value is String) {
      return value.trim();
    }

    return '';
  }

  // Reads text while handling null and empty values.
  static String _readString(
    dynamic value, {
    required String fallback,
  }) {
    if (value is! String) {
      return fallback;
    }

    final text = value.trim();

    if (text.isEmpty) {
      return fallback;
    }

    return text;
  }

  // Reads an optional article URL.
  static String? _readUrl(dynamic value) {
    if (value is! String) {
      return null;
    }

    final url = value.trim();

    if (AppUtils.parseWebUrl(url) == null) {
      return null;
    }

    return url;
  }

  // Reads a non-negative integer defensively.
  static int _readInteger(dynamic value) {
    int? result;

    if (value is int) {
      result = value;
    } else if (value is num && value.isFinite) {
      result = value.toInt();
    } else if (value is String) {
      result = int.tryParse(value.trim());
    }

    if (result == null || result < 0) {
      return 0;
    }

    return result;
  }

  // Supports Unix seconds, Firestore Timestamp and DateTime.
  static DateTime _readTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toUtc();
    }

    if (value is DateTime) {
      return value.toUtc();
    }

    final seconds = _readInteger(value);

    // Firestore Timestamp supports dates up to year 9999.
    const maxFirestoreSeconds = 253402300799;

    if (seconds <= 0 || seconds > maxFirestoreSeconds) {
      return DateTime.fromMillisecondsSinceEpoch(
        0,
        isUtc: true,
      );
    }

    return DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
      isUtc: true,
    );
  }
}

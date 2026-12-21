import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final int favoritesCount;

  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    required this.createdAt,
    this.favoritesCount = 0,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return AppUser(
      uid: uid,
      email: (map['email'] ?? '') as String,
      displayName: map['displayName'] as String?,
      photoUrl: map['photoUrl'] as String?,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
      favoritesCount: (map['favoritesCount'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        if (displayName != null) 'displayName': displayName,
        if (photoUrl != null) 'photoUrl': photoUrl,
        'createdAt': Timestamp.fromDate(createdAt),
        'favoritesCount': favoritesCount,
      };
}
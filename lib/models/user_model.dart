import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an authenticated KASIRKU shop owner / cashier profile.
class UserModel {
  const UserModel({
    required this.uid,
    required this.email,
    required this.namaToko,
    this.alamatToko = '',
    this.photoUrl,
    required this.createdAt,
  });

  final String uid;
  final String email;
  final String namaToko;
  final String alamatToko;
  final String? photoUrl;
  final DateTime createdAt;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: (json['uid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      namaToko: (json['namaToko'] ?? 'Warung KASIRKU').toString(),
      alamatToko: (json['alamatToko'] ?? '').toString(),
      photoUrl: json['photoUrl'] as String?,
      createdAt: _parseDateTime(json['createdAt']),
    );
  }

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel.fromJson(map);

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'namaToko': namaToko,
      'alamatToko': alamatToko,
      'photoUrl': photoUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() => toJson();

  UserModel copyWith({
    String? uid,
    String? email,
    String? namaToko,
    String? alamatToko,
    String? photoUrl,
    bool clearPhotoUrl = false,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      namaToko: namaToko ?? this.namaToko,
      alamatToko: alamatToko ?? this.alamatToko,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.uid == uid &&
        other.email == email &&
        other.namaToko == namaToko &&
        other.alamatToko == alamatToko &&
        other.photoUrl == photoUrl &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(uid, email, namaToko, alamatToko, photoUrl, createdAt);
}

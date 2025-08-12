import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  final String uid;
  final String? displayName;
  final String? email;
  final String? photoURL;
  final DateTime? createdAt;

  const UserProfile({
    required this.uid,
    this.displayName,
    this.email,
    this.photoURL,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoURL': photoURL,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        uid: map['uid'] as String,
        displayName: map['displayName'] as String?,
        email: map['email'] as String?,
        photoURL: map['photoURL'] as String?,
        createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt'] as String) : null,
      );

  @override
  List<Object?> get props => [uid, displayName, email, photoURL, createdAt];
}
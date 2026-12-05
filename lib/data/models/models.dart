import 'package:equatable/equatable.dart';

/// The Google account bound to this device as the only allowed collector.
class DeviceOwner extends Equatable {
  const DeviceOwner({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  Map<String, Object?> toMap() => {
        'uid': uid,
        'email': email,
        'display_name': displayName,
        'photo_url': photoUrl,
      };

  factory DeviceOwner.fromMap(Map<String, Object?> m) => DeviceOwner(
        uid: m['uid']! as String,
        email: m['email']! as String,
        displayName: m['display_name']! as String,
        photoUrl: m['photo_url'] as String?,
      );

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl];
}

/// The person giving feedback.
class UserDetails extends Equatable {
  const UserDetails({
    required this.name,
    required this.email,
    required this.contact,
  });

  final String name;
  final String email;
  final String contact;

  static const empty = UserDetails(name: '', email: '', contact: '');

  UserDetails copyWith({String? name, String? email, String? contact}) =>
      UserDetails(
        name: name ?? this.name,
        email: email ?? this.email,
        contact: contact ?? this.contact,
      );

  @override
  List<Object?> get props => [name, email, contact];
}

enum MediaType { image, video }

enum Severity { low, medium, high, critical }

class MediaAttachment extends Equatable {
  const MediaAttachment({
    required this.localPath,
    required this.type,
    this.id,
    this.publicUri,
  });

  final int? id;

  /// Path of the picked file in app cache (used for previews).
  final String localPath;

  /// Location in shared Downloads after MediaStore export.
  final String? publicUri;
  final MediaType type;

  MediaAttachment copyWith({String? publicUri, int? id}) => MediaAttachment(
        id: id ?? this.id,
        localPath: localPath,
        type: type,
        publicUri: publicUri ?? this.publicUri,
      );

  Map<String, Object?> toMap(int feedbackId) => {
        'id': id,
        'feedback_id': feedbackId,
        'local_path': localPath,
        'public_uri': publicUri,
        'type': type.name,
      };

  factory MediaAttachment.fromMap(Map<String, Object?> m) => MediaAttachment(
        id: m['id'] as int?,
        localPath: m['local_path']! as String,
        publicUri: m['public_uri'] as String?,
        type: MediaType.values.byName(m['type']! as String),
      );

  @override
  List<Object?> get props => [id, localPath, publicUri, type];
}

/// One complete feedback record.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    required this.ownerUid,
    required this.ownerEmail,
    required this.user,
    required this.issueTitle,
    required this.description,
    required this.deviceInfo,
    required this.createdAt,
    this.severity = Severity.medium,
    this.issueDevice,
    this.media = const [],
    this.id,
  });

  final int? id;
  final String ownerUid;
  final String ownerEmail;
  final UserDetails user;
  final String issueTitle;
  final Severity severity;
  final String description;
  final String deviceInfo;

  /// Device the reporter hit the bug on, when it isn't the collecting phone.
  final String? issueDevice;
  final DateTime createdAt;
  final List<MediaAttachment> media;

  FeedbackEntry copyWith({int? id, List<MediaAttachment>? media}) =>
      FeedbackEntry(
        id: id ?? this.id,
        ownerUid: ownerUid,
        ownerEmail: ownerEmail,
        user: user,
        issueTitle: issueTitle,
        severity: severity,
        description: description,
        deviceInfo: deviceInfo,
        issueDevice: issueDevice,
        createdAt: createdAt,
        media: media ?? this.media,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'owner_uid': ownerUid,
        'owner_email': ownerEmail,
        'user_name': user.name,
        'user_email': user.email,
        'user_contact': user.contact,
        'issue_title': issueTitle,
        'severity': severity.name,
        'description': description,
        'device_info': deviceInfo,
        'issue_device': issueDevice,
        'created_at': createdAt.toIso8601String(),
      };

  factory FeedbackEntry.fromMap(
    Map<String, Object?> m, [
    List<MediaAttachment> media = const [],
  ]) =>
      FeedbackEntry(
        id: m['id'] as int?,
        ownerUid: m['owner_uid']! as String,
        ownerEmail: m['owner_email']! as String,
        user: UserDetails(
          name: m['user_name']! as String,
          email: m['user_email']! as String,
          contact: m['user_contact']! as String,
        ),
        issueTitle: m['issue_title']! as String,
        severity: Severity.values.byName(m['severity']! as String),
        description: m['description']! as String,
        deviceInfo: m['device_info']! as String,
        issueDevice: m['issue_device'] as String?,
        createdAt: DateTime.parse(m['created_at']! as String),
        media: media,
      );

  @override
  List<Object?> get props => [
        id,
        ownerUid,
        ownerEmail,
        user,
        issueTitle,
        severity,
        description,
        deviceInfo,
        issueDevice,
        createdAt,
        media,
      ];
}

import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/device_services.dart';

/// Thrown when someone other than the bound device owner signs in.
class NotDeviceOwner implements Exception {
  const NotDeviceOwner(this.ownerEmail);
  final String ownerEmail;
  @override
  String toString() =>
      'This device is registered to $ownerEmail. Only that account can collect feedback.';
}

/// Authentication + device-owner binding.
///
/// The first Google account that signs in on a fresh install becomes the
/// device owner. Any other account is signed out immediately.
class AuthRepository {
  AuthRepository(this._auth, this._db);
  final AuthService _auth;
  final DatabaseService _db;

  Future<DeviceOwner?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final owner = await _db.getOwner();
    if (owner != null && owner.uid != user.uid) {
      await _auth.signOut();
      return null;
    }
    return user;
  }

  Future<DeviceOwner> signIn() async {
    final user = await _auth.signInWithGoogle();
    final owner = await _db.getOwner();
    if (owner == null) {
      await _db.bindOwner(user);
      return user;
    }
    if (owner.uid != user.uid) {
      await _auth.signOut();
      throw NotDeviceOwner(owner.email);
    }
    return user;
  }

  Future<void> signOut() => _auth.signOut();
}

/// Persists a completed feedback entry and its media.
class FeedbackRepository {
  FeedbackRepository(this._db, this._storage, this._device, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final DatabaseService _db;
  final PublicStorageService _storage;
  final DeviceInfoService _device;
  final Uuid _uuid;

  Future<String> deviceDescription() => _device.describe();

  Future<FeedbackEntry> submit({
    required DeviceOwner owner,
    required UserDetails user,
    required String issueTitle,
    required Severity severity,
    required String description,
    required List<MediaAttachment> media,
    String? issueDevice,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(p.join(docs.path, 'media'));
    await mediaDir.create(recursive: true);

    final stored = <MediaAttachment>[];
    for (final m in media) {
      // Stable private copy (picker cache can be purged) with a random,
      // non-guessable name that leaks no user data.
      final ext = p.extension(m.localPath);
      final private = await File(m.localPath)
          .copy(p.join(mediaDir.path, '${_uuid.v4()}$ext'));
      final public = await _storage.saveToDownloads(private.path, subFolder: 'media');
      stored.add(MediaAttachment(
        localPath: private.path,
        publicUri: public,
        type: m.type,
      ));
    }

    return _db.insertFeedback(FeedbackEntry(
      ownerUid: owner.uid,
      ownerEmail: owner.email,
      user: user,
      issueTitle: issueTitle.trim(),
      severity: severity,
      description: description.trim(),
      deviceInfo: await _device.describe(),
      issueDevice: (issueDevice?.trim().isEmpty ?? true) ? null : issueDevice!.trim(),
      createdAt: DateTime.now(),
      media: stored,
    ));
  }

  Future<int> count(String ownerUid) => _db.countFeedback(ownerUid: ownerUid);
}

class ExportResult {
  const ExportResult(this.location, this.rows);
  final String location;
  final int rows;
}

/// Biometric-gated CSV export to Downloads.
class ExportRepository {
  ExportRepository(this._db, this._csv, this._storage, this._biometric);
  final DatabaseService _db;
  final CsvExportService _csv;
  final PublicStorageService _storage;
  final BiometricService _biometric;

  Future<bool> verifyOwner() =>
      _biometric.authenticate('Confirm it\'s you to export feedback data');

  Future<ExportResult> export(DeviceOwner owner) async {
    final entries = await _db.getAllFeedback(ownerUid: owner.uid);
    if (entries.isEmpty) throw const NothingToExport();
    final content = _csv.build(entries);
    final tmp = await getTemporaryDirectory();
    final name =
        'feedback_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
    final file = File(p.join(tmp.path, name));
    await file.writeAsString(content, flush: true);
    try {
      final location = await _storage.saveToDownloads(file.path);
      return ExportResult(location, entries.length);
    } finally {
      if (await file.exists()) await file.delete();
    }
  }
}

class NothingToExport implements Exception {
  const NothingToExport();
  @override
  String toString() => 'No feedback collected yet.';
}

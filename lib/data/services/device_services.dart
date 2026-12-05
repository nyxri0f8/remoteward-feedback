import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Biometric / device-credential gate (fingerprint, face, PIN, pattern).
abstract interface class BiometricService {
  Future<bool> authenticate(String reason);
}

class LocalBiometricService implements BiometricService {
  LocalBiometricService([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();
  final LocalAuthentication _auth;

  @override
  Future<bool> authenticate(String reason) async {
    if (!await _auth.isDeviceSupported()) {
      // No screen lock at all: refuse rather than silently allowing export.
      throw const BiometricUnavailable();
    }
    try {
      // biometricOnly: false -> falls back to device PIN / password.
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

class BiometricUnavailable implements Exception {
  const BiometricUnavailable();
  @override
  String toString() =>
      'Set up a screen lock (fingerprint, PIN or password) to export data.';
}

/// Short human-readable description of the collecting device.
abstract interface class DeviceInfoService {
  Future<String> describe();
}

class PlatformDeviceInfoService implements DeviceInfoService {
  final _plugin = DeviceInfoPlugin();
  String? _cache;

  @override
  Future<String> describe() async {
    if (_cache != null) return _cache!;
    if (Platform.isAndroid) {
      final a = await _plugin.androidInfo;
      return _cache =
          '${a.manufacturer} ${a.model} · Android ${a.version.release} (SDK ${a.version.sdkInt})';
    }
    if (Platform.isIOS) {
      final i = await _plugin.iosInfo;
      return _cache = '${i.utsname.machine} · ${i.systemName} ${i.systemVersion}';
    }
    return _cache = Platform.operatingSystem;
  }
}

/// Writes files into the public `Downloads/<appFolder>` directory through
/// Android's MediaStore (scoped storage, no broad storage permission).
abstract interface class PublicStorageService {
  /// Copies [sourcePath] into Downloads and returns a human-readable
  /// location plus content URI.
  Future<String> saveToDownloads(String sourcePath, {String? subFolder});
}

class MediaStoreStorageService implements PublicStorageService {
  static const appFolder = 'RemoteWardFeedback';
  bool _ready = false;

  Future<void> _ensureReady() async {
    if (_ready) return;
    await MediaStore.ensureInitialized();
    MediaStore.appFolder = appFolder;
    _ready = true;
  }

  @override
  Future<String> saveToDownloads(String sourcePath, {String? subFolder}) async {
    await _ensureReady();
    // MediaStore.saveFile deletes the temp file it is given, so hand it a copy.
    final tmpDir = await getTemporaryDirectory();
    final staged = File(p.join(tmpDir.path, 'stage', p.basename(sourcePath)));
    await staged.parent.create(recursive: true);
    await File(sourcePath).copy(staged.path);

    final relative =
        subFolder == null ? appFolder : p.join(appFolder, subFolder);
    final info = await MediaStore().saveFile(
      tempFilePath: staged.path,
      dirType: DirType.download,
      dirName: DirName.download,
      relativePath: relative,
    );
    if (info == null) {
      throw FileSystemException('Could not save to Downloads', sourcePath);
    }
    return 'Download/$relative/${info.name}';
  }
}

/// Wraps image_picker so the BLoC (not the widget) owns media acquisition.
abstract interface class MediaPickerService {
  Future<List<PickedMedia>> pickImages();
  Future<PickedMedia?> capturePhoto();
  Future<PickedMedia?> pickVideo({bool fromCamera = false});
}

class PickedMedia {
  const PickedMedia(this.path, {required this.isVideo});
  final String path;
  final bool isVideo;
}

class ImagePickerService implements MediaPickerService {
  ImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<List<PickedMedia>> pickImages() async {
    final files = await _picker.pickMultiImage(imageQuality: 85, limit: 10);
    return [for (final f in files) PickedMedia(f.path, isVideo: false)];
  }

  @override
  Future<PickedMedia?> capturePhoto() async {
    final f = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    return f == null ? null : PickedMedia(f.path, isVideo: false);
  }

  @override
  Future<PickedMedia?> pickVideo({bool fromCamera = false}) async {
    final f = await _picker.pickVideo(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );
    return f == null ? null : PickedMedia(f.path, isVideo: true);
  }
}

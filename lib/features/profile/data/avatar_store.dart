import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps the profile picture in the app's private documents folder.
///
/// The picked image is copied rather than referenced: the URI the picker hands
/// back is temporary on both platforms and would be a broken image by the next
/// launch.
class AvatarStore {
  const AvatarStore(this._picker);

  final ImagePicker _picker;

  static const _folder = 'profile';

  /// Returns the raw bytes to crop, or null if the user backed out.
  ///
  /// The picker downsizes first so a 48-megapixel photo is not decoded whole
  /// on a phone with little memory to spare.
  Future<Uint8List?> pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 1440,
      imageQuality: 90,
      preferredCameraDevice: CameraDevice.front,
    );
    return file?.readAsBytes();
  }

  /// Writes the cropped image and returns its path.
  ///
  /// Each save gets a new filename so the widget tree cannot show a stale
  /// picture from Flutter's image cache, and the previous file is removed
  /// afterwards.
  Future<String> save(Uint8List bytes, {String? replacing}) async {
    final documents = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(documents.path, _folder));
    await folder.create(recursive: true);

    final path = p.join(
      folder.path,
      'avatar_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await File(path).writeAsBytes(bytes, flush: true);

    if (replacing != null && replacing != path) {
      await _deleteQuietly(replacing);
    }

    return path;
  }

  Future<void> remove(String? path) => _deleteQuietly(path);

  Future<void> _deleteQuietly(String? path) async {
    if (path == null) return;
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // A picture that cannot be deleted is not worth interrupting the user
      // for; it will be overwritten or removed with the app.
    }
  }
}

final avatarStoreProvider = Provider<AvatarStore>(
  (ref) => AvatarStore(ImagePicker()),
);

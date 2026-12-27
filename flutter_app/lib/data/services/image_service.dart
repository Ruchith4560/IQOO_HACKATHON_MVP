import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class PreparedImage {
  const PreparedImage({
    required this.bytes,
    required this.filePath,
    required this.filename,
  });

  final Uint8List bytes;
  final String filePath;
  final String filename;

  int get sizeKb => (bytes.lengthInBytes / 1024).round();
}

class ImageService {
  ImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<PreparedImage?> pickFromCamera() => _pick(ImageSource.camera);

  Future<PreparedImage?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<PreparedImage?> _pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    if (picked == null) return null;

    final compressed = await _compressForUpload(picked.path);
    return PreparedImage(
      bytes: compressed,
      filePath: picked.path,
      filename: picked.name.endsWith('.jpg') || picked.name.endsWith('.jpeg')
          ? picked.name
          : 'scan.jpg',
    );
  }

  Future<Uint8List> _compressForUpload(String sourcePath) async {
    try {
      final result = await FlutterImageCompress.compressWithFile(
        sourcePath,
        minWidth: 1280,
        minHeight: 1280,
        quality: 82,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (result != null && result.isNotEmpty) {
        return result;
      }
    } catch (_) {
      // Fall back to original picked bytes if platform compressor fails.
    }
    return File(sourcePath).readAsBytes();
  }
}

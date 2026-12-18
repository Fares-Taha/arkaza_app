import 'dart:convert';
import 'dart:io';

class StorageService {
  Future<String> uploadImage({
    required File file,
    required String folder,
    String? fileName,
  }) async {
    final bytes = await file.readAsBytes();
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  Future<void> deleteImage(String imageString) async {
    // No external storage provider in use. Firestore image data is stored directly.
  }

  Future<List<String>> uploadMultipleImages({
    required List<File> files,
    required String folder,
  }) async {
    final urls = <String>[];
    for (final file in files) {
      final url = await uploadImage(file: file, folder: folder);
      urls.add(url);
    }
    return urls;
  }
}

import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import '../services/firebase_service.dart';

class StorageService {
  final FirebaseService _firebase = GetIt.instance<FirebaseService>();

  Future<String> uploadFile({required File file, required String path}) async {
    final ref = _firebase.storage.ref().child(path);
    await ref.putFile(
      file,
      SettableMetadata(contentType: _detectMimeType(file.path)),
    );
    return await ref.getDownloadURL();
  }

  String? _detectMimeType(String path) {
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return 'image/jpeg';
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.gif')) return 'image/gif';
    return null;
  }
}

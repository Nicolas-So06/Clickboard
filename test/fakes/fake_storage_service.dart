import 'dart:typed_data';

import 'package:clickboard/src/core/services/file_storage.dart';

/// Fake manual do [FileStorage] para testes: sem rede, registra cada chamada
/// e permite forçar falhas.
class FakeStorageService implements FileStorage {
  final List<String> deletedPaths = [];
  final List<String> uploadedPaths = [];

  /// Quando não nulo, [delete] lança esta exceção.
  Exception? errorOnDelete;

  /// Quando não nulo, [upload] lança esta exceção.
  Exception? errorOnUpload;

  @override
  Future<void> delete(String path) async {
    if (errorOnDelete != null) throw errorOnDelete!;
    deletedPaths.add(path);
  }

  @override
  Future<String> upload({
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) async {
    if (errorOnUpload != null) throw errorOnUpload!;
    uploadedPaths.add(path);
    return 'https://fake.storage/$path';
  }
}

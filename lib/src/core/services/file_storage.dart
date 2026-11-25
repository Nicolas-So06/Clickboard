import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'supabase_storage_service.dart';

/// Onde o app guarda arquivos (documentos e anexos de avisos).
///
/// Padrão Adapter: as telas e controllers falam só com esta interface; o
/// [SupabaseStorageService] adapta a API REST do Supabase a ela. Trocar de
/// serviço (por exemplo, Firebase Storage) é escrever outro adaptador, sem
/// mexer em quem usa.
abstract interface class FileStorage {
  /// Envia o arquivo e devolve a URL pública.
  Future<String> upload({
    required String path,
    required Uint8List bytes,
    String? contentType,
  });

  Future<void> delete(String path);
}

/// Armazenamento usado pelo app. Os testes trocam por um fake.
final fileStorageProvider =
    Provider<FileStorage>((ref) => SupabaseStorageService());

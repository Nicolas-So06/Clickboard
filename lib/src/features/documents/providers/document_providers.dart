import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/remote_file_service.dart';
import '../repository/document_repository.dart';

part 'document_providers.g.dart';

// O armazenamento de arquivos fica em `fileStorageProvider`
// (core/services/file_storage.dart), compartilhado com os avisos.

@Riverpod(keepAlive: true)
RemoteFileService remoteFileService(RemoteFileServiceRef ref) =>
    RemoteFileService();

@Riverpod(keepAlive: true)
DocumentRepository documentRepository(DocumentRepositoryRef ref) =>
    DocumentRepository();

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mime/mime.dart';

import '../../../core/services/file_storage.dart';
import '../../../core/services/remote_file_service.dart';
import '../../../core/services/supabase_storage_service.dart';
import '../../../models/notice_model.dart';
import '../../../providers/type_defs.dart';
import '../../../providers/utils_providers.dart';
import '../../documents/controllers/document_controller.dart'
    show safeStorageKey;
import '../../documents/providers/document_providers.dart';
import '../repository/notice_repository.dart';

const _maxAttachmentBytes = 2 * 1024 * 1024;

/// Arquivo escolhido para anexar ao aviso.
class NoticeAttachment {
  final String name;
  final Uint8List bytes;

  const NoticeAttachment({required this.name, required this.bytes});
}

/// Quanto esperar o servidor antes de avisar que algo deu errado. Sem
/// internet o Firestore espera a confirmação para sempre, e a tela ficaria
/// parada (US-03: "o app não me disse nada").
final noticeTimeoutProvider =
    Provider<Duration>((ref) => const Duration(seconds: 15));

/// Publica e retira avisos (US-03). O estado é `true` enquanto uma operação
/// está em andamento, para a tela mostrar o carregando.
final noticeControllerProvider =
    NotifierProvider<NoticeController, bool>(NoticeController.new);

class NoticeController extends Notifier<bool> {
  @override
  bool build() => false;

  NoticeRepository get _repository => ref.read(noticeRepositoryProvider);
  FileStorage get _storage => ref.read(fileStorageProvider);
  RemoteFileService get _remoteFileService =>
      ref.read(remoteFileServiceProvider);
  Duration get _timeout => ref.read(noticeTimeoutProvider);

  /// Só a coordenação altera avisos. O servidor também recusa (regras do
  /// Firestore e políticas do Storage); aqui é a resposta rápida na tela.
  bool get _isCoordinator => ref.read(myUserProvider)?.isCoordinator ?? false;

  FutureVoid publishNotice({
    required String title,
    required String message,
    NoticeAttachment? attachment,
  }) async {
    if (!_isCoordinator) {
      return left('Apenas a coordenação pode publicar avisos');
    }
    if (title.trim().isEmpty) return left('Dê um título ao aviso');
    if (message.trim().isEmpty && attachment == null) {
      return left('Escreva a mensagem ou anexe um arquivo');
    }
    if (attachment != null && attachment.bytes.length > _maxAttachmentBytes) {
      return left('O tamanho máximo do arquivo é 2 MB');
    }

    state = true;
    String? uploadedPath;
    try {
      var url = '';
      if (attachment != null) {
        uploadedPath =
            'avisos/${DateTime.now().millisecondsSinceEpoch}_${safeStorageKey(attachment.name)}';
        url = await _storage
            .upload(
              path: uploadedPath,
              bytes: attachment.bytes,
              contentType: lookupMimeType(attachment.name),
            )
            .timeout(_timeout);
      }
      await _repository
          .addNotice(Notice(
            name: title.trim(),
            message: message.trim(),
            downloadUrl: url,
            storagePath: uploadedPath ?? '',
          ))
          .timeout(_timeout);
      return right(null);
    } on StorageFailure catch (e) {
      return left('Não foi possível publicar o aviso: ${e.message}');
    } catch (_) {
      // O arquivo subiu mas o aviso não foi gravado: não deixa lixo.
      if (uploadedPath != null) {
        unawaited(_storage.delete(uploadedPath).catchError((_) {}));
      }
      return left(
          'Não foi possível publicar o aviso. Verifique sua conexão e tente de novo.');
    } finally {
      state = false;
    }
  }

  FutureVoid deleteNotice(Notice notice) async {
    if (!_isCoordinator) {
      return left('Apenas a coordenação pode retirar avisos');
    }
    state = true;
    try {
      await _repository.deleteNotice(notice.id).timeout(_timeout);
    } catch (_) {
      state = false;
      return left(
          'Não foi possível retirar o aviso "${notice.name}". Verifique sua conexão e tente de novo.');
    }
    // O aviso já saiu do mural; o anexo é limpeza e não muda a resposta.
    if (notice.storagePath.isNotEmpty) {
      try {
        await _storage.delete(notice.storagePath).timeout(_timeout);
      } catch (_) {}
    }
    state = false;
    return right(null);
  }

  FutureVoid openNotice(Notice notice) async {
    if (!notice.hasAttachment) {
      return left('Este aviso não tem arquivo anexado');
    }
    try {
      await _remoteFileService.open(notice.downloadUrl,
          fileName: '${notice.name}.pdf');
      return right(null);
    } catch (e) {
      return left('Não foi possível abrir o arquivo do aviso');
    }
  }

  FutureEither<String> downloadNotice(Notice notice) async {
    if (!notice.hasAttachment) {
      return left('Este aviso não tem arquivo anexado');
    }
    try {
      final destination = await _remoteFileService.download(notice.downloadUrl,
          fileName: '${notice.name}.pdf');
      return right(destination);
    } catch (e) {
      return left('Não foi possível baixar o arquivo do aviso');
    }
  }
}

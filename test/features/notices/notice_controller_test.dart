import 'dart:async';
import 'dart:typed_data';

import 'package:clickboard/src/core/services/file_storage.dart';
import 'package:clickboard/src/core/services/supabase_storage_service.dart';
import 'package:clickboard/src/features/dashboard/controllers/notice_controller.dart';
import 'package:clickboard/src/features/dashboard/repository/notice_repository.dart';
import 'package:clickboard/src/models/notice_model.dart';
import 'package:clickboard/src/models/student_model.dart';
import 'package:clickboard/src/providers/utils_providers.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_storage_service.dart';

Student _user({required bool coordenacao}) => Student(
      name: 'Ana',
      roll: 'N/A',
      reg: '',
      email: 'ana@catolicasc.edu.br',
      dept: 'N/A',
      session: 'N/A',
      uid: 'uid-ana',
      isAdmin: coordenacao,
    );

/// Repositório que nunca responde: simula a rede caída, quando o Firestore
/// fica esperando o servidor confirmar a gravação.
class _HangingNoticeRepository extends NoticeRepository {
  _HangingNoticeRepository() : super(firestore: FakeFirebaseFirestore());

  @override
  Future<String> addNotice(Notice notice) => Completer<String>().future;

  @override
  Future<void> deleteNotice(String id) => Completer<void>().future;
}

class _Setup {
  final ProviderContainer container;
  final FakeFirebaseFirestore firestore;
  final FakeStorageService storage;

  _Setup(this.container, this.firestore, this.storage);

  NoticeController get controller =>
      container.read(noticeControllerProvider.notifier);

  Future<int> noticesCount() async =>
      (await firestore.collection('Notices').get()).docs.length;
}

_Setup _setup({
  required bool coordenacao,
  NoticeRepository? repository,
  FakeStorageService? storage,
}) {
  final firestore = FakeFirebaseFirestore();
  final fakeStorage = storage ?? FakeStorageService();
  final container = ProviderContainer(overrides: [
    noticeRepositoryProvider.overrideWithValue(
        repository ?? NoticeRepository(firestore: firestore)),
    fileStorageProvider.overrideWithValue(fakeStorage),
    noticeTimeoutProvider.overrideWithValue(const Duration(milliseconds: 50)),
  ]);
  container.read(myUserProvider.notifier).update(_user(coordenacao: coordenacao));
  addTearDown(container.dispose);
  return _Setup(container, firestore, fakeStorage);
}

final _pdf = NoticeAttachment(
    name: 'Calendário de provas.pdf', bytes: Uint8List.fromList([1, 2, 3]));

void main() {
  group('publicar aviso (US-03)', () {
    test('coordenação publica aviso com mensagem', () async {
      final s = _setup(coordenacao: true);

      final result = await s.controller.publishNotice(
          title: 'Prova adiada', message: 'Fica para sexta.');

      expect(result.isRight(), isTrue);
      expect(await s.noticesCount(), 1);
    });

    test('coordenação publica aviso com PDF: anexo vai para o storage',
        () async {
      final s = _setup(coordenacao: true);

      final result = await s.controller
          .publishNotice(title: 'Calendário', message: '', attachment: _pdf);

      expect(result.isRight(), isTrue);
      expect(s.storage.uploadedPaths.single, startsWith('avisos/'));
      final doc = (await s.firestore.collection('Notices').get()).docs.single;
      expect(doc.data()['url'], startsWith('https://fake.storage/avisos/'));
    });

    test('aluno não publica: recebe o motivo e nada é gravado', () async {
      final s = _setup(coordenacao: false);

      final result = await s.controller
          .publishNotice(title: 'Falso', message: 'x', attachment: _pdf);

      expect(result.getLeft().toNullable(),
          'Apenas a coordenação pode publicar avisos');
      expect(await s.noticesCount(), 0);
      expect(s.storage.uploadedPaths, isEmpty);
    });

    test('sem título: pede o título antes de enviar', () async {
      final s = _setup(coordenacao: true);

      final result =
          await s.controller.publishNotice(title: '   ', message: 'texto');

      expect(result.getLeft().toNullable(), 'Dê um título ao aviso');
      expect(await s.noticesCount(), 0);
    });

    test('sem mensagem e sem anexo: avisa o que falta', () async {
      final s = _setup(coordenacao: true);

      final result =
          await s.controller.publishNotice(title: 'Aviso', message: '  ');

      expect(result.getLeft().toNullable(),
          'Escreva a mensagem ou anexe um arquivo');
    });

    test('anexo maior que 2 MB é recusado antes de enviar', () async {
      final s = _setup(coordenacao: true);
      final grande = NoticeAttachment(
          name: 'grande.pdf', bytes: Uint8List(2 * 1024 * 1024 + 1));

      final result = await s.controller
          .publishNotice(title: 'Aviso', message: '', attachment: grande);

      expect(result.getLeft().toNullable(), 'O tamanho máximo do arquivo é 2 MB');
      expect(s.storage.uploadedPaths, isEmpty);
    });

    test('storage recusa: mensagem clara e nenhum aviso pela metade',
        () async {
      final storage = FakeStorageService()
        ..errorOnUpload = const StorageFailure(
            'Você não tem permissão para alterar documentos',
            statusCode: 403);
      final s = _setup(coordenacao: true, storage: storage);

      final result = await s.controller
          .publishNotice(title: 'Aviso', message: '', attachment: _pdf);

      expect(result.getLeft().toNullable(),
          'Não foi possível publicar o aviso: Você não tem permissão para alterar documentos');
      expect(await s.noticesCount(), 0);
    });

    // "O app não me disse nada": sem internet o Firestore espera para sempre;
    // a tela não pode ficar parada.
    test('servidor não responde: devolve erro em vez de travar', () async {
      final s = _setup(
          coordenacao: true, repository: _HangingNoticeRepository());

      final result = await s.controller
          .publishNotice(title: 'Aviso', message: 'texto');

      expect(result.getLeft().toNullable(),
          'Não foi possível publicar o aviso. Verifique sua conexão e tente de novo.');
    });

    test('falha ao gravar depois do upload apaga o anexo enviado', () async {
      final s = _setup(
          coordenacao: true, repository: _HangingNoticeRepository());

      await s.controller
          .publishNotice(title: 'Aviso', message: '', attachment: _pdf);

      expect(s.storage.deletedPaths, s.storage.uploadedPaths,
          reason: 'o arquivo não pode ficar órfão no storage');
    });
  });

  group('retirar aviso (US-03)', () {
    Future<Notice> publicado(_Setup s, {NoticeAttachment? attachment}) async {
      await s.controller
          .publishNotice(title: 'Saiu errado', message: 'x', attachment: attachment);
      final doc = (await s.firestore.collection('Notices').get()).docs.single;
      return Notice.fromSnapshot(doc);
    }

    test('coordenação retira o aviso e o anexo', () async {
      final s = _setup(coordenacao: true);
      final notice = await publicado(s, attachment: _pdf);

      final result = await s.controller.deleteNotice(notice);

      expect(result.isRight(), isTrue);
      expect(await s.noticesCount(), 0);
      expect(s.storage.deletedPaths, [notice.storagePath]);
    });

    test('aluno não retira: recebe o motivo e o aviso continua', () async {
      final coord = _setup(coordenacao: true);
      final notice = await publicado(coord);
      coord.container
          .read(myUserProvider.notifier)
          .update(_user(coordenacao: false));

      final result = await coord.controller.deleteNotice(notice);

      expect(result.getLeft().toNullable(),
          'Apenas a coordenação pode retirar avisos');
      expect(await coord.noticesCount(), 1);
    });

    test('anexo não apagado não impede retirar o aviso', () async {
      final s = _setup(coordenacao: true);
      final notice = await publicado(s, attachment: _pdf);
      s.storage.errorOnDelete = Exception('rede');

      final result = await s.controller.deleteNotice(notice);

      expect(result.isRight(), isTrue,
          reason: 'para a turma o que importa é o aviso sumir');
      expect(await s.noticesCount(), 0);
    });

    test('servidor não responde: devolve erro em vez de travar', () async {
      final s = _setup(
          coordenacao: true, repository: _HangingNoticeRepository());

      final result = await s.controller
          .deleteNotice(Notice(id: 'n1', name: 'Saiu errado'));

      expect(result.getLeft().toNullable(),
          'Não foi possível retirar o aviso "Saiu errado". Verifique sua conexão e tente de novo.');
    });
  });
}

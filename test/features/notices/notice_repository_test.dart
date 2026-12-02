import 'package:clickboard/src/features/dashboard/repository/notice_repository.dart';
import 'package:clickboard/src/models/notice_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late NoticeRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = NoticeRepository(firestore: firestore);
  });

  group('Notice (modelo)', () {
    test('lê avisos antigos, que só tinham título e arquivo', () async {
      await firestore.collection('Notices').doc('antigo').set({
        'title': 'Calendário',
        'url': 'https://arquivo/calendario.pdf',
        'createdAt': Timestamp.fromDate(DateTime(2026, 3, 1)),
      });

      final notice = (await repository.getAllNotices()).single;

      expect(notice.name, 'Calendário');
      expect(notice.message, '');
      expect(notice.storagePath, '');
      expect(notice.hasAttachment, isTrue);
    });

    test('aviso só com mensagem não tem anexo', () {
      final notice = Notice(name: 'Prova adiada', message: 'Fica para sexta.');

      expect(notice.hasAttachment, isFalse);
    });
  });

  group('NoticeRepository', () {
    test('publicar grava título, mensagem e anexo', () async {
      final id = await repository.addNotice(Notice(
        name: 'Prova adiada',
        message: 'A prova de quinta fica para sexta.',
        downloadUrl: 'https://fake/avisos/prova.pdf',
        storagePath: 'avisos/prova.pdf',
      ));

      final saved = await firestore.collection('Notices').doc(id).get();
      expect(saved.data()!['title'], 'Prova adiada');
      expect(saved.data()!['message'], 'A prova de quinta fica para sexta.');
      expect(saved.data()!['storagePath'], 'avisos/prova.pdf');
    });

    test('retirar apaga o aviso', () async {
      final id = await repository.addNotice(Notice(name: 'Errado'));

      await repository.deleteNotice(id);

      final doc = await firestore.collection('Notices').doc(id).get();
      expect(doc.exists, isFalse);
    });

    // "Ninguém recebeu": a lista do aluno precisa mudar sozinha quando a
    // coordenação publica ou retira, sem reabrir o app.
    test('a lista em tempo real recebe o aviso novo e perde o retirado',
        () async {
      final stream = repository.watchNotices();
      final emitted = <List<String>>[];
      final sub = stream.listen((l) => emitted.add(l.map((n) => n.name).toList()));
      addTearDown(sub.cancel);

      final id = await repository.addNotice(Notice(name: 'Aula cancelada'));
      await Future<void>.delayed(Duration.zero);
      await repository.deleteNotice(id);
      await Future<void>.delayed(Duration.zero);

      expect(emitted, containsAllInOrder([
        ['Aula cancelada'],
        <String>[],
      ]));
    });
  });
}

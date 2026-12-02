import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firebase_constants.dart';
import '../../../core/utils/list_extensions.dart';
import '../../../models/notice_model.dart';

class NoticeRepository {
  final FirebaseFirestore _firestore;

  NoticeRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notices =>
      _firestore.collection(FirebaseConstants.noticesCollection);

  List<Notice> _sorted(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      snapshot.docs
          .map(Notice.fromSnapshot)
          .toList()
          .sortedByDateDesc((notice) => notice.timeCreated);

  Future<List<Notice>> getAllNotices() async => _sorted(await _notices.get());

  /// Lista que se atualiza sozinha quando a coordenação publica ou retira
  /// um aviso (US-03: o aluno recebe sem reabrir o app).
  Stream<List<Notice>> watchNotices() => _notices.snapshots().map(_sorted);

  /// Publica o aviso e devolve o id gerado.
  Future<String> addNotice(Notice notice) async =>
      (await _notices.add(notice.toJson())).id;

  Future<void> deleteNotice(String id) => _notices.doc(id).delete();
}

/// Repositório de avisos. Os testes trocam por um com Firestore em memória.
final noticeRepositoryProvider =
    Provider<NoticeRepository>((ref) => NoticeRepository());

/// Avisos em tempo real para o mural.
final noticesStreamProvider = StreamProvider.autoDispose<List<Notice>>(
    (ref) => ref.watch(noticeRepositoryProvider).watchNotices());

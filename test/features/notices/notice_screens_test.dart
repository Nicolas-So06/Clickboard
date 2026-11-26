import 'package:clickboard/src/core/services/file_storage.dart';
import 'package:clickboard/src/features/dashboard/controllers/carousel_controller.dart'
    as carousel;
import 'package:clickboard/src/features/dashboard/controllers/notice_controller.dart';
import 'package:clickboard/src/features/dashboard/repository/notice_repository.dart';
import 'package:clickboard/src/features/dashboard/screens/dashboard.dart';
import 'package:clickboard/src/features/dashboard/screens/widgets/notice_tile.dart';
import 'package:clickboard/src/features/dashboard/screens/widgets/publish_notice_sheet.dart';
import 'package:clickboard/src/models/notice_model.dart';
import 'package:clickboard/src/models/student_model.dart';
import 'package:clickboard/src/providers/utils_providers.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_storage_service.dart';

// O carrossel real usa o Firebase Storage no construtor.
class _NoCarousel extends Notifier<List<Image>> implements carousel.CarouselController {
  @override
  List<Image> build() => [];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

Student _user({required bool coordenacao}) => Student(
      name: 'Ana Souza',
      roll: 'N/A',
      reg: '',
      email: 'ana@catolicasc.edu.br',
      dept: 'N/A',
      session: 'N/A',
      uid: 'uid-ana',
      isAdmin: coordenacao,
    );

Future<FakeFirebaseFirestore> _pump(WidgetTester tester, Widget home,
    {required bool coordenacao}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final firestore = FakeFirebaseFirestore();
  final container = ProviderContainer(overrides: [
    noticeRepositoryProvider
        .overrideWithValue(NoticeRepository(firestore: firestore)),
    fileStorageProvider.overrideWithValue(FakeStorageService()),
    noticeTimeoutProvider.overrideWithValue(const Duration(seconds: 1)),
    carousel.carouselControllerProvider.overrideWith(_NoCarousel.new),
    carousel.carouselFutureProvider().overrideWith((ref) async {}),
  ]);
  addTearDown(container.dispose);
  container.read(myUserProvider.notifier).update(_user(coordenacao: coordenacao));
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(home: Scaffold(body: home)),
  ));
  await tester.pump(const Duration(seconds: 1));
  return firestore;
}

void main() {
  group('Mural (US-03)', () {
    testWidgets('coordenação vê "Novo aviso"', (tester) async {
      await _pump(tester, const Dashboard(), coordenacao: true);

      expect(find.text('Novo aviso'), findsOneWidget);
    });

    testWidgets('aluno não vê "Novo aviso"', (tester) async {
      await _pump(tester, const Dashboard(), coordenacao: false);

      expect(find.text('Novo aviso'), findsNothing);
    });

    testWidgets('aviso publicado aparece no mural sem recarregar',
        (tester) async {
      final firestore =
          await _pump(tester, const Dashboard(), coordenacao: false);
      expect(find.text('Nenhum aviso por enquanto'), findsOneWidget);

      await NoticeRepository(firestore: firestore)
          .addNotice(Notice(name: 'Aula cancelada', message: 'Sem aula hoje.'));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Aula cancelada'), findsOneWidget);
    });
  });

  group('Formulário de novo aviso', () {
    testWidgets('sem título: mostra o erro e continua aberto', (tester) async {
      await _pump(tester, const PublishNoticeSheet(), coordenacao: true);

      await tester.enterText(
          find.byKey(const ValueKey('notice-message')), 'Texto do aviso');
      await tester.tap(find.text('Publicar aviso'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Dê um título ao aviso'), findsOneWidget);
      expect(find.text('Texto do aviso'), findsOneWidget,
          reason: 'o que foi digitado não pode se perder');
    });

    testWidgets('publicar grava o aviso', (tester) async {
      final firestore =
          await _pump(tester, const PublishNoticeSheet(), coordenacao: true);

      await tester.enterText(
          find.byKey(const ValueKey('notice-title')), 'Prova adiada');
      await tester.enterText(
          find.byKey(const ValueKey('notice-message')), 'Fica para sexta.');
      await tester.tap(find.text('Publicar aviso'));
      await tester.pump(const Duration(milliseconds: 300));

      final docs = (await firestore.collection('Notices').get()).docs;
      expect(docs.single.data()['title'], 'Prova adiada');
      expect(find.byKey(const ValueKey('notice-error')), findsNothing);
    });
  });

  group('Retirar aviso', () {
    final notice = Notice(id: 'n1', name: 'Saiu errado', message: 'x');

    testWidgets('aluno não vê a opção de retirar', (tester) async {
      await _pump(tester, NoticeDetailsSheet(notice: notice),
          coordenacao: false);

      expect(find.text('Retirar aviso do mural'), findsNothing);
      expect(find.text('Saiu errado'), findsOneWidget);
    });

    testWidgets('coordenação confirma e o aviso sai do mural', (tester) async {
      final firestore = await _pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showNoticeDetails(context, notice),
              child: const Text('abrir'),
            ),
          ),
          coordenacao: true);
      await firestore.collection('Notices').doc('n1').set({'title': 'Saiu errado'});

      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retirar aviso do mural'));
      await tester.pumpAndSettle();
      expect(find.text('Retirar este aviso?'), findsOneWidget,
          reason: 'retirar pede confirmação');
      await tester.tap(find.text('Retirar'));
      await tester.pumpAndSettle();

      expect((await firestore.collection('Notices').doc('n1').get()).exists,
          isFalse);
      expect(find.text('Aviso retirado do mural'), findsOneWidget);
    });
  });
}

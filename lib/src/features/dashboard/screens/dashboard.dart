import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/common_widgets/fx/app_page.dart';
import '../../../core/common_widgets/fx/reveal_in.dart';
import '../../../core/common_widgets/sliver_message.dart';
import '../../../core/design/app_tokens.dart';
import '../../../providers/utils_providers.dart';
import '../controllers/carousel_controller.dart';
import '../repository/notice_repository.dart';
import 'widgets/notice_tile.dart';
import 'widgets/publish_notice_sheet.dart';

class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Em tempo real: aviso publicado ou retirado aparece/some para a turma
    // sem reabrir o app (US-03).
    final noticesAsync = ref.watch(noticesStreamProvider);
    var carouselFuture = ref.watch(carouselFutureProvider());
    List<Image> carouselImages = ref.read(carouselControllerProvider);
    final user = ref.watch(myUserProvider);
    final firstName = (user?.name ?? '').trim().split(' ').first;
    final isCoordinator = user?.isCoordinator ?? false;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: !isCoordinator
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 84),
              child: FloatingActionButton.extended(
                key: const ValueKey('new-notice'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final published = await showPublishNoticeSheet(context);
                  if (published == true) {
                    messenger.showSnackBar(const SnackBar(
                      content: Text('Aviso publicado para a turma'),
                      backgroundColor: Colors.green,
                    ));
                  }
                },
                backgroundColor: AppTokens.primary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.campaign_rounded),
                label: const Text('Novo aviso',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(noticesStreamProvider.future),
        child: CustomScrollView(
          slivers: [
            SliverContent(
              sliver: SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: PageHeader(
                    eyebrow: 'Mural da coordenação',
                    title: firstName.isEmpty ? 'Olá!' : 'Olá,',
                    highlight: firstName.isEmpty ? null : firstName,
                    subtitle: 'Os avisos mais recentes da Católica SC.',
                  ),
                ),
              ),
            ),
            SliverContent(
              sliver: SliverToBoxAdapter(
                child: carouselFuture.maybeWhen(
                  data: (_) => carouselImages.isEmpty
                      ? const SizedBox()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: CarouselSlider.builder(
                            itemCount: carouselImages.length,
                            itemBuilder: (context, index, _) => Container(
                              clipBehavior: Clip.antiAlias,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                    AppTokens.radiusLg),
                                border: Border.all(color: AppTokens.border),
                              ),
                              child: carouselImages[index],
                            ),
                            options: CarouselOptions(
                              enlargeCenterPage: true,
                              autoPlay: true,
                              autoPlayCurve: AppTokens.easeOut,
                              autoPlayAnimationDuration:
                                  const Duration(milliseconds: 900),
                            ),
                          ),
                        ),
                  orElse: () => const SizedBox(),
                ),
              ),
            ),
            SliverContent(
              sliver: noticesAsync.when(
                data: (notices) {
                  if (notices.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.campaign_outlined,
                        title: 'Nenhum aviso por enquanto',
                        message:
                            'Quando a coordenação publicar algo, aparece aqui.',
                      ),
                    );
                  }
                  return SliverList.builder(
                    itemCount: notices.length,
                    itemBuilder: (context, index) => RevealIn(
                      delay: Duration(milliseconds: 60 * index.clamp(0, 8)),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: NoticeTile(notice: notices[index]),
                      ),
                    ),
                  );
                },
                error: (error, stackTrace) => const SliverMessage(
                    'Não foi possível carregar os avisos'),
                loading: () =>
                    const SliverToBoxAdapter(child: SkeletonList()),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }
}

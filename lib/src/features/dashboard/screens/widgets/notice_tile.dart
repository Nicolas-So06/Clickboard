import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/common_widgets/fx/app_page.dart';
import '../../../../core/common_widgets/fx/hover_card.dart';
import '../../../../core/design/app_tokens.dart';
import '../../../../core/utils/utils.dart';
import '../../../../models/notice_model.dart';
import '../../../../providers/utils_providers.dart';
import '../../controllers/notice_controller.dart';

String _formatDate(DateTime? date) =>
    date == null ? 'Sem data' : DateFormat('dd/MM/yyyy').format(date);

class NoticeTile extends ConsumerWidget {
  const NoticeTile({super.key, required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final created = notice.timeCreated;
    final isNew =
        created != null && DateTime.now().difference(created).inDays < 3;
    return HoverCard(
      onTap: () => showNoticeDetails(context, notice),
      child: Row(
        children: [
          IconBubble(
              icon: notice.hasAttachment
                  ? Icons.picture_as_pdf_rounded
                  : Icons.campaign_rounded),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notice.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppTokens.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3),
                ),
                if (notice.message.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    notice.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTokens.textMuted, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 13, color: AppTokens.textFaint),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(created),
                      style: const TextStyle(
                          color: AppTokens.textMuted, fontSize: 12),
                    ),
                    if (isNew) ...[
                      const SizedBox(width: 8),
                      const _NewBadge(),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTokens.textFaint),
        ],
      ),
    );
  }
}

/// Detalhes do aviso: mensagem completa, arquivo e, para a coordenação, a
/// opção de retirar o aviso do mural.
Future<void> showNoticeDetails(BuildContext context, Notice notice) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => NoticeDetailsSheet(notice: notice),
  );
}

class NoticeDetailsSheet extends ConsumerWidget {
  const NoticeDetailsSheet({super.key, required this.notice});

  final Notice notice;

  Future<void> _confirmAndDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Retirar este aviso?'),
        content: Text(
            '"${notice.name}" some do mural de todos os alunos. Não dá para desfazer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTokens.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Retirar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result =
        await ref.read(noticeControllerProvider.notifier).deleteNotice(notice);
    result.fold(
      (error) => messenger.showSnackBar(SnackBar(
        content: Text(error),
        backgroundColor: SnackBarType.error.backgroundColor,
      )),
      (_) {
        navigator.pop();
        messenger.showSnackBar(const SnackBar(
          content: Text('Aviso retirado do mural'),
          backgroundColor: Colors.green,
        ));
      },
    );
  }

  Future<void> _run(BuildContext context,
      Future<dynamic> Function() action, String? success) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await action();
    result.fold(
      (error) => messenger.showSnackBar(SnackBar(
          content: Text('$error'),
          backgroundColor: SnackBarType.error.backgroundColor)),
      (value) {
        if (success != null) {
          messenger.showSnackBar(SnackBar(
              content: Text('$success $value'), backgroundColor: Colors.green));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCoordinator = ref.watch(myUserProvider)?.isCoordinator ?? false;
    final busy = ref.watch(noticeControllerProvider);
    final controller = ref.read(noticeControllerProvider.notifier);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(notice.name,
                  style: const TextStyle(
                      color: AppTokens.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(_formatDate(notice.timeCreated),
                  style: const TextStyle(
                      color: AppTokens.textMuted, fontSize: 12.5)),
              if (notice.message.isNotEmpty) ...[
                const SizedBox(height: 16),
                SelectableText(notice.message,
                    style: const TextStyle(
                        color: AppTokens.text, fontSize: 15, height: 1.5)),
              ],
              if (notice.hasAttachment) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _run(
                            context, () => controller.openNotice(notice), null),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Abrir arquivo'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _run(
                            context,
                            () => controller.downloadNotice(notice),
                            'Arquivo salvo em'),
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Baixar'),
                      ),
                    ),
                  ],
                ),
              ],
              if (isCoordinator) ...[
                const SizedBox(height: 22),
                const Divider(color: AppTokens.border),
                TextButton.icon(
                  key: const ValueKey('notice-delete'),
                  onPressed: busy ? null : () => _confirmAndDelete(context, ref),
                  style: TextButton.styleFrom(foregroundColor: AppTokens.danger),
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.delete_outline_rounded),
                  label: const Text('Retirar aviso do mural'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        gradient: AppTokens.brandButton,
        borderRadius: BorderRadius.circular(99),
      ),
      child: const Text('NOVO',
          style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: .6)),
    );
  }
}

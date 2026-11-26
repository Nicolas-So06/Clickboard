import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/common_widgets/fx/app_page.dart';
import '../../../../core/common_widgets/fx/gradient_button.dart';
import '../../../../core/design/app_tokens.dart';
import '../../controllers/notice_controller.dart';

/// Abre o formulário de novo aviso. Devolve `true` se o aviso foi publicado.
Future<bool?> showPublishNoticeSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const PublishNoticeSheet(),
  );
}

class PublishNoticeSheet extends ConsumerStatefulWidget {
  const PublishNoticeSheet({super.key});

  @override
  ConsumerState<PublishNoticeSheet> createState() => _PublishNoticeSheetState();
}

class _PublishNoticeSheetState extends ConsumerState<PublishNoticeSheet> {
  final _title = TextEditingController();
  final _message = TextEditingController();
  NoticeAttachment? _attachment;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      withData: true,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final file = result?.files.single;
    if (file?.bytes == null) return;
    setState(() {
      _attachment = NoticeAttachment(name: file!.name, bytes: file.bytes!);
      _error = null;
    });
  }

  Future<void> _publish() async {
    setState(() => _error = null);
    final result = await ref.read(noticeControllerProvider.notifier).publishNotice(
          title: _title.text,
          message: _message.text,
          attachment: _attachment,
        );
    if (!mounted) return;
    result.fold(
      // O formulário fica aberto com o que foi digitado, para tentar de novo.
      (error) => setState(() => _error = error),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final publishing = ref.watch(noticeControllerProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                IconBubble(icon: Icons.campaign_rounded, size: 40),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Novo aviso para a turma',
                      style: TextStyle(
                          color: AppTokens.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              key: const ValueKey('notice-title'),
              controller: _title,
              enabled: !publishing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título',
                prefixIcon: Icon(Icons.title_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('notice-message'),
              controller: _message,
              enabled: !publishing,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Mensagem',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            if (_attachment == null)
              OutlinedButton.icon(
                onPressed: publishing ? null : _pickFile,
                icon: const Icon(Icons.attach_file_rounded),
                label: const Text('Anexar arquivo (opcional, até 2 MB)'),
              )
            else
              InputChip(
                avatar: const Icon(Icons.insert_drive_file_rounded, size: 18),
                label: Text(_attachment!.name, overflow: TextOverflow.ellipsis),
                onDeleted:
                    publishing ? null : () => setState(() => _attachment = null),
              ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                key: const ValueKey('notice-error'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTokens.danger.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  border: Border.all(
                      color: AppTokens.danger.withValues(alpha: .4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: Color(0xFFFFB4BD), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_error!,
                          style: const TextStyle(
                              color: Color(0xFFFFB4BD), fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            GradientButton(
              label: 'Publicar aviso',
              icon: Icons.send_rounded,
              loading: publishing,
              onPressed: _publish,
            ),
          ],
        ),
      ),
    );
  }
}

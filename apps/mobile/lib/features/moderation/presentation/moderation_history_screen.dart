import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/theme/app_theme.dart';

class ModerationHistoryScreen extends ConsumerWidget {
  const ModerationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final query = AppQuery('moderation_history');
    final async = ref.watch(appQueryProvider(query));
    final data = async.value is Map
        ? Map<String, dynamic>.from(async.value as Map)
        : const <String, dynamic>{};
    final items = [
      for (final item in (data['items'] as List? ?? const []))
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    final templates = [
      for (final item in (data['templates'] as List? ?? const []))
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    final score = (data['violation_score'] as num?)?.toInt() ?? 0;
    final level = data['violation_level']?.toString() ?? 'düşük';

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Moderasyon geçmişi'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(appQueryProvider(query)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, color: colors.accent, size: 21),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Mesaj gönderiminde engellenen içerikler burada görünür. '
                      'Bir kayda itiraz edebilir, inceleme durumunu takip edebilirsin.',
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (score > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.warning.withValues(alpha: .3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.trending_up_rounded, color: colors.warning, size: 18),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Son 90 günde tekrar ihlal puanı: $score · $level',
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (async.isLoading && items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (async.hasError && items.isEmpty)
              _MessageCard(
                icon: Icons.cloud_off_rounded,
                text: appErrorText(async.error!),
              )
            else if (items.isEmpty)
              const _MessageCard(
                icon: Icons.verified_user_outlined,
                text: 'Moderasyon kaydın yok. Topluluk kurallarına uyduğun için teşekkürler.',
              )
            else
              for (final item in items) ...[
                _ModerationCard(
                  item: item,
                  onAppeal: () => _appeal(context, ref, item, templates),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _appeal(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> item,
    List<Map<String, dynamic>> templates,
  ) async {
    final alertId = item['id']?.toString() ?? '';
    if (alertId.isEmpty) return;
    final category = item['category']?.toString() ?? '';
    final suggestions = templates.where((template) {
      final templateCategory = template['category']?.toString() ?? '*';
      return templateCategory == '*' || templateCategory == category;
    }).toList();
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AppealSheet(
        templates: suggestions,
        onSubmit: (body) async {
          try {
            await ref.read(appApiProvider).call('moderation_appeal', {
              'alert_id': alertId,
              'body': body,
            });
            return null;
          } catch (error) {
            return appErrorText(error);
          }
        },
      ),
    );
    if (done == true) {
      ref.invalidate(appQueryProvider(AppQuery('moderation_history')));
    }
  }
}

class _ModerationCard extends StatelessWidget {
  const _ModerationCard({required this.item, required this.onAppeal});

  final Map<String, dynamic> item;
  final VoidCallback onAppeal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final severity = item['severity']?.toString() ?? 'high';
    final tone = switch (severity) {
      'critical' => colors.error,
      'medium' => colors.warning,
      _ => colors.error,
    };
    final appeal = item['appeal'] is Map
        ? Map<String, dynamic>.from(item['appeal'] as Map)
        : const <String, dynamic>{};
    final appealStatus = appeal['status']?.toString() ?? '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  item['category']?.toString() ?? 'Moderasyon kaydı',
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _date(item['created_at']),
                style: context.text.labelSmall?.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item['excerpt']?.toString().trim().isNotEmpty == true
                ? item['excerpt'].toString()
                : 'İçerik ayrıntısı gösterilmiyor.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _tag(context, item['source']?.toString() ?? 'mesaj'),
              _tag(context, item['status']?.toString() == 'resolved' ? 'kapatıldı' : 'açık'),
              if (appealStatus.isNotEmpty)
                _tag(
                  context,
                  appealStatus == 'pending'
                      ? 'itiraz inceleniyor'
                      : appealStatus == 'approved'
                      ? 'itiraz kabul edildi'
                      : 'itiraz reddedildi',
                ),
              if (item['response_minutes'] is num)
                _tag(
                  context,
                  'yanıt ${(item['response_minutes'] as num).toInt()} dk',
                ),
            ],
          ),
          if (appeal['reviewer_note']?.toString().trim().isNotEmpty == true) ...[
            const SizedBox(height: 9),
            Text(
              'İnceleme notu: ${appeal['reviewer_note']}',
              style: context.text.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
          if (appeal.isEmpty) ...[
            const SizedBox(height: 11),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onAppeal,
                icon: const Icon(Icons.gavel_rounded, size: 16),
                label: const Text('İtiraz et'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tag(BuildContext context, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: context.colors.background,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: context.colors.border),
    ),
    child: Text(
      text,
      style: context.text.labelSmall?.copyWith(color: context.colors.textSecondary),
    ),
  );

  String _date(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(date.day)}.${two(date.month)}.${date.year} ${two(date.hour)}:${two(date.minute)}';
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: context.colors.border),
    ),
    child: Column(
      children: [
        Icon(icon, color: context.colors.textSecondary, size: 32),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(
            color: context.colors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

class _AppealSheet extends StatefulWidget {
  const _AppealSheet({
    required this.onSubmit,
    required this.templates,
  });
  final Future<String?> Function(String body) onSubmit;
  final List<Map<String, dynamic>> templates;

  @override
  State<_AppealSheet> createState() => _AppealSheetState();
}

class _AppealSheetState extends State<_AppealSheet> {
  final _controller = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final body = _controller.text.trim();
    if (body.length < 10) {
      setState(() => _error = 'İtirazını en az 10 karakterle açıkla.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await widget.onSubmit(body);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _sending = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        18,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Moderasyon kaydına itiraz',
            style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            'Kararın neden yanlış olduğunu kısaca anlat. İtirazın yönetici incelemesine gönderilir.',
            style: context.text.bodySmall?.copyWith(
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          if (widget.templates.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Hazır itiraz şablonları',
              style: context.text.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final template in widget.templates)
                  ActionChip(
                    label: Text(
                      template['title']?.toString() ?? 'Şablon',
                      style: context.text.labelSmall,
                    ),
                    onPressed: () {
                      final body = template['body']?.toString() ?? '';
                      _controller.value = TextEditingValue(
                        text: body,
                        selection: TextSelection.collapsed(offset: body.length),
                      );
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 7,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'İtiraz gerekçen...',
              errorText: _error,
              filled: true,
              fillColor: colors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.border),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _sending ? null : _submit,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_sending ? 'Gönderiliyor...' : 'İtirazı gönder'),
            ),
          ),
        ],
      ),
    );
  }
}

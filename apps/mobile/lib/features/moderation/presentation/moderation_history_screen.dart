import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app/app_api.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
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

    return SocialScaffold(
      backgroundColor: colors.background,
      appBar: const CustomAppBar(title: 'Moderasyon geçmişi'),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(appQueryProvider(query)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: SocialDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.shield, color: colors.accent, size: 21),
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
            const SizedBox(height: 14),
            if (async.isLoading && items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: SkeletonLoader(rows: 4),
              )
            else if (async.hasError && items.isEmpty)
              ErrorState(
                title: 'Moderasyon geçmişi yüklenemedi',
                message: appErrorText(async.error!),
                onRetry: () => ref.invalidate(
                  appQueryProvider(AppQuery('moderation_history')),
                ),
              )
            else if (items.isEmpty)
              const EmptyState(
                icon: LucideIcons.shieldCheck,
                title: 'Moderasyon kaydın yok',
                message: 'Topluluk kurallarına uyduğun için teşekkürler. Engellenen içerikler burada görünür.',
              )
            else
              for (var i = 0; i < items.length; i++) ...[
                StaggeredReveal(
                  index: i,
                  child: _ModerationCard(
                    item: items[i],
                    onAppeal: () => _appeal(context, ref, items[i]),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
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
  ) async {
    final alertId = item['id']?.toString() ?? '';
    if (alertId.isEmpty) return;
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AppealSheet(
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
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: SocialDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: SocialDecoration(
                  color: tone,
                  shape: BoxShape.circle,
                ),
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
                style: context.text.labelSmall?.copyWith(
                  color: colors.textSecondary,
                ),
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
              _tag(
                context,
                item['status']?.toString() == 'resolved' ? 'kapatıldı' : 'açık',
              ),
              if (appealStatus.isNotEmpty)
                _tag(
                  context,
                  appealStatus == 'pending'
                      ? 'itiraz inceleniyor'
                      : appealStatus == 'approved'
                      ? 'itiraz kabul edildi'
                      : 'itiraz reddedildi',
                ),
            ],
          ),
          if (appeal['reviewer_note']?.toString().trim().isNotEmpty ==
              true) ...[
            const SizedBox(height: 9),
            Text(
              'İnceleme notu: ${appeal['reviewer_note']}',
              style: context.text.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
          if (appeal.isEmpty) ...[
            const SizedBox(height: 11),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onAppeal,
                icon: const Icon(LucideIcons.gavel, size: 16),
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
    decoration: SocialDecoration(
      color: context.colors.background,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: context.colors.border),
    ),
    child: Text(
      text,
      style: context.text.labelSmall?.copyWith(
        color: context.colors.textSecondary,
      ),
    ),
  );

  String _date(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(date.day)}.${two(date.month)}.${date.year} ${two(date.hour)}:${two(date.minute)}';
  }
}

class _AppealSheet extends StatefulWidget {
  const _AppealSheet({required this.onSubmit});
  final Future<String?> Function(String body) onSubmit;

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
      MotionFeedback.error();
      setState(() {
        _sending = false;
        _error = error;
      });
      return;
    }
    MotionFeedback.success();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return RevealOnMount(
      offset: const Offset(0, 0.06),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Moderasyon kaydına itiraz',
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Kararın neden yanlış olduğunu kısaca anlat. İtirazın yönetici incelemesine gönderilir.',
              style: context.text.bodySmall?.copyWith(
                color: colors.textSecondary,
                height: 1.4,
              ),
            ),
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
                    : const Icon(LucideIcons.send, size: 18),
                label: Text(_sending ? 'Gönderiliyor...' : 'İtirazı gönder'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

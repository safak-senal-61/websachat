import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import 'call_controller.dart';

class CallScreen extends ConsumerWidget {
  const CallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(callControllerProvider);
    final controller = ref.read(callControllerProvider.notifier);
    final colors = context.colors;
    final busy = state.phase == CallPhase.connecting;

    final (title, body) = switch (state.phase) {
      CallPhase.idle => (
        'Görüşme başlat',
        'Yeni bir sesli veya görüntülü görüşme aç.',
      ),
      CallPhase.connecting => ('Bağlanıyor', 'Görüşme hazırlanıyor.'),
      CallPhase.active when state.mediaReady => (
        'Görüşme sürüyor',
        'Bağlandın.',
      ),
      CallPhase.active => (
        'Kimlik bilgileri hazır',
        'Sunucu görüşmeyi açtı, ancak bu sürümde ses/görüntü bileşeni yok.',
      ),
      CallPhase.ended => (
        'Görüşme bitti',
        state.billedMinutes == null
            ? 'Görüşme kapatıldı.'
            : 'Süre: ${state.billedMinutes} dk.',
      ),
      CallPhase.quotaExhausted => (
        'Kota doldu',
        'Bu ay için görüşme kotası doldu. Gelecek ay tekrar dene.',
      ),
      CallPhase.failed => ('Başlatılamadı', 'Bir sorun oluştu. Tekrar dene.'),
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(body, style: TextStyle(color: colors.textSecondary)),
            const SizedBox(height: AppSpacing.xxl),
            if (state.phase == CallPhase.active)
              PrimaryButton(label: 'Görüşmeyi bitir', onPressed: controller.end)
            else
              PrimaryButton(
                label: state.phase == CallPhase.idle ? 'Başlat' : 'Tekrar dene',
                loading: busy,
                onPressed: controller.start,
              ),
          ],
        ),
      ),
    );
  }
}

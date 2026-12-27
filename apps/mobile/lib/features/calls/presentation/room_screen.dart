import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/room_participant.dart';
import '../data/call_engine.dart';
import 'call_controller.dart';

class RoomScreen extends ConsumerWidget {
  const RoomScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callControllerProvider);
    final controller = ref.read(callControllerProvider.notifier);
    final engine = controller.engine;
    final room = call.room;

    if (call.phase == CallPhase.ended) {
      return _Ended(minutes: call.billedMinutes);
    }
    if (engine == null || room == null) {
      return SocialScaffold(
        body: Center(
          child: TextButton(
            onPressed: () => context.go('/rooms'),
            child: const Text('Görüşmelere dön'),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: SocialScaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(room.mode.label),
          actions: [
            IconButton(
              tooltip: 'Oda kodunu kopyala',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: room.value));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Oda kodu kopyalandı.')),
                  );
                }
              },
              icon: const Icon(LucideIcons.copy),
            ),
          ],
        ),
        body: ValueListenableBuilder<MediaState>(
          valueListenable: engine.state,
          builder: (context, media, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      Icon(
                        media.canPublish
                            ? (media.micOn
                                  ? LucideIcons.mic
                                  : LucideIcons.micOff)
                            : LucideIcons.headphones,
                        size: 18,
                        color: media.canPublish && media.micOn
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        media.canPublish
                            ? (media.micOn
                                  ? 'Mikrofon açık · sesin gönderiliyor'
                                  : 'Mikrofon kapalı · sesin gitmiyor')
                            : 'Dinleyici modundasın',
                      ),
                      if (media.error != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            media.error!,
                            textAlign: TextAlign.end,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _Stage(engine: engine, media: media, call: call),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (media.canPublish)
                      IconButton.filledTonal(
                        tooltip: media.micOn ? 'Sessize al' : 'Sesi aç',
                        onPressed: controller.toggleMic,
                        icon: Icon(
                          media.micOn ? LucideIcons.mic : LucideIcons.micOff,
                        ),
                      ),
                    IconButton.filledTonal(
                      tooltip: media.speakerphoneOn
                          ? 'Ahizeye geç'
                          : 'Hoparlör',
                      onPressed: controller.toggleSpeakerphone,
                      icon: Icon(
                        media.speakerphoneOn
                            ? LucideIcons.volume2
                            : LucideIcons.ear,
                      ),
                    ),
                    if (media.canPublish && room.mode.hasVideo) ...[
                      IconButton.filledTonal(
                        tooltip: media.cameraOn
                            ? 'Kamerayı kapat'
                            : 'Kamerayı aç',
                        onPressed: controller.toggleCamera,
                        icon: Icon(
                          media.cameraOn
                              ? LucideIcons.video
                              : LucideIcons.videoOff,
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Kamerayı çevir',
                        onPressed: controller.switchCamera,
                        icon: const Icon(LucideIcons.switchCamera),
                      ),
                    ],
                    IconButton.filled(
                      tooltip: 'Bitir',
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: controller.end,
                      icon: const Icon(LucideIcons.phoneOff),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({required this.engine, required this.media, required this.call});

  final CallEngine engine;
  final MediaState media;
  final CallState call;

  @override
  Widget build(BuildContext context) {
    final room = call.room!;
    final showSelf = room.mode.hasVideo && media.canPublish && media.cameraOn;
    final videoPeers = media.peers.where((p) => p.hasVideo).toList();
    final audioOnly = media.peers.where((p) => !p.hasVideo).toList();
    final colors = Theme.of(context).colorScheme;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (!media.connected)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/ui/illustrations/ws_loading_rocket.png',
                        height: 132,
                        fit: BoxFit.contain,
                        semanticLabel: 'Odaya bağlanılıyor',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const LoadingIndicator(),
                    ],
                  ),
                ),
              ),
            if (call.isAudience && videoPeers.isEmpty && media.connected)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: Text('Yayın henüz başlamadı.')),
              ),
            if (videoPeers.length > 1)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 3 / 4,
                ),
                itemCount: videoPeers.length,
                itemBuilder: (_, index) {
                  final peer = videoPeers[index];
                  return DecoratedBox(
                    decoration: SocialDecoration(
                      borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                      border: peer.isSpeaking
                          ? Border.all(color: colors.primary, width: 2.5)
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          engine.remoteView(peer),
                          Positioned(
                            left: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: SocialDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                peer.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              )
            else
              for (final peer in videoPeers)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: DecoratedBox(
                      decoration: SocialDecoration(
                        borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                        border: peer.isSpeaking
                            ? Border.all(color: colors.primary, width: 2.5)
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                        child: engine.remoteView(peer),
                      ),
                    ),
                  ),
                ),
            if (showSelf && videoPeers.isEmpty)
              AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                  child: engine.localView(),
                ),
              ),
            for (final peer in audioOnly)
              RoomParticipant(
                name: peer.name,
                speaking: peer.isSpeaking,
                micOn: peer.hasAudio,
              ),
            if (media.peers.isEmpty && media.connected && !call.isAudience)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: Text('Kimse katılmadı. Oda kodunu paylaş.'),
                ),
              ),
          ],
        ),
        if (showSelf && videoPeers.isNotEmpty)
          Positioned(
            right: AppSpacing.md,
            bottom: AppSpacing.md,
            width: 112,
            height: 156,
            child: DecoratedBox(
              decoration: SocialDecoration(
                borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                border: Border.all(
                  color: media.localSpeaking ? colors.primary : colors.outline,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 12),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                child: engine.localView(),
              ),
            ),
          ),
      ],
    );
  }
}

abstract final class AppRadiiValue {
  static const double tile = 16;
}

class _Ended extends ConsumerWidget {
  const _Ended({required this.minutes});

  final int? minutes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SocialScaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Görüşme bitti',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (minutes != null) Text('Süre: $minutes dk'),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: () {
                ref.read(callControllerProvider.notifier).reset();
                context.go('/rooms');
              },
              child: const Text('Tamam'),
            ),
          ],
        ),
      ),
    );
  }
}

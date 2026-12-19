import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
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
      return Scaffold(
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
      child: Scaffold(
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
              icon: const Icon(Icons.copy),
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
                            ? (media.micOn ? Icons.mic : Icons.mic_off)
                            : Icons.headphones,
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
                        icon: Icon(media.micOn ? Icons.mic : Icons.mic_off),
                      ),
                    if (media.canPublish && room.mode.hasVideo) ...[
                      IconButton.filledTonal(
                        tooltip: media.cameraOn
                            ? 'Kamerayı kapat'
                            : 'Kamerayı aç',
                        onPressed: controller.toggleCamera,
                        icon: Icon(
                          media.cameraOn ? Icons.videocam : Icons.videocam_off,
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Kamerayı çevir',
                        onPressed: controller.switchCamera,
                        icon: const Icon(Icons.cameraswitch_outlined),
                      ),
                    ],
                    IconButton.filled(
                      tooltip: 'Bitir',
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: controller.end,
                      icon: const Icon(Icons.call_end),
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

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (!media.connected)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (call.isAudience && videoPeers.isEmpty && media.connected)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: Text('Yayın henüz başlamadı.')),
          ),
        for (final peer in videoPeers)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadiiValue.tile),
                child: engine.remoteView(peer),
              ),
            ),
          ),
        if (showSelf)
          SizedBox(
            height: 180,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadiiValue.tile),
              child: engine.localView(),
            ),
          ),
        for (final peer in audioOnly)
          ListTile(
            leading: Icon(peer.hasAudio ? Icons.mic : Icons.mic_off),
            title: Text(peer.name),
          ),
        if (media.peers.isEmpty && media.connected && !call.isAudience)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: Text('Kimse katılmadı. Oda kodunu paylaş.')),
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
    return Scaffold(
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

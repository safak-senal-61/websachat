import 'package:websachat/core/widgets/social_decoration.dart';

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';

import '../data/media_uploader.dart';

/// WhatsApp-style interactive voice message bubble with waveform seek & speed.
class VoiceMessageBubble extends ConsumerStatefulWidget {
  const VoiceMessageBubble({
    super.key,
    required this.mediaId,
    required this.duration,
    required this.isSentByMe,
    this.waveform,
  });

  final String mediaId;
  final Duration duration;
  final bool isSentByMe;
  final List<double>? waveform;

  @override
  ConsumerState<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends ConsumerState<VoiceMessageBubble> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;

  bool _playing = false;
  bool _loading = false;
  bool _loaded = false;

  /// Kaynak adresi ve on yukleme durumu. Ilk dokunusta imzali adres
  /// beklenmesin diye ses, kart olusurken hazirlanir.
  String? _sourceUrl;
  bool _preloaded = false;
  Future<void>? _preparing;
  double _rate = 1.0;
  Duration _position = Duration.zero;
  late Duration _total = widget.duration;

  late final List<double> _bars = _buildBars(widget.waveform);

  static List<double> _buildBars(List<double>? raw) {
    if (raw != null && raw.isNotEmpty) {
      if (raw.length == 28) return raw;
      return List<double>.generate(28, (i) {
        final idx = (i * raw.length / 28).floor().clamp(0, raw.length - 1);
        return raw[idx].clamp(0.15, 1.0);
      });
    }
    final rng = Random(42);
    return List<double>.generate(28, (_) => 0.25 + rng.nextDouble() * 0.7);
  }

  @override
  void initState() {
    super.initState();
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() {
        _playing = s == PlayerState.playing;
        if (s == PlayerState.completed) {
          _position = Duration.zero;
        }
      });
    });
    _posSub = _player.onPositionChanged.listen((p) {
      if (!mounted) return;
      setState(() => _position = p);
    });
    _durSub = _player.onDurationChanged.listen((d) {
      if (!mounted || d <= Duration.zero) return;
      setState(() => _total = d);
    });
    _preparing = _prepareSource();
  }

  /// Ses dosyasini arka planda hazirlar: adresi cozer ve oynatıcıya kaynak
  /// olarak verir. Boylece ilk dokunusta oynatma gecikmesi olmaz.
  Future<void> _prepareSource() async {
    try {
      final url = await ref.read(mediaUrlProvider(widget.mediaId).future);
      if (url.isEmpty) return;
      _sourceUrl = url;
      await _player.setSource(UrlSource(url));
      _preloaded = true;
    } on Object {
      // Hazirlik basarisiz olursa ilk dokunusta yeniden denenir.
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_loading) return;
    if (_playing) {
      await _player.pause();
      return;
    }
    if (_loaded) {
      await _player.resume();
      return;
    }
    setState(() => _loading = true);
    try {
      await (_preparing ??= _prepareSource());
      final url =
          _sourceUrl ??
          await ref.read(mediaUrlProvider(widget.mediaId).future) ??
          '';
      if (url.isEmpty) throw StateError('Ses adresi bulunamadı.');
      _sourceUrl = url;
      if (_preloaded) {
        // Kaynak hazir: tampon beklemeden baslat.
        await _player.resume();
      } else {
        await _player.play(UrlSource(url));
      }
      await _player.setPlaybackRate(_rate);
      _loaded = true;
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Ses oynatılamadı: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cycleSpeed() async {
    final next = _rate == 1.0 ? 1.5 : (_rate == 1.5 ? 2.0 : 1.0);
    setState(() => _rate = next);
    if (_loaded) {
      await _player.setPlaybackRate(next);
    }
  }

  Future<void> _seekToRatio(double ratio) async {
    final clamped = ratio.clamp(0.0, 1.0);
    final totalMs = _total.inMilliseconds;
    if (totalMs <= 0) return;
    final target = Duration(milliseconds: (totalMs * clamped).round());
    setState(() => _position = target);
    if (_loaded) {
      await _player.seek(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = widget.isSentByMe ? colors.onAccent : colors.textPrimary;
    final bg = widget.isSentByMe ? colors.accent : colors.surfaceElevated;
    final activeColor = widget.isSentByMe ? colors.onAccent : colors.accent;
    final inactiveColor = widget.isSentByMe
        ? colors.onAccent.withValues(alpha: 0.28)
        : colors.border;

    final totalMs = _total.inMilliseconds;
    final progress = totalMs <= 0
        ? 0.0
        : (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Container(
      width: 248,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: SocialDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _togglePlay,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 36,
              height: 36,
              decoration: SocialDecoration(
                color: activeColor.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: _loading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: activeColor,
                      ),
                    )
                  : Icon(
                      _playing ? LucideIcons.pause : LucideIcons.play,
                      color: activeColor,
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) =>
                        _seekToRatio(d.localPosition.dx / constraints.maxWidth),
                    onHorizontalDragUpdate: (d) =>
                        _seekToRatio(d.localPosition.dx / constraints.maxWidth),
                    child: SizedBox(
                      height: 28,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _bars.length; i++)
                            Container(
                              width: 3,
                              height: 6 + _bars[i] * 20,
                              decoration: SocialDecoration(
                                color: (i / _bars.length) <= progress
                                    ? activeColor
                                    : inactiveColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: _cycleSpeed,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: SocialDecoration(
                color: fg.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_rate == 1.0 ? '1' : _rate}x',
                style: TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

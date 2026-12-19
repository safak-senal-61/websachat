import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
      final url = await ref.read(mediaUrlProvider(widget.mediaId).future);
      await _player.play(UrlSource(url));
      await _player.setPlaybackRate(_rate);
      _loaded = true;
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ses oynatılamadı: $e')),
        );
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

  String _fmt(Duration d) {
    final m = d.inMinutes.toString();
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    const lime = Color(0xFFD8FF76);
    const dark = Color(0xFF14111D);
    final fg = widget.isSentByMe ? dark : Colors.white;
    final bg = widget.isSentByMe ? lime : const Color(0xFF282438);
    final activeColor = widget.isSentByMe ? dark : lime;
    final inactiveColor = widget.isSentByMe
        ? dark.withValues(alpha: 0.25)
        : Colors.white24;

    final totalMs = _total.inMilliseconds;
    final progress = totalMs <= 0
        ? 0.0
        : (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Container(
      width: 248,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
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
              decoration: BoxDecoration(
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
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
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
                              decoration: BoxDecoration(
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
                const SizedBox(height: 2),
                Text(
                  '${_fmt(_position > Duration.zero ? _position : _total)} / ${_fmt(_total)}',
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.72),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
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
              decoration: BoxDecoration(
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

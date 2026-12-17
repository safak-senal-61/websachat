import 'package:flutter/foundation.dart';

/// voice: sesli oda, video: görüntülü görüşme, broadcast: görüntülü yayın
/// (yalnızca açan kişi yayın yapar, katılanlar izler).
enum CallMode {
  voice,
  video,
  broadcast;

  bool get hasVideo => this != CallMode.voice;

  String get label => switch (this) {
    CallMode.voice => 'Sesli oda',
    CallMode.video => 'Görüntülü görüşme',
    CallMode.broadcast => 'Görüntülü yayın',
  };
}

/// A shareable room code: `<mode>.<channel uuid>`.
@immutable
class RoomCode {
  const RoomCode(this.mode, this.channel);

  final CallMode mode;
  final String channel;

  static final _pattern = RegExp(
    r'^(voice|video|broadcast)\.([0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})$',
  );

  static RoomCode? tryParse(String raw) {
    final match = _pattern.firstMatch(raw.trim());
    if (match == null) return null;
    return RoomCode(
      CallMode.values.byName(match.group(1)!),
      match.group(2)!.toLowerCase(),
    );
  }

  String get value => '${mode.name}.$channel';

  @override
  bool operator ==(Object other) =>
      other is RoomCode && other.mode == mode && other.channel == channel;

  @override
  int get hashCode => Object.hash(mode, channel);
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

abstract interface class MediaPermissions {
  /// Asks for the microphone (and camera when [video]). True when granted.
  Future<bool> request({required bool video});
}

class DeviceMediaPermissions implements MediaPermissions {
  const DeviceMediaPermissions();

  @override
  Future<bool> request({required bool video}) async {
    final result = await [
      Permission.microphone,
      if (video) Permission.camera,
    ].request();
    return result.values.every((status) => status.isGranted);
  }
}

final mediaPermissionsProvider = Provider<MediaPermissions>(
  (ref) => const DeviceMediaPermissions(),
);

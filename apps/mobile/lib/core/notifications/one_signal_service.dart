import 'package:onesignal_flutter/onesignal_flutter.dart';

/// The only place that talks to the OneSignal Flutter SDK directly.
class OneSignalService {
  OneSignalService._();

  static final OneSignalService instance = OneSignalService._();

  bool _initialized = false;
  String? _externalId;
  bool _clickListenerAttached = false;

  bool get isInitialized => _initialized;

  String? get pushSubscriptionId =>
      _initialized ? OneSignal.User.pushSubscription.id : null;

  void initialize(String appId) {
    if (_initialized) return;
    final resolved = appId.trim();
    if (resolved.isEmpty) return;
    OneSignal.initialize(resolved);
    _initialized = true;
  }

  void login(String externalId) {
    if (!_initialized) return;
    final resolved = externalId.trim();
    if (resolved.isEmpty || resolved == _externalId) return;
    _externalId = resolved;
    OneSignal.login(resolved);
  }

  void logout() {
    if (!_initialized) return;
    _externalId = null;
    OneSignal.logout();
  }

  void setEmail(String email) {
    if (!_initialized || email.trim().isEmpty) return;
    OneSignal.User.addEmail(email.trim());
  }

  void setSmsNumber(String number) {
    if (!_initialized || number.trim().isEmpty) return;
    OneSignal.User.addSms(number.trim());
  }

  void setTag(String key, String value) {
    if (!_initialized || key.trim().isEmpty) return;
    OneSignal.User.addTagWithKey(key.trim(), value);
  }

  void setLogLevel(OSLogLevel level) {
    OneSignal.Debug.setLogLevel(level);
  }

  bool get hasPermission =>
      _initialized && OneSignal.Notifications.permission;

  /// Asks the OS for notification permission only when it has not been granted
  /// yet, so returning users are never prompted twice.
  Future<bool> requestPermissionIfNeeded() async {
    if (!_initialized) return false;
    if (OneSignal.Notifications.permission) return true;
    return OneSignal.Notifications.requestPermission(false);
  }

  /// Fires when the user taps a push notification. The callback receives the
  /// notification payload so callers can decide where to navigate.
  void addClickListener(void Function(Map<String, dynamic> data) handler) {
    if (!_initialized || _clickListenerAttached) return;
    _clickListenerAttached = true;
    OneSignal.Notifications.addClickListener((event) {
      final data = event.notification.additionalData;
      handler(data ?? const <String, dynamic>{});
    });
  }
}

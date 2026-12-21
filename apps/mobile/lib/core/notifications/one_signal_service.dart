import 'package:onesignal_flutter/onesignal_flutter.dart';

/// The only place that talks to the OneSignal Flutter SDK directly.
class OneSignalService {
  OneSignalService._();

  static final OneSignalService instance = OneSignalService._();

  bool _initialized = false;
  String? _externalId;
  void Function(String? subscriptionId)? _pushSubscriptionHandler;
  void Function(OSPushSubscriptionChangedState state)? _pushSubscriptionObserver;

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

  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    return OneSignal.Notifications.requestPermission(true);
  }

  void addPushSubscriptionObserver(void Function(String? subscriptionId) handler) {
    _pushSubscriptionHandler = handler;
    _pushSubscriptionObserver ??= (state) {
      _pushSubscriptionHandler?.call(state.current.id);
    };
    OneSignal.User.pushSubscription.addObserver(_pushSubscriptionObserver!);
  }
}

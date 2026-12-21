import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';

class AppSettings {
  const AppSettings({
    this.giftAnimations = true,
    this.giftConfirm = true,
    this.navigationBadge = true,
  });

  final bool giftAnimations;
  final bool giftConfirm;
  final bool navigationBadge;

  AppSettings copyWith({
    bool? giftAnimations,
    bool? giftConfirm,
    bool? navigationBadge,
  }) {
    return AppSettings(
      giftAnimations: giftAnimations ?? this.giftAnimations,
      giftConfirm: giftConfirm ?? this.giftConfirm,
      navigationBadge: navigationBadge ?? this.navigationBadge,
    );
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsController, AppSettings>(
  AppSettingsController.new,
);

class AppSettingsController extends Notifier<AppSettings> {
  static const _giftAnimationsKey = 'settings.gift_animations';
  static const _giftConfirmKey = 'settings.gift_confirm';
  static const _navigationBadgeKey = 'settings.navigation_badge';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      giftAnimations: prefs.getBool(_giftAnimationsKey) ?? true,
      giftConfirm: prefs.getBool(_giftConfirmKey) ?? true,
      navigationBadge: prefs.getBool(_navigationBadgeKey) ?? true,
    );
  }

  Future<void> setGiftAnimations(bool value) async {
    state = state.copyWith(giftAnimations: value);
    await ref.read(sharedPreferencesProvider).setBool(_giftAnimationsKey, value);
  }

  Future<void> setGiftConfirm(bool value) async {
    state = state.copyWith(giftConfirm: value);
    await ref.read(sharedPreferencesProvider).setBool(_giftConfirmKey, value);
  }

  Future<void> setNavigationBadge(bool value) async {
    state = state.copyWith(navigationBadge: value);
    await ref.read(sharedPreferencesProvider).setBool(_navigationBadgeKey, value);
  }
}

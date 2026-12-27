import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';

class AppSettings {
  const AppSettings({
    this.giftAnimations = true,
    this.giftConfirm = true,
    this.navigationBadge = true,
    this.uiSounds = true,
  });

  final bool giftAnimations;
  final bool giftConfirm;
  final bool navigationBadge;
  final bool uiSounds;

  AppSettings copyWith({
    bool? giftAnimations,
    bool? giftConfirm,
    bool? navigationBadge,
    bool? uiSounds,
  }) {
    return AppSettings(
      giftAnimations: giftAnimations ?? this.giftAnimations,
      giftConfirm: giftConfirm ?? this.giftConfirm,
      navigationBadge: navigationBadge ?? this.navigationBadge,
      uiSounds: uiSounds ?? this.uiSounds,
    );
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

class AppSettingsController extends Notifier<AppSettings> {
  static const _giftAnimationsKey = 'settings.gift_animations';
  static const _giftConfirmKey = 'settings.gift_confirm';
  static const _navigationBadgeKey = 'settings.navigation_badge';
  static const _uiSoundsKey = 'settings.ui_sounds';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      giftAnimations: prefs.getBool(_giftAnimationsKey) ?? true,
      giftConfirm: prefs.getBool(_giftConfirmKey) ?? true,
      navigationBadge: prefs.getBool(_navigationBadgeKey) ?? true,
      uiSounds: prefs.getBool(_uiSoundsKey) ?? true,
    );
  }

  Future<void> setUiSounds(bool value) async {
    state = state.copyWith(uiSounds: value);
    await ref.read(sharedPreferencesProvider).setBool(_uiSoundsKey, value);
  }

  Future<void> setGiftAnimations(bool value) async {
    state = state.copyWith(giftAnimations: value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_giftAnimationsKey, value);
  }

  Future<void> setGiftConfirm(bool value) async {
    state = state.copyWith(giftConfirm: value);
    await ref.read(sharedPreferencesProvider).setBool(_giftConfirmKey, value);
  }

  Future<void> setNavigationBadge(bool value) async {
    state = state.copyWith(navigationBadge: value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_navigationBadgeKey, value);
  }
}

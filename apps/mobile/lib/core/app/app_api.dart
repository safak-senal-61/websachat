import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cache/local_cache.dart';
import '../network/api_client.dart';

/// Calls the application RPC backend (`POST /v1/app/{fn}`).
class AppApi {
  const AppApi(this._client);

  final ApiClient _client;

  Future<dynamic> call(String fn, [Map<String, dynamic> args = const {}]) =>
      _client.postAny('/v1/app/$fn', args);

  Future<Map<String, dynamic>> object(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    final result = await call(fn, args);
    return result is Map<String, dynamic> ? result : <String, dynamic>{};
  }

  Future<List<dynamic>> list(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    final result = await call(fn, args);
    return result is List ? result : const [];
  }
}

final appApiProvider = Provider<AppApi>(
  (ref) => AppApi(ref.watch(apiClientProvider)),
);

/// A cached read: same function and arguments share one request.
class AppQuery {
  AppQuery(this.fn, [Map<String, dynamic> args = const {}])
    : argsJson = jsonEncode(args);

  final String fn;
  final String argsJson;

  String get cacheKey => '$fn:$argsJson';

  Map<String, dynamic> get args => jsonDecode(argsJson) as Map<String, dynamic>;

  @override
  bool operator ==(Object other) =>
      other is AppQuery && other.fn == fn && other.argsJson == argsJson;

  @override
  int get hashCode => Object.hash(fn, argsJson);
}

final appQueryProvider = FutureProvider.family<dynamic, AppQuery>((
  ref,
  query,
) async {
  final result = await ref.watch(appApiProvider).call(query.fn, query.args);
  LocalCache.putQuery(query.cacheKey, result);
  return result;
});

/// Last known result of [query] from the previous run, or null.
dynamic cachedQueryResult(AppQuery query) => LocalCache.query(query.cacheKey);

/// Message to show for a failed call.
String appErrorText(Object error) {
  if (error is ApiException) {
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
    if (error.status == 401) return 'Oturum süresi doldu, tekrar giriş yap.';
    if (error.status == 429) return 'Çok hızlı denedin, biraz bekle.';
  }
  return 'İşlem tamamlanamadı. Bağlantını kontrol et.';
}

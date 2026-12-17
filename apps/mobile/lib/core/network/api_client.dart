import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/session_controller.dart';
import '../config/api_config.dart';
import 'http_client.dart';

class ApiException implements Exception {
  const ApiException(this.status, this.code, [this.message]);

  final int status;
  final String code;
  final String? message;

  bool get isUnauthorized => status == 401;
  bool get isQuotaExhausted => code == 'calls_quota_exhausted';

  @override
  String toString() => 'ApiException($status, $code)';
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    client: ref.watch(httpClientProvider),
    tokenProvider: () =>
        ref.read(sessionControllerProvider.notifier).accessToken(),
  );
});

/// Thin JSON client for the Workers API. Sends the Supabase access token.
class ApiClient {
  ApiClient({required this.client, required this.tokenProvider});

  final http.Client client;
  final Future<String?> Function() tokenProvider;

  Future<Map<String, dynamic>> getJson(String path) => _send('GET', path);

  Future<Map<String, dynamic>> postJson(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send('POST', path, body ?? const {});

  Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final token = await tokenProvider();
    if (token == null) throw const ApiException(401, 'unauthorized');
    final request = http.Request(method, ApiConfig.api(path))
      ..headers['authorization'] = 'Bearer $token'
      ..headers['accept'] = 'application/json';
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await client.send(request).timeout(const Duration(seconds: 20)),
    );
    final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode >= 400) {
      final map = decoded is Map<String, dynamic> ? decoded : const {};
      throw ApiException(
        response.statusCode,
        (map['code'] ?? 'error').toString(),
        map['message']?.toString(),
      );
    }
    return decoded is Map<String, dynamic> ? decoded : const {};
  }
}

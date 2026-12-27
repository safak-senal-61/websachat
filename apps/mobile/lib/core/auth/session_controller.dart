import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../cache/local_cache.dart';
import '../config/api_config.dart';
import '../network/http_client.dart';
import '../theme/theme_controller.dart';

const _sessionKey = 'auth.session.v1';

class Session {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.userId,
  });

  factory Session.fromAuthResponse(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return Session(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      expiresAt: DateTime.now().add(
        Duration(seconds: (json['expires_in'] as num).toInt()),
      ),
      userId: user['id'] as String,
    );
  }

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    accessToken: json['a'] as String,
    refreshToken: json['r'] as String,
    expiresAt: DateTime.fromMillisecondsSinceEpoch(json['e'] as int),
    userId: json['u'] as String,
  );

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final String userId;

  bool get isExpiring =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(seconds: 60)));

  Map<String, dynamic> toJson() => {
    'a': accessToken,
    'r': refreshToken,
    'e': expiresAt.millisecondsSinceEpoch,
    'u': userId,
  };
}

final sessionControllerProvider = NotifierProvider<SessionController, Session?>(
  SessionController.new,
);

/// Supabase Auth over its REST API (no service key; publishable key only).
class SessionController extends Notifier<Session?> {
  http.Client get client => ref.read(httpClientProvider);

  @override
  Session? build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_sessionKey);
    if (raw == null) return null;
    try {
      return Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  Future<void> signIn(String email, String password) async {
    _ensureConfigured();
    final session = await _token('password', {
      'email': email.trim(),
      'password': password,
    });
    await _store(session);
  }

  /// Hesabı doğrulanmamış olarak oluşturur ve 6 haneli doğrulama kodunu kendi
  /// altyapımızdan (support@websachat.com) e-postayla gönderir. Oturum, kod
  /// [verifySignupCode] ile doğrulanınca açılır.
  Future<void> signUp(String email, String password) async {
    final response = await client.post(
      ApiConfig.api('/v1/auth/signup/code'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );
    if (response.statusCode != 202 && response.statusCode != 200) {
      throw AuthFailure(_apiError(response, 'Kayıt oluşturulamadı.'));
    }
  }

  /// Doğrulanmamış hesap için yeni kod gönderir.
  Future<void> resendSignupCode(String email) async {
    final response = await client.post(
      ApiConfig.api('/v1/auth/signup/resend'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'email': email.trim()}),
    );
    if (response.statusCode != 202 && response.statusCode != 200) {
      throw AuthFailure(_apiError(response, 'Kod gönderilemedi.'));
    }
  }

  /// E-postadaki kodu doğrular, hesabı onaylar ve oturumu açar.
  Future<void> verifySignupCode({
    required String email,
    required String code,
  }) async {
    final response = await client.post(
      ApiConfig.api('/v1/auth/signup/verify'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'email': email.trim(), 'code': code.trim()}),
    );
    if (response.statusCode != 200) {
      throw AuthFailure(
        _apiError(response, 'Kod geçersiz veya süresi dolmuş.'),
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const AuthFailure('Doğrulama tamamlanamadı. Tekrar dene.');
    }
    await _store(Session.fromAuthResponse(decoded));
  }

  /// Şifre sıfırlama kodu ister. Kodu kendi altyapımız üretip
  /// support@websachat.com üzerinden gönderiyoruz; Supabase yalnızca kimlik
  /// deposu olarak kalıyor.
  Future<void> sendPasswordReset(String email) async {
    final response = await client.post(
      ApiConfig.api('/v1/auth/password/code'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'email': email.trim()}),
    );
    if (response.statusCode != 202 && response.statusCode != 200) {
      throw AuthFailure(_apiError(response, 'Sıfırlama kodu gönderilemedi.'));
    }
  }

  /// E-postayla gelen kodu doğrular ve şifre yazma yetkisi taşıyan kısa
  /// ömürlü oturumun access token'ını döner.
  Future<String> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async {
    final response = await client.post(
      ApiConfig.api('/v1/auth/password/verify'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'email': email.trim(), 'code': code.trim()}),
    );
    if (response.statusCode != 200) {
      throw AuthFailure(
        _apiError(response, 'Kod geçersiz veya süresi dolmuş.'),
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final token = decoded is Map<String, dynamic>
        ? decoded['access_token']
        : null;
    if (token is! String || token.isEmpty) {
      throw const AuthFailure('Doğrulama tamamlanamadı. Tekrar dene.');
    }
    return token;
  }

  /// Şifre sıfırlama bağlantısındaki kısa ömürlü token ile yeni şifre belirler.
  /// Token'ı e-postadaki bağlantı taşır; istemci yalnızca Supabase'e iletir.
  Future<void> applyPasswordReset({
    required String accessToken,
    required String password,
  }) async {
    _ensureConfigured();
    final token = accessToken.trim();
    if (token.isEmpty) {
      throw const AuthFailure(
        'Sıfırlama bağlantısı geçersiz. Uygulamadan yeni bir e-posta iste.',
      );
    }
    final response = await client.put(
      Uri.parse('${ApiConfig.supabaseUrl}/auth/v1/user'),
      headers: {
        'apikey': ApiConfig.supabasePublishableKey,
        'authorization': 'Bearer $token',
        'content-type': 'application/json',
      },
      body: jsonEncode({'password': password}),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthFailure(_authMessage(response, 'Şifre güncellenemedi.'));
    }
  }

  Future<void> signOut() async {
    await ref.read(sharedPreferencesProvider).remove(_sessionKey);
    await LocalCache.clear();
    state = null;
  }

  /// A valid access token, refreshing it when it is about to expire.
  Future<String?> accessToken() async {
    final current = state;
    if (current == null) return null;
    if (!current.isExpiring) return current.accessToken;
    try {
      final refreshed = await _token('refresh_token', {
        'refresh_token': current.refreshToken,
      });
      await _store(refreshed);
      return refreshed.accessToken;
    } on Object {
      await signOut();
      return null;
    }
  }

  Future<Session> _token(String grant, Map<String, String> body) async {
    _ensureConfigured();
    final response = await client.post(
      Uri.parse('${ApiConfig.supabaseUrl}/auth/v1/token')
          .replace(queryParameters: {'grant_type': grant}),
      headers: {
        'apikey': ApiConfig.supabasePublishableKey,
        'content-type': 'application/json',
      },
      body: jsonEncode(body),
    );
    if (response.statusCode != 200) {
      throw AuthFailure(_authMessage(response, 'E-posta veya parola hatalı.'));
    }
    return Session.fromAuthResponse(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  void _ensureConfigured() {
    if (!ApiConfig.hasSupabasePublishableKey) {
      throw const AuthFailure(
        'Supabase yayımlanabilir anahtarı eksik. Uygulamayı SUPABASE_PUBLISHABLE_KEY ile derle.',
      );
    }
  }

  Future<void> _store(Session session) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_sessionKey, jsonEncode(session.toJson()));
    state = session;
  }
}

class AuthFailure implements Exception {
  const AuthFailure([this.message = 'Kimlik doğrulama başarısız.']);

  final String message;

  @override
  String toString() => message;
}

/// API hataları `{"error":{"code","message"}}` gövdesiyle döner.
String _apiError(http.Response response, String fallback) {
  try {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) {
      final error = decoded['error'];
      final map = error is Map<String, dynamic> ? error : decoded;
      final message = map['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }
  } on Object {
    // Fall through to the caller's localized message.
  }
  return fallback;
}

String _authMessage(http.Response response, String fallback) {
  try {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) {
      final code = decoded['error_code']?.toString();
      switch (code) {
        case 'email_exists':
        case 'user_already_exists':
          return 'Bu e-posta ile bir hesap zaten var.';
        case 'invalid_credentials':
          return 'E-posta veya parola hatalı.';
        case 'weak_password':
          return 'Parola çok zayıf. Daha güçlü bir parola dene.';
        case 'user_banned':
          return 'Hesabın yönetici tarafından askıya alındı. '
              'İtiraz için destek ekibiyle iletişime geçebilirsin.';
      }
      final message =
          decoded['msg'] ?? decoded['error_description'] ?? decoded['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }
  } on Object {
    // Fall through to the caller's localized message.
  }
  return fallback;
}

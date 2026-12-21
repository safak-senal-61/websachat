/// Build-time configuration. Values come from `--dart-define`; nothing secret
/// is stored here. The Supabase key must be the publishable (anon) key.
class ApiConfig {
  const ApiConfig._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://websachat-api.websachat.workers.dev',
  );
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ryyjcevrlossytntfajk.supabase.co',
  );
  static const emailConfirmedUrl = String.fromEnvironment(
    'EMAIL_CONFIRMED_URL',
    defaultValue: 'https://safak-senal-61.github.io/websachat/dogrulandi/',
  );
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const oneSignalAppId = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
    defaultValue: 'd0accb6f-9e09-4899-9524-8a7fa802f922',
  );

  static bool get hasSupabasePublishableKey =>
      supabasePublishableKey.trim().isNotEmpty;

  static Uri api(String path, [Map<String, String>? query]) {
    final base = Uri.parse(baseUrl);
    return base.replace(path: path, queryParameters: query);
  }

  static Uri realtime() {
    final base = Uri.parse(baseUrl);
    return base.replace(
      scheme: base.scheme == 'http' ? 'ws' : 'wss',
      path: '/v1/realtime',
    );
  }
}

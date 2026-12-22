import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small on-device cache used to paint the last known data instantly while a
/// fresh copy loads: signed media URLs and the latest result of read queries.
class LocalCache {
  LocalCache._();

  static SharedPreferences? _prefs;
  static final Map<String, String> _urls = <String, String>{};
  static final Map<String, dynamic> _queries = <String, dynamic>{};
  static Timer? _saveTimer;

  static const _urlKey = 'cache.media_urls.v1';
  static const _queryPrefix = 'cache.q.v1.';
  static const _maxUrls = 300;
  static const _maxQueryChars = 200000;

  static void attach(SharedPreferences prefs) {
    _prefs = prefs;
    final raw = prefs.getString(_urlKey);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          if (value is String) _urls[key.toString()] = value;
        });
      }
    } on Object {
      // A damaged cache is simply ignored.
    }
  }

  static String? mediaUrl(String id) => _urls[id];

  static void putMediaUrl(String id, String url) {
    if (_urls[id] == url) return;
    _urls.remove(id);
    _urls[id] = url;
    while (_urls.length > _maxUrls) {
      _urls.remove(_urls.keys.first);
    }
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), () {
      _prefs?.setString(_urlKey, jsonEncode(_urls));
    });
  }

  static dynamic query(String key) {
    if (_queries.containsKey(key)) return _queries[key];
    final raw = _prefs?.getString('$_queryPrefix$key');
    if (raw == null) return null;
    try {
      return _queries[key] = jsonDecode(raw);
    } on Object {
      return null;
    }
  }

  static void putQuery(String key, dynamic value) {
    if (value is! Map && value is! List) return;
    _queries[key] = value;
    try {
      final raw = jsonEncode(value);
      if (raw.length > _maxQueryChars) return;
      _prefs?.setString('$_queryPrefix$key', raw);
    } on Object {
      // Values that cannot be encoded stay memory-only.
    }
  }

  /// Removes everything that belongs to the signed-in account.
  static Future<void> clear() async {
    _saveTimer?.cancel();
    _urls.clear();
    _queries.clear();
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.remove(_urlKey);
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_queryPrefix)) await prefs.remove(key);
    }
  }
}

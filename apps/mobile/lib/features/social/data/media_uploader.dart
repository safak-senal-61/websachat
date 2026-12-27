import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/cache/local_cache.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/http_client.dart';

final mediaUploaderProvider = Provider<MediaUploader>((ref) {
  return MediaUploader(
    api: ref.watch(apiClientProvider),
    client: ref.watch(httpClientProvider),
  );
});

final mediaUrlProvider = FutureProvider.family<String, String>((
  ref,
  mediaId,
) async {
  final payload = await ref
      .watch(apiClientProvider)
      .getJson('/v1/media/$mediaId/url');
  final url = payload['url']?.toString() ?? '';
  if (url.isEmpty) {
    throw const ApiException(502, 'media_url', 'Görsel bağlantısı alınamadı.');
  }
  LocalCache.putMediaUrl(mediaId, url);
  return url;
});

/// Fresh signed URL when known, otherwise the last one from the cache so
/// pictures can be drawn from disk on the very first frame.
String? mediaUrlOf(WidgetRef ref, String mediaId) =>
    ref.watch(mediaUrlProvider(mediaId)).value ?? LocalCache.mediaUrl(mediaId);

/// Uploads a selected image through the Worker's short-lived R2 ticket.
class MediaUploader {
  const MediaUploader({required this.api, required this.client});

  final ApiClient api;
  final http.Client client;

  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final ticket = await api.postJson('/v1/media/upload-url', {
      'mime_type': mimeType,
      'byte_size': bytes.length,
    });
    final mediaId = ticket['media_id']?.toString();
    final uploadUrl = ticket['upload_url']?.toString();
    if (mediaId == null || mediaId.isEmpty || uploadUrl == null) {
      throw const ApiException(
        502,
        'upload_ticket',
        'Fotoğraf yüklemesi başlatılamadı.',
      );
    }

    final headers = <String, String>{};
    final rawHeaders = ticket['headers'];
    if (rawHeaders is Map) {
      for (final entry in rawHeaders.entries) {
        headers[entry.key.toString()] = entry.value.toString();
      }
    }

    final response = await client
        .put(Uri.parse(uploadUrl), headers: headers, body: bytes)
        .timeout(const Duration(seconds: 60));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        'upload_failed',
        'Fotoğraf yüklenemedi.',
      );
    }

    await api.postJson('/v1/media/$mediaId/complete');
    return mediaId;
  }
}

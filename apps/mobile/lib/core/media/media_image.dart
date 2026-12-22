import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Signed URLs change on every request, so the cache key drops the query
/// string. The same picture is then served from disk without a new download.
String mediaCacheKey(String url) {
  final index = url.indexOf('?');
  return index < 0 ? url : url.substring(0, index);
}

ImageProvider mediaImageProvider(String url) =>
    CachedNetworkImageProvider(url, cacheKey: mediaCacheKey(url));

/// Drop-in replacement for `Image.network` backed by the disk cache.
Widget mediaImage(
  String url, {
  Key? key,
  BoxFit? fit,
  double? width,
  double? height,
  bool gaplessPlayback = true,
  ImageErrorWidgetBuilder? errorBuilder,
  ImageLoadingBuilder? loadingBuilder,
}) {
  return Image(
    key: key,
    image: mediaImageProvider(url),
    fit: fit,
    width: width,
    height: height,
    gaplessPlayback: gaplessPlayback,
    errorBuilder: errorBuilder,
    loadingBuilder: loadingBuilder,
  );
}

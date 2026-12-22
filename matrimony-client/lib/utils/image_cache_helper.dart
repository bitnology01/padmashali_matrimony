import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

/// Build a stable cache key for ImageKit signed URLs by stripping `ik-t` and
/// `ik-s` while preserving the path and `tr` transformation parameter.
String stableImageCacheKey(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return url;
  final tr = uri.queryParameters['tr'];
  if (tr != null && tr.isNotEmpty) {
    return '${uri.origin}${uri.path}?tr=$tr';
  }
  return '${uri.origin}${uri.path}';
}

ImageProvider<Object> cachedImageProvider(String url) {
  return CachedNetworkImageProvider(
    url,
    cacheKey: stableImageCacheKey(url),
  );
}

Widget cachedNetworkImage(
  String url, {
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
  double? width,
  double? height,
  Widget Function(BuildContext, String)? placeholder,
  Widget Function(BuildContext, String, Object)? errorWidget,
}) {
  return CachedNetworkImage(
    imageUrl: url,
    cacheKey: stableImageCacheKey(url),
    fit: fit,
    alignment: alignment,
    width: width,
    height: height,
    placeholder: placeholder,
    errorWidget: errorWidget,
  );
}

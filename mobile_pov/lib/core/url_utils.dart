String trimTrailingSlash(String url) =>
    url.endsWith('/') ? url.substring(0, url.length - 1) : url;

String normalizeServerUrl(String raw) {
  var clean = raw.trim();
  if (clean.isEmpty) return '';
  if (clean.endsWith('/')) clean = trimTrailingSlash(clean);

  final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(clean);
  if (hasScheme &&
      !clean.toLowerCase().startsWith('http://') &&
      !clean.toLowerCase().startsWith('https://')) {
    return '';
  }

  final direct = Uri.tryParse(clean);
  if (direct != null &&
      (direct.scheme == 'http' || direct.scheme == 'https') &&
      direct.host.isNotEmpty) {
    return clean;
  }

  final prefixed = Uri.tryParse('http://$clean');
  if (prefixed == null || prefixed.host.isEmpty) return '';
  return 'http://$clean';
}

String joinUrl(String baseUrl, String path) {
  final cleanPath = path.replaceAll(RegExp(r'^/+'), '');
  if (cleanPath.startsWith('http://') || cleanPath.startsWith('https://')) {
    return cleanPath;
  }
  return '${trimTrailingSlash(baseUrl)}/$cleanPath';
}

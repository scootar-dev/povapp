import '../core/storage.dart';
import '../core/url_utils.dart';
import 'api_service.dart';

typedef ServerProbe = Future<bool> Function(String url);
typedef ServerConfigFetch = Future<Map<String, dynamic>> Function(String url);

abstract class ServerResolverStorage {
  Future<String> readBaseUrl();

  Future<bool> hasPublicBaseUrl();

  Future<void> writeBaseUrl(String url);

  Future<void> writePublicBaseUrl(String url);
}

class MobileServerResolverStorage implements ServerResolverStorage {
  const MobileServerResolverStorage();

  @override
  Future<String> readBaseUrl() => MobileStorage.getBaseUrl();

  @override
  Future<bool> hasPublicBaseUrl() => MobileStorage.hasPublicBaseUrl();

  @override
  Future<void> writeBaseUrl(String url) => MobileStorage.setBaseUrl(url);

  @override
  Future<void> writePublicBaseUrl(String url) =>
      MobileStorage.setPublicBaseUrl(url);
}

class ServerResolution {
  const ServerResolution({
    required this.baseUrl,
    required this.publicBaseUrl,
  });

  final String baseUrl;
  final String publicBaseUrl;
}

class ServerResolver {
  ServerResolver({
    ServerProbe? probe,
    ServerConfigFetch? fetchConfig,
    ServerResolverStorage? storage,
    String? fallbackUrl,
  })  : _probe = probe ??
            ((url) => ApiService().testConnection(
                  url,
                  const Duration(seconds: 3),
                )),
        _fetchConfig = fetchConfig ?? _defaultFetchConfig,
        _storage = storage ?? const MobileServerResolverStorage(),
        _fallbackUrl = fallbackUrl ?? MobileStorage.kioskHostnameUrl;

  final ServerProbe _probe;
  final ServerConfigFetch _fetchConfig;
  final ServerResolverStorage _storage;
  final String _fallbackUrl;

  static Future<Map<String, dynamic>> _defaultFetchConfig(String url) async {
    final res = await ApiService().getKioskConfig(
      url,
      const Duration(seconds: 3),
    );
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  Future<ServerResolution?> resolve() async {
    final saved = normalizeServerUrl(await _storage.readBaseUrl());
    final fallback = normalizeServerUrl(_fallbackUrl);
    final candidates = <String>[];
    for (final candidate in <String>[saved, fallback]) {
      if (candidate.isNotEmpty && !candidates.contains(candidate)) {
        candidates.add(candidate);
      }
    }

    for (final candidate in candidates) {
      if (!await _probe(candidate)) continue;

      String configured = '';
      try {
        final config = await _fetchConfig(candidate);
        configured =
            normalizeServerUrl(config['public_base_url']?.toString() ?? '');
      } catch (_) {
        configured = '';
      }
      final publicUrl = configured.isNotEmpty ? configured : candidate;

      if (!await _storage.hasPublicBaseUrl()) {
        await _storage.writePublicBaseUrl(publicUrl);
      }
      if (saved != candidate) {
        await _storage.writeBaseUrl(candidate);
      }
      return ServerResolution(baseUrl: candidate, publicBaseUrl: publicUrl);
    }
    return null;
  }
}

const Duration _serverRetryAfter = Duration(seconds: 10);

ServerResolution? _resolvedServer;
DateTime? _lastServerAttempt;
Future<ServerResolution?>? _pendingServerResolution;

Future<ServerResolution?> ensureServerConfigured() {
  final resolved = _resolvedServer;
  if (resolved != null) return Future.value(resolved);

  final lastAttempt = _lastServerAttempt;
  if (lastAttempt != null &&
      DateTime.now().difference(lastAttempt) < _serverRetryAfter) {
    return Future.value(null);
  }

  final pending = _pendingServerResolution;
  if (pending != null) return pending;

  final future = ServerResolver().resolve().then((result) {
    _resolvedServer = result;
    _lastServerAttempt = DateTime.now();
    return result;
  }).whenComplete(() {
    _pendingServerResolution = null;
  });
  _pendingServerResolution = future;
  return future;
}

void resetServerResolution() {
  _resolvedServer = null;
  _lastServerAttempt = null;
  _pendingServerResolution = null;
}

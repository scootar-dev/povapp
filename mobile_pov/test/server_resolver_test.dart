import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/services/server_resolver.dart';

class FakeServerStorage implements ServerResolverStorage {
  FakeServerStorage({this.baseUrl = '', this.hasPublic = false});

  String baseUrl;
  bool hasPublic;
  final List<String> writtenBase = <String>[];
  final List<String> writtenPublic = <String>[];

  @override
  Future<String> readBaseUrl() async => baseUrl;

  @override
  Future<bool> hasPublicBaseUrl() async => hasPublic;

  @override
  Future<void> writeBaseUrl(String url) async {
    baseUrl = url;
    writtenBase.add(url);
  }

  @override
  Future<void> writePublicBaseUrl(String url) async {
    hasPublic = true;
    writtenPublic.add(url);
  }
}

void main() {
  const savedUrl = 'http://10.0.0.5:8000';
  const hostnameUrl = 'http://povstudio.local:8000';

  test('memakai URL tersimpan yang masih terjangkau', () async {
    final storage = FakeServerStorage(baseUrl: savedUrl);
    final resolver = ServerResolver(
      storage: storage,
      fallbackUrl: hostnameUrl,
      probe: (url) async => url == savedUrl,
      fetchConfig: (_) async => <String, dynamic>{
        'public_base_url': 'http://pov.example.test',
      },
    );

    final result = await resolver.resolve();

    expect(result?.baseUrl, savedUrl);
    expect(result?.publicBaseUrl, 'http://pov.example.test');
    expect(storage.writtenBase, isEmpty);
    expect(storage.writtenPublic, <String>['http://pov.example.test']);
  });

  test('jatuh ke hostname ketika URL tersimpan gagal', () async {
    final storage = FakeServerStorage(baseUrl: savedUrl);
    final resolver = ServerResolver(
      storage: storage,
      fallbackUrl: hostnameUrl,
      probe: (url) async => url == hostnameUrl,
      fetchConfig: (_) async => <String, dynamic>{},
    );

    final result = await resolver.resolve();

    expect(result?.baseUrl, hostnameUrl);
    expect(result?.publicBaseUrl, hostnameUrl);
    expect(storage.writtenBase, <String>[hostnameUrl]);
    expect(storage.writtenPublic, <String>[hostnameUrl]);
  });

  test('tidak menimpa URL publik yang sudah diisi manual', () async {
    final storage = FakeServerStorage(baseUrl: savedUrl, hasPublic: true);
    final resolver = ServerResolver(
      storage: storage,
      fallbackUrl: hostnameUrl,
      probe: (url) async => url == hostnameUrl,
      fetchConfig: (_) async => <String, dynamic>{
        'public_base_url': 'http://pov.example.test',
      },
    );

    final result = await resolver.resolve();

    expect(result?.baseUrl, hostnameUrl);
    expect(storage.writtenPublic, isEmpty);
  });

  test('mengembalikan null bila semua kandidat gagal', () async {
    final storage = FakeServerStorage(baseUrl: savedUrl);
    final resolver = ServerResolver(
      storage: storage,
      fallbackUrl: hostnameUrl,
      probe: (_) async => false,
      fetchConfig: (_) async => <String, dynamic>{},
    );

    final result = await resolver.resolve();

    expect(result, isNull);
    expect(storage.writtenBase, isEmpty);
    expect(storage.writtenPublic, isEmpty);
  });
}

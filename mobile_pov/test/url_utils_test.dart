import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/core/url_utils.dart';

void main() {
  test('normalisasi menerima IP tanpa scheme', () {
    expect(normalizeServerUrl('192.168.1.5:8000'), 'http://192.168.1.5:8000');
    expect(normalizeServerUrl('localhost:8000/'), 'http://localhost:8000');
  });

  test('normalisasi menerima hostname LAN tanpa scheme', () {
    expect(normalizeServerUrl('povstudio.local:8000'),
        'http://povstudio.local:8000');
    expect(normalizeServerUrl('povstudio.lan/'),
        'http://povstudio.lan');
  });

  test('normalisasi mempertahankan http dan https', () {
    expect(normalizeServerUrl(' https://pov.example.com '),
        'https://pov.example.com');
    expect(normalizeServerUrl('http://127.0.0.1:8000'),
        'http://127.0.0.1:8000');
  });

  test('normalisasi menolak scheme selain http/https', () {
    expect(normalizeServerUrl('ftp://192.168.1.5'), '');
    expect(normalizeServerUrl(''), '');
  });

  test('joinUrl tidak menggandakan slash', () {
    expect(joinUrl('http://host:8000/', '/storage/a.jpg'),
        'http://host:8000/storage/a.jpg');
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/services/faq_matcher.dart';

void main() {
  test('FAQ matcher menemukan jawaban mulai sesi', () {
    final result = FaqMatcher.match('bagaimana cara mulai sesi foto?');
    expect(result.found, isTrue);
    expect(result.item?.id, 'start');
    expect(result.item?.answer, contains('Lanjut Foto'));
  });

  test('FAQ matcher menemukan jawaban QR hp lain', () {
    final result = FaqMatcher.match('qr tidak bisa dibuka di hp lain');
    expect(result.found, isTrue);
    expect(result.item?.id, 'download');
  });

  test('FAQ matcher memberi fallback untuk pertanyaan asing', () {
    final result = FaqMatcher.match('cuaca di mars bagaimana');
    expect(result.found, isFalse);
    expect(FaqMatcher.answer('cuaca di mars bagaimana'), contains('belum punya jawaban'));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/core/session_pricing.dart';

void main() {
  test('formats rupiah with thousands separators', () {
    expect(formatRupiah(15000), 'Rp 15.000');
    expect(formatRupiah(1500000), 'Rp 1.500.000');
    expect(formatRupiah(0), 'Rp 0');
  });

  test('builds session duration and price label', () {
    expect(sessionInfoLabel(), 'Sesi 10 menit • Rp 15.000');
    expect(
      sessionInfoLabel(durationMinutes: 15, price: 25000),
      'Sesi 15 menit • Rp 25.000',
    );
  });
}

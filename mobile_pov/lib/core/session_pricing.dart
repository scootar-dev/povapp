const int kSessionDurationMinutes = 10;
const int kSessionPrice = 15000;

String formatRupiah(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }

  return '${amount < 0 ? '-' : ''}Rp $buffer';
}

String sessionInfoLabel({
  int durationMinutes = kSessionDurationMinutes,
  int price = kSessionPrice,
}) => 'Sesi $durationMinutes menit • ${formatRupiah(price)}';

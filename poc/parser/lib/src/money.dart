/// Tiện ích tiền tệ VND.
///
/// VND thực tế không dùng phần thập phân; cả "." và "," trong thông báo ngân
/// hàng đều là dấu phân cách hàng nghìn, nên ta bỏ hết để lấy số nguyên.
int? parseVndAmount(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// Định dạng VND có dấu chấm phân cách hàng nghìn: 50000000 -> "50.000.000".
String formatVnd(int amount) {
  final s = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${amount < 0 ? '-' : ''}${buf.toString()}';
}

/// Đọc số tiền thành chữ tiếng Việt (rút gọn theo bậc nghìn/triệu/tỷ) để TTS
/// phát ra tự nhiên: 50000000 -> "năm mươi triệu đồng".
String vndToWords(int amount) {
  if (amount == 0) return 'không đồng';
  final neg = amount < 0;
  var n = amount.abs();

  const units = ['', 'nghìn', 'triệu', 'tỷ'];
  final groups = <int>[];
  while (n > 0) {
    groups.add(n % 1000);
    n ~/= 1000;
  }
  // Nếu quá lớn (> hàng nghìn tỷ) thì gộp phần tỷ lại.
  final parts = <String>[];
  for (var i = groups.length - 1; i >= 0; i--) {
    if (groups[i] == 0) continue;
    final unit = i < units.length ? units[i] : 'tỷ';
    parts.add('${_threeDigitsToWords(groups[i])} $unit'.trim());
  }
  final words = parts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  return '${neg ? 'âm ' : ''}$words đồng';
}

const _digitWords = [
  'không', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín',
];

String _threeDigitsToWords(int n) {
  final hundreds = n ~/ 100;
  final tens = (n % 100) ~/ 10;
  final ones = n % 10;
  final out = <String>[];
  if (hundreds > 0) out.add('${_digitWords[hundreds]} trăm');
  if (tens > 1) {
    out.add('${_digitWords[tens]} mươi');
    if (ones == 1) {
      out.add('mốt');
    } else if (ones == 5) {
      out.add('lăm');
    } else if (ones > 0) {
      out.add(_digitWords[ones]);
    }
  } else if (tens == 1) {
    out.add('mười');
    if (ones == 5) {
      out.add('lăm');
    } else if (ones > 0) {
      out.add(_digitWords[ones]);
    }
  } else if (ones > 0) {
    if (hundreds > 0) out.add('lẻ');
    out.add(_digitWords[ones]);
  }
  return out.join(' ');
}

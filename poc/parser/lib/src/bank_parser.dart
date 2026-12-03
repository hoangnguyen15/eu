import 'money.dart';
import 'transaction.dart';

/// Bộ phân tích thông báo biến động số dư (Module B).
///
/// Thiết kế theo lớp, không phụ thuộc định dạng cứng của một ngân hàng:
///  1. Nhận diện ngân hàng theo từ khóa / tên người gửi (sender).
///  2. Tìm mọi "token tiền" kèm vị trí và dấu +/-.
///  3. Xác định token nào là SỐ DƯ (đứng sau từ khóa số dư) -> phần còn lại là
///     SỐ TIỀN giao dịch.
///  4. Xác định chiều tiền vào/ra theo dấu +/- hoặc từ khóa.
///  5. Tách thời gian và nội dung chuyển khoản.
///  6. Tính độ tin cậy + cảnh báo.
class BankParser {
  /// Từ khóa nhận diện ngân hàng -> tên chuẩn. Mở rộng dễ dàng.
  static const Map<String, String> _bankKeywords = {
    'vietcombank': 'Vietcombank',
    'vcb': 'Vietcombank',
    'techcombank': 'Techcombank',
    'tcb': 'Techcombank',
    'mbbank': 'MB Bank',
    'mb bank': 'MB Bank',
    'mb': 'MB Bank',
    'quan doi': 'MB Bank',
    'acb': 'ACB',
    'bidv': 'BIDV',
    'vietinbank': 'VietinBank',
    'viettinbank': 'VietinBank',
    'agribank': 'Agribank',
    'tpbank': 'TPBank',
    'vpbank': 'VPBank',
    'sacombank': 'Sacombank',
    'mbbank quan doi': 'MB Bank',
    'cake': 'Cake by VPBank',
    'timo': 'Timo',
  };

  static final RegExp _moneyRe = RegExp(
    r'([+\-])?\s*(\d[\d.,]*\d|\d)\s*(VN[DĐÐ]|đồng|đ|Đ)',
    caseSensitive: false,
  );

  // Từ khóa đứng ngay trước token số dư.
  static final RegExp _balanceCueRe = RegExp(
    r'(so du|số dư|sd|sdc|số dư hiện tại|available|avail bal|balance)\s*[:\-]?\s*$',
    caseSensitive: false,
  );

  static final RegExp _inflowRe = RegExp(
    r'(ghi co|ghi có|tien vao|tiền vào|nhan tu|nhận từ|nhan tien|nhận tiền|credit|\bthu\b|cong tien|ntien)',
    caseSensitive: false,
  );
  static final RegExp _outflowRe = RegExp(
    r'(ghi no|ghi nợ|tien ra|tiền ra|thanh toan|thanh toán|chuyen tien|chuyển tiền|chuyen khoan di|rut tien|rút tiền|debit|chi tien|mua)',
    caseSensitive: false,
  );

  // Nội dung chuyển khoản.
  static final RegExp _contentRe = RegExp(
    r'(?:\bN[DĐ]\b|noi dung|nội dung|ref\s*nd|mo ta|mô tả|content|remark|\bdescription\b)\s*[:\-]?\s*(.+)$',
    caseSensitive: false,
  );

  /// Phân tích một thông báo thô thành [Transaction] chuẩn hóa.
  ///
  /// [sender] (tùy chọn) là tên/đầu số người gửi, giúp nhận diện ngân hàng khi
  /// nội dung không chứa tên (vd SMS từ brandname "Vietcombank").
  Transaction parse(
    String raw, {
    String source = 'manual',
    String? sender,
    DateTime? now,
  }) {
    now ??= DateTime.now();
    final text = raw.replaceAll(RegExp(r'[ ]'), ' ').trim();
    final flat = text.replaceAll(RegExp(r'\s+'), ' ');
    final lower = flat.toLowerCase();
    final warnings = <String>[];
    var score = 0.0;

    // 1) Ngân hàng.
    final bank = _detectBank(lower, sender);
    if (bank != null) {
      score += 0.2;
    } else {
      warnings.add('Không nhận diện được ngân hàng.');
    }

    // 2) Token tiền.
    final monies = _moneyRe.allMatches(flat).toList();
    if (monies.isEmpty) {
      warnings.add('Không tìm thấy số tiền — có thể không phải thông báo giao dịch.');
      return Transaction(
        rawMessage: raw,
        source: source,
        bankName: bank,
        warnings: warnings,
        confidence: score.clamp(0, 1),
      );
    }

    // 3) Tách số dư vs số tiền giao dịch.
    int? balance;
    int? balanceMatchIndex;
    for (var i = 0; i < monies.length; i++) {
      final m = monies[i];
      final before = flat.substring(0, m.start);
      if (_balanceCueRe.hasMatch(before)) {
        balance = parseVndAmount(m.group(2)!);
        balanceMatchIndex = i;
        break;
      }
    }
    // Nếu không có cue rõ ràng nhưng có đúng 2 token tiền: token sau là số dư.
    if (balance == null && monies.length >= 2) {
      // Heuristic: token lớn hơn & không mang dấu thường là số dư.
      balanceMatchIndex = monies.length - 1;
      balance = parseVndAmount(monies[balanceMatchIndex].group(2)!);
      warnings.add('Số dư suy đoán theo vị trí (không có từ khóa "số dư").');
    }
    if (balance != null) score += 0.15;

    // Số tiền giao dịch: token đầu tiên không phải số dư; ưu tiên token có dấu.
    RegExpMatch? amountMatch;
    for (var i = 0; i < monies.length; i++) {
      if (i == balanceMatchIndex) continue;
      amountMatch = monies[i];
      if ((monies[i].group(1) ?? '').isNotEmpty) break; // có dấu +/- -> chắc chắn
    }
    amountMatch ??= monies.first;
    final amount = parseVndAmount(amountMatch.group(2)!);
    if (amount != null) score += 0.3;

    // 4) Chiều tiền.
    final sign = amountMatch.group(1) ?? '';
    TxDirection dir;
    if (sign == '+') {
      dir = TxDirection.inflow;
      score += 0.2;
    } else if (sign == '-') {
      dir = TxDirection.outflow;
      score += 0.2;
    } else if (_inflowRe.hasMatch(lower) && !_outflowRe.hasMatch(lower)) {
      dir = TxDirection.inflow;
      score += 0.1;
    } else if (_outflowRe.hasMatch(lower) && !_inflowRe.hasMatch(lower)) {
      dir = TxDirection.outflow;
      score += 0.1;
    } else {
      dir = TxDirection.unknown;
      warnings.add('Không xác định được chiều tiền vào/ra (thiếu dấu +/- và từ khóa).');
    }

    // 5) Thời gian + nội dung.
    final txTime = _parseTime(flat, now);
    if (txTime == null) {
      warnings.add('Không nhận diện được thời gian giao dịch.');
    } else {
      score += 0.1;
    }

    String? content;
    final cm = _contentRe.firstMatch(text);
    if (cm != null) {
      content = cm.group(1)?.trim();
      // cắt phần đuôi kiểu mã ref dài nếu dính sang dòng khác
      content = content?.split(RegExp(r'[\r\n]')).first.trim();
      if (content != null && content.isNotEmpty) score += 0.05;
    }

    return Transaction(
      rawMessage: raw,
      source: source,
      bankName: bank,
      direction: dir,
      amount: amount,
      balance: balance,
      content: (content != null && content.isNotEmpty) ? content : null,
      transactionTime: txTime,
      warnings: warnings,
      confidence: score.clamp(0, 1),
    );
  }

  String? _detectBank(String lower, String? sender) {
    if (sender != null) {
      final s = sender.toLowerCase();
      for (final e in _bankKeywords.entries) {
        if (s.contains(e.key)) return e.value;
      }
    }
    // Ưu tiên khớp từ khóa dài trước (vd "mb bank" trước "mb").
    final keys = _bankKeywords.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final k in keys) {
      final re = RegExp(r'(^|[^a-z])' + RegExp.escape(k) + r'([^a-z]|$)');
      if (re.hasMatch(lower)) return _bankKeywords[k];
    }
    return null;
  }

  DateTime? _parseTime(String flat, DateTime now) {
    // Ngày: dd/mm/yyyy | dd-mm-yyyy | dd.mm.yy
    final dateRe =
        RegExp(r'(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{2,4})');
    // Giờ: HH:MM(:SS) hoặc HHhMM
    final timeRe = RegExp(r'(\d{1,2})[:h](\d{2})(?::(\d{2}))?');

    final dm = dateRe.firstMatch(flat);
    final tm = timeRe.firstMatch(flat);
    if (dm == null && tm == null) return null;

    int day = now.day, month = now.month, year = now.year;
    if (dm != null) {
      day = int.parse(dm.group(1)!);
      month = int.parse(dm.group(2)!);
      year = int.parse(dm.group(3)!);
      if (year < 100) year += 2000;
      if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    }
    int hour = 0, minute = 0, second = 0;
    if (tm != null) {
      hour = int.parse(tm.group(1)!);
      minute = int.parse(tm.group(2)!);
      second = tm.group(3) != null ? int.parse(tm.group(3)!) : 0;
      if (hour > 23 || minute > 59) return null;
    }
    return DateTime(year, month, day, hour, minute, second);
  }
}

import 'package:bank_parser/bank_parser.dart';
import 'package:test/test.dart';

/// Thời điểm cố định để test ổn định.
final _now = DateTime(2026, 12, 3, 15, 0, 0);

void main() {
  final p = BankParser();

  group('Vietcombank — tiền vào', () {
    final t = p.parse(
      'Vietcombank: TK 0011001234567 +50,000,000VND luc 14:30 03/12/2026. '
      'So du 120,000,000VND. ND: NGUYEN VAN A chuyen tien',
      source: 'shortcuts',
      now: _now,
    );
    test('ngân hàng', () => expect(t.bankName, 'Vietcombank'));
    test('chiều tiền', () => expect(t.direction, TxDirection.inflow));
    test('số tiền', () => expect(t.amount, 50000000));
    test('số dư', () => expect(t.balance, 120000000));
    test('nội dung', () => expect(t.content, 'NGUYEN VAN A chuyen tien'));
    test('thời gian', () =>
        expect(t.transactionTime, DateTime(2026, 12, 3, 14, 30)));
    test('tin cậy cao', () => expect(t.confidence, greaterThanOrEqualTo(0.9)));
    test('không cảnh báo', () => expect(t.warnings, isEmpty));
  });

  group('Techcombank — tiền ra, phân cách bằng dấu chấm, năm 2 chữ số', () {
    final t = p.parse(
      'TK 19012345678: -2.500.000VND 09:05 03/12/26. So du 7.500.000VND. '
      'ND: Thanh toan hoa don EVN',
      sender: 'Techcombank',
      now: _now,
    );
    test('ngân hàng theo sender', () => expect(t.bankName, 'Techcombank'));
    test('chiều tiền ra', () => expect(t.direction, TxDirection.outflow));
    test('số tiền', () => expect(t.amount, 2500000));
    test('số dư', () => expect(t.balance, 7500000));
    test('năm 2 chữ số -> 2026', () =>
        expect(t.transactionTime, DateTime(2026, 12, 3, 9, 5)));
    test('nội dung', () => expect(t.content, 'Thanh toan hoa don EVN'));
  });

  group('MB Bank — phân cách bằng dấu | , SD viết tắt', () {
    final t = p.parse(
      'MB: TK 0901234567|GD: +1,200,000VND 20:15 02/12/2026|SD: 3,200,000VND|'
      'ND: CT tu TRAN THI B',
      now: _now,
    );
    test('ngân hàng', () => expect(t.bankName, 'MB Bank'));
    test('chiều tiền', () => expect(t.direction, TxDirection.inflow));
    test('số tiền', () => expect(t.amount, 1200000));
    test('số dư', () => expect(t.balance, 3200000));
    test('nội dung', () => expect(t.content, 'CT tu TRAN THI B'));
  });

  group('ACB — không dấu +/- , suy ra chiều từ từ khóa', () {
    final t = p.parse(
      'ACB: TK 123456789 ghi co 1,000,000 VND luc 14:30 03/12/2026. '
      'So du 5,000,000 VND. ND: hoan tien',
      now: _now,
    );
    test('ngân hàng', () => expect(t.bankName, 'ACB'));
    test('chiều tiền từ "ghi co"', () =>
        expect(t.direction, TxDirection.inflow));
    test('số tiền', () => expect(t.amount, 1000000));
    test('số dư', () => expect(t.balance, 5000000));
  });

  group('BIDV — đơn vị "đ", không có từ khóa số dư rõ ràng', () {
    final t = p.parse(
      'BIDV 03/12/2026 14:30 TK *1234 GD -3.000.000đ con lai 20.000.000đ',
      now: _now,
    );
    test('ngân hàng', () => expect(t.bankName, 'BIDV'));
    test('chiều tiền ra', () => expect(t.direction, TxDirection.outflow));
    test('số tiền', () => expect(t.amount, 3000000));
    test('số dư suy đoán theo vị trí', () => expect(t.balance, 20000000));
    test('có cảnh báo suy đoán', () =>
        expect(t.warnings.any((w) => w.contains('suy đoán')), isTrue));
  });

  group('Trường hợp lỗi / nhập nhằng', () {
    test('không phải thông báo giao dịch -> không có số tiền', () {
      final t = p.parse('OTP cua ban la 123456', now: _now);
      expect(t.amount, isNull);
      expect(t.warnings, isNotEmpty);
      expect(t.confidence, lessThan(0.5));
    });

    test('thiếu chiều tiền -> UNKNOWN + cảnh báo', () {
      final t = p.parse(
        'TK abc: 500,000 VND. So du 2,000,000 VND',
        now: _now,
      );
      expect(t.direction, TxDirection.unknown);
      expect(t.amount, 500000);
      expect(t.warnings.any((w) => w.contains('chiều tiền')), isTrue);
    });
  });

  group('JSON khớp cấu trúc spec (mục 4)', () {
    final t = p.parse(
      'Vietcombank: TK 0011001234567 +50,000,000VND luc 14:30 03/12/2026. '
      'So du 120,000,000VND. ND: NGUYEN VAN A chuyen tien',
      source: 'shortcuts',
      now: _now,
    );
    final j = t.toJson();
    test('có đủ khóa', () {
      for (final k in [
        'bank_name', 'transaction_type', 'amount', 'balance', 'content',
        'transaction_time', 'source', 'raw_message', 'created_at',
      ]) {
        expect(j.containsKey(k), isTrue, reason: 'thiếu khóa $k');
      }
    });
    test('transaction_type = IN', () => expect(j['transaction_type'], 'IN'));
    test('roundtrip fromJson', () {
      final back = Transaction.fromJson(j);
      expect(back.amount, t.amount);
      expect(back.direction, t.direction);
      expect(back.bankName, t.bankName);
    });
  });

  group('Chống trùng (dedupeKey)', () {
    final raw = 'MB: +1,000,000VND 10:00 03/12/2026 SD: 2,000,000VND ND: test';
    test('hai lần parse cùng nội dung -> cùng khóa', () {
      final a = p.parse(raw, now: _now);
      final b = p.parse(raw, now: _now.add(const Duration(minutes: 5)));
      expect(a.dedupeKey, b.dedupeKey);
    });
  });

  group('Chuyển số tiền thành chữ (TTS)', () {
    test('50 triệu', () => expect(vndToWords(50000000), 'năm mươi triệu đồng'));
    test('120 triệu',
        () => expect(vndToWords(120000000), 'một trăm hai mươi triệu đồng'));
    test('1 tỷ 200 triệu',
        () => expect(vndToWords(1200000000), 'một tỷ hai trăm triệu đồng'));
    test('2 triệu rưỡi',
        () => expect(vndToWords(2500000), 'hai triệu năm trăm nghìn đồng'));
    test('định dạng', () => expect(formatVnd(50000000), '50.000.000'));
  });

  group('Câu đọc TTS', () {
    test('đủ thành phần', () {
      final t = p.parse(
        'Vietcombank +50,000,000VND 14:30 03/12/2026 So du 120,000,000VND '
        'ND: NGUYEN VAN A chuyen tien',
        now: _now,
      );
      final s = buildSpeech(t);
      expect(s, contains('Vietcombank'));
      expect(s, contains('tiền vào'));
      expect(s, contains('năm mươi triệu đồng'));
      expect(s, contains('NGUYEN VAN A chuyen tien'));
      expect(s, contains('Số dư'));
    });
  });
}

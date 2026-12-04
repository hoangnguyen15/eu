import 'dart:convert';
import 'dart:io';

import 'package:bank_parser/bank_parser.dart';

/// Mô phỏng chính xác dữ liệu mà Apple Shortcuts gửi vào app qua URL scheme,
/// rồi giải mã đúng như IntakeService trong app Flutter làm.
///
/// Đây là bằng chứng (chạy được trên mọi nền tảng) cho đoạn: Shortcut -> URL
/// -> app nhận -> parse. Phần duy nhất KHÔNG kiểm chứng được ở đây là iOS thật
/// mở app bằng URL và phát âm thanh — xem POC_REPORT.md.
///
/// Dùng:  dart run bin/deeplink_demo.dart "banktx://add?text=...&source=shortcuts"
void main(List<String> args) {
  final url = args.isNotEmpty
      ? args.first
      : 'banktx://add?source=shortcuts&text=' +
          Uri.encodeQueryComponent(
              'Vietcombank: TK 0011001234567 +50,000,000VND luc 14:30 '
              '03/12/2026. So du 120,000,000VND. ND: NGUYEN VAN A chuyen tien');

  final uri = Uri.parse(url);
  if (uri.scheme != 'banktx' || uri.host != 'add') {
    stderr.writeln('URL không hợp lệ (cần banktx://add?...)');
    exit(1);
  }

  final parser = BankParser();
  final q = uri.queryParameters;
  final source = q['source'] ?? 'shortcuts';

  Transaction tx;
  if (q['json'] != null && jsonDecode(q['json']!)['amount'] != null) {
    tx = Transaction.fromJson(
        jsonDecode(q['json']!) as Map<String, dynamic>..['source'] = source);
  } else {
    final text = q['text'] ?? '';
    tx = parser.parse(text, source: source, sender: q['sender']);
  }

  stdout.writeln('URL nhận được : $url');
  stdout.writeln('→ JSON        : '
      '${const JsonEncoder.withIndent('  ').convert(tx.toJson())}');
  stdout.writeln('→ 🔊 ĐỌC       : ${buildSpeech(tx)}');
}

import 'money.dart';
import 'transaction.dart';

/// Sinh câu đọc tiếng Việt cho một giao dịch (Module D, phần không phụ thuộc
/// nền tảng). App Flutter chỉ việc đưa chuỗi này vào AVSpeechSynthesizer /
/// flutter_tts.
///
/// Ví dụ: "Vietcombank, tiền vào năm mươi triệu đồng. Nội dung: Nguyen Van A
/// chuyen tien. Số dư một trăm hai mươi triệu đồng."
String buildSpeech(
  Transaction t, {
  bool speakBalance = true,
  bool speakContent = true,
}) {
  final parts = <String>[];

  if (t.bankName != null) parts.add(t.bankName!);

  final verb = switch (t.direction) {
    TxDirection.inflow => 'tiền vào',
    TxDirection.outflow => 'tiền ra',
    TxDirection.unknown => 'biến động',
  };
  if (t.amount != null) {
    parts.add('$verb ${vndToWords(t.amount!)}');
  } else {
    parts.add('$verb, không rõ số tiền');
  }

  if (speakContent && t.content != null && t.content!.trim().isNotEmpty) {
    parts.add('Nội dung: ${t.content!.trim()}');
  }

  if (speakBalance && t.balance != null) {
    parts.add('Số dư ${vndToWords(t.balance!)}');
  }

  var s = parts.join('. ');
  if (!s.endsWith('.')) s = '$s.';
  return s;
}

/// Phiên bản hiển thị ngắn gọn (dùng cho dòng phụ ở màn hình lịch sử).
String buildSummaryLine(Transaction t) {
  final sign = switch (t.direction) {
    TxDirection.inflow => '+',
    TxDirection.outflow => '-',
    TxDirection.unknown => '',
  };
  final amt = t.amount != null ? '$sign${formatVnd(t.amount!)}đ' : '—';
  final bank = t.bankName ?? 'Không rõ NH';
  return '$bank  $amt';
}

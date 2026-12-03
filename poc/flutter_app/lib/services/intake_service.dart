import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:bank_parser/bank_parser.dart';

/// Module A (phía Flutter): nhận dữ liệu từ Apple Shortcuts.
///
/// Kênh chính dùng cho POC: **URL scheme**.
/// Shortcut gọi:  banktx://add?text=<nội_dung_thông_báo_đã_URL_encode>&source=shortcuts
/// (hoặc gửi thẳng JSON đã parse: banktx://add?json=<json_đã_encode>)
///
/// iOS mở app bằng URL này -> app_links bắt được -> ta parse & lưu.
class IntakeService {
  final _appLinks = AppLinks();
  final BankParser _parser = BankParser();
  StreamSubscription<Uri>? _sub;

  /// Gọi khi app khởi động. [onTransaction] nhận giao dịch đã parse.
  Future<void> start(FutureOr<void> Function(Transaction) onTransaction) async {
    // 1) Link mở app khi đang chạy nền.
    _sub = _appLinks.uriLinkStream.listen((uri) => _handle(uri, onTransaction));
    // 2) Link mở app từ trạng thái tắt (cold start).
    final initial = await _appLinks.getInitialLink();
    if (initial != null) await _handle(initial, onTransaction);
  }

  Future<void> _handle(
      Uri uri, FutureOr<void> Function(Transaction) onTransaction) async {
    if (uri.scheme != 'banktx' || uri.host != 'add') return;
    final tx = parseUri(uri);
    if (tx != null) await onTransaction(tx);
  }

  /// Tách [Transaction] từ URI (tách riêng để test được).
  Transaction? parseUri(Uri uri) {
    final q = uri.queryParameters;
    final source = q['source'] ?? 'shortcuts';

    // Trường hợp Shortcut đã tự dựng JSON đầy đủ.
    if (q['json'] != null) {
      try {
        final map = jsonDecode(q['json']!) as Map<String, dynamic>;
        map['source'] ??= source;
        // Vẫn chạy parser nếu chỉ có raw; nếu JSON đã đủ trường thì dùng luôn.
        if (map['amount'] != null) return Transaction.fromJson(map);
        if (map['raw_message'] != null) {
          return _parser.parse(map['raw_message'] as String,
              source: source, sender: map['bank_name'] as String?);
        }
      } catch (_) {/* rơi xuống nhánh text */}
    }

    final text = q['text'];
    if (text == null || text.trim().isEmpty) return null;
    return _parser.parse(text, source: source, sender: q['sender']);
  }

  void dispose() => _sub?.cancel();
}

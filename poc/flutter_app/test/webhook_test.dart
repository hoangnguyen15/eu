import 'dart:convert';

import 'package:bank_notification_reader/services/webhook_service.dart';
import 'package:bank_parser/bank_parser.dart';
import 'package:flutter_test/flutter_test.dart';

// Chạy: cd poc/flutter_app && flutter test test/webhook_test.dart
void main() {
  final tx = BankParser().parse(
    'Vietcombank +50,000,000VND 14:30 03/12/2026 So du 120,000,000VND '
    'ND: test',
    source: 'poc-test',
  );

  group('payload đúng schema backend', () {
    final p = WebhookService.buildPayload(const WebhookConfig(), tx);
    test('đủ 6 khóa', () {
      for (final k in ['id', 'package', 'title', 'text', 'posted_at', 'device']) {
        expect(p.containsKey(k), isTrue, reason: 'thiếu $k');
      }
    });
    test('text = nội dung thô để backend parse',
        () => expect(p['text'], tx.rawMessage));
    test('posted_at là epoch ms',
        () => expect(p['posted_at'], tx.transactionTime!.millisecondsSinceEpoch));
    test('title = tên ngân hàng', () => expect(p['title'], 'Vietcombank'));
  });

  group('auth', () {
    test('bearer -> Authorization header', () {
      final (headers, _) = WebhookService.buildRequest(
        const WebhookConfig(secret: 'S3cret', authMode: AuthMode.bearer),
        tx,
      );
      expect(headers['Authorization'], 'Bearer S3cret');
    });

    test('customHeader -> header tên tùy chỉnh', () {
      final (headers, _) = WebhookService.buildRequest(
        const WebhookConfig(
            secret: 'S3cret',
            authMode: AuthMode.customHeader,
            headerName: 'X-Secret'),
        tx,
      );
      expect(headers['X-Secret'], 'S3cret');
    });

    test('bodyField -> thêm trường pass vào JSON', () {
      final (_, body) = WebhookService.buildRequest(
        const WebhookConfig(secret: 'S3cret', authMode: AuthMode.bodyField),
        tx,
      );
      expect(jsonDecode(body)['pass'], 'S3cret');
    });
  });
}

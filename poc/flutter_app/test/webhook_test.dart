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

  test('bearer -> Authorization header, secret không nằm trong body', () {
    final (headers, body) = WebhookService.buildRequest(
      const WebhookConfig(secret: 'S3cret', authMode: AuthMode.bearer),
      tx,
    );
    expect(headers['Authorization'], 'Bearer S3cret');
    expect(jsonDecode(body).containsKey('pass'), isFalse);
    expect(jsonDecode(body)['amount'], 50000000);
  });

  test('apiKey -> X-Api-Key header', () {
    final (headers, _) = WebhookService.buildRequest(
      const WebhookConfig(secret: 'S3cret', authMode: AuthMode.apiKey),
      tx,
    );
    expect(headers['X-Api-Key'], 'S3cret');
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
    final (headers, body) = WebhookService.buildRequest(
      const WebhookConfig(secret: 'S3cret', authMode: AuthMode.bodyField),
      tx,
    );
    expect(headers.containsKey('Authorization'), isFalse);
    expect(jsonDecode(body)['pass'], 'S3cret');
  });
}

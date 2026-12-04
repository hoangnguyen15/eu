import 'dart:convert';

import 'package:bank_parser/bank_parser.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Module đẩy giao dịch lên backend (webhook) — ví dụ để tự xác nhận thanh
/// toán cho shop.
///
/// BẢO MẬT: URL và mật khẩu KHÔNG hard-code trong mã nguồn / không commit.
/// Người dùng nhập ở màn hình Cài đặt; lưu cục bộ bằng shared_preferences.
///
/// Cách đặt mật khẩu có thể cấu hình vì mỗi backend một kiểu:
///   - bearer      : header `Authorization: Bearer <secret>`
///   - apiKey       : header `X-Api-Key: <secret>`
///   - bodyField    : thêm trường (vd `pass`) vào JSON body
///   - customHeader : header tên tùy chỉnh (vd `X-Secret`) = <secret>
enum AuthMode { bearer, apiKey, bodyField, customHeader }

class WebhookConfig {
  final bool enabled;
  final String url;
  final String secret;
  final AuthMode authMode;
  final String bodyFieldName; // dùng khi authMode == bodyField
  final String headerName; // dùng khi authMode == customHeader
  final String deviceName; // trường "device" trong payload backend

  const WebhookConfig({
    this.enabled = false,
    this.url = '',
    this.secret = '',
    this.authMode = AuthMode.bearer,
    this.bodyFieldName = 'pass',
    this.headerName = 'X-Secret',
    this.deviceName = 'ios-bank-reader',
  });

  static Future<WebhookConfig> load() async {
    final p = await SharedPreferences.getInstance();
    return WebhookConfig(
      enabled: p.getBool('wh_enabled') ?? false,
      url: p.getString('wh_url') ?? '',
      secret: p.getString('wh_secret') ?? '',
      authMode: AuthMode.values[p.getInt('wh_auth') ?? 0],
      bodyFieldName: p.getString('wh_field') ?? 'pass',
      headerName: p.getString('wh_header') ?? 'X-Secret',
      deviceName: p.getString('wh_device') ?? 'ios-bank-reader',
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('wh_enabled', enabled);
    await p.setString('wh_url', url);
    await p.setString('wh_secret', secret);
    await p.setInt('wh_auth', authMode.index);
    await p.setString('wh_field', bodyFieldName);
    await p.setString('wh_header', headerName);
    await p.setString('wh_device', deviceName);
  }

  WebhookConfig copyWith({
    bool? enabled,
    String? url,
    String? secret,
    AuthMode? authMode,
    String? bodyFieldName,
    String? headerName,
    String? deviceName,
  }) =>
      WebhookConfig(
        enabled: enabled ?? this.enabled,
        url: url ?? this.url,
        secret: secret ?? this.secret,
        authMode: authMode ?? this.authMode,
        bodyFieldName: bodyFieldName ?? this.bodyFieldName,
        headerName: headerName ?? this.headerName,
        deviceName: deviceName ?? this.deviceName,
      );
}

class WebhookResult {
  final bool ok;
  final int? status;
  final String body;
  const WebhookResult(this.ok, this.status, this.body);
}

class WebhookService {
  /// Map giao dịch -> payload backend yêu cầu:
  /// { id, package, title, text, posted_at(ms), device }.
  /// Backend tự parse trường `text`; app gửi nội dung thô + metadata.
  static Map<String, dynamic> buildPayload(WebhookConfig cfg, Transaction t) {
    final when = t.transactionTime ?? t.createdAt;
    return {
      'id': t.dedupeKey, // khóa idempotent, cũng để backend chống trùng
      'package': t.bankName != null
          ? 'ios.bankreader.${t.bankName!.toLowerCase().replaceAll(' ', '')}'
          : 'ios.bankreader',
      'title': t.bankName ?? 'Thông báo biến động số dư',
      'text': t.rawMessage,
      'posted_at': when.millisecondsSinceEpoch,
      'device': cfg.deviceName,
    };
  }

  /// Dựng (headers, body) theo cấu hình — tách riêng để test được.
  static (Map<String, String>, String) buildRequest(
      WebhookConfig cfg, Transaction t) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final payload = buildPayload(cfg, t);
    switch (cfg.authMode) {
      case AuthMode.bearer:
        headers['Authorization'] = 'Bearer ${cfg.secret}';
        break;
      case AuthMode.apiKey:
        headers['X-Api-Key'] = cfg.secret;
        break;
      case AuthMode.bodyField:
        payload[cfg.bodyFieldName] = cfg.secret;
        break;
      case AuthMode.customHeader:
        headers[cfg.headerName] = cfg.secret;
        break;
    }
    return (headers, jsonEncode(payload));
  }

  /// POST giao dịch lên webhook. Trả về kết quả; KHÔNG ném lỗi ra ngoài.
  static Future<WebhookResult> send(WebhookConfig cfg, Transaction t) async {
    if (!cfg.enabled || cfg.url.isEmpty) {
      return const WebhookResult(false, null, 'Webhook chưa bật/chưa có URL');
    }
    try {
      final (headers, body) = buildRequest(cfg, t);
      final resp = await http
          .post(Uri.parse(cfg.url), headers: headers, body: body)
          .timeout(const Duration(seconds: 15));
      final ok = resp.statusCode >= 200 && resp.statusCode < 300;
      return WebhookResult(ok, resp.statusCode, resp.body);
    } catch (e) {
      return WebhookResult(false, null, e.toString());
    }
  }
}

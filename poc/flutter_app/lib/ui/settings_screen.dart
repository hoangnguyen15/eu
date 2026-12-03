import 'package:bank_parser/bank_parser.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../services/webhook_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  WebhookConfig _wh = const WebhookConfig();
  final _urlCtrl = TextEditingController();
  final _secretCtrl = TextEditingController();
  final _headerCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    WebhookConfig.load().then((c) => setState(() {
          _wh = c;
          _urlCtrl.text = c.url;
          _secretCtrl.text = c.secret;
          _headerCtrl.text = c.headerName;
        }));
  }

  Future<void> _saveWh() async {
    _wh = _wh.copyWith(
      url: _urlCtrl.text.trim(),
      secret: _secretCtrl.text,
      headerName: _headerCtrl.text.trim().isEmpty
          ? 'X-Secret'
          : _headerCtrl.text.trim(),
    );
    await _wh.save();
  }

  Future<void> _testWh() async {
    await _saveWh();
    final sample = BankParser().parse(
      'Vietcombank +1,000VND 00:00 03/12/2026 So du 1,000VND ND: POC test',
      source: 'poc-test',
    );
    final r =
        await WebhookService.send(_wh.copyWith(enabled: true), sample);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r.ok
          ? '✅ Gửi OK (HTTP ${r.status})'
          : '❌ Lỗi (HTTP ${r.status ?? '-'}): ${r.body}'),
      duration: const Duration(seconds: 6),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const _SectionHeader('Đọc thông báo'),
        SwitchListTile(
          title: const Text('Tự động đọc khi có giao dịch'),
          value: tts.autoRead,
          onChanged: (v) {
            setState(() => tts.autoRead = v);
            tts.save();
          },
        ),
        SwitchListTile(
          title: const Text('Đọc nội dung chuyển khoản'),
          value: tts.speakContent,
          onChanged: (v) {
            setState(() => tts.speakContent = v);
            tts.save();
          },
        ),
        SwitchListTile(
          title: const Text('Đọc số dư'),
          value: tts.speakBalance,
          onChanged: (v) {
            setState(() => tts.speakBalance = v);
            tts.save();
          },
        ),
        ListTile(
          title: const Text('Âm lượng'),
          subtitle: Slider(
            value: tts.volume,
            onChanged: (v) {
              setState(() => tts.volume = v);
              tts.save();
            },
          ),
        ),
        ListTile(
          title: const Text('Tốc độ đọc'),
          subtitle: Slider(
            value: tts.rate,
            onChanged: (v) {
              setState(() => tts.rate = v);
              tts.save();
            },
          ),
        ),
        ListTile(
          trailing: const Icon(Icons.play_arrow),
          title: const Text('Nghe thử'),
          onTap: () => tts.speakRaw(
              'Vietcombank. Tiền vào năm mươi triệu đồng. Số dư một trăm hai mươi triệu đồng.'),
        ),
        const _SectionHeader('Apple Shortcuts'),
        const ListTile(
          leading: Icon(Icons.ios_share),
          title: Text('Cấu hình Shortcut'),
          subtitle: Text(
              'URL scheme: banktx://add?text=<nội dung>&source=shortcuts\n'
              'Xem hướng dẫn tạo Shortcut trong tài liệu dự án.'),
          isThreeLine: true,
        ),
        const _SectionHeader('Đẩy lên backend (webhook)'),
        SwitchListTile(
          title: const Text('Bật đẩy giao dịch lên server'),
          value: _wh.enabled,
          onChanged: (v) {
            setState(() => _wh = _wh.copyWith(enabled: v));
            _saveWh();
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
                labelText: 'URL', hintText: 'https://.../notify'),
            onChanged: (_) => _saveWh(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            controller: _secretCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Mật khẩu / secret',
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            onChanged: (_) => _saveWh(),
          ),
        ),
        ListTile(
          title: const Text('Cách gửi mật khẩu'),
          trailing: DropdownButton<AuthMode>(
            value: _wh.authMode,
            items: const [
              DropdownMenuItem(
                  value: AuthMode.bearer, child: Text('Authorization: Bearer')),
              DropdownMenuItem(
                  value: AuthMode.apiKey, child: Text('Header X-Api-Key')),
              DropdownMenuItem(
                  value: AuthMode.bodyField, child: Text('Trường "pass" trong body')),
              DropdownMenuItem(
                  value: AuthMode.customHeader, child: Text('Header tùy chỉnh')),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() => _wh = _wh.copyWith(authMode: v));
              _saveWh();
            },
          ),
        ),
        if (_wh.authMode == AuthMode.customHeader)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _headerCtrl,
              decoration: const InputDecoration(
                  labelText: 'Tên header', hintText: 'vd: X-Secret'),
              onChanged: (_) => _saveWh(),
            ),
          ),
        if (_wh.authMode == AuthMode.bodyField)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Trường body: "${_wh.bodyFieldName}"',
                style: Theme.of(context).textTheme.bodySmall),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _testWh,
            icon: const Icon(Icons.wifi_tethering),
            label: const Text('Gửi thử (giao dịch mẫu)'),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}

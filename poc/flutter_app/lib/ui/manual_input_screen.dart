import 'dart:convert';

import 'package:bank_parser/bank_parser.dart';
import 'package:flutter/material.dart';

import '../main.dart';

/// Màn hình nhập thủ công — bắt buộc theo spec mục 7 (cơ chế kiểm thử Parser)
/// và là cách nghiệm thu POC không cần Shortcut.
class ManualInputScreen extends StatefulWidget {
  const ManualInputScreen({super.key});
  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen> {
  final _ctrl = TextEditingController(
      text: 'Vietcombank: TK 0011001234567 +50,000,000VND luc 14:30 '
          '03/12/2026. So du 120,000,000VND. ND: NGUYEN VAN A chuyen tien');
  final _parser = BankParser();
  Transaction? _preview;

  void _parse() => setState(() =>
      _preview = _parser.parse(_ctrl.text, source: 'manual'));

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Dán nội dung thông báo ngân hàng',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            maxLines: 5,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Dán hoặc gõ nội dung thông báo...',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                    onPressed: _parse,
                    icon: const Icon(Icons.analytics),
                    label: const Text('Phân tích')),
              ),
              const SizedBox(width: 8),
              if (_preview != null)
                Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => tts.speakTransaction(_preview!),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Đọc')),
                ),
            ],
          ),
          if (_preview != null) ...[
            const SizedBox(height: 16),
            _PreviewCard(tx: _preview!),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () async {
                await handleIncoming(_preview!, context: context);
              },
              icon: const Icon(Icons.save),
              label: const Text('Lưu giao dịch'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final Transaction tx;
  const _PreviewCard({required this.tx});

  @override
  Widget build(BuildContext context) {
    final j = tx.toJson();
    return Card(
      color: tx.confidence < 0.6
          ? Colors.orange.withOpacity(.08)
          : Colors.green.withOpacity(.06),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kết quả phân tích (tin cậy ${(tx.confidence * 100).round()}%)',
                style: Theme.of(context).textTheme.titleSmall),
            const Divider(),
            Text('🔊 ${buildSpeech(tx)}'),
            const SizedBox(height: 8),
            SelectableText(const JsonEncoder.withIndent('  ').convert(j),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            if (tx.warnings.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('⚠️ ${tx.warnings.join(' · ')}',
                    style: const TextStyle(color: Colors.deepOrange)),
              ),
          ],
        ),
      ),
    );
  }
}

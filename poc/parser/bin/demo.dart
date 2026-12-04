import 'dart:convert';
import 'dart:io';

import 'package:bank_parser/bank_parser.dart';

/// Demo pipeline CLI:  raw message -> parse -> JSON chuẩn hóa -> câu đọc TTS.
///
/// Dùng:
///   dart run bin/demo.dart "<nội dung thông báo>"
///   echo "<nội dung>" | dart run bin/demo.dart
///   dart run bin/demo.dart            # chạy bộ mẫu có sẵn
void main(List<String> args) {
  final parser = BankParser();
  final now = DateTime.now();

  List<String> inputs;
  if (args.isNotEmpty) {
    inputs = [args.join(' ')];
  } else if (stdin.hasTerminal == false) {
    final piped = stdin.readLineSync();
    inputs = (piped == null || piped.trim().isEmpty) ? _samples : [piped];
  } else {
    inputs = _samples;
  }

  for (final raw in inputs) {
    final tx = parser.parse(raw, source: 'manual', now: now);
    stdout.writeln('─' * 64);
    stdout.writeln('RAW   : $raw');
    stdout.writeln('JSON  : ${const JsonEncoder.withIndent('  ').convert(tx.toJson())}');
    stdout.writeln('🔊 ĐỌC: ${buildSpeech(tx)}');
  }
  stdout.writeln('─' * 64);
}

const _samples = [
  'Vietcombank: TK 0011001234567 +50,000,000VND luc 14:30 03/12/2026. '
      'So du 120,000,000VND. ND: NGUYEN VAN A chuyen tien',
  'TK 19012345678: -2.500.000VND 09:05 03/12/26. So du 7.500.000VND. '
      'ND: Thanh toan hoa don EVN',
  'MB: TK 0901234567|GD: +1,200,000VND 20:15 02/12/2026|SD: 3,200,000VND|'
      'ND: CT tu TRAN THI B',
];

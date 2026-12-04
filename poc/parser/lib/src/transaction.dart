/// Chuẩn hóa dữ liệu giao dịch — khớp với cấu trúc JSON trong spec (mục 4).
enum TxDirection { inflow, outflow, unknown }

extension TxDirectionCode on TxDirection {
  /// Mã dùng trong JSON ("IN" / "OUT" / "UNKNOWN").
  String get code => switch (this) {
        TxDirection.inflow => 'IN',
        TxDirection.outflow => 'OUT',
        TxDirection.unknown => 'UNKNOWN',
      };
}

class Transaction {
  final String? bankName;
  final TxDirection direction;

  /// Số tiền giao dịch, đơn vị VND (số nguyên, đã bỏ dấu phân cách).
  final int? amount;

  /// Số dư sau giao dịch, VND. Null nếu thông báo không chứa.
  final int? balance;

  /// Nội dung chuyển khoản đã tách.
  final String? content;

  /// Thời điểm giao dịch (ISO-8601). Null nếu không nhận diện được.
  final DateTime? transactionTime;

  final String source; // 'shortcuts' | 'manual' | 'urlscheme' | ...
  final String rawMessage;
  final DateTime createdAt;

  /// Độ tin cậy 0..1 của kết quả phân tích.
  final double confidence;

  /// Các cảnh báo khi parse (trường thiếu, nhập nhằng chiều tiền, ...).
  final List<String> warnings;

  Transaction({
    required this.rawMessage,
    required this.source,
    this.bankName,
    this.direction = TxDirection.unknown,
    this.amount,
    this.balance,
    this.content,
    this.transactionTime,
    DateTime? createdAt,
    this.confidence = 0,
    this.warnings = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  /// Khóa chống trùng: ngân hàng + chiều + số tiền + số dư + thời gian + nội dung.
  String get dedupeKey => [
        bankName ?? '?',
        direction.code,
        amount ?? 0,
        balance ?? '',
        transactionTime?.toIso8601String() ?? '',
        content ?? '',
      ].join('|');

  Map<String, dynamic> toJson() => {
        'bank_name': bankName,
        'transaction_type': direction.code,
        'amount': amount,
        'balance': balance,
        'content': content,
        'transaction_time': transactionTime?.toIso8601String(),
        'source': source,
        'raw_message': rawMessage,
        'created_at': createdAt.toIso8601String(),
        'confidence': double.parse(confidence.toStringAsFixed(2)),
        if (warnings.isNotEmpty) 'warnings': warnings,
      };

  factory Transaction.fromJson(Map<String, dynamic> j) => Transaction(
        rawMessage: (j['raw_message'] ?? '') as String,
        source: (j['source'] ?? 'manual') as String,
        bankName: j['bank_name'] as String?,
        direction: switch (j['transaction_type']) {
          'IN' => TxDirection.inflow,
          'OUT' => TxDirection.outflow,
          _ => TxDirection.unknown,
        },
        amount: (j['amount'] as num?)?.toInt(),
        balance: (j['balance'] as num?)?.toInt(),
        content: j['content'] as String?,
        transactionTime: j['transaction_time'] == null
            ? null
            : DateTime.tryParse(j['transaction_time'] as String),
        createdAt: j['created_at'] == null
            ? null
            : DateTime.tryParse(j['created_at'] as String),
        confidence: (j['confidence'] as num?)?.toDouble() ?? 0,
        warnings:
            (j['warnings'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );

  @override
  String toString() => toJson().toString();
}

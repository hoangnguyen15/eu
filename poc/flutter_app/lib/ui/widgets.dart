import 'package:bank_parser/bank_parser.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class StatCard extends StatelessWidget {
  final String label;
  final int? amount;
  final Color color;
  final IconData icon;
  final bool nullable;
  const StatCard({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.nullable = false,
  });

  @override
  Widget build(BuildContext context) {
    final text =
        amount == null ? (nullable ? '—' : '0đ') : '${formatVnd(amount!)}đ';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
            backgroundColor: color.withOpacity(.15),
            child: Icon(icon, color: color)),
        title: Text(label),
        trailing: Text(text,
            style: TextStyle(
                color: color, fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Transaction tx;
  final VoidCallback? onSpeak;
  const TransactionTile({super.key, required this.tx, this.onSpeak});

  @override
  Widget build(BuildContext context) {
    final isIn = tx.direction == TxDirection.inflow;
    final color = isIn
        ? Colors.green
        : (tx.direction == TxDirection.outflow ? Colors.red : Colors.grey);
    final sign = isIn ? '+' : (tx.direction == TxDirection.outflow ? '-' : '');
    return ListTile(
      leading: Icon(isIn ? Icons.south_west : Icons.north_east, color: color),
      title: Text(tx.bankName ?? 'Không rõ ngân hàng'),
      subtitle: Text(
        '${tx.content ?? tx.rawMessage}\n'
        '${tx.transactionTime?.toString().substring(0, 16) ?? ''}'
        '${tx.confidence < 0.6 ? '  ⚠️ độ tin cậy thấp' : ''}',
      ),
      isThreeLine: true,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$sign${tx.amount != null ? formatVnd(tx.amount!) : '—'}đ',
              style:
                  TextStyle(color: color, fontWeight: FontWeight.bold)),
          IconButton(
              icon: const Icon(Icons.volume_up, size: 20),
              onPressed: onSpeak ?? () => tts.speakTransaction(tx)),
        ],
      ),
    );
  }
}

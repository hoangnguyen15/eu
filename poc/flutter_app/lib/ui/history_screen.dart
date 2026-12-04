import 'package:bank_parser/bank_parser.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../services/database.dart';
import 'widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  TxDirection? _dir;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Tìm theo nội dung...',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            FilterChip(
                label: const Text('Tất cả'),
                selected: _dir == null,
                onSelected: (_) => setState(() => _dir = null)),
            FilterChip(
                label: const Text('Tiền vào'),
                selected: _dir == TxDirection.inflow,
                onSelected: (_) => setState(() => _dir = TxDirection.inflow)),
            FilterChip(
                label: const Text('Tiền ra'),
                selected: _dir == TxDirection.outflow,
                onSelected: (_) => setState(() => _dir = TxDirection.outflow)),
          ],
        ),
        Expanded(
          child: ValueListenableBuilder<int>(
            valueListenable: txRevision,
            builder: (context, _, __) => FutureBuilder<List<Transaction>>(
              future: TxDatabase.instance
                  .query(direction: _dir, search: _search),
              builder: (context, snap) {
                final list = snap.data ?? [];
                if (list.isEmpty) {
                  return const Center(child: Text('Chưa có giao dịch'));
                }
                return ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) => TransactionTile(tx: list[i]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

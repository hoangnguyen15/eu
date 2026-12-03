import 'package:flutter/material.dart';

import '../main.dart';
import '../services/database.dart';
import 'widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: txRevision,
      builder: (context, _, __) => FutureBuilder(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Hôm nay',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              StatCard(
                  label: 'Tiền vào',
                  amount: d.inflow,
                  color: Colors.green,
                  icon: Icons.south_west),
              StatCard(
                  label: 'Tiền ra',
                  amount: d.outflow,
                  color: Colors.red,
                  icon: Icons.north_east),
              StatCard(
                  label: 'Số dư gần nhất',
                  amount: d.balance,
                  color: Colors.teal,
                  icon: Icons.account_balance_wallet,
                  nullable: true),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text('${d.count} giao dịch hôm nay'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<
      ({
        int inflow,
        int outflow,
        int count,
        int? balance
      })> _load() async {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day);
    final to = from.add(const Duration(days: 1));
    final t = await TxDatabase.instance.totals(from, to);
    final b = await TxDatabase.instance.latestBalance();
    return (inflow: t.inflow, outflow: t.outflow, count: t.count, balance: b);
  }
}

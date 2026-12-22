import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/stock_provider.dart';
import '../utils/constants.dart';
import '../widgets/batch_tile.dart';
import '../widgets/summary_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    if (stock.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final attention = stock.needsAttention;

    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: SummaryCard(
                      title: 'Expired',
                      value: '${stock.expiredCount}',
                      icon: Icons.error_outline,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SummaryCard(
                      title: 'Within 7 days',
                      value: '${stock.expiringSoonCount}',
                      icon: Icons.schedule,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SummaryCard(
                title: 'Value at risk',
                value: money(stock.valueAtRisk),
                icon: Icons.account_balance_wallet_outlined,
                color: Colors.deepPurple,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Needs attention (3 days or less)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        if (attention.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Nothing urgent right now.'),
          )
        else
          ...attention.map((b) => BatchTile(batch: b)),
      ],
    );
  }
}

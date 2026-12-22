import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/stock_provider.dart';
import '../utils/constants.dart';
import '../widgets/summary_card.dart';

class WasteReportScreen extends StatelessWidget {
  const WasteReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    final wasted = stock.wastedBatches;
    final byCategory = stock.wasteByCategory;
    final titleStyle = Theme.of(context).textTheme.titleMedium;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SummaryCard(
          title: 'Total waste cost (${wasted.length} batches)',
          value: money(stock.totalWasteCost),
          icon: Icons.delete_outline,
          color: Colors.red,
        ),
        const SizedBox(height: 16),
        Text('By category', style: titleStyle),
        if (byCategory.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No waste recorded yet.'),
          )
        else
          ...byCategory.entries.map((e) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(e.key),
                trailing: Text(money(e.value),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              )),
        const Divider(height: 32),
        Text('Wasted items', style: titleStyle),
        ...wasted.map((b) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(b.productName),
              subtitle: Text(
                  'Qty ${b.quantity}  •  expiry ${DateFormat('d MMM yyyy').format(b.expiryDate)}'),
              trailing: Text(money(b.totalValue)),
            )),
      ],
    );
  }
}

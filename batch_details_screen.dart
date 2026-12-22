import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/batch.dart';
import '../providers/stock_provider.dart';
import '../utils/constants.dart';
import '../utils/expiry_status.dart';
import 'batch_form_screen.dart';

class BatchDetailsScreen extends StatelessWidget {
  final String batchId;
  const BatchDetailsScreen({super.key, required this.batchId});

  Future<void> _setStatus(
      BuildContext context, StockProvider stock, Batch b, String status) async {
    final navigator = Navigator.of(context);
    await stock.setStatus(b, status);
    navigator.pop();
  }

  Future<void> _confirmDelete(
      BuildContext context, StockProvider stock, Batch b) async {
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete batch?'),
        content: const Text(
            'This removes the record permanently. Use "Remove (wasted)" if it should appear in the waste report.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await stock.deleteBatch(b.id!);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    final b = stock.byId(batchId);
    if (b == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This batch was removed.')),
      );
    }

    final level = levelOf(b.expiryDate);
    final color = levelColor(level);
    final fmt = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(b.productName),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BatchFormScreen(batch: b)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _confirmDelete(context, stock, b),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withAlpha(35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(levelIcon(level), color: color),
                const SizedBox(width: 12),
                Text(
                  daysLeftText(b.expiryDate),
                  style: TextStyle(
                      color: color, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow('Category', b.category),
          _InfoRow('Quantity', '${b.quantity}'),
          _InfoRow('Unit price', money(b.unitPrice)),
          _InfoRow('Stock value', money(b.totalValue)),
          _InfoRow('Location', b.location.isEmpty ? '-' : b.location),
          _InfoRow('Expiry date', fmt.format(b.expiryDate)),
          _InfoRow('Added on', fmt.format(b.dateAdded)),
          _InfoRow('Status', b.status),
          const SizedBox(height: 24),
          if (b.isLive) ...[
            if (b.status == BatchStatus.active)
              FilledButton.icon(
                onPressed: () =>
                    _setStatus(context, stock, b, BatchStatus.discounted),
                icon: const Icon(Icons.local_offer),
                label: const Text('Mark as discounted'),
              ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () => _setStatus(context, stock, b, BatchStatus.sold),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Sold out'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  _setStatus(context, stock, b, BatchStatus.wasted),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              label: const Text('Remove (wasted)',
                  style: TextStyle(color: Colors.red)),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

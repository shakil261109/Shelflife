import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/stock_provider.dart';
import '../utils/constants.dart';
import '../widgets/batch_tile.dart';

class StockListScreen extends StatelessWidget {
  const StockListScreen({super.key});

  String _filterLabel(StockFilter f) {
    switch (f) {
      case StockFilter.all:
        return 'All';
      case StockFilter.expired:
        return 'Expired';
      case StockFilter.soon:
        return '7 days or less';
      case StockFilter.safe:
        return 'Safe';
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();
    final items = stock.filteredBatches;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search product or location',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: stock.setSearch,
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final f in StockFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_filterLabel(f)),
                    selected: stock.statusFilter == f,
                    onSelected: (_) => stock.setStatusFilter(f),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButton<String>(
            isExpanded: true,
            value: stock.categoryFilter,
            items: ['All', ...kCategories]
                .map((c) => DropdownMenuItem(
                    value: c,
                    child: Text(c == 'All' ? 'All categories' : c)))
                .toList(),
            onChanged: (v) => stock.setCategory(v!),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('No batches found'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: items.length,
                  itemBuilder: (_, i) => BatchTile(batch: items[i]),
                ),
        ),
      ],
    );
  }
}

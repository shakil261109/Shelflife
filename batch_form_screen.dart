import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/batch.dart';
import '../providers/stock_provider.dart';
import '../utils/constants.dart';

class BatchFormScreen extends StatefulWidget {
  final Batch? batch; // null = add new, otherwise edit
  const BatchFormScreen({super.key, this.batch});

  @override
  State<BatchFormScreen> createState() => _BatchFormScreenState();
}

class _BatchFormScreenState extends State<BatchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _qty;
  late final TextEditingController _location;
  late String _category;
  late DateTime _expiry;

  @override
  void initState() {
    super.initState();
    final b = widget.batch;
    _name = TextEditingController(text: b?.productName ?? '');
    _price = TextEditingController(text: b == null ? '' : '${b.unitPrice}');
    _qty = TextEditingController(text: b == null ? '' : '${b.quantity}');
    _location = TextEditingController(text: b?.location ?? '');
    _category = (b != null && kCategories.contains(b.category))
        ? b.category
        : kCategories.first;
    _expiry = b?.expiryDate ?? DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _qty.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final stock = context.read<StockProvider>();
    final navigator = Navigator.of(context);
    await stock.saveBatch(
      existing: widget.batch,
      name: _name.text.trim(),
      category: _category,
      price: double.parse(_price.text.trim()),
      quantity: int.parse(_qty.text.trim()),
      expiry: _expiry,
      location: _location.text.trim(),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.batch != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit batch' : 'Add batch')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Product name', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(
                  labelText: 'Category', border: OutlineInputBorder()),
              items: kCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Unit price', border: OutlineInputBorder()),
                    validator: (v) {
                      final n = double.tryParse(v?.trim() ?? '');
                      return (n == null || n < 0) ? 'Invalid price' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Quantity', border: OutlineInputBorder()),
                    validator: (v) {
                      final n = int.tryParse(v?.trim() ?? '');
                      return (n == null || n <= 0) ? 'Invalid quantity' : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(
                  labelText: 'Shelf location (e.g. Aisle 4)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Expiry date'),
              subtitle: Text(DateFormat('EEE, d MMM yyyy').format(_expiry)),
              trailing: const Icon(Icons.calendar_month),
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(editing ? 'Save changes' : 'Add batch'),
            ),
          ],
        ),
      ),
    );
  }
}

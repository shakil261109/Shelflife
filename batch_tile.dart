import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/batch.dart';
import '../screens/batch_details_screen.dart';
import '../utils/expiry_status.dart';

class BatchTile extends StatelessWidget {
  final Batch batch;
  const BatchTile({super.key, required this.batch});

  @override
  Widget build(BuildContext context) {
    final level = levelOf(batch.expiryDate);
    final color = levelColor(level);
    final location = batch.location.isEmpty ? 'No location' : batch.location;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(levelIcon(level), color: Colors.white),
        ),
        title: Text(batch.productName),
        subtitle: Text(
          '${daysLeftText(batch.expiryDate)}  •  Qty ${batch.quantity}\n'
          '$location  •  ${DateFormat('d MMM yyyy').format(batch.expiryDate)}',
        ),
        isThreeLine: true,
        trailing: batch.status == BatchStatus.discounted
            ? const Icon(Icons.local_offer, color: Colors.orange)
            : null,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BatchDetailsScreen(batchId: batch.id!),
          ),
        ),
      ),
    );
  }
}

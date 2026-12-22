import 'package:flutter/material.dart';

enum ExpiryLevel { expired, critical, warning, safe }

/// Whole days between today and the expiry date (negative = already expired).
int daysLeft(DateTime expiry) {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final exp = DateTime.utc(expiry.year, expiry.month, expiry.day);
  return exp.difference(today).inDays;
}

ExpiryLevel levelOf(DateTime expiry) {
  final d = daysLeft(expiry);
  if (d < 0) return ExpiryLevel.expired;
  if (d <= 3) return ExpiryLevel.critical;
  if (d <= 7) return ExpiryLevel.warning;
  return ExpiryLevel.safe;
}

Color levelColor(ExpiryLevel level) {
  switch (level) {
    case ExpiryLevel.expired:
      return Colors.red;
    case ExpiryLevel.critical:
      return Colors.orange;
    case ExpiryLevel.warning:
      return Colors.amber.shade700;
    case ExpiryLevel.safe:
      return Colors.green;
  }
}

IconData levelIcon(ExpiryLevel level) {
  switch (level) {
    case ExpiryLevel.expired:
      return Icons.close;
    case ExpiryLevel.critical:
      return Icons.priority_high;
    case ExpiryLevel.warning:
      return Icons.schedule;
    case ExpiryLevel.safe:
      return Icons.check;
  }
}

String daysLeftText(DateTime expiry) {
  final d = daysLeft(expiry);
  if (d < 0) return 'Expired ${-d} day(s) ago';
  if (d == 0) return 'Expires today';
  if (d == 1) return '1 day left';
  return '$d days left';
}

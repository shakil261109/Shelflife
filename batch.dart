class BatchStatus {
  static const active = 'active';
  static const discounted = 'discounted';
  static const sold = 'sold';
  static const wasted = 'wasted';
}

class Batch {
  final String? id;
  final int quantity;
  final DateTime expiryDate;
  final String location;
  final String status;
  final DateTime dateAdded;
  final String productName;
  final String category;
  final double unitPrice;

  Batch({
    this.id,
    required this.quantity,
    required this.expiryDate,
    this.location = '',
    this.status = BatchStatus.active,
    required this.dateAdded,
    required this.productName,
    required this.category,
    required this.unitPrice,
  });

  double get totalValue => quantity * unitPrice;

  bool get isLive =>
      status == BatchStatus.active || status == BatchStatus.discounted;

  Map<String, dynamic> toMap() => {
        'product_name': productName,
        'category': category,
        'unit_price': unitPrice,
        'quantity': quantity,
        'expiry_date': expiryDate.toIso8601String().substring(0, 10),
        'location': location,
        'status': status,
        'date_added': dateAdded.toIso8601String(),
      };

  factory Batch.fromMap(String id, Map<String, dynamic> m) => Batch(
        id: id,
        productName: m['product_name'] as String,
        category: m['category'] as String,
        unitPrice: (m['unit_price'] as num).toDouble(),
        quantity: (m['quantity'] as num).toInt(),
        expiryDate: DateTime.parse(m['expiry_date'] as String),
        location: (m['location'] as String?) ?? '',
        status: m['status'] as String,
        dateAdded: DateTime.parse(m['date_added'] as String),
      );
}

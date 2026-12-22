const List<String> kCategories = [
  'Dairy',
  'Bakery',
  'Meat',
  'Produce',
  'Beverages',
  'Snacks',
  'Frozen',
  'Household',
  'Other',
];

// Change this to your local currency symbol (e.g. '৳', '₩', '£').
const String kCurrency = '\$';

String money(double value) => '$kCurrency${value.toStringAsFixed(2)}';

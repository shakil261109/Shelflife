import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/batch.dart';
import '../utils/expiry_status.dart';

enum StockFilter { all, expired, soon, safe }

typedef Store = ({String id, String name});

final messengerKey = GlobalKey<ScaffoldMessengerState>();

void showMessage(String text) => messengerKey.currentState
    ?.showSnackBar(SnackBar(content: Text(text)));

class StockProvider extends ChangeNotifier {
  StockProvider(this.uid) {
    _storesSub = _storesRef
        .where('members', arrayContains: uid)
        .snapshots(includeMetadataChanges: true)
        .listen(_onStores, onError: _onError);
  }

  final String uid;
  final _storesRef = FirebaseFirestore.instance.collection('stores');
  StreamSubscription? _storesSub;
  StreamSubscription? _batchSub;
  String? _wanted;

  List<Batch> _all = [];
  List<Store> stores = [];
  String? storeId;
  bool isLoading = true;
  String searchQuery = '';
  String categoryFilter = 'All';
  StockFilter statusFilter = StockFilter.all;

  // ---------- Stores and live sync ----------

  CollectionReference<Map<String, dynamic>> get _batches =>
      _storesRef.doc(storeId).collection('batches');

  String get storeName =>
      stores.where((s) => s.id == storeId).firstOrNull?.name ?? 'No store';

  void _onStores(QuerySnapshot<Map<String, dynamic>> snap) {
    if (snap.docs.isEmpty && snap.metadata.isFromCache) return;
    // A new store is used only after the server has it (rules depend on it).
    stores = [
      for (final d in snap.docs)
        if (!d.metadata.hasPendingWrites)
          (id: d.id, name: d.data()['name'] as String)
    ]..sort((a, b) => a.name.compareTo(b.name));
    final ids = stores.map((s) => s.id);
    final next = ids.contains(_wanted)
        ? _wanted
        : ids.contains(storeId)
            ? storeId
            : ids.firstOrNull;
    if (next == _wanted) _wanted = null;
    if (next != storeId) {
      selectStore(next);
    } else {
      if (next == null) isLoading = false;
      notifyListeners();
    }
  }

  void selectStore(String? id) {
    _batchSub?.cancel();
    storeId = id;
    _all = [];
    isLoading = id != null;
    if (id != null) {
      _batchSub = _batches.snapshots().listen((snap) {
        _all = snap.docs.map((d) => Batch.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
        isLoading = false;
        notifyListeners();
      }, onError: _onError);
    }
    notifyListeners();
  }

  Future<void> createStore(String name) async {
    final doc = _storesRef.doc();
    _wanted = doc.id;
    try {
      await doc.set({'name': name, 'members': [uid]});
    } catch (e) {
      showMessage('Could not create store: $e');
    }
  }

  Future<void> joinStore(String code) async {
    if (stores.any((s) => s.id == code)) return selectStore(code);
    _wanted = code;
    try {
      await _storesRef.doc(code).update({
        'members': FieldValue.arrayUnion([uid])
      });
    } catch (_) {
      showMessage('Could not join. Check the invite code and connection.');
    }
  }

  void _onError(Object e) {
    isLoading = false;
    showMessage('Sync error: $e');
    notifyListeners();
  }

  @override
  void dispose() {
    _storesSub?.cancel();
    _batchSub?.cancel();
    super.dispose();
  }

  Batch? byId(String id) => _all.where((b) => b.id == id).firstOrNull;

  // ---------- Filters ----------

  void setSearch(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void setCategory(String value) {
    categoryFilter = value;
    notifyListeners();
  }

  void setStatusFilter(StockFilter value) {
    statusFilter = value;
    notifyListeners();
  }

  // ---------- Lists ----------

  List<Batch> get liveBatches => _all.where((b) => b.isLive).toList();

  List<Batch> get filteredBatches {
    final q = searchQuery.toLowerCase();
    return liveBatches.where((b) {
      final matchSearch = q.isEmpty ||
          b.productName.toLowerCase().contains(q) ||
          b.location.toLowerCase().contains(q);
      final matchCategory =
          categoryFilter == 'All' || b.category == categoryFilter;
      final level = levelOf(b.expiryDate);
      final matchStatus = switch (statusFilter) {
        StockFilter.all => true,
        StockFilter.expired => level == ExpiryLevel.expired,
        StockFilter.soon =>
          level == ExpiryLevel.critical || level == ExpiryLevel.warning,
        StockFilter.safe => level == ExpiryLevel.safe,
      };
      return matchSearch && matchCategory && matchStatus;
    }).toList();
  }

  // ---------- Dashboard numbers ----------

  int get expiredCount => liveBatches
      .where((b) => levelOf(b.expiryDate) == ExpiryLevel.expired)
      .length;

  int get expiringSoonCount => liveBatches.where((b) {
        final l = levelOf(b.expiryDate);
        return l == ExpiryLevel.critical || l == ExpiryLevel.warning;
      }).length;

  /// Value of stock that is expired or expires within 7 days.
  double get valueAtRisk => liveBatches
      .where((b) => levelOf(b.expiryDate) != ExpiryLevel.safe)
      .fold(0.0, (sum, b) => sum + b.totalValue);

  List<Batch> get needsAttention =>
      liveBatches.where((b) => daysLeft(b.expiryDate) <= 3).take(10).toList();

  // ---------- Waste report ----------

  List<Batch> get wastedBatches =>
      _all.where((b) => b.status == BatchStatus.wasted).toList();

  double get totalWasteCost =>
      wastedBatches.fold(0.0, (sum, b) => sum + b.totalValue);

  Map<String, double> get wasteByCategory {
    final map = <String, double>{};
    for (final b in wastedBatches) {
      map[b.category] = (map[b.category] ?? 0) + b.totalValue;
    }
    return map;
  }

  // ---------- Actions ----------

  // Writes are not awaited: offline, they finish only after reconnecting,
  // while the local cache updates the screen immediately.
  void _write(Future<void> write) {
    write.catchError((Object e) => showMessage('Could not save: $e'));
  }

  Future<void> saveBatch({
    Batch? existing,
    required String name,
    required String category,
    required double price,
    required int quantity,
    required DateTime expiry,
    required String location,
  }) async {
    final data = Batch(
      productName: name,
      category: category,
      unitPrice: price,
      quantity: quantity,
      expiryDate: expiry,
      location: location,
      status: existing?.status ?? BatchStatus.active,
      dateAdded: existing?.dateAdded ?? DateTime.now(),
    ).toMap();
    if (existing == null) {
      _write(_batches.doc().set(data));
    } else {
      // Leave status alone so another device's change is not overwritten.
      data.remove('status');
      _write(_batches.doc(existing.id).update(data));
    }
  }

  Future<void> setStatus(Batch batch, String status) async =>
      _write(_batches.doc(batch.id).update({'status': status}));

  Future<void> deleteBatch(String id) async => _write(_batches.doc(id).delete());

  /// Handy for demos and screenshots.
  Future<void> loadSampleData() async {
    final today = DateTime.now();
    final samples = <(String, String, double, int, int, String)>[
      ('Fresh Milk 1L', 'Dairy', 1.50, 24, -1, 'Aisle 2 - Chiller'),
      ('Greek Yogurt', 'Dairy', 2.20, 18, 2, 'Aisle 2 - Chiller'),
      ('White Bread', 'Bakery', 1.20, 30, 1, 'Aisle 1'),
      ('Chicken Breast 500g', 'Meat', 5.50, 12, 3, 'Aisle 5 - Fridge'),
      ('Orange Juice 1L', 'Beverages', 2.80, 20, 6, 'Aisle 3'),
      ('Potato Chips', 'Snacks', 1.80, 40, 45, 'Aisle 4'),
      ('Frozen Peas', 'Frozen', 2.00, 25, 120, 'Freezer 1'),
    ];
    for (final s in samples) {
      await saveBatch(
        name: s.$1,
        category: s.$2,
        price: s.$3,
        quantity: s.$4,
        expiry: today.add(Duration(days: s.$5)),
        location: s.$6,
      );
    }
  }
}

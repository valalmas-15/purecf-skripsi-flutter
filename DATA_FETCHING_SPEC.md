# Spesifikasi Mekanisme Pengambilan Data - Pure POS

Dokumen ini menjelaskan struktur standar pengambilan data untuk seluruh fitur dalam aplikasi Pure POS. Setiap fitur harus mengikuti pola **Model -> Repository -> Provider** dengan menggunakan pembungkus **Resource** untuk manajemen state.

## 1. Arsitektur Global

```mermaid
graph TD
    UI[Widget UI] --> Provider[ChangeNotifier Provider]
    Provider --> Repo[Repository]
    Repo --> Service[OdooService Interface]
    Service --> RPC[OdooServiceRpc]
    Service --> Mock[OdooServiceMock]
    Repo --> Model[Data Model / Entity]
```

---

## 2. Fitur & Pemetaan Komponen

### A. Produk & Kategori (Products)
Mengelola daftar menu, kategori, dan detail produk.
- **Service Methods**: `syncProducts()`, `createProduct()`, `updateProductDetails()`
- **Models**: `ProductModel`, `CategoryModel`
- **Repository**: `ProductRepository`
- **Provider**: `ProductProvider`

### B. Pesanan & Riwayat (Orders & History)
Sinkronisasi pesanan POS dan melihat riwayat transaksi.
- **Service Methods**: `syncOrders()`, `fetchHistory()`
- **Models**: `OrderModel`, `OrderLineModel`
- **Repository**: `OrderRepository`
- **Provider**: `HistoryProvider` / `CartProvider`

### C. Inventaris & Bahan Baku (Inventory)
Manajemen stok bahan (ingredients) dan stok masuk.
- **Service Methods**: `syncIngredients()`, `updateStock()`, `stockIncoming()`
- **Models**: `IngredientModel`, `StockMoveModel`
- **Repository**: `InventoryRepository`
- **Provider**: `InventoryProvider`

### D. Keuangan & Laporan (Finance & Reports)
Laporan harian, tahunan, dan penutupan bulanan.
- **Service Methods**: `getFinancialReport()`, `getAnnualReport()`, `fetchMonthlyClosings()`
- **Models**: `FinancialReportModel`, `MonthlyClosingModel`, `ChartDataModel`
- **Repository**: `FinanceRepository`
- **Provider**: `FinanceProvider`

### E. Pengeluaran Toko (Expenses)
Catatan pengeluaran operasional selama sesi berlangsung.
- **Service Methods**: `inputStoreExpense()`, `updateStoreExpense()`, `deleteStoreExpense()`
- **Models**: `ExpenseModel`
- **Repository**: `ExpenseRepository`
- **Provider**: `AuthProvider` (atau Provider khusus Expense)

### F. Audit & Log (Audit Logs)
Melacak perubahan data dan melakukan pembatalan aksi (revert).
- **Service Methods**: `getAuditLogs()`, `revertAction()`
- **Models**: `AuditLogModel`
- **Repository**: `AuditRepository`
- **Provider**: (TBD - Admin Provider)

---

## 3. Contoh Implementasi Standar

### Struktur Model (`lib/models/`)
Setiap model wajib memiliki factory `fromJson` dan method `toJson`.

```dart
class IngredientModel {
  final int id;
  final String name;
  final double qty;
  final String uom;

  IngredientModel({required this.id, required this.name, required this.qty, required this.uom});

  factory IngredientModel.fromJson(Map<String, dynamic> json) => IngredientModel(
    id: json['id'],
    name: json['name'],
    qty: (json['qty_available'] ?? 0.0).toDouble(),
    uom: json['uom'] ?? '',
  );
}
```

### Struktur Repository (`lib/repositories/`)
Repository mengembalikan `Resource<T>` untuk ditangani oleh Provider.

```dart
class InventoryRepository {
  final OdooService _service;
  InventoryRepository(this._service);

  Future<Resource<List<IngredientModel>>> getIngredients() async {
    try {
      final result = await _service.syncIngredients();
      final list = result.map((e) => IngredientModel.fromJson(e)).toList();
      return Resource.success(list);
    } catch (e) {
      return Resource.error(e.toString());
    }
  }
}
```

### Struktur Provider (`lib/providers/`)
Provider menyimpan `Resource` sebagai state utama.

```dart
class InventoryProvider with ChangeNotifier {
  final InventoryRepository _repo;
  Resource<List<IngredientModel>> _ingredients = Resource.loading();

  InventoryProvider(OdooService service) : _repo = InventoryRepository(service);

  Resource<List<IngredientModel>> get ingredients => _ingredients;

  Future<void> fetch() async {
    _ingredients = Resource.loading(data: _ingredients.data);
    notifyListeners();
    _ingredients = await _repo.getIngredients();
    notifyListeners();
  }
}
```

---

## 4. Penanganan State di UI

Gunakan helper widget atau pola switch-case untuk menangani state Resource:

```dart
Consumer<InventoryProvider>(
  builder: (context, provider, _) {
    final state = provider.ingredients;
    
    if (state.isLoading) return LoadingWidget();
    if (state.isError) return ErrorWidget(state.message);
    
    return IngredientList(items: state.data!);
  }
)
```

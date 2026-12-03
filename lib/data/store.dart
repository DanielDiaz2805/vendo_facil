import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'seed.dart';

/// Producto consolidado dentro de una campaña (lo que se le pide a la marca).
class ProductLine {
  ProductLine(this.name);
  final String name;
  int qty = 0;
  int cost = 0;
  int sales = 0;
  final Set<String> clientNames = {};
}

class CampaignSummary {
  const CampaignSummary({
    required this.orders,
    required this.sales,
    required this.cost,
    required this.products,
  });

  final List<Order> orders;
  final int sales;
  final int cost;
  final List<ProductLine> products;

  int get profit => sales - cost;
  int get units => products.fold(0, (s, p) => s + p.qty);
}

class RestockSuggestion {
  const RestockSuggestion({
    required this.client,
    required this.item,
    required this.boughtAt,
    required this.dueAt,
  });

  final Client client;
  final OrderItem item;
  final DateTime boughtAt;
  final DateTime dueAt;
}

/// Estado de toda la app. Guarda todo en el teléfono (funciona sin internet).
class AppStore extends ChangeNotifier {
  AppStore._(this._prefs);

  static const _storageKey = 'vendo_facil.v1';
  final SharedPreferences _prefs;

  final List<Brand> _brands = [];
  final List<Campaign> _campaigns = [];
  final List<Client> _clients = [];
  final List<Order> _orders = [];
  final List<Payment> _payments = [];

  String sellerName = '';
  String countryCode = '57';

  static Future<AppStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore._(prefs);
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      store._apply(demoSnapshot());
      store._save();
    } else {
      try {
        store._apply(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        store._apply(demoSnapshot());
      }
    }
    return store;
  }

  // ─────────────────────────── persistencia ───────────────────────────

  void _apply(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String key) => ((j[key] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    _brands
      ..clear()
      ..addAll(list('brands').map(Brand.fromJson));
    _campaigns
      ..clear()
      ..addAll(list('campaigns').map(Campaign.fromJson));
    _clients
      ..clear()
      ..addAll(list('clients').map(Client.fromJson));
    _orders
      ..clear()
      ..addAll(list('orders').map(Order.fromJson));
    _payments
      ..clear()
      ..addAll(list('payments').map(Payment.fromJson));
    sellerName = (j['sellerName'] as String?) ?? sellerName;
    countryCode = (j['countryCode'] as String?) ?? countryCode;
  }

  Map<String, dynamic> _toJson() => {
        'brands': _brands.map((e) => e.toJson()).toList(),
        'campaigns': _campaigns.map((e) => e.toJson()).toList(),
        'clients': _clients.map((e) => e.toJson()).toList(),
        'orders': _orders.map((e) => e.toJson()).toList(),
        'payments': _payments.map((e) => e.toJson()).toList(),
        'sellerName': sellerName,
        'countryCode': countryCode,
      };

  void _save() => _prefs.setString(_storageKey, jsonEncode(_toJson()));

  void _commit() {
    notifyListeners();
    _save();
  }

  // ───────────────────────────── consultas ─────────────────────────────

  List<Brand> get brands => List.unmodifiable(_brands);

  List<Client> get clients => [..._clients]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Abiertas primero (por fecha de cierre), luego el resto (más recientes).
  List<Campaign> get campaigns {
    final open = openCampaigns;
    final rest = _campaigns.where((c) => c.status != CampaignStatus.open).toList()
      ..sort((a, b) => b.closesAt.compareTo(a.closesAt));
    return [...open, ...rest];
  }

  List<Campaign> get openCampaigns =>
      _campaigns.where((c) => c.status == CampaignStatus.open).toList()
        ..sort((a, b) => a.closesAt.compareTo(b.closesAt));

  Brand? brand(String id) => _brands.where((b) => b.id == id).firstOrNull;
  Client? client(String id) => _clients.where((c) => c.id == id).firstOrNull;
  Campaign? campaign(String id) => _campaigns.where((c) => c.id == id).firstOrNull;
  Order? order(String id) => _orders.where((o) => o.id == id).firstOrNull;

  String campaignLabel(Campaign c) {
    final b = brand(c.brandId);
    return b == null ? c.name : '${b.name} · ${c.name}';
  }

  List<Order> ordersOf(String clientId) =>
      _orders.where((o) => o.clientId == clientId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Order> ordersIn(String campaignId) =>
      _orders.where((o) => o.campaignId == campaignId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Payment> paymentsOf(String clientId) =>
      _payments.where((p) => p.clientId == clientId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  int balanceOf(String clientId) {
    var total = 0;
    for (final o in _orders) {
      if (o.clientId == clientId) total += o.total;
    }
    for (final p in _payments) {
      if (p.clientId == clientId) total -= p.amount;
    }
    return total;
  }

  /// Clientas con saldo pendiente, de mayor a menor deuda.
  List<(Client, int)> get debtors {
    final out = <(Client, int)>[];
    for (final c in _clients) {
      final b = balanceOf(c.id);
      if (b > 0) out.add((c, b));
    }
    out.sort((a, b) => b.$2.compareTo(a.$2));
    return out;
  }

  int get totalReceivable => debtors.fold(0, (s, d) => s + d.$2);

  DateTime? lastPaymentOf(String clientId) {
    final p = paymentsOf(clientId);
    return p.isEmpty ? null : p.first.date;
  }

  bool _sameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

  ({int sales, int profit, int orders}) monthStats(DateTime month) {
    var sales = 0, profit = 0, count = 0;
    for (final o in _orders) {
      if (_sameMonth(o.createdAt, month)) {
        sales += o.total;
        profit += o.profit;
        count++;
      }
    }
    return (sales: sales, profit: profit, orders: count);
  }

  int collectedIn(DateTime month) => _payments
      .where((p) => _sameMonth(p.date, month))
      .fold(0, (s, p) => s + p.amount);

  CampaignSummary summaryOf(String campaignId) {
    final orders = ordersIn(campaignId);
    final lines = <String, ProductLine>{};
    var sales = 0, cost = 0;
    for (final o in orders) {
      final who = client(o.clientId)?.firstName ?? '—';
      for (final it in o.items) {
        final key = it.name.trim().toLowerCase();
        final line = lines.putIfAbsent(key, () => ProductLine(it.name.trim()));
        line.qty += it.qty;
        line.cost += it.cost;
        line.sales += it.total;
        line.clientNames.add(who);
      }
      sales += o.total;
      cost += o.cost;
    }
    final products = lines.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return CampaignSummary(orders: orders, sales: sales, cost: cost, products: products);
  }

  /// Productos que a una clienta se le están acabando (según su última compra).
  List<RestockSuggestion> get restockSuggestions {
    final today = DateUtils.dateOnly(DateTime.now());
    final seen = <String>{};
    final out = <RestockSuggestion>[];
    final newestFirst = [..._orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final o in newestFirst) {
      final c = client(o.clientId);
      if (c == null) continue;
      for (final it in o.items) {
        // Solo cuenta la compra más reciente de ese producto por clienta.
        if (!seen.add('${o.clientId}|${it.name.trim().toLowerCase()}')) continue;
        final days = it.restockDays;
        if (days == null) continue;
        final due = DateUtils.dateOnly(o.createdAt).add(Duration(days: days));
        final diff = due.difference(today).inDays;
        if (diff <= 7 && diff >= -30) {
          out.add(RestockSuggestion(client: c, item: it, boughtAt: o.createdAt, dueAt: due));
        }
      }
    }
    out.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return out;
  }

  /// Nombres de productos ya usados (para autocompletar), más recientes primero.
  List<String> get productNames {
    final seen = <String>{};
    final names = <String>[];
    final newestFirst = [..._orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final o in newestFirst) {
      for (final it in o.items) {
        if (seen.add(it.name.trim().toLowerCase())) names.add(it.name.trim());
      }
    }
    return names;
  }

  /// Último registro de un producto, para sugerir costo y precio.
  OrderItem? lastItemNamed(String name) {
    final key = name.trim().toLowerCase();
    final newestFirst = [..._orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final o in newestFirst) {
      for (final it in o.items) {
        if (it.name.trim().toLowerCase() == key) return it;
      }
    }
    return null;
  }

  // ───────────────────────────── cambios ─────────────────────────────

  void _upsert<T>(List<T> list, T value, bool Function(T) same) {
    final i = list.indexWhere(same);
    if (i < 0) {
      list.add(value);
    } else {
      list[i] = value;
    }
  }

  void upsertClient(Client c) {
    _upsert<Client>(_clients, c, (x) => x.id == c.id);
    _commit();
  }

  void deleteClient(String id) {
    _clients.removeWhere((c) => c.id == id);
    _orders.removeWhere((o) => o.clientId == id);
    _payments.removeWhere((p) => p.clientId == id);
    _commit();
  }

  void addBrand(Brand b) {
    _brands.add(b);
    _commit();
  }

  void upsertCampaign(Campaign c) {
    _upsert<Campaign>(_campaigns, c, (x) => x.id == c.id);
    _commit();
  }

  void setCampaignStatus(String id, CampaignStatus status) {
    final c = campaign(id);
    if (c == null) return;
    upsertCampaign(c.copyWith(status: status));
  }

  void deleteCampaign(String id) {
    _campaigns.removeWhere((c) => c.id == id);
    _orders.removeWhere((o) => o.campaignId == id);
    _commit();
  }

  void upsertOrder(Order o) {
    _upsert<Order>(_orders, o, (x) => x.id == o.id);
    _commit();
  }

  void deleteOrder(String id) {
    _orders.removeWhere((o) => o.id == id);
    _commit();
  }

  void addPayment(Payment p) {
    _payments.add(p);
    _commit();
  }

  void deletePayment(String id) {
    _payments.removeWhere((p) => p.id == id);
    _commit();
  }

  void updateSettings({String? sellerName, String? countryCode}) {
    if (sellerName != null) this.sellerName = sellerName.trim();
    if (countryCode != null) {
      final cc = countryCode.replaceAll(RegExp(r'\D'), '');
      if (cc.isNotEmpty) this.countryCode = cc;
    }
    _commit();
  }

  void loadDemo() {
    _apply(demoSnapshot());
    _commit();
  }

  void clearAll() {
    _apply(const <String, dynamic>{});
    _commit();
  }
}

/// Da acceso al [AppStore] en todo el árbol y reconstruye al cambiar.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);

  /// Escucha cambios (usar en build).
  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// Solo lectura puntual (usar en callbacks).
  static AppStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

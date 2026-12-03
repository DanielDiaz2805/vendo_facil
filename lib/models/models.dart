import 'dart:math';

import 'package:flutter/material.dart';

/// Montos en pesos, sin decimales.
typedef Pesos = int;

final _rng = Random();
int _seq = 0;

/// Id corto, único y ordenable por tiempo.
String newId() {
  _seq = (_seq + 1) % 1296;
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_seq.toRadixString(36).padLeft(2, '0')}'
      '${_rng.nextInt(1296).toRadixString(36).padLeft(2, '0')}';
}

Map<String, dynamic> _map(Object? e) => Map<String, dynamic>.from(e as Map);

// ───────────────────────────── Marca ─────────────────────────────

class Brand {
  const Brand({required this.id, required this.name, required this.color});

  final String id;
  final String name;
  final int color;

  Color get colorValue => Color(color);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': color};

  factory Brand.fromJson(Map<String, dynamic> j) => Brand(
        id: j['id'] as String,
        name: j['name'] as String,
        color: j['color'] as int,
      );
}

/// Colores que la vendedora puede escoger para identificar cada marca.
const brandPalette = <int>[
  0xFFE07A2E, // naranja
  0xFF7B2D8E, // morado
  0xFFD6336C, // fucsia
  0xFF2B6CB0, // azul
  0xFF2F855A, // verde
  0xFFB7791F, // dorado
  0xFF805AD5, // lila
  0xFF4A5568, // gris
];

// ──────────────────────────── Campaña ────────────────────────────

enum CampaignStatus { open, ordered, delivered }

extension CampaignStatusX on CampaignStatus {
  String get label => switch (this) {
        CampaignStatus.open => 'Abierta',
        CampaignStatus.ordered => 'Pedida',
        CampaignStatus.delivered => 'Entregada',
      };

  IconData get icon => switch (this) {
        CampaignStatus.open => Icons.edit_note_rounded,
        CampaignStatus.ordered => Icons.local_shipping_outlined,
        CampaignStatus.delivered => Icons.inventory_2_outlined,
      };
}

class Campaign {
  const Campaign({
    required this.id,
    required this.brandId,
    required this.name,
    required this.closesAt,
    this.status = CampaignStatus.open,
  });

  final String id;
  final String brandId;
  final String name;
  final DateTime closesAt;
  final CampaignStatus status;

  Campaign copyWith({
    String? brandId,
    String? name,
    DateTime? closesAt,
    CampaignStatus? status,
  }) =>
      Campaign(
        id: id,
        brandId: brandId ?? this.brandId,
        name: name ?? this.name,
        closesAt: closesAt ?? this.closesAt,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'brandId': brandId,
        'name': name,
        'closesAt': closesAt.toIso8601String(),
        'status': status.name,
      };

  factory Campaign.fromJson(Map<String, dynamic> j) => Campaign(
        id: j['id'] as String,
        brandId: j['brandId'] as String,
        name: j['name'] as String,
        closesAt: DateTime.parse(j['closesAt'] as String),
        status: CampaignStatus.values.byName(j['status'] as String),
      );
}

// ──────────────────────────── Clienta ────────────────────────────

class Client {
  const Client({
    required this.id,
    required this.name,
    this.phone = '',
    this.note = '',
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String note;
  final DateTime createdAt;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  Client copyWith({String? name, String? phone, String? note}) => Client(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        note: note ?? this.note,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Client.fromJson(Map<String, dynamic> j) => Client(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

// ───────────────────────────── Pedido ─────────────────────────────

class OrderItem {
  const OrderItem({
    required this.name,
    required this.qty,
    required this.unitCost,
    required this.unitPrice,
    this.restockDays,
  });

  final String name;
  final int qty;

  /// Lo que le cuesta a la vendedora (precio con su descuento).
  final Pesos unitCost;

  /// Lo que le cobra a la clienta.
  final Pesos unitPrice;

  /// Cada cuántos días se le acaba el producto a la clienta (para recompra).
  final int? restockDays;

  Pesos get total => qty * unitPrice;
  Pesos get cost => qty * unitCost;
  Pesos get profit => total - cost;

  Map<String, dynamic> toJson() => {
        'name': name,
        'qty': qty,
        'unitCost': unitCost,
        'unitPrice': unitPrice,
        'restockDays': restockDays,
      };

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        name: j['name'] as String,
        qty: j['qty'] as int,
        unitCost: j['unitCost'] as int,
        unitPrice: j['unitPrice'] as int,
        restockDays: j['restockDays'] as int?,
      );
}

class Order {
  const Order({
    required this.id,
    required this.clientId,
    required this.campaignId,
    required this.items,
    required this.createdAt,
    this.note = '',
  });

  final String id;
  final String clientId;
  final String campaignId;
  final List<OrderItem> items;
  final DateTime createdAt;
  final String note;

  Pesos get total => items.fold(0, (s, i) => s + i.total);
  Pesos get cost => items.fold(0, (s, i) => s + i.cost);
  Pesos get profit => total - cost;
  int get units => items.fold(0, (s, i) => s + i.qty);

  Map<String, dynamic> toJson() => {
        'id': id,
        'clientId': clientId,
        'campaignId': campaignId,
        'items': items.map((i) => i.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        clientId: j['clientId'] as String,
        campaignId: j['campaignId'] as String,
        items: (j['items'] as List).map((e) => OrderItem.fromJson(_map(e))).toList(),
        createdAt: DateTime.parse(j['createdAt'] as String),
        note: (j['note'] as String?) ?? '',
      );
}

// ───────────────────────────── Abono ─────────────────────────────

class Payment {
  const Payment({
    required this.id,
    required this.clientId,
    required this.amount,
    required this.date,
    this.note = '',
  });

  final String id;
  final String clientId;
  final Pesos amount;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'clientId': clientId,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'] as String,
        clientId: j['clientId'] as String,
        amount: j['amount'] as int,
        date: DateTime.parse(j['date'] as String),
        note: (j['note'] as String?) ?? '',
      );
}

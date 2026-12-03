import '../models/models.dart';

/// Datos de ejemplo realistas para mostrar la app funcionando desde el
/// primer momento. Las fechas son relativas a hoy.
Map<String, dynamic> demoSnapshot() {
  final now = DateTime.now();
  DateTime ago(int days) => now.subtract(Duration(days: days));
  DateTime ahead(int days) => now.add(Duration(days: days));

  const bNat = Brand(id: 'b_nat', name: 'Natura', color: 0xFFE07A2E);
  const bYan = Brand(id: 'b_yan', name: 'Yanbal', color: 0xFF7B2D8E);
  const bEsi = Brand(id: 'b_esi', name: 'Ésika', color: 0xFFD6336C);
  const bLeo = Brand(id: 'b_leo', name: 'Leonisa', color: 0xFF2B6CB0);

  final cNat16 = Campaign(id: 'c_nat16', brandId: bNat.id, name: 'Ciclo 16', closesAt: ago(38), status: CampaignStatus.delivered);
  final cEsi16 = Campaign(id: 'c_esi16', brandId: bEsi.id, name: 'Campaña 16', closesAt: ago(24), status: CampaignStatus.delivered);
  final cLeo11 = Campaign(id: 'c_leo11', brandId: bLeo.id, name: 'Catálogo 11', closesAt: ago(6), status: CampaignStatus.ordered);
  final cNat17 = Campaign(id: 'c_nat17', brandId: bNat.id, name: 'Ciclo 17', closesAt: ahead(2));
  final cYan18 = Campaign(id: 'c_yan18', brandId: bYan.id, name: 'Campaña 18', closesAt: ahead(6));

  Client client(String id, String name, String phone, int since, [String note = '']) =>
      Client(id: id, name: name, phone: phone, note: note, createdAt: ago(since));

  final marta = client('k_marta', 'Marta Lucía Gómez', '3001234567', 120, 'Compañera de la oficina. Le encantan los perfumes dulces.');
  final luz = client('k_luz', 'Luz Dary Rincón', '3109876543', 90, 'Vecina del 302. Paga los viernes.');
  final paola = client('k_paola', 'Paola Cárdenas', '3157654321', 80);
  final sandra = client('k_sandra', 'Sandra Milena Ortiz', '3204567890', 60, 'Piel grasa. Talla M.');
  final diana = client('k_diana', 'Diana Herrera', '3012223344', 45);
  final claudia = client('k_claudia', 'Claudia Patiño', '3185556677', 30, 'Mamá de Valentina (colegio).');
  final yolanda = client('k_yolanda', 'Yolanda Vargas', '3117778899', 20);

  OrderItem item(String name, int qty, int cost, int price, [int? restock]) =>
      OrderItem(name: name, qty: qty, unitCost: cost, unitPrice: price, restockDays: restock);

  var n = 0;
  Order order(Client c, Campaign camp, int daysAgo, List<OrderItem> items) =>
      Order(id: 'o_${n++}', clientId: c.id, campaignId: camp.id, items: items, createdAt: ago(daysAgo));

  final orders = <Order>[
    // Natura · Ciclo 16 (entregada)
    order(marta, cNat16, 42, [
      item('Perfume floral 100 ml', 1, 98000, 139000),
      item('Crema corporal castaña', 2, 24000, 34000, 35),
    ]),
    order(luz, cNat16, 41, [
      item('Jabón en barra x5', 1, 18000, 26000, 30),
      item('Desodorante roll-on', 2, 12000, 17500, 30),
    ]),
    order(sandra, cNat16, 40, [
      item('Gel limpiador facial', 1, 31000, 44000, 40),
    ]),
    // Ésika · Campaña 16 (entregada)
    order(paola, cEsi16, 27, [
      item('Base líquida tono 3', 1, 29000, 42000, 60),
      item('Labial mate rojo', 2, 14000, 21000),
    ]),
    order(diana, cEsi16, 26, [
      item('Máscara de pestañas', 1, 19000, 28000, 45),
      item('Perfume cítrico 50 ml', 1, 52000, 76000),
    ]),
    order(marta, cEsi16, 25, [
      item('Delineador negro', 1, 11000, 16000, 30),
    ]),
    // Leonisa · Catálogo 11 (pedida)
    order(claudia, cLeo11, 9, [
      item('Brasier sin aro talla M', 2, 38000, 55000),
      item('Panty clásico x3', 1, 29000, 42000),
    ]),
    order(sandra, cLeo11, 8, [
      item('Pijama dos piezas', 1, 62000, 89000),
    ]),
    // Natura · Ciclo 17 (abierta)
    order(marta, cNat17, 3, [
      item('Crema corporal castaña', 1, 24000, 34000, 35),
      item('Desodorante roll-on', 1, 12000, 17500, 30),
    ]),
    order(yolanda, cNat17, 2, [
      item('Perfume floral 100 ml', 1, 98000, 139000),
    ]),
    order(luz, cNat17, 1, [
      item('Shampoo reparación', 2, 21000, 30000, 30),
    ]),
    // Yanbal · Campaña 18 (abierta)
    order(paola, cYan18, 1, [
      item('Perfume amaderado 50 ml', 1, 85000, 119000),
      item('Crema antiedad día', 1, 48000, 69000, 45),
    ]),
    order(diana, cYan18, 0, [
      item('Set de esmaltes x4', 1, 27000, 39000),
    ]),
  ];

  var p = 0;
  Payment pay(Client c, int amount, int daysAgo, [String note = '']) =>
      Payment(id: 'p_${p++}', clientId: c.id, amount: amount, date: ago(daysAgo), note: note);

  final payments = <Payment>[
    pay(marta, 100000, 35, 'Efectivo'),
    pay(marta, 50000, 20, 'Transferencia'),
    pay(luz, 61000, 33, 'Pagó completo'),
    pay(sandra, 44000, 30),
    pay(paola, 40000, 18),
    pay(diana, 104000, 15, 'Pagó completo'),
    pay(claudia, 70000, 5, 'Primera cuota'),
    pay(sandra, 30000, 4),
  ];

  return {
    'brands': [bNat, bYan, bEsi, bLeo].map((e) => e.toJson()).toList(),
    'campaigns': [cNat16, cEsi16, cLeo11, cNat17, cYan18].map((e) => e.toJson()).toList(),
    'clients': [marta, luz, paola, sandra, diana, claudia, yolanda].map((e) => e.toJson()).toList(),
    'orders': orders.map((e) => e.toJson()).toList(),
    'payments': payments.map((e) => e.toJson()).toList(),
  };
}

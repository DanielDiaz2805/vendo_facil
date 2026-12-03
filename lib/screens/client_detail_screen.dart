import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/whatsapp.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'client_form_screen.dart';
import 'order_form_screen.dart';
import 'payment_sheet.dart';

void openClient(BuildContext context, String clientId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ClientDetailScreen(clientId: clientId)),
  );
}

Future<void> sendBalance(BuildContext context, Client c) async {
  final store = StoreScope.read(context);
  final ok = await openWhatsApp(
    phone: c.phone,
    text: balanceMessage(store, c),
    countryCode: store.countryCode,
  );
  if (!ok && context.mounted) showToast(context, 'No se pudo abrir WhatsApp');
}

class ClientDetailScreen extends StatelessWidget {
  const ClientDetailScreen({super.key, required this.clientId});

  final String clientId;

  Future<void> _delete(BuildContext context, Client c) async {
    final ok = await confirmAction(
      context,
      title: '¿Eliminar a ${c.firstName}?',
      message: 'También se borrarán sus pedidos y abonos. Esto no se puede deshacer.',
    );
    if (!ok || !context.mounted) return;
    final store = StoreScope.read(context);
    Navigator.of(context).pop();
    store.deleteClient(c.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final c = store.client(clientId);
    if (c == null) return const Scaffold(body: SizedBox.shrink());

    final theme = Theme.of(context);
    final balance = store.balanceOf(c.id);
    final orders = store.ordersOf(c.id);
    final payments = store.paymentsOf(c.id);
    final totalBought = orders.fold<int>(0, (s, o) => s + o.total);

    // Línea de tiempo con pedidos y abonos mezclados.
    final timeline = <(DateTime, Object)>[
      for (final o in orders) (o.createdAt, o),
      for (final p in payments) (p.date, p),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openClientForm(context, initial: c),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete') _delete(context, c);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Eliminar clienta')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          Row(
            children: [
              ClientAvatar(name: c.name, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    if (c.phone.isNotEmpty)
                      Text(c.phone, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    Text(
                      'Clienta desde ${longDate(c.createdAt)} · compras ${money(totalBought)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (c.note.isNotEmpty) ...[
            const SizedBox(height: 14),
            Panel(
              color: const Color(0xFFFFF4D6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 18, color: Color(0xFF8A6D1F)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(c.note, style: const TextStyle(color: Color(0xFF5C4813)))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Saldo pendiente', style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text(
                  balance > 0 ? money(balance) : (balance < 0 ? 'A favor ${money(-balance)}' : 'Al día ✨'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: balance > 0 ? debtRed : profitGreen,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _Action(
                      icon: Icons.chat_rounded,
                      label: 'Enviar\nsaldo',
                      color: whatsappGreen,
                      onTap: () => sendBalance(context, c),
                    ),
                    const SizedBox(width: 10),
                    _Action(
                      icon: Icons.savings_outlined,
                      label: 'Registrar\nabono',
                      color: theme.colorScheme.primary,
                      onTap: () => showPaymentSheet(context, c),
                    ),
                    const SizedBox(width: 10),
                    _Action(
                      icon: Icons.add_shopping_cart_rounded,
                      label: 'Nuevo\npedido',
                      color: const Color(0xFFB7791F),
                      onTap: () => openOrderForm(context, clientId: c.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SectionTitle('Movimientos'),
          if (timeline.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Sin movimientos',
              message: 'Cuando le registres un pedido o un abono aparecerá aquí.',
            )
          else
            for (final (_, entry) in timeline)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: entry is Order ? _OrderCard(order: entry) : _PaymentCard(payment: entry as Payment),
              ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Icon(icon, color: color),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color.lerp(color, Colors.black, 0.3), fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  Future<void> _delete(BuildContext context) async {
    final ok = await confirmAction(
      context,
      title: '¿Eliminar este pedido?',
      message: 'Se descontará ${money(order.total)} del saldo de la clienta.',
    );
    if (ok && context.mounted) StoreScope.read(context).deleteOrder(order.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final camp = store.campaign(order.campaignId);
    final brand = camp == null ? null : store.brand(camp.brandId);

    return Panel(
      padding: EdgeInsets.zero,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (brand?.colorValue ?? theme.colorScheme.primary).withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.shopping_bag_outlined, size: 20, color: brand?.colorValue ?? theme.colorScheme.primary),
          ),
          title: Text(
            camp == null ? 'Pedido' : store.campaignLabel(camp),
            style: const TextStyle(fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text('${shortDate(order.createdAt)} · ${plural(order.units, 'producto', 'productos')}'),
          trailing: Text(money(order.total), style: const TextStyle(fontWeight: FontWeight.w800)),
          children: [
            for (final it in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text('${it.qty} ×', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(it.name)),
                    Text(money(it.total)),
                  ],
                ),
              ),
            const Divider(height: 18),
            Row(
              children: [
                Text(
                  'Tu ganancia: ${money(order.profit)}',
                  style: const TextStyle(color: profitGreen, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Editar pedido',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => openOrderForm(context, initial: order),
                ),
                IconButton(
                  tooltip: 'Eliminar pedido',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  onPressed: () => _delete(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () async {
        final ok = await confirmAction(
          context,
          title: '¿Eliminar este abono?',
          message: 'El abono de ${money(payment.amount)} del ${longDate(payment.date)} se quitará del historial.',
        );
        if (ok && context.mounted) StoreScope.read(context).deletePayment(payment.id);
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: profitGreen.withAlpha(30), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.savings_outlined, size: 20, color: profitGreen),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Abono', style: TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  [shortDate(payment.date), if (payment.note.isNotEmpty) payment.note].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '−${money(payment.amount)}',
            style: const TextStyle(color: profitGreen, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

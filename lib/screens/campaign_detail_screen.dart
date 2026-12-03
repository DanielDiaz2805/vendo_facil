import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'campaign_form_sheet.dart';
import 'client_detail_screen.dart';
import 'order_form_screen.dart';

void openCampaign(BuildContext context, String campaignId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => CampaignDetailScreen(campaignId: campaignId)),
  );
}

class CampaignDetailScreen extends StatelessWidget {
  const CampaignDetailScreen({super.key, required this.campaignId});

  final String campaignId;

  String _orderSheet(AppStore store, Campaign c, CampaignSummary s) {
    final b = StringBuffer('Pedido ${store.campaignLabel(c)}\n');
    for (final p in s.products) {
      b.writeln('• ${p.qty} × ${p.name}');
    }
    b.write('\nTotal: ${plural(s.units, 'unidad', 'unidades')} · costo ${money(s.cost)}');
    return b.toString();
  }

  Future<void> _delete(BuildContext context, Campaign c, int orders) async {
    final ok = await confirmAction(
      context,
      title: '¿Eliminar ${c.name}?',
      message: orders == 0
          ? 'La campaña se borrará.'
          : 'También se borrarán sus ${plural(orders, 'pedido', 'pedidos')}, y los saldos de esas clientas cambiarán.',
    );
    if (!ok || !context.mounted) return;
    final store = StoreScope.read(context);
    Navigator.of(context).pop();
    store.deleteCampaign(c.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final c = store.campaign(campaignId);
    if (c == null) return const Scaffold(body: SizedBox.shrink());

    final theme = Theme.of(context);
    final brand = store.brand(c.brandId);
    final s = store.summaryOf(c.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showCampaignForm(context, initial: c),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete') _delete(context, c, s.orders.length);
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Eliminar campaña'))],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_campaign_detail',
        onPressed: () => openOrderForm(context, campaignId: c.id),
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: const Text('Agregar pedido'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        children: [
          Row(
            children: [
              BrandTag(brand),
              const SizedBox(width: 8),
              if (c.status == CampaignStatus.open)
                ClosingChip(closesAt: c.closesAt)
              else
                Text('Cierre: ${longDate(c.closesAt)}', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<CampaignStatus>(
              showSelectedIcon: false,
              segments: [
                for (final st in CampaignStatus.values)
                  ButtonSegment(value: st, label: Text(st.label), icon: Icon(st.icon, size: 18)),
              ],
              selected: {c.status},
              onSelectionChanged: (sel) => store.setCampaignStatus(c.id, sel.first),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: StatTile(icon: Icons.sell_outlined, label: 'Vendido', value: money(s.sales))),
              const SizedBox(width: 10),
              Expanded(child: StatTile(icon: Icons.receipt_outlined, label: 'Costo', value: money(s.cost), accent: const Color(0xFFB7791F))),
              const SizedBox(width: 10),
              Expanded(child: StatTile(icon: Icons.trending_up_rounded, label: 'Ganancia', value: money(s.profit), accent: profitGreen)),
            ],
          ),
          SectionTitle(
            'Lo que debes pedir',
            subtitle: 'Todos los pedidos sumados por producto',
            actionLabel: s.products.isEmpty ? null : 'Copiar',
            onAction: () async {
              await Clipboard.setData(ClipboardData(text: _orderSheet(store, c, s)));
              if (context.mounted) showToast(context, 'Lista copiada. Pégala donde hagas tu pedido.');
            },
          ),
          if (s.products.isEmpty)
            const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Sin pedidos todavía',
              message: 'Agrega los pedidos de tus clientas y aquí verás el total a pedir.',
            )
          else
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final p in s.products)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: (brand?.colorValue ?? theme.colorScheme.primary).withAlpha(30),
                        child: Text(
                          '${p.qty}',
                          style: TextStyle(fontWeight: FontWeight.w800, color: brand?.colorValue ?? theme.colorScheme.primary),
                        ),
                      ),
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(p.clientNames.join(', '), maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Text(money(p.cost)),
                    ),
                ],
              ),
            ),
          if (s.orders.isNotEmpty) ...[
            const SectionTitle('Pedidos por clienta'),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final o in s.orders)
                    Builder(builder: (context) {
                      final client = store.client(o.clientId);
                      return ListTile(
                        leading: ClientAvatar(name: client?.name ?? '?', size: 40),
                        title: Text(client?.name ?? 'Clienta eliminada', maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${plural(o.units, 'producto', 'productos')} · ganas ${money(o.profit)}'),
                        trailing: Text(money(o.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                        onTap: client == null ? null : () => openClient(context, client.id),
                        onLongPress: () => openOrderForm(context, initial: o),
                      );
                    }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Toca para ver la clienta · mantén presionado para editar el pedido.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

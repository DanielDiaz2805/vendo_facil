import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/whatsapp.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'campaign_detail_screen.dart';
import 'client_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigate});

  /// Cambia la pestaña inferior (0 inicio, 1 clientas, 2 campañas, 3 cobros).
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final month = store.monthStats(now);
    final upcoming = store.openCampaigns;
    final suggestions = store.restockSuggestions;
    final debtors = store.debtors;
    final who = store.sellerName.trim().isEmpty ? '' : ', ${store.sellerName.trim().split(' ').first}';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        capitalize(weekdayDate(now)),
                        style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Hola$who 👋',
                        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Ajustes',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                  ),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _ReceivableCard(
              total: store.totalReceivable,
              debtors: debtors.length,
              onTap: () => onNavigate(3),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Ventas de ${monthName(now)}',
                    value: money(month.sales),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatTile(
                    icon: Icons.trending_up_rounded,
                    label: 'Tu ganancia',
                    value: money(month.profit),
                    accent: profitGreen,
                  ),
                ),
              ],
            ),
            SectionTitle(
              'Próximos cierres',
              actionLabel: 'Campañas',
              onAction: () => onNavigate(2),
            ),
            if (upcoming.isEmpty)
              Panel(
                onTap: () => onNavigate(2),
                child: const Row(
                  children: [
                    Icon(Icons.auto_stories_outlined),
                    SizedBox(width: 12),
                    Expanded(child: Text('No tienes campañas abiertas. Crea una para empezar a recibir pedidos.')),
                  ],
                ),
              )
            else
              SizedBox(
                height: 156,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: upcoming.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => _ClosingCard(campaign: upcoming[i]),
                ),
              ),
            if (suggestions.isNotEmpty) ...[
              const SectionTitle(
                'Para ofrecer de nuevo',
                subtitle: 'A estas clientas se les está acabando algo que compraron',
              ),
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final s in suggestions.take(5)) _RestockTile(suggestion: s),
                  ],
                ),
              ),
            ],
            SectionTitle(
              'Te deben más',
              actionLabel: debtors.isEmpty ? null : 'Ver cobros',
              onAction: () => onNavigate(3),
            ),
            if (debtors.isEmpty)
              const Panel(
                child: Row(
                  children: [
                    Icon(Icons.celebration_outlined, color: profitGreen),
                    SizedBox(width: 12),
                    Expanded(child: Text('¡Todas tus clientas están al día!')),
                  ],
                ),
              )
            else
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final (client, balance) in debtors.take(3))
                      ListTile(
                        leading: ClientAvatar(name: client.name, size: 40),
                        title: Text(client.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(_lastPaymentText(store.lastPaymentOf(client.id))),
                        trailing: BalancePill(balance),
                        onTap: () => openClient(context, client.id),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _lastPaymentText(DateTime? d) =>
    d == null ? 'Sin abonos todavía' : 'Último abono ${relativeDay(d)}';

class _ReceivableCard extends StatelessWidget {
  const _ReceivableCard({required this.total, required this.debtors, required this.onTap});

  final int total;
  final int debtors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7A1F4E), Color(0xFFB8336A), Color(0xFFE2725B)],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(color: Colors.white.withAlpha(22), shape: BoxShape.circle),
                ),
              ),
              Positioned(
                right: 40,
                bottom: -50,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(color: Colors.white.withAlpha(16), shape: BoxShape.circle),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Por cobrar',
                      style: theme.textTheme.titleSmall?.copyWith(color: Colors.white.withAlpha(220)),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        money(total),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.people_alt_outlined, size: 16, color: Colors.white.withAlpha(220)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            debtors == 0
                                ? 'Nadie te debe. ¡Excelente!'
                                : '${plural(debtors, 'clienta', 'clientas')} con saldo pendiente',
                            style: TextStyle(color: Colors.white.withAlpha(230)),
                          ),
                        ),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClosingCard extends StatelessWidget {
  const _ClosingCard({required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final summary = store.summaryOf(campaign.id);
    final brand = store.brand(campaign.brandId);

    return SizedBox(
      width: 220,
      child: Panel(
        onTap: () => openCampaign(context, campaign.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(child: BrandTag(brand, dense: true)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    campaign.name,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              money(summary.sales),
              maxLines: 1,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              '${plural(summary.orders.length, 'pedido', 'pedidos')} · ${plural(summary.units, 'producto', 'productos')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            ClosingChip(closesAt: campaign.closesAt),
          ],
        ),
      ),
    );
  }
}

class _RestockTile extends StatelessWidget {
  const _RestockTile({required this.suggestion});

  final RestockSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final store = StoreScope.of(context);
    final overdue = daysUntil(s.dueAt) <= 0;
    return ListTile(
      leading: ClientAvatar(name: s.client.name, size: 40),
      title: Text(s.item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${s.client.firstName} · compró ${relativeDay(s.boughtAt)}'
        '${overdue ? ' · ya se le acabó' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: WhatsAppButton(
        tooltip: 'Ofrecer por WhatsApp',
        onPressed: () => openWhatsApp(
          phone: s.client.phone,
          text: restockMessage(store, s.client, s.item),
          countryCode: store.countryCode,
        ),
      ),
      onTap: () => openClient(context, s.client.id),
    );
  }
}

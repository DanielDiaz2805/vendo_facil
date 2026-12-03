import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/store.dart';
import '../widgets/common.dart';
import 'client_detail_screen.dart';
import 'payment_sheet.dart';

class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final debtors = store.debtors;

    return Scaffold(
      appBar: AppBar(title: const Text('Cobros', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Te deben',
                  value: money(store.totalReceivable),
                  accent: debtRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  icon: Icons.savings_outlined,
                  label: 'Cobrado en ${monthName(now)}',
                  value: money(store.collectedIn(now)),
                  accent: profitGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (debtors.isEmpty)
            const EmptyState(
              icon: Icons.celebration_outlined,
              title: '¡Todas al día!',
              message: 'Ninguna clienta tiene saldo pendiente.',
            )
          else ...[
            const SectionTitle(
              'Pendientes',
              subtitle: 'Toca el botón verde para mandarle a cada una su estado de cuenta',
            ),
            for (final (client, balance) in debtors)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                  onTap: () => openClient(context, client.id),
                  child: Row(
                    children: [
                      ClientAvatar(name: client.name, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              client.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              money(balance),
                              style: theme.textTheme.titleMedium?.copyWith(color: debtRed, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              _since(store.lastPaymentOf(client.id)),
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      WhatsAppButton(
                        tooltip: 'Enviar estado de cuenta',
                        onPressed: () => sendBalance(context, client),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Registrar abono',
                        style: IconButton.styleFrom(backgroundColor: theme.colorScheme.primaryContainer),
                        icon: Icon(Icons.savings_outlined, color: theme.colorScheme.onPrimaryContainer, size: 20),
                        onPressed: () => showPaymentSheet(context, client),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _since(DateTime? last) {
    if (last == null) return 'Aún no ha abonado';
    final d = -daysUntil(last);
    if (d == 0) return 'Abonó hoy';
    if (d >= 30) return 'Último abono hace $d días ⚠️';
    return 'Último abono ${relativeDay(last)}';
  }
}

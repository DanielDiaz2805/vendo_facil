import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'campaign_detail_screen.dart';
import 'campaign_form_sheet.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  bool _showOpen = true;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = _showOpen
        ? store.openCampaigns
        : store.campaigns.where((c) => c.status != CampaignStatus.open).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campañas', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_campaigns',
        onPressed: () => showCampaignForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva campaña'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Abiertas'), icon: Icon(Icons.edit_note_rounded)),
                  ButtonSegment(value: false, label: Text('Anteriores'), icon: Icon(Icons.history_rounded)),
                ],
                selected: {_showOpen},
                onSelectionChanged: (s) => setState(() => _showOpen = s.first),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.auto_stories_outlined,
                    title: _showOpen ? 'No hay campañas abiertas' : 'Aún no hay campañas anteriores',
                    message: _showOpen
                        ? 'Crea la campaña actual de cada marca para ir anotando los pedidos.'
                        : 'Cuando marques una campaña como pedida o entregada aparecerá aquí.',
                    actionLabel: _showOpen ? 'Crear campaña' : null,
                    onAction: () => showCampaignForm(context),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _CampaignCard(campaign: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final brand = store.brand(campaign.brandId);
    final summary = store.summaryOf(campaign.id);
    final color = brand?.colorValue ?? theme.colorScheme.primary;

    return Panel(
      padding: EdgeInsets.zero,
      onTap: () => openCampaign(context, campaign.id),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        BrandTag(brand, dense: true),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            campaign.name,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (campaign.status == CampaignStatus.open)
                          ClosingChip(closesAt: campaign.closesAt)
                        else
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(campaign.status.icon, size: 16),
                            label: Text(campaign.status.label),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _Metric(label: 'Ventas', value: money(summary.sales)),
                        _Metric(label: 'Ganancia', value: money(summary.profit), color: profitGreen),
                        _Metric(label: 'Pedidos', value: '${summary.orders.length}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

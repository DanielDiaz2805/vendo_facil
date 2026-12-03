import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'campaign_form_sheet.dart';
import 'client_form_screen.dart';

Future<void> openOrderForm(
  BuildContext context, {
  Order? initial,
  String? clientId,
  String? campaignId,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => OrderFormScreen(initial: initial, clientId: clientId, campaignId: campaignId),
    ),
  );
}

class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({super.key, this.initial, this.clientId, this.campaignId});

  final Order? initial;
  final String? clientId;
  final String? campaignId;

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  String? _clientId;
  String? _campaignId;
  late List<OrderItem> _items;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    _clientId = widget.initial?.clientId ?? widget.clientId;
    _campaignId = widget.initial?.campaignId ?? widget.campaignId;
    _items = [...?widget.initial?.items];
    if (_campaignId == null) {
      final open = StoreScope.read(context).openCampaigns;
      if (open.isNotEmpty) _campaignId = open.first.id;
    }
  }

  int get _total => _items.fold(0, (s, i) => s + i.total);
  int get _profit => _items.fold(0, (s, i) => s + i.profit);

  Future<void> _pickClient() async {
    final picked = await showAppSheet<String>(context, builder: (_) => const _ClientPicker());
    if (!mounted || picked == null) return;
    if (picked == _ClientPicker.newClient) {
      final c = await openClientForm(context);
      if (c != null) setState(() => _clientId = c.id);
    } else {
      setState(() => _clientId = picked);
    }
  }

  Future<void> _pickCampaign() async {
    final picked = await showAppSheet<String>(context, builder: (_) => _CampaignPicker(selected: _campaignId));
    if (!mounted || picked == null) return;
    if (picked == _CampaignPicker.newCampaign) {
      final c = await showCampaignForm(context);
      if (c != null) setState(() => _campaignId = c.id);
    } else {
      setState(() => _campaignId = picked);
    }
  }

  Future<void> _editItem([int? index]) async {
    final item = await showItemSheet(context, initial: index == null ? null : _items[index]);
    if (item == null) return;
    setState(() {
      if (index == null) {
        _items.add(item);
      } else {
        _items[index] = item;
      }
    });
  }

  void _save() {
    String? problem;
    if (_clientId == null) {
      problem = 'Escoge la clienta';
    } else if (_campaignId == null) {
      problem = 'Escoge la campaña';
    } else if (_items.isEmpty) {
      problem = 'Agrega al menos un producto';
    }
    if (problem != null) {
      showToast(context, problem);
      return;
    }
    final store = StoreScope.read(context);
    store.upsertOrder(Order(
      id: widget.initial?.id ?? newId(),
      clientId: _clientId!,
      campaignId: _campaignId!,
      items: List.unmodifiable(_items),
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
      note: widget.initial?.note ?? '',
    ));
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(_editing ? 'Pedido actualizado' : 'Pedido guardado · ${money(_total)}'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final client = _clientId == null ? null : store.client(_clientId!);
    final campaign = _campaignId == null ? null : store.campaign(_campaignId!);

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar pedido' : 'Nuevo pedido')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          _PickerField(
            label: 'Clienta',
            value: client?.name,
            placeholder: 'Escoge la clienta',
            leading: client == null
                ? const Icon(Icons.person_outline_rounded)
                : ClientAvatar(name: client.name, size: 36),
            onTap: _pickClient,
          ),
          const SizedBox(height: 10),
          _PickerField(
            label: 'Campaña',
            value: campaign == null ? null : store.campaignLabel(campaign),
            placeholder: 'Escoge la campaña',
            leading: Icon(Icons.auto_stories_outlined, color: campaign == null ? null : store.brand(campaign.brandId)?.colorValue),
            trailing: campaign == null || campaign.status != CampaignStatus.open ? null : ClosingChip(closesAt: campaign.closesAt),
            onTap: _pickCampaign,
          ),
          SectionTitle(
            'Productos',
            actionLabel: _items.isEmpty ? null : 'Agregar',
            onAction: () => _editItem(),
          ),
          if (_items.isEmpty)
            Panel(
              onTap: () => _editItem(),
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  Icon(Icons.add_circle_outline_rounded, size: 32, color: theme.colorScheme.primary),
                  const SizedBox(height: 8),
                  const Text('Agrega el primer producto', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    'Lo que ya vendiste antes se autocompleta con su precio',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < _items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Dismissible(
                  key: ObjectKey(_items[i]),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => setState(() => _items.removeAt(i)),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(color: theme.colorScheme.errorContainer, borderRadius: BorderRadius.circular(20)),
                    child: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.onErrorContainer),
                  ),
                  child: _ItemCard(item: _items[i], onTap: () => _editItem(i)),
                ),
              ),
          if (_items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Desliza un producto hacia la izquierda para quitarlo.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withAlpha(120))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(money(_total), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      'Ganas ${money(_profit)}',
                      style: TextStyle(color: _profit < 0 ? theme.colorScheme.error : profitGreen, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _save,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52), padding: const EdgeInsets.symmetric(horizontal: 22)),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Guardar pedido'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.leading,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final String? value;
  final String placeholder;
  final Widget leading;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SizedBox(width: 36, child: Center(child: leading)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                Text(
                  value ?? placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: value == null ? theme.colorScheme.primary : null,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          const Icon(Icons.expand_more_rounded),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap});

  final OrderItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(10)),
            child: Text('${item.qty}', style: TextStyle(fontWeight: FontWeight.w800, color: theme.colorScheme.onPrimaryContainer)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  [
                    '${money(item.unitPrice)} c/u',
                    'ganas ${money(item.profit)}',
                    if (item.restockDays != null) 'recompra ${item.restockDays} días',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Text(money(item.total), style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

// ───────────────────────────── selectores ─────────────────────────────

class _ClientPicker extends StatefulWidget {
  const _ClientPicker();

  static const newClient = '__new_client__';

  @override
  State<_ClientPicker> createState() => _ClientPickerState();
}

class _ClientPickerState extends State<_ClientPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final q = _q.trim().toLowerCase();
    final clients = store.clients.where((c) => q.isEmpty || c.name.toLowerCase().contains(q)).toList();

    return SizedBox(
      height: (MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom) * 0.72,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Buscar clienta',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_add_alt_1_rounded)),
            title: const Text('Nueva clienta', style: TextStyle(fontWeight: FontWeight.w700)),
            onTap: () => Navigator.pop(context, _ClientPicker.newClient),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: clients.length,
              itemBuilder: (context, i) {
                final c = clients[i];
                return ListTile(
                  leading: ClientAvatar(name: c.name, size: 40),
                  title: Text(c.name),
                  trailing: BalancePill(store.balanceOf(c.id)),
                  onTap: () => Navigator.pop(context, c.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CampaignPicker extends StatelessWidget {
  const _CampaignPicker({required this.selected});

  static const newCampaign = '__new_campaign__';
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final campaigns = store.campaigns;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('¿En qué campaña va el pedido?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.add_rounded)),
          title: const Text('Nueva campaña', style: TextStyle(fontWeight: FontWeight.w700)),
          onTap: () => Navigator.pop(context, newCampaign),
        ),
        for (final c in campaigns)
          ListTile(
            selected: c.id == selected,
            leading: CircleAvatar(
              backgroundColor: (store.brand(c.brandId)?.colorValue ?? Colors.grey).withAlpha(36),
              child: Icon(c.status.icon, color: store.brand(c.brandId)?.colorValue ?? Colors.grey),
            ),
            title: Text(store.campaignLabel(c)),
            subtitle: Text(c.status == CampaignStatus.open ? 'Cierra ${relativeDay(c.closesAt)}' : c.status.label),
            trailing: c.id == selected ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.pop(context, c.id),
          ),
      ],
    );
  }
}

// ──────────────────────────── hoja de producto ────────────────────────────

Future<OrderItem?> showItemSheet(BuildContext context, {OrderItem? initial}) {
  return showAppSheet<OrderItem>(context, builder: (_) => _ItemSheet(initial: initial));
}

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({this.initial});

  final OrderItem? initial;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  final _nameFocus = FocusNode();
  late final _cost = TextEditingController(text: widget.initial == null ? '' : groupDigits(widget.initial!.unitCost));
  late final _price = TextEditingController(text: widget.initial == null ? '' : groupDigits(widget.initial!.unitPrice));
  late int _qty = widget.initial?.qty ?? 1;
  late int? _restock = widget.initial?.restockDays;
  String? _nameError;
  String? _priceError;

  static const _restockOptions = <int?, String>{
    null: 'No aplica',
    30: '1 mes',
    45: '45 días',
    60: '2 meses',
    90: '3 meses',
  };

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    _cost.dispose();
    _price.dispose();
    super.dispose();
  }

  void _fillFrom(String name) {
    final last = StoreScope.read(context).lastItemNamed(name);
    if (last == null) return;
    setState(() {
      _cost.text = groupDigits(last.unitCost);
      _price.text = groupDigits(last.unitPrice);
      _restock = last.restockDays;
      _nameError = null;
    });
  }

  void _save() {
    final name = _name.text.trim();
    final price = parseMoney(_price.text);
    setState(() {
      _nameError = name.isEmpty ? 'Escribe el producto' : null;
      _priceError = price <= 0 ? 'Precio de venta' : null;
    });
    if (_nameError != null || _priceError != null) return;
    Navigator.of(context).pop(OrderItem(
      name: name,
      qty: _qty,
      unitCost: parseMoney(_cost.text),
      unitPrice: price,
      restockDays: _restock,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = StoreScope.of(context).productNames;
    final cost = parseMoney(_cost.text);
    final price = parseMoney(_price.text);
    final profit = (price - cost) * _qty;
    final margin = price == 0 ? 0 : ((price - cost) * 100 / price).round();

    InputDecoration deco(String label, {String? error, String? prefix, String? hint}) => InputDecoration(
          labelText: label,
          hintText: hint,
          prefixText: prefix,
          errorText: error,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.initial == null ? 'Agregar producto' : 'Editar producto',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          RawAutocomplete<String>(
            textEditingController: _name,
            focusNode: _nameFocus,
            optionsBuilder: (value) {
              final q = value.text.trim().toLowerCase();
              if (q.isEmpty) return const Iterable<String>.empty();
              return names.where((n) {
                final l = n.toLowerCase();
                return l.contains(q) && l != q;
              }).take(6);
            },
            onSelected: _fillFrom,
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: widget.initial == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              decoration: deco('Producto', error: _nameError, hint: 'Ej: Crema corporal castaña'),
            ),
            optionsViewBuilder: (context, onSelected, options) => Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: 240,
                    maxWidth: MediaQuery.sizeOf(context).width - 40,
                  ),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    children: [
                      for (final o in options)
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.history_rounded, size: 20),
                          title: Text(o),
                          onTap: () => onSelected(o),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Cantidad', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              SizedBox(
                width: 44,
                child: Text('$_qty', textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
              IconButton.filledTonal(
                onPressed: () => setState(() => _qty++),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _cost,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsFormatter()],
                  onChanged: (_) => setState(() {}),
                  decoration: deco('Te cuesta', prefix: '\$ ', hint: '0'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsFormatter()],
                  onChanged: (_) => setState(() => _priceError = null),
                  decoration: deco('Lo vendes a', prefix: '\$ ', hint: '0', error: _priceError),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: (profit < 0 ? theme.colorScheme.error : profitGreen).withAlpha(24),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  profit < 0 ? Icons.warning_amber_rounded : Icons.trending_up_rounded,
                  color: profit < 0 ? theme.colorScheme.error : profitGreen,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    price == 0
                        ? 'Escribe los precios para ver cuánto ganas'
                        : profit < 0
                            ? 'Ojo: pierdes ${money(-profit)} con este precio'
                            : 'Ganas ${money(profit)} ($margin% de margen)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: profit < 0 ? theme.colorScheme.error : profitGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('¿Cada cuánto se le acaba?', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            'Te avisamos cuándo ofrecérselo de nuevo.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final e in _restockOptions.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _restock == e.key,
                  onSelected: (_) => setState(() => _restock = e.key),
                ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: Icon(widget.initial == null ? Icons.add_rounded : Icons.check_rounded),
            label: Text(widget.initial == null ? 'Agregar al pedido' : 'Guardar cambios'),
          ),
        ],
      ),
    );
  }
}

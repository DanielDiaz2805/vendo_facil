import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';

/// Crea o edita una campaña. Devuelve la campaña guardada.
Future<Campaign?> showCampaignForm(BuildContext context, {Campaign? initial}) {
  return showAppSheet<Campaign>(context, builder: (_) => _CampaignForm(initial: initial));
}

class _CampaignForm extends StatefulWidget {
  const _CampaignForm({this.initial});

  final Campaign? initial;

  @override
  State<_CampaignForm> createState() => _CampaignFormState();
}

class _CampaignFormState extends State<_CampaignForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late String? _brandId = widget.initial?.brandId;
  late DateTime _closesAt = widget.initial?.closesAt ?? DateTime.now().add(const Duration(days: 7));
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_brandId == null) {
      final brands = StoreScope.read(context).brands;
      if (brands.isNotEmpty) _brandId = brands.first.id;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _closesAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      helpText: 'Fecha de cierre del pedido',
    );
    if (picked != null) setState(() => _closesAt = picked);
  }

  Future<void> _newBrand() async {
    final brand = await showDialog<Brand>(context: context, builder: (_) => const _BrandDialog());
    if (brand == null || !mounted) return;
    StoreScope.read(context).addBrand(brand);
    setState(() => _brandId = brand.id);
  }

  void _save() {
    final name = _name.text.trim();
    if (_brandId == null) {
      setState(() => _error = 'Agrega o escoge una marca');
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = 'Escribe el nombre o número de la campaña');
      return;
    }
    final store = StoreScope.read(context);
    final campaign = (widget.initial ??
            Campaign(id: newId(), brandId: _brandId!, name: name, closesAt: _closesAt))
        .copyWith(brandId: _brandId, name: name, closesAt: _closesAt);
    store.upsertCampaign(campaign);
    Navigator.of(context).pop(campaign);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brands = StoreScope.of(context).brands;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.initial == null ? 'Nueva campaña' : 'Editar campaña',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Text('Marca', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final b in brands)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: b.colorValue, radius: 6),
                  label: Text(b.name),
                  selected: _brandId == b.id,
                  onSelected: (_) => setState(() {
                    _brandId = b.id;
                    _error = null;
                  }),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Otra marca'),
                onPressed: _newBrand,
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Nombre o número',
              hintText: 'Ej: Ciclo 18, Campaña 19…',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            onTap: _pickDate,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.event_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cierre del pedido', style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      Text(capitalize(weekdayDate(_closesAt)), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                ClosingChip(closesAt: _closesAt),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Guardar campaña'),
          ),
        ],
      ),
    );
  }
}

class _BrandDialog extends StatefulWidget {
  const _BrandDialog();

  @override
  State<_BrandDialog> createState() => _BrandDialogState();
}

class _BrandDialogState extends State<_BrandDialog> {
  final _name = TextEditingController();
  int _color = brandPalette.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva marca'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre de la marca'),
          ),
          const SizedBox(height: 16),
          const Text('Color'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in brandPalette)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: _color == c ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, Brand(id: newId(), name: name, color: _color));
          },
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../data/store.dart';
import '../models/models.dart';

/// Abre el formulario. Devuelve la clienta guardada (o null si cancela).
Future<Client?> openClientForm(BuildContext context, {Client? initial}) {
  return Navigator.of(context).push<Client>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ClientFormScreen(initial: initial),
    ),
  );
}

class ClientFormScreen extends StatefulWidget {
  const ClientFormScreen({super.key, this.initial});

  final Client? initial;

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _phone = TextEditingController(text: widget.initial?.phone ?? '');
  late final _note = TextEditingController(text: widget.initial?.note ?? '');

  bool get _editing => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = StoreScope.read(context);
    final base = widget.initial ??
        Client(id: newId(), name: '', createdAt: DateTime.now());
    final client = base.copyWith(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      note: _note.text.trim(),
    );
    store.upsertClient(client);
    Navigator.of(context).pop(client);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label, IconData icon, {String? hint}) => InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar clienta' : 'Nueva clienta'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _save, child: const Text('Guardar')),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _name,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: deco('Nombre', Icons.person_outline_rounded, hint: 'Ej: Marta Gómez'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe el nombre' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: deco('Celular (WhatsApp)', Icons.phone_iphone_rounded, hint: 'Ej: 300 123 4567'),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.isEmpty) return null; // opcional
                return digits.length < 7 ? 'Número incompleto' : null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: deco(
                'Notas',
                Icons.sticky_note_2_outlined,
                hint: 'Gustos, talla, tipo de piel, cuándo paga…',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tip: anota qué le gusta a cada clienta. Te ayuda a ofrecerle lo correcto en cada campaña.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

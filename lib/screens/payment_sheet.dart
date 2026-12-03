import 'package:flutter/material.dart';

import '../core/format.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../widgets/common.dart';

Future<void> showPaymentSheet(BuildContext context, Client client) async {
  final paid = await showAppSheet<int>(
    context,
    builder: (_) => _PaymentSheet(client: client),
  );
  if (paid == null || !context.mounted) return;
  final left = StoreScope.read(context).balanceOf(client.id);
  showToast(
    context,
    left <= 0
        ? '¡${client.firstName} quedó al día! 🎉'
        : 'Abono de ${money(paid)} guardado. Le queda ${money(left)}.',
  );
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.client});

  final Client client;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _set(int v) {
    final t = groupDigits(v);
    _amount.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
    setState(() => _error = null);
  }

  void _save() {
    final value = parseMoney(_amount.text);
    if (value <= 0) {
      setState(() => _error = 'Escribe cuánto te abonó');
      return;
    }
    StoreScope.read(context).addPayment(Payment(
      id: newId(),
      clientId: widget.client.id,
      amount: value,
      date: DateTime.now(),
      note: _note.text.trim(),
    ));
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = StoreScope.of(context).balanceOf(widget.client.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Abono de ${widget.client.firstName}',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            balance > 0 ? 'Debe ${money(balance)}' : 'No tiene saldo pendiente',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsFormatter()],
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              prefixText: '\$ ',
              hintText: '0',
              errorText: _error,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          if (balance > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(label: Text('Todo (${money(balance)})'), onPressed: () => _set(balance)),
                if (balance >= 20000)
                  ActionChip(label: const Text('La mitad'), onPressed: () => _set((balance / 2 / 1000).round() * 1000)),
                for (final v in const [10000, 20000, 50000])
                  if (v < balance) ActionChip(label: Text(money(v)), onPressed: () => _set(v)),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Nota (opcional)',
              hintText: 'Efectivo, transferencia, Nequi…',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Guardar abono'),
          ),
        ],
      ),
    );
  }
}

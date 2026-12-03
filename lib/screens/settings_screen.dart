import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AppStore _store = StoreScope.read(context);
  late final _name = TextEditingController(text: _store.sellerName);
  late final _cc = TextEditingController(text: _store.countryCode);

  @override
  void dispose() {
    _name.dispose();
    _cc.dispose();
    super.dispose();
  }

  void _save() {
    _store.updateSettings(sellerName: _name.text, countryCode: _cc.text);
    showToast(context, 'Ajustes guardados');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Tu nombre',
              helperText: 'Aparece en el saludo y como firma en los mensajes',
              prefixIcon: const Icon(Icons.badge_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _cc,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Indicativo del país',
              helperText: 'Se agrega a los celulares para WhatsApp (Colombia = 57)',
              prefixText: '+',
              prefixIcon: const Icon(Icons.public_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: const Text('Guardar'),
          ),
          const SectionTitle('Datos'),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('Cargar datos de ejemplo'),
                  subtitle: const Text('Reemplaza todo con clientas y campañas de muestra'),
                  onTap: () async {
                    final ok = await confirmAction(
                      context,
                      title: '¿Cargar datos de ejemplo?',
                      message: 'Se reemplazará la información que tienes ahora.',
                      confirmLabel: 'Cargar',
                      destructive: false,
                    );
                    if (ok && context.mounted) {
                      _store.loadDemo();
                      showToast(context, 'Datos de ejemplo cargados');
                    }
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined, color: theme.colorScheme.error),
                  title: Text('Empezar desde cero', style: TextStyle(color: theme.colorScheme.error)),
                  subtitle: const Text('Borra clientas, campañas, pedidos y abonos'),
                  onTap: () async {
                    final ok = await confirmAction(
                      context,
                      title: '¿Borrar todo?',
                      message: 'Se eliminará toda la información de la app. Esto no se puede deshacer.',
                      confirmLabel: 'Borrar todo',
                    );
                    if (ok && context.mounted) {
                      _store.clearAll();
                      showToast(context, 'Listo, la app quedó en blanco');
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Vendo Fácil · prototipo 0.1\nTus datos se guardan solo en este teléfono.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../data/store.dart';
import '../widgets/common.dart';
import 'client_detail_screen.dart';
import 'client_form_screen.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _fold(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final q = _fold(_query.trim());
    final all = store.clients;
    final clients = q.isEmpty
        ? all
        : all.where((c) => _fold(c.name).contains(q) || c.phone.contains(q)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clientas', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_clients',
        onPressed: () => openClientForm(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nueva clienta'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o celular',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHigh,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: all.isEmpty
                ? EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'Aún no tienes clientas',
                    message: 'Agrega a las personas que te compran para llevar sus pedidos y lo que te deben.',
                    actionLabel: 'Agregar clienta',
                    onAction: () => openClientForm(context),
                  )
                : clients.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Sin resultados',
                        message: 'Prueba con otro nombre o número.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: clients.length,
                        itemBuilder: (context, i) {
                          final c = clients[i];
                          final orders = store.ordersOf(c.id).length;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                            leading: ClientAvatar(name: c.name),
                            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              orders == 0 ? 'Sin pedidos' : '$orders ${orders == 1 ? 'pedido' : 'pedidos'}',
                            ),
                            trailing: BalancePill(store.balanceOf(c.id)),
                            onTap: () => openClient(context, c.id),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

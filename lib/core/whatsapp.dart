import 'package:url_launcher/url_launcher.dart';

import '../data/store.dart';
import '../models/models.dart';
import 'format.dart';

/// Deja solo dígitos y antepone el indicativo si el número es local.
String normalizePhone(String raw, String countryCode) {
  var digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return digits;
  if (digits.length <= 10) digits = '$countryCode$digits';
  return digits;
}

/// Abre WhatsApp con el mensaje listo. Si no hay número, WhatsApp deja
/// escoger el chat.
Future<bool> openWhatsApp({
  required String phone,
  required String text,
  required String countryCode,
}) async {
  final number = normalizePhone(phone, countryCode);
  final uri = Uri.parse(
    'https://wa.me/$number?text=${Uri.encodeComponent(text)}',
  );
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

String _signature(AppStore s) =>
    s.sellerName.trim().isEmpty ? '' : '\n— ${s.sellerName.trim()}';

/// Estado de cuenta claro y amable para enviarle a la clienta.
String balanceMessage(AppStore s, Client c) {
  final orders = s.ordersOf(c.id);
  final paid = s.paymentsOf(c.id).fold<int>(0, (t, p) => t + p.amount);
  final balance = s.balanceOf(c.id);
  const maxOrders = 6;

  final b = StringBuffer('Hola ${c.firstName} 👋 Te comparto el detalle de tu cuenta:\n');
  for (final o in orders.take(maxOrders)) {
    final camp = s.campaign(o.campaignId);
    final label = camp == null ? 'Pedido' : s.campaignLabel(camp);
    b.writeln('\n🛍️ ${shortDate(o.createdAt)} · $label — ${money(o.total)}');
    for (final it in o.items) {
      b.writeln('   ${it.qty} × ${it.name}');
    }
  }
  if (orders.length > maxOrders) {
    b.writeln('\n…y ${plural(orders.length - maxOrders, 'pedido anterior', 'pedidos anteriores')}.');
  }
  if (paid > 0) b.writeln('\n✅ Abonos recibidos: ${money(paid)}');

  if (balance > 0) {
    b.writeln('\n*Saldo pendiente: ${money(balance)}*');
    b.writeln('\nCuando puedas me confirmas el abono. ¡Gracias por tu confianza! 💜');
  } else {
    b.writeln('\n*Estás al día* ✨ ¡Gracias por tu compra! 💜');
  }
  b.write(_signature(s));
  return b.toString().trim();
}

String restockMessage(AppStore s, Client c, OrderItem item) =>
    'Hola ${c.firstName} 😊 ¿Cómo te ha ido con ${item.name}? '
    'Ya debe estar por acabarse. Está abierta la nueva campaña: '
    '¿te la separo?${_signature(s)}';

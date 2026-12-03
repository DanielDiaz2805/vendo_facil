<p align="center">
  <img src="assets/icon/icon.png" width="112" alt="Ícono de Vendo Fácil">
</p>

<h1 align="center">Vendo Fácil</h1>

<p align="center">
  La libreta digital de la vendedora por catálogo: clientas, pedidos por campaña, cobros por WhatsApp y ganancias, desde el celular y sin internet.
</p>

<p align="center">
  <a href="https://danieldiaz2805.github.io/vendo_facil/"><b>Probar la demo web</b></a>
</p>

---

## El problema

Miles de mujeres en Colombia y Latinoamérica venden por catálogo (Natura, Yanbal, Ésika, Leonisa, entre otras). Casi todas llevan el negocio en un cuaderno, con la calculadora y el WhatsApp lleno de mensajes:

- **Fían o venden a cuotas** y se les olvida quién pagó qué, pero tienen que pagarle a la marca a tiempo.
- **Juntan pedidos** que llegan por chat, en persona y por llamada, y antes del cierre de cada campaña tienen que consolidarlos sin que se les quede nada por fuera.
- **No saben cuánto ganan de verdad** entre descuentos, regalos y productos que no se venden.
- **Venden varias marcas a la vez**, cada una con sus fechas.

## La solución

Una app pensada para quien nunca ha usado un software de gestión: se entiende como su cuaderno, pero hace las cuentas sola.

| Pantalla | Qué resuelve |
| --- | --- |
| **Inicio** | Cuánto te deben, ventas y ganancia del mes, cierres próximos con semáforo de urgencia y a quién ofrecerle de nuevo. |
| **Clientas** | Búsqueda, saldo y notas (gustos, talla, cuándo paga). Historial de pedidos y abonos de cada una. |
| **Pedidos** | Autocompletado de productos con sus últimos precios, ganancia y margen en vivo, aviso si vendes a pérdida. |
| **Campañas** | Lista de lo que hay que pedirle a la marca, sumada por producto y lista para copiar. Estado abierta → pedida → entregada. |
| **Cobros** | Estado de cuenta por WhatsApp en un toque, registro de abonos y lo cobrado en el mes. |
| **Recompras** | Si un producto se acaba en 30/45/60/90 días, la app avisa cuándo ofrecerlo y redacta el mensaje. |

En piloto con una vendedora real, que la usa con sus clientas.

## Tecnología

- **Flutter 3 + Dart 3** (Material 3, records y pattern matching), para Android, iOS y web desde un solo código.
- **Estado sin paquetes externos:** `ChangeNotifier` + `InheritedNotifier`, con la lógica de negocio separada de la interfaz.
- **Offline primero:** los datos viven en el teléfono (`shared_preferences`, JSON) y la app funciona sin señal.
- **Montos en enteros** (pesos sin decimales) para evitar errores de punto flotante.
- **WhatsApp por enlaces `wa.me`**, sin la API de pago de WhatsApp Business.
- **Pruebas** de cálculos (saldos, consolidado por campaña, recompras) y de arranque de la app.
- **CI/CD:** GitHub Actions compila la versión web y la publica en GitHub Pages en cada push.

```
lib/
  main.dart                 arranque
  app.dart                  tema, idioma (es) y navegación
  models/models.dart        Brand, Campaign, Client, Order, OrderItem, Payment
  data/store.dart           estado, cálculos y persistencia
  data/seed.dart            datos de ejemplo con fechas relativas
  core/format.dart          pesos ($45.000), fechas en español, formateador de miles
  core/whatsapp.dart        enlaces wa.me y mensajes
  widgets/common.dart       componentes de diseño reutilizables
  screens/                  una pantalla u hoja por archivo
```

## Correrlo localmente

Requiere Flutter 3.24 o superior.

```bash
git clone https://github.com/DanielDiaz2805/vendo_facil.git
cd vendo_facil
flutter create . --project-name vendo_facil --platforms android,ios,web   # solo si faltan esas carpetas
flutter pub get
flutter test
flutter run
```

Para generar el instalador de Android: `flutter build apk --release`.

## Próximos pasos

- Respaldo en la nube con cuenta por vendedora.
- Notificaciones locales de cierre de campaña y de cobros pendientes.
- Catálogo propio con fotos para compartir por link.
- Modo líder de zona para ver el avance del grupo.

## Autor

**Daniel Diaz Montiel**, Ingeniero de Sistemas · [Portafolio](https://danieldiaz2805.github.io) · [LinkedIn](https://www.linkedin.com/in/daniel-diaz-225855294) · [GitHub](https://github.com/DanielDiaz2805)

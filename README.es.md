# Autolavado Admin

[**English**](README.md) | [Español](README.es.md)

Aplicación móvil Flutter para administrar un autolavado: órdenes de lavado,
catálogo de servicios con precios por tipo de vehículo, cobro, historial y
reportes. El modelo de negocio es configurable por el dueño, de modo que puede
adaptarse a otros negocios de servicios sin cambiar el código.

Funciona **100% offline**: toda la información se guarda localmente en una base
de datos SQLite en el dispositivo, sin servidores ni conexión a internet.

## Características

### Órdenes abiertas (pantalla principal)
- Panel con las órdenes pendientes y en proceso.
- Tiempo transcurrido y total estimado de cada orden.
- Acciones para iniciar el lavado, cobrar o cancelar una orden.
- Acceso directo a crear una **nueva orden**.

### Nueva orden
- Selección de la categoría de vehículo (Moto, Automóvil, Camioneta...).
- Nombre del cliente obligatorio; celular, cédula y placa opcionales.
- Celular con el código de país configurado como prefijo (`+57` por defecto).
- Selección de servicios con **checkbox**, sin contadores.
- Descuento en monto o en **porcentaje** (checkbox `En %`) y notas sobre los
  servicios; el resumen se actualiza en vivo junto con el impuesto configurado.
- Generación automática del número de ticket con el prefijo del negocio.
- Al crear la orden se abre el **ticket de ingreso** para reclamar el vehículo.

### Cobro
- Confirmación de servicios y totales.
- Aplicación de descuento e impuesto.
- Selección del método de pago (efectivo, tarjeta, transferencia u otro).
- Al cobrar se muestra el **comprobante de pago** con el resumen de la orden.

### Ticket de ingreso y comprobante de pago
- Logo y datos del negocio al pie de ambos documentos. El logo se configura en
  Ajustes y, si no se elige uno, se usa el ícono de la aplicación.
- Datos del negocio, cliente, celular, cédula, placa y servicios.
- Totales, método de pago y notas.
- Aviso para reclamar el vehículo (orden abierta) o confirmación de pago.
- Texto seleccionable para copiar cualquier dato del recibo.
- Botón que envía **una imagen del recibo directamente al WhatsApp del celular
  registrado** (WhatsApp o WhatsApp Business, según la preferencia). Si el
  cliente no tiene celular o se configuró Telegram, se abre la hoja de compartir
  del sistema para elegir el contacto.

### Historial
- Órdenes filtradas por rango de fechas.
- Búsqueda por ticket, cliente, celular, cédula o placa.
- Consulta de la factura y eliminación de órdenes.

### Reportes
- Rango de fechas configurable (por defecto, el mes actual).
- Ingresos totales, número de órdenes y ticket promedio.
- Desglose por servicio, categoría de vehículo y método de pago.

### Configuración (Ajustes)
- **Datos del negocio**: nombre, dirección, teléfono, logo, moneda, formato
  regional (combo de locales), decimales, posición del símbolo
  (izquierda/derecha), impuesto, prefijo de factura, aplicación de mensajería y
  código de país.
- **Servicios**: catálogo con precio base, duración, color y precios
  específicos por categoría. El orden se cambia **arrastrando el ícono** de cada
  tarjeta (con desplazamiento automático al llegar al borde de la pantalla).
- **Categorías de vehículo**: crear, editar, eliminar y ordenar arrastrando.
- **Tema**: claro u oscuro (se recuerda entre sesiones).
- **Exportar respaldo**: JSON (recomendado) o CSV, con todo el historial o un
  rango personalizado; comparte el archivo.
- **Importar respaldo**: restaura configuración, catálogo y órdenes desde JSON o
  CSV sin duplicar datos existentes.
- **Borrar todo el historial**: requiere escribir `confirmar`.

## Modelo de negocio configurable

- Cada **servicio** tiene un precio base y puede definir un precio distinto por
  **categoría de vehículo**. Si no hay precio específico se usa el base.
- El **impuesto**, la **moneda** (incluida la posición del símbolo), el
  **formato regional**, el **prefijo de ticket**, la **aplicación de mensajería**
  y el **código de país** se configuran desde la aplicación.
- Las órdenes guardan una **instantánea** del nombre y precio de cada servicio,
  por lo que editar el catálogo no altera el historial.
- Los servicios y categorías se pueden crear, editar, desactivar o eliminar.

Los valores iniciales (categorías y servicios) son solo una sugerencia: el dueño
puede reemplazarlos por completo.

## Requisitos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) `3.47` o superior
  (Dart `^3.12.2`).
- Android Studio / SDK de Android para ejecutar en un dispositivo o emulador.

## Instalación y uso

```bash
# Instalar dependencias
flutter pub get

# Ejecutar en un dispositivo o emulador conectado
flutter run

# Compilar APK de release
flutter build apk --release

# Ejecutar las pruebas
flutter test
```

## Arquitectura

El proyecto sigue una arquitectura por capas con dependencias dirigidas hacia el
dominio:

| Capa | Responsabilidad |
| --- | --- |
| `core` | Utilidades transversales: constantes, errores tipados, `Result<T>`, reloj, formateadores, temas y composición de dependencias. |
| `domain` | Entidades inmutables, contratos de repositorio, servicios de negocio y casos de uso. No conoce Flutter ni SQLite. |
| `data` | Implementaciones de los contratos: SQLite, mappers y codecs de respaldo. |
| `presentation` | Controladores (`ChangeNotifier`), pantallas y widgets. Solo hablan con casos de uso. |

Patrones aplicados:

- **Repository**: el dominio depende de interfaces; `data` provee las
  implementaciones.
- **Use Case / Interactor**: una clase por operación (`CreateOrder`,
  `StartOrder`, `CompleteOrder`, `GetOrderReport`, `ExportBackup`, etc.).
- **MVVM / Observer**: controladores con `ChangeNotifier` expuestos a las
  pantallas con `ListenableBuilder`.
- **Composition Root + InheritedWidget**: `AppDependencies` cablea todo y
  `AppScope` lo entrega al árbol de widgets.
- **Adapter + Registry**: los codecs JSON y CSV aíslan el formato de respaldo;
  un registro detecta el formato automáticamente al importar.
- **Snapshot**: los ítems de una orden copian nombre y precio del servicio para
  preservar el historial.

## Estructura del proyecto

```
lib/
├── main.dart                        # Punto de entrada y arranque de la app
├── app.dart                         # MaterialApp, tema y navegación principal
├── core/
│   ├── constants/app_constants.dart # Nombre, versión de BD y catálogo inicial
│   ├── di/app_dependencies.dart     # Composition root: repositorios y casos de uso
│   ├── di/app_scope.dart            # Acceso a las dependencias desde los widgets
│   ├── error/app_exception.dart     # Jerarquía de errores tipados
│   ├── platform/                    # Canal nativo para enviar el recibo a WhatsApp
│   ├── result/result.dart           # Result<T>: Success / Failure
│   ├── theme/app_theme.dart         # Temas claro y oscuro
│   └── utils/                       # Clock y formateadores de moneda/fecha/duración
├── domain/
│   ├── entities/                    # Configuración, catálogo, órdenes y estados
│   ├── repositories/                # Contratos de persistencia
│   ├── services/                    # Codecs de respaldo
│   └── usecases/                    # Un caso de uso por operación
├── data/
│   ├── local/                       # AppDatabase y DAOs SQLite
│   ├── mappers/                     # Conversión entidad ↔ fila
│   ├── repositories/                # Implementaciones concretas
│   └── backup/                      # Codecs JSON y CSV
└── presentation/
    ├── controllers/                 # ChangeNotifier por pantalla
    ├── screens/                     # Pantallas de la aplicación
    ├── theme/                       # Mapeo AppThemeMode → ThemeMode
    └── widgets/                     # Componentes reutilizables
```

## Pruebas

Las pruebas usan dobles escritos a mano (sin paquetes de mocking) y un
`TestHarness` que cablea las dependencias reales sobre repositorios en memoria.

```
test/
├── core/            # Formateadores
├── data/            # Mappers y codecs JSON/CSV
├── domain/          # Casos de uso de órdenes y respaldos
├── presentation/    # Controladores
├── widget/          # Arranque y navegación
├── fakes/           # Repositorios falsos en memoria
└── support/         # TestHarness con dependencias cableadas
```

Cubren, entre otros: cálculo de totales con impuesto, ciclo de vida de la orden,
reportes agrupados, exportación e importación de respaldos en ambos formatos,
mapeo de filas y navegación principal.

## Desarrollo asistido con skills de Flutter

El proyecto tiene instalados skills oficiales del equipo de Flutter para apoyar
el frontend: arquitectura por capas, layouts responsivos, corrección de errores
de layout, pruebas de widgets e integración, previews de componentes, navegación
declarativa y localización.

```bash
npx skills list -g       # Ver skills instalados
npx skills update -g     # Actualizar skills globales
```

El detalle de cada skill, su uso previsto y los criterios de selección están en
[`docs/skills-flutter.md`](docs/skills-flutter.md).

## Ícono de la aplicación

El ícono se genera con `flutter_launcher_icons` a partir de
`assets/icon/app_icon.png` (1024×1024). El ícono actual es provisional; para
cambiarlo, reemplaza esa imagen y ejecuta:

```bash
dart run flutter_launcher_icons
```

## Base de datos

SQLite con esquema versión `2`:

- `vehicle_categories`: `id`, `name`, `is_active`, `sort_order`.
- `services`: `id`, `name`, `description`, `base_price`, `duration_minutes`,
  `is_active`, `sort_order`, `color_value`.
- `service_prices`: `id`, `service_id`, `category_id`, `price`.
- `wash_orders`: `id`, `ticket_number`, `customer_name`, `customer_phone`,
  `customer_id`, `plate`, `category_id`, `status`, `created_at`, `started_at`,
  `completed_at`, `subtotal`, `discount`, `tax`, `total`, `payment_method`,
  `notes`.
- `wash_order_items`: `id`, `order_id`, `service_id`, `service_name`,
  `unit_price`, `quantity`.
- `ticket_sequence`: `prefix`, `next_value`.

Las fechas se guardan en UTC y se convierten a la zona local al mostrarlas. La
base v2 se reconstruye desde cero; no hay migración de datos de versiones
anteriores. Las claves foráneas están activas y `ticket_number` tiene índice. No se
impone `UNIQUE` porque un respaldo histórico puede repetir el mismo ticket en
fechas distintas; la no reutilización la garantiza `ticket_sequence`.

## Respaldos

Al exportar se puede elegir entre dos formatos:

- **JSON** (recomendado): conserva tipos nativos y estructura versionada.

  ```json
  {
    "format": "autolavado_admin_backup",
    "schemaVersion": 2,
    "exportedAt": "2026-11-28T15:00:00.000Z",
    "settings": {},
    "categories": [],
    "services": [],
    "prices": [],
    "orders": []
  }
  ```

- **CSV**: formato legible en hojas de cálculo, con secciones para configuración,
  categorías, servicios, precios, órdenes e ítems.

Al importar, el formato se detecta automáticamente por el contenido. La
importación reutiliza categorías y servicios existentes por nombre, remapea los
identificadores y evita duplicar órdenes. La restauración desde la pantalla de
respaldo automático reemplaza el estado completo en una transacción.

### Respaldo automático

En **Ajustes → Respaldo automático** se elige una carpeta de Google Drive,
OneDrive o similar mediante SAF. Cada movimiento crea una revisión versionada
(`autolavado_AAAA-MM-DD_<revision>.json`); se conserva la última de cada día
durante 7 días y la anterior no se borra hasta confirmar la nueva. Si falla la
escritura, el movimiento queda pendiente y se reintenta al abrir la app.

## GitHub Actions: APK en Releases

El workflow `.github/workflows/release-apk.yml` ejecuta análisis, pruebas,
compila el APK release y lo adjunta a un GitHub Release al publicar un tag `v*`.
También se puede lanzar manualmente desde **Actions → Release APK**.

Requiere estos secretos del repositorio: `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` y `ANDROID_KEY_PASSWORD`.

## Dependencias principales

| Paquete | Uso |
| --- | --- |
| `sqflite` | Base de datos SQLite local |
| `material_ui` | Biblioteca de Material Design 3 |
| `path_provider` | Rutas de almacenamiento del dispositivo |
| `shared_preferences` | Persistencia de preferencias (tema y negocio) |
| `intl` | Formato de moneda y fechas |
| `csv` | Codificación/decodificación de respaldos |
| `share_plus` | Compartir el respaldo exportado y el recibo como imagen |
| `file_picker` | Seleccionar el archivo a importar y el logo del negocio |
| `flutter_launcher_icons` (dev) | Generar los íconos de la app |

## Licencia

Proyecto privado. Todos los derechos reservados.


# Modelo de negocio configurable

La aplicación está pensada para un autolavado, pero el modelo debe poder
adaptarse a otros negocios de servicios (taller, detailing, lavandería, etc.)
sin tocar el código. El principio central es: **el catálogo lo define el dueño,
no la aplicación**.

## Entidades

### `BusinessSettings`
Datos editables del negocio: nombre, dirección, teléfono, moneda (símbolo,
locale, decimales y posición del símbolo), impuesto (%), prefijo de factura,
aplicación de mensajería preferida y código de país para los celulares.

### `VehicleCategory`
Categorías de vehículo configurables (Moto, Automóvil, Camioneta, SUV...). Cada
una tiene nombre, estado activo y orden de visualización; el orden se cambia
arrastrando las tarjetas y se guarda en `sortOrder`.

### `Service`
Servicio facturable (Lavado básico, Lavado completo, Aspirado, Motor...). Tiene
nombre, descripción, precio base, duración estimada en minutos, estado activo,
orden y un color opcional para la interfaz. Los servicios nuevos se agregan al
final y el orden se ajusta arrastrando la tarjeta.

### `ServicePrice`
Precio de un servicio para una categoría concreta. Si no existe una fila para
la combinación servicio + categoría, se usa el precio base del servicio. Esto
permite una matriz de precios sin duplicar servicios.

### `WashOrder`
Una visita o turno. Guarda el nombre del cliente (obligatorio), celular con
código de país, cédula, placa, categoría de vehículo, estado (`pending`,
`inProgress`, `completed`, `canceled`), fechas, subtotal, descuento, impuesto,
total, método de pago y notas.

### `WashOrderItem`
Cada servicio incluido en la orden. Guarda una **instantánea** del nombre y del
precio del servicio, para que los cambios futuros del catálogo no alteren el
historial.

## Reglas de negocio

1. `Service.priceFor(categoryId)` devuelve el precio específico si existe; si
   no, el precio base.
2. El total de la orden es la suma de sus ítems, menos el descuento, más el
   impuesto configurado.
3. Una orden completada no puede modificarse.
4. Los reportes agrupan por servicio, categoría, método de pago y fecha.
5. El respaldo incluye configuración, catálogo y órdenes.
6. La base de datos es local y el respaldo es JSON (con CSV opcional legible).
7. El nombre del cliente es el único dato obligatorio de la orden; el celular
   se guarda en formato internacional usando el código de país configurado.
8. El respaldo automático guarda un snapshot completo en una carpeta externa
   después de cada ingreso, despacho, cancelación, eliminación e importación;
   conserva el último archivo de cada día durante 7 días y reintenta los
   pendientes al abrir la aplicación.

## Flujo principal

1. **Nuevo ingreso**: escribir el nombre del cliente (obligatorio), su celular y
   cédula si se desea, elegir categoría/placa y marcar uno o más servicios. La
   app muestra el total estimado y abre el **ticket de ingreso**, que incluye el
   logo y los datos del negocio.
2. **En proceso**: la orden aparece en el panel con el tiempo transcurrido.
3. **Cobro**: se confirman los servicios, se aplica descuento/impuesto, se elige
   el método de pago y se muestra el **comprobante de pago**.
4. **Mensajería**: desde el ticket o el comprobante se envía una **imagen** del
   documento directamente al WhatsApp del celular registrado (WhatsApp o
   WhatsApp Business, según la preferencia). Si no hay celular o se configuró
   Telegram, se abre la hoja de compartir del sistema. El texto del recibo
   también se puede seleccionar y copiar.
5. **Historial y reportes**: consulta por fecha, texto y estado.

## Fases de implementación

1. Configuración del negocio y formato de moneda configurable. ✅
2. Catálogo de categorías, servicios y precios por categoría. ✅
3. Órdenes con múltiples servicios y cobro. ✅
4. Historial, reportes y respaldos adaptados. ✅
5. Versión 1.0.0 lista para distribución. ✅

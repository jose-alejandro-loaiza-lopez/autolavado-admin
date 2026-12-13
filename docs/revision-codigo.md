# Revisión de código: bugs, riesgos y código innecesario

**Fecha:** 12 de diciembre de 2026  
**Proyecto:** `autolavado_admin`  
**Alcance:** revisión estática de Dart/Flutter, SQLite, respaldos JSON/CSV, respaldo automático SAF y canal nativo Android/Kotlin.

## Verificación realizada

- `flutter analyze`: **sin problemas**.
- `flutter test`: **95 pruebas pasan**.
- `git diff --check`: sin errores de whitespace; Git solo informa la conversión futura de LF a CRLF.
- `dart pub deps --style=compact`: confirma que `flutter_launcher_icons` no está instalado como dependencia.
- `dart run flutter_launcher_icons --help`: falla con `Could not find package flutter_launcher_icons`.

Que el análisis y las pruebas pasen no descarta los hallazgos: actualmente no hay pruebas del canal SAF real, del ciclo de vida de Android, de interrupciones del proceso ni de rollback durante una importación. La revisión fue estática; los comportamientos dependientes de Google Drive/OneDrive deben validarse también en dispositivo.

## Estado de correcciones aplicadas

Se corrigieron primero los puntos de bajo riesgo que no cambian el flujo funcional:

- Dependencias: `flutter_launcher_icons` quedó en `dev_dependencies` y se retiró `cupertino_icons`, que no se usaba.
- Fechas: historial, reportes y exportación usan `23:59:59.999` como límite final local, que se convierte a UTC antes de consultar; se añadió una prueba para una orden en el último milisegundo del día.
- Historial: el total mostrado ahora corresponde a las órdenes filtradas por la búsqueda.
- Importes: se agregó `Formatters.parseDecimal` para aceptar coma o punto según el locale en descuentos de creación y cobro.
- Errores y concurrencia: las lecturas de órdenes quedaron dentro del manejo de `Result`, la exportación libera `_isBusy` con `finally` y las cargas de historial/reportes descartan respuestas antiguas.
- SQLite: la consulta de ítems se divide en lotes de 900 para no superar límites de variables.
- Respaldo manual: `backupNow(force: true)` permite copiar aunque el respaldo automático esté desactivado; la copia previa al borrado también usa ese modo.
- Código sin uso: se retiraron `increment`, `decrement`, `taxFactor` y `Formatters.capitalize`.
- Documentación: el README ya no declara versiones de esquema incorrectas ni un reemplazo atómico que SAF no garantiza.

Con las decisiones aprobadas se corrigió también:

- **Restauración exacta:** el botón Restaurar reemplaza el estado completo dentro de una transacción y pide confirmación explícita.
- **Importación transaccional:** la importación por combinación usa una sola transacción SQLite y compensa la configuración si falla.
- **SAF:** se usan revisiones únicas por día; la copia anterior no se borra antes de confirmar la nueva y la retención elimina las revisiones viejas.
- **Pendientes durables:** el motivo se guarda al registrar el movimiento y el arranque crea una copia aunque ya exista una del día.
- **Configuración concurrente:** las lecturas/escrituras de settings se serializan y los respaldos actualizan solo sus campos.
- **Borrado del historial:** si falla la copia preventiva se pide confirmación antes de borrar sin respaldo.
- **Canceladas:** aparecen en el historial con filtro Todas/Completadas/Canceladas.
- **Tickets:** consecutivo persistente en la tabla `ticket_sequence`; no se reutiliza al borrar la última orden ni al limpiar el historial. El esquema SQLite se reconstruye en v2.
- **Fechas:** la base guarda instantes en UTC y la interfaz los muestra en la zona local; las consultas convierten los límites del día a UTC.
- **Integridad:** claves foráneas activas, borrado en cascada/`SET NULL`, índice por `ticket_number` y tablas reconstruidas desde cero al abrir v2. No se impone `UNIQUE` al ticket porque un respaldo histórico puede repetirlo en fechas distintas.
- **Limpieza:** las exportaciones manuales usan almacenamiento temporal y se limpian después de un día.

Siguen pendientes: lectura consistente de snapshots/reportes, conciliación exacta de “Ventas brutas por servicio”, validación completa de rangos de negocio, limpieza de temporales SAF y pruebas reales de Drive/OneDrive.

## Resumen de hallazgos

| ID | Severidad | Hallazgo |
| --- | --- | --- |
| B-01 | Alta | El reemplazo del archivo diario SAF no es atómico y puede eliminar la última copia válida. |
| B-02 | Alta | La importación/restauración modifica la base en varios pasos sin una transacción global. |
| B-03 | Alta | Un movimiento puede quedar sin respaldo si el proceso se cierra antes de persistir el pendiente. |
| B-04 | Alta | Con el respaldo desactivado, `backupNow` devuelve éxito sin copiar; el borrado del historial continúa igualmente. |
| B-05 | Media | Restaurar no está serializado con los respaldos y puede producir snapshots mezclados. |
| B-06 | Alta | “Restaurar” en realidad combina datos y no vuelve al estado del snapshot, incluso en una instalación nueva. |
| B-07 | Media | Exportaciones y reportes leen varias tablas sin una vista transaccional consistente. |
| B-08 | Media | Los rangos de fecha excluyen parte del último segundo del día y mezclan zonas horarias. |
| B-09 | Media | Los tickets pueden repetirse al borrar el último, limpiar el historial o crear órdenes concurrentemente. |
| B-10 | Media | CSV mezcla los ítems cuando dos órdenes tienen el mismo número de ticket. |
| B-11 | Media | Las claves foráneas no están activas y el borrado de catálogo deja referencias huérfanas. |
| B-12 | Media | Cambiar de carpeta o reactivar el respaldo conserva estados que pueden impedir una copia necesaria. |
| B-13 | Baja/Media | El decoder JSON escribe metadatos de versión, pero no los valida al importar. |
| B-14 | Baja/Media | La restauración y la exportación manual todavía pueden bloquear la UI con archivos grandes. |
| B-15 | Baja | Los respaldos manuales compartidos quedan acumulados en almacenamiento permanente. |
| B-16 | Baja | Un downgrade de SQLite borra toda la base local. |
| B-17 | Alta | Cambiar carpeta o activar/desactivar durante una copia puede sobrescribir la configuración con un estado viejo. |
| B-18 | Media | La carga de ítems puede superar el límite de variables SQLite al acercarse a mil órdenes. |
| B-19 | Media | Las órdenes canceladas desaparecen tanto del panel como del historial. |
| B-20 | Media | Una respuesta de fecha antigua puede sobrescribir los datos de un rango más reciente. |
| B-21 | Baja/Media | “Ingresos por servicio” usa otra métrica y no concilia con los demás totales. |
| B-22 | Baja | Hay errores concretos en total filtrado, decimales con coma y manejo de fallos SQLite. |
| B-23 | Baja | Los errores de codificación escapan de `Result` y pueden dejar ocupado el controlador. |
| L-01 | Limpieza | Configuración rota de `flutter_launcher_icons`, dependencias/código sin uso y documentación desactualizada. |

---

## B-01 — El reemplazo SAF no es atómico y puede perder la copia anterior

**Ubicación:**

- `android/app/src/main/kotlin/com/josefo/autolavado_admin/MainActivity.kt:256-295`
- `android/app/src/main/kotlin/com/josefo/autolavado_admin/MainActivity.kt:339-351`
- `lib/domain/services/auto_backup_service.dart:273-296`
- `lib/domain/entities/remote_backup_file.dart:3-11`

**Problema:**

1. El archivo diario anterior se borra en la línea 273 **antes** de saber si el renombrado o la escritura final funcionarán.
2. Se ignora el booleano devuelto por `delete()`.
3. Si `renameDocument` falla, se crea otro documento y se copia de nuevo. Ese fallback tampoco es atómico; si la segunda copia falla, el `catch` intenta borrar el temporal, pero no el archivo directo que pudo quedar truncado.
4. Algunos proveedores pueden crear documentos con el mismo nombre visible. El modelo solo conserva `name`, por lo que dos documentos distintos con el mismo nombre son indistinguibles.
5. En `_pruneOldSnapshots`, `isNewestOfDay` compara nombres. Si hay duplicados con el mismo nombre, todos se consideran “el más nuevo” y no se eliminan. `findFile(name)` también puede leer o borrar solamente uno de ellos.

**Escenario de fallo:**

Existe una copia válida del día. Se genera correctamente el temporal, se borra la copia anterior y el proveedor rechaza el renombrado o se interrumpe el proceso antes de terminar el fallback. La aplicación ya no tiene un archivo final válido; el temporal además queda fuera del listado porque solo se aceptan nombres `autolavado_AAAA-MM-DD.json`.

**Solución recomendada:**

- No afirmar que SAF ofrece reemplazo atómico de forma portable.
- Escribir y verificar completamente el temporal antes de tocar la copia válida.
- Mantener una copia anterior de respaldo (`.previous` o revisión única) hasta confirmar que el nuevo archivo final existe y es legible; implementar recuperación al iniciar si el proceso quedó a mitad del reemplazo.
- Comprobar el resultado de cada `delete`, `rename` y creación; no continuar como si una operación fallida hubiera funcionado.
- Devolver y persistir el **URI/document ID** en `RemoteBackupFile`. Leer, borrar y deduplicar por URI, no por nombre visible.
- Limpiar temporales abandonados durante la recuperación, sin borrar el único contenido recuperable.

**Pruebas necesarias:** fallo de renombrado, fallo de borrado, cierre entre cada paso, duplicados de nombre y proveedor sin soporte de renombrado.

## B-02 — Importar o restaurar puede dejar una base parcialmente modificada

**Ubicación:** `lib/domain/usecases/import_backup.dart:36-65, 68-171, 174-232`.

**Problema:**

La importación guarda configuración, inserta catálogos, actualiza precios e inserta órdenes una por una. Las transacciones existentes en `WashOrderDao.insert` solo protegen una orden y sus ítems; no protegen la operación completa.

Si falla cualquier paso intermedio, se devuelve `Failure`, pero los cambios anteriores no se revierten. El usuario puede reintentar y terminar con una mezcla de datos antiguos, parcialmente importados y nuevos.

**Ejemplos:**

- Se guarda la configuración y luego falla la inserción de servicios.
- Se insertan categorías y servicios, pero falla un precio.
- Se importan 20 de 100 órdenes y falla la orden 21.

**Solución recomendada:**

1. Decodificar y validar **todo** el archivo antes de escribir.
2. Ejecutar categorías, servicios, precios, órdenes e ítems en una única transacción SQLite.
3. Para lograrlo, crear una operación de persistencia de restauración en la capa de datos que reciba el snapshot completo y use el mismo `Transaction`; no llamar repositorios que abren transacciones independientes.
4. Guardar la configuración de `SharedPreferences` con una estrategia de compensación o reintento, ya que no forma parte de la transacción SQLite. Como mínimo, informar específicamente si solo ese paso queda pendiente.
5. Hacer una copia local temporal antes de una restauración destructiva.

**Pruebas necesarias:** inyectar un fallo en cada etapa y comprobar que configuración, catálogo, precios, órdenes e ítems quedan exactamente como estaban.

## B-03 — La marca de pendiente no cubre todos los cierres del proceso

**Ubicación:** `lib/domain/services/auto_backup_service.dart:59-73, 123-143, 191-209, 233-240`.

**Problema:**

`notifyChange` solo guarda el motivo en memoria. La escritura de `pendingReason` ocurre después, cuando `_runBackup` obtiene y vuelve a guardar la configuración.

Además, al terminar cualquier respaldo se pone `pendingReason: null`, aunque otro movimiento haya llegado mientras ese respaldo estaba en curso y todavía no haya comenzado su propia escritura.

`initialize` solo crea una copia si hay pendiente, nunca se ha copiado o el último respaldo es de otro día. Por tanto, si el proceso muere en uno de esos huecos y ya había una copia de hoy, el siguiente arranque no repara la omisión.

**Escenario de fallo:**

1. Ya existe un respaldo de hoy.
2. Se registra una orden y `notifyChange` programa el trabajo.
3. El usuario cierra la app o Android mata el proceso antes de persistir `pendingReason`.
4. Al abrir, `lastBackupAt` sigue siendo de hoy y `pendingReason` es nulo: no se genera otra copia.

**Solución recomendada:**

- Persistir el movimiento pendiente inmediatamente al notificarlo, antes de esperar la cola de escritura SAF.
- Usar un contador/generación de cambios. Al finalizar un respaldo, limpiar solamente el pendiente correspondiente a la generación exportada, no uno posterior.
- Como mecanismo de autocuración, generar un snapshot al abrir la app siempre que el respaldo esté activo y configurado; la agrupación evita que esto implique escribir por cada movimiento simultáneo.
- Mantener el estado en preferencias o en otro almacenamiento durable sin necesidad de cambiar el esquema SQLite.

**Pruebas necesarias:** simular reinicio creando un servicio nuevo con el mismo almacenamiento después de un `notifyChange`, y durante un respaldo en curso con otro movimiento pendiente.

## B-04 — Éxito falso al respaldar manualmente y borrado sin salvaguarda

**Ubicación:**

- `lib/domain/services/auto_backup_service.dart:145-160, 191-201`
- `lib/presentation/screens/auto_backup_screen.dart:199-218, 289-298`
- `lib/presentation/controllers/settings_controller.dart:101-105`

**Problema:**

`_runBackup` devuelve `Success(null)` cuando el respaldo está desactivado. Sin embargo:

- El botón **Respaldar ahora** solo exige que exista carpeta, no que esté activado.
- La pantalla muestra “Respaldo guardado fuera del dispositivo” al recibir ese éxito, aunque no se escribió ningún archivo.
- `clearAllOrders` espera `backupNow`, ignora su `Result` y borra las órdenes incluso si la copia falló o ni siquiera se intentó por estar desactivado.

**Solución recomendada:**

- Separar explícitamente respaldo **manual** de respaldo **automático**. El manual debe requerir carpeta, pero no necesariamente que el interruptor automático esté activo.
- Hacer que la ruta automática sí omita el trabajo cuando esté desactivada.
- No mostrar éxito si no hubo escritura; devolver un estado distinguible como `skipped` si se conserva ese comportamiento.
- En “borrar todo el historial”, examinar el resultado. Si la copia previa falla, abortar o pedir una confirmación adicional explícita que diga que no existe salvaguarda reciente.
- Añadir a `clearAllOrders` la misma protección `_isBusy` con `try/finally` usada en importar/exportar y deshabilitar las acciones mientras se ejecuta.

**Pruebas necesarias:** manual desactivado, fallo de escritura antes de borrar y doble toque/concurrencia entre importar, exportar y borrar.

## B-05 — Restaurar puede ejecutarse en paralelo con un snapshot

**Ubicación:** `lib/domain/services/auto_backup_service.dart:150-159, 170-188`.

**Problema:**

Los respaldos se serializan mediante `_queue`, pero `restore` no usa esa cola. Puede leer/importar mientras `_runBackup` consulta la base o reemplaza/elimina archivos.

**Impacto:**

- Un snapshot puede contener una mezcla del estado anterior y del restaurado.
- La limpieza de retención puede interferir con el archivo que se está restaurando.
- El archivo diario puede terminar representando un estado que nunca existió de forma consistente.

**Solución recomendada:**

Serializar restauración, respaldo manual, respaldo automático y borrado/importación con un único coordinador de operaciones. Una restauración debe esperar los respaldos anteriores, bloquear nuevas exportaciones durante su transacción y, al finalizar, programar el snapshot definido por la política del producto.

## B-06 — “Restaurar” no restaura el estado exacto del snapshot

**Ubicación:**

- `lib/domain/usecases/import_backup.dart:68-153, 174-189, 235-238`
- `lib/presentation/screens/auto_backup_screen.dart:338-365`

**Problema:**

- Las categorías y servicios existentes se reutilizan por nombre, pero no se actualizan con los valores del respaldo.
- Una orden existente se considera duplicada por `ticketNumber + createdAt` y se omite completa.
- No se eliminan registros actuales que no existan en la copia.

**Escenarios de fallo:**

- La copia contiene una orden ya cobrada, pero el dispositivo tiene esa misma orden todavía abierta. Al restaurar, la clave coincide y se conserva la versión abierta. Lo mismo ocurre con precios base, descripciones, estados activos y otros cambios del catálogo.
- Incluso en una instalación nueva ya existe el catálogo semilla. Si “Lavado básico” costaba $8.000 al crear la base y en el respaldo cuesta $10.000, la importación lo reutiliza por nombre y conserva los $8.000. Por tanto, el problema también afecta al escenario principal de recuperación tras reinstalar.

Esto puede ser válido para una función llamada **Importar/combinar**, pero no para recuperar fielmente un snapshot.

**Solución recomendada:**

Separar dos operaciones claramente etiquetadas:

1. **Importar y combinar:** comportamiento actual, documentando que nunca actualiza duplicados.
2. **Restaurar y reemplazar:** reemplazo transaccional del estado, con confirmación y copia previa. Como alternativa, hacer upsert de cada entidad y reconciliar los registros ausentes, definiendo reglas para los IDs remapeados.

Además, `AutoBackupService.restore` (`auto_backup_service.dart:181-186`) no emite `notifyChange('importacion')`, a diferencia de la importación desde Ajustes. Hay que definir una política única y aplicarla en ambos puntos de entrada.

## B-07 — Snapshots y reportes no tienen una lectura consistente de SQLite

**Ubicación:**

- `lib/domain/usecases/export_backup.dart:32-53`
- `lib/data/repositories/wash_order_repository_impl.dart:116-139`
- `lib/domain/usecases/get_order_report.dart:11-30`

**Problema:**

Las consultas se ejecutan secuencialmente y fuera de una transacción común. En el caso de órdenes, primero se leen las cabeceras y luego los ítems en otra consulta. En reportes, resumen y agrupaciones se calculan en momentos distintos.

**Impacto:**

Si una orden se crea, actualiza o elimina entre consultas:

- El snapshot puede incluir cabeceras sin sus ítems o mezclar catálogo y órdenes de momentos diferentes.
- El total del resumen puede no coincidir con la suma por servicio, categoría o método de pago.

**Solución recomendada:**

Crear consultas de snapshot en la capa de datos que lean cabeceras e ítems dentro de una misma transacción de lectura. Hacer lo mismo con todas las agregaciones de un reporte. `Future.wait` por sí solo no sustituye una transacción.

## B-08 — El final de los rangos de fecha pierde milisegundos

**Ubicación:**

- `lib/data/local/wash_order_dao.dart:23-34, 138-153, 155-171, 173-189, 191-204`
- `lib/presentation/controllers/order_history_controller.dart:24-26, 81-91`
- `lib/presentation/controllers/order_report_controller.dart:16-18, 59-69`
- `lib/presentation/screens/settings_screen.dart:329-356, 434-444`

**Problema:**

El límite se construye como `23:59:59` y SQL usa `<=`. Una orden a las `23:59:59.500` es mayor que `23:59:59.000` y queda fuera del historial, reporte o exportación de ese día.

En el diálogo de exportación, `_endDate` empieza con la hora actual; sumar un día y restar un segundo produce un límite poco claro basado en esa hora, no un verdadero fin de día.

También se comparan cadenas ISO lexicográficamente sin normalizar su zona. Una fecha importada con sufijo `Z` puede almacenarse como UTC, mientras los límites generados localmente no tienen sufijo. Mezclar ambos formatos puede incluir o excluir registros al cambiar de dispositivo o zona horaria (`lib/data/mappers/order_mappers.dart:26-28, 49-51`).

**Solución recomendada:**

Usar intervalos **inclusivo/exclusivo**:

- Inicio: `DateTime(year, month, day)`.
- Fin exclusivo: `DateTime(year, month, day + 1)`.
- SQL: `completed_at >= start AND completed_at < endExclusive`.

Normalizar las fechas elegidas antes de calcular el límite y aplicar la misma convención a historial, reportes y exportación. Persistir instantes en un formato único —preferiblemente UTC o epoch—, convertir los límites de forma consistente y migrar/normalizar los valores existentes.

**Pruebas necesarias:** órdenes a `23:59:59.000`, `23:59:59.999` y `00:00:00.000` del día siguiente.

## B-09 — El consecutivo de tickets no es único ni resistente a concurrencia

**Ubicación:**

- `lib/domain/usecases/create_order.dart:54-82, 90-106`
- `lib/data/local/app_database.dart:69-91`
- `test/domain/order_usecases_test.dart:53-75`

**Problema:**

El siguiente ticket se calcula leyendo el máximo existente y después insertando, sin transacción común ni restricción `UNIQUE`.

- Si se elimina la orden con el consecutivo más alto, ese número vuelve a utilizarse.
- Después de “Borrar todo el historial”, la numeración vuelve a empezar en `AL-0001`.
- Dos creaciones concurrentes pueden leer el mismo máximo y generar el mismo ticket.

La prueba llamada “no repite tickets aunque se eliminen órdenes” elimina la primera de dos, es decir, **no cubre el caso del último consecutivo**.

**Solución recomendada:**

Mantener un consecutivo persistente que nunca retroceda y asignarlo junto con la inserción en una transacción. Añadir una restricción de unicidad adecuada en SQLite y una estrategia al importar que avance el contador más allá del máximo recibido. La restricción debe ser la última defensa incluso si la UI evita dobles toques.

**Implementado:** el consecutivo vive en `ticket_sequence` y se incrementa dentro de una transacción; al importar se avanza hasta el máximo recibido. No se aplica `UNIQUE(ticket_number)` a toda la tabla porque los respaldos históricos pueden repetir el mismo ticket en fechas distintas (ver B-10); se dejó un índice para búsquedas.

**Pruebas necesarias:** borrar el ticket más alto, creaciones con `Future.wait`, cambio de prefijo e importación de tickets posteriores.

## B-10 — CSV asocia ítems por un valor que no es único

**Ubicación:** `lib/data/backup/csv_backup_codec.dart:158-175, 189-230`.

**Problema:**

Las filas `__ITEM__` solo contienen `ticket_number` para localizar su orden. Al decodificar, todos los ítems con ese ticket se agrupan juntos y se asignan a cada orden con ese mismo número.

La repetición es posible por B-09 o por archivos provenientes de distintos dispositivos. Como `_restoreOrders` usa ticket más fecha, ambas órdenes pueden importarse, cada una con ítems mezclados.

**Solución recomendada:**

Incluir una clave de orden única dentro del respaldo, por ejemplo `ticket + createdAt` o un ID lógico de exportación, tanto en `__ORDEN__` como en `__ITEM__`. Mantener compatibilidad explícita con CSV antiguos y mostrar un error si su asociación es ambigua en lugar de mezclar datos silenciosamente.

**Prueba necesaria:** dos órdenes con igual ticket, distinta fecha y servicios diferentes; cada una debe recuperar únicamente sus ítems.

## B-11 — Integridad referencial incompleta en catálogo y órdenes

**Ubicación:**

- `lib/data/local/app_database.dart:19-26, 35-103`
- `lib/data/local/service_dao.dart:24-28`
- `lib/data/local/vehicle_category_dao.dart:32-38`

**Problema:**

SQLite no activa `PRAGMA foreign_keys = ON` mediante `onConfigure`; declarar `FOREIGN KEY` no es suficiente.

Además:

- Borrar una categoría no elimina ni remapea sus `service_prices` y deja `wash_orders.category_id` apuntando a un ID inexistente.
- Borrar un servicio elimina precios y servicio en dos operaciones sin transacción. Un fallo intermedio deja una operación a medias.
- Los ítems históricos conservan `service_id` del servicio eliminado, aunque ya tengan una copia de nombre y precio.

Las referencias huérfanas también se exportan y pueden terminar asociadas a otra entidad al importar en una base con IDs diferentes. Además, el reporte por categoría hace `LEFT JOIN` con la categoría actual (`wash_order_dao.dart:173-187`), de modo que borrar “SUV” hace que sus ventas históricas pasen a mostrarse como “Sin categoría”.

**Solución recomendada:**

- Preferir borrado lógico (`isActive = false`) para conservar trazabilidad. Si se permite borrado físico, definir `CASCADE` para precios, `SET NULL` para referencias históricas o `RESTRICT` si no se permite borrar registros usados.
- Para reportes históricos estables, guardar también una instantánea del nombre de categoría en la orden.
- Ejecutar limpieza/remapeo y borrado en una transacción.
- Activar claves foráneas en `onConfigure` después de corregir/migrar los datos existentes.
- Añadir una migración que detecte y sane huérfanos antes de exigir las restricciones.

## B-12 — Cambiar de carpeta o reactivar puede aplazar una copia necesaria

**Ubicación:**

- `lib/domain/services/auto_backup_service.dart:83-120`
- `lib/domain/entities/auto_backup_settings.dart:38-57`

**Problema:**

- Al elegir otra carpeta se conserva `lastBackupAt` de la carpeta anterior y se borra el pendiente. Si la app se cierra antes de la primera copia, el siguiente inicio puede concluir que hoy ya se respaldó aunque la carpeta nueva esté vacía.
- `copyWith` no permite asignar `lastBackupAt` a null porque usa `lastBackupAt ?? this.lastBackupAt`.
- Al activar nuevamente el interruptor solo se guarda `enabled`; no se programa una copia. Los cambios realizados mientras estaba desactivado pueden esperar hasta otro movimiento u otro día.
- Iniciar una orden (`open_orders_controller.dart:100-110`) y modificar negocio o catálogo tampoco notifica al servicio. Aunque no estaban entre los disparadores mínimos originales, conviene dejar explícito que el snapshot “completo” puede conservar esos valores antiguos hasta el próximo movimiento cubierto.

**Solución recomendada:**

Al cambiar de carpeta, reiniciar el estado de sincronización (`lastBackupAt = null`), persistir un pendiente y esperar/programar la primera copia de forma robusta. Al reactivar y después de restaurar, programar inmediatamente un snapshot actual. Usar un sentinel para `lastBackupAt`, como ya se hace para `lastError` y `pendingReason`. Si el objetivo es respaldar también negocio, catálogo e inicio de órdenes, centralizar esos disparadores en los casos de uso o en un outbox de dominio, no en llamadas que cada controlador pueda olvidar.

## B-13 — `format` y `schemaVersion` no protegen la importación

**Ubicación:** `lib/data/backup/json_backup_codec.dart:23-26, 42-46, 125-147`.

**Problema:**

El encoder escribe `format` y `schemaVersion`, pero el decoder no comprueba ninguno. Un JSON de otra aplicación o una versión futura incompatible se interpreta como respaldo; las filas inválidas se omiten y una importación parcial puede parecer exitosa.

Tampoco se aplican las reglas de `SaveBusinessSettings`, `SaveService` o `CreateOrder` antes de persistir (`import_backup.dart:46-59`). Por ejemplo, un `taxRate` negativo o mayor que 100, precios negativos y valores no finitos pueden entrar por un archivo aunque la interfaz normal los rechace (`save_business_settings.dart:31-50`, `save_service.dart:17-26`).

**Solución recomendada:**

Validar antes de construir el payload:

- `format == autolavado_admin_backup`.
- `schemaVersion` pertenece al conjunto soportado.
- Los campos obligatorios y referencias tienen estructura válida.
- Los números son finitos y cumplen los rangos de negocio; textos, estados, cantidades y totales pasan validaciones equivalentes a las operaciones normales.

Rechazar versiones futuras con un mensaje claro o ejecutar migraciones explícitas para versiones antiguas. Para restauración, evitar ignorar silenciosamente registros corruptos; informar cuántos se omitieron o fallar antes de escribir.

## B-14 — El trabajo pesado sigue pudiendo llegar al hilo de UI

**Ubicación:**

- `android/app/src/main/kotlin/com/josefo/autolavado_admin/MainActivity.kt:307-336`
- `lib/domain/usecases/import_backup.dart:36-39`
- `lib/domain/usecases/export_backup.dart:61-72`
- `lib/domain/usecases/export_backup.dart:37-52`

**Problema:**

La escritura automática mejoró con isolate y archivo temporal, pero:

- `readFile` devuelve el JSON completo como `String` por `MethodChannel`; el resultado grande debe decodificarse y entregarse en el hilo principal de Android.
- `ImportBackup` decodifica JSON/CSV de forma síncrona en el isolate de UI.
- La exportación manual codifica en el isolate de UI.
- La construcción y mapeo de listas grandes del payload todavía se realiza en el isolate principal.

**Impacto:** con un historial grande pueden reaparecer pausas o picos de memoria al restaurar/exportar, aunque la copia automática esté optimizada.

**Solución recomendada:**

Usar transferencia por archivo temporal también para leer, separar decodificación de persistencia y ejecutar `decode`/`encode` con `Isolate.run`. Perfilar el mapeo SQLite antes de moverlo; si sigue siendo costoso, crear un snapshot de datos simple y transferible para procesarlo en segundo plano.

## B-15 — Los respaldos manuales se acumulan y conservan datos personales

**Ubicación:** `lib/data/repositories/backup_file_repository_impl.dart:24-34`.

**Problema:**

Cada exportación crea un archivo con timestamp en `getApplicationDocumentsDirectory` y nunca se elimina. Ese directorio es persistente, por lo que los archivos consumen almacenamiento y conservan nombres, teléfonos y documentos aunque el historial se borre.

**Solución recomendada:**

Usar el directorio temporal/caché destinado a compartir y definir limpieza de archivos antiguos `autolavado_backup_*`. No borrar un archivo antes de que Android haya terminado de consumir el URI; una limpieza de caché al iniciar es más segura que depender del retorno inmediato del diálogo de compartir.

## B-16 — Un downgrade elimina la base completa

**Ubicación:** `lib/data/local/app_database.dart:19-26`.

**Problema:**

`onDowngrade: onDatabaseDowngradeDelete` borra y recrea SQLite si se abre una versión de app más antigua sobre una base más nueva. En una instalación de producción esto puede causar pérdida total de datos locales sin confirmación.

**Solución recomendada:**

Eliminar el downgrade destructivo en builds de producción. Mantener migraciones ascendentes explícitas y una política de downgrade que no borre datos; si una versión antigua es incompatible, impedir la apertura con un error controlado y conservar la base para una versión compatible.

---

## B-17 — La configuración puede volver a un estado obsoleto durante un respaldo

**Ubicación:**

- `lib/domain/services/auto_backup_service.dart:83-120, 150-159, 191-206`
- `lib/data/repositories/saf_backup_repository.dart:46-58`

**Problema:**

Solo `backupNow` usa `_queue`; `selectFolder` y `setEnabled` pueden ejecutarse al mismo tiempo. `_runBackup` carga un objeto `AutoBackupSettings` y más tarde guarda ese objeto completo con `pendingReason` modificado.

**Escenario de fallo:**

1. El respaldo carga la configuración con la carpeta A y `enabled = true`.
2. Mientras exporta, el usuario selecciona la carpeta B o desactiva la función.
3. El respaldo guarda su copia antigua de settings en la línea 206, pudiendo restaurar la carpeta A o reactivar el servicio.

Las seis preferencias también se escriben una por una. Dos guardados concurrentes pueden entrelazarse y dejar una combinación de valores antiguos y nuevos.

**Solución recomendada:**

Incluir selección de carpeta y activación/desactivación en la misma exclusión mutua. Sustituir los guardados completos por operaciones específicas (`markPending`, `markSuccess`, `updateFolder`, `setEnabled`) con escritura atómica del estado —por ejemplo, un único documento de configuración— y capturar la URI de destino que debe usar todo el intento.

**Pruebas necesarias:** usar `Completer` para pausar una exportación y cambiar carpeta/estado antes de permitir que continúe.

## B-18 — La consulta de ítems no escala con el número de órdenes

**Ubicación:**

- `lib/data/local/wash_order_dao.dart:48-59`
- `lib/data/repositories/wash_order_repository_impl.dart:20-22, 116-123`
- `lib/domain/usecases/create_order.dart:90-92`

**Problema:**

`getItemsForOrders` crea un placeholder `?` por cada ID sin dividir la consulta. Versiones antiguas de SQLite tienen un límite de 999 variables; otras admiten más, pero el código no controla ningún límite.

Al superar el límite del dispositivo, fallan historial/exportación y cualquier operación que llame `getAll`. Esto incluye la creación de órdenes, porque `_nextTicketNumber` carga todas las órdenes con sus ítems solo para calcular un consecutivo.

**Solución recomendada:**

- Para `getAll`, obtener los ítems con un `JOIN` o una consulta sin la lista `IN`.
- Para subconjuntos, paginar o dividir IDs en lotes con margen bajo el límite soportado.
- Sustituir la lectura completa de `CreateOrder` por una consulta del consecutivo persistente descrita en B-09.

**Prueba necesaria:** crear/exportar más de 1.000 órdenes en el SDK mínimo soportado y verificar memoria, tiempo y ausencia de `too many SQL variables`.

## B-19 — Las órdenes canceladas desaparecen de la interfaz

**Ubicación:**

- `lib/data/local/wash_order_dao.dart:9-34`
- `lib/domain/usecases/get_order_history.dart:11-16`
- `docs/modelo-negocio.md:73`

**Problema:**

El panel consulta únicamente `pending/in_progress` y el historial únicamente `completed`. Al cancelar, la orden sale del panel pero nunca aparece en Historial, aunque el modelo de negocio indica consulta por estado. Solo queda visible indirectamente dentro de un respaldo completo.

**Solución recomendada:**

Incluir las órdenes canceladas en un historial de órdenes cerradas y añadir filtro por estado. Si se permite abrir su recibo, adaptar los textos de “Comprobante de pago” y “Pago registrado” para no presentar una cancelación como un cobro.

**Prueba necesaria:** cancelar una orden y comprobar que puede recuperarse, buscarse y distinguirse en el historial.

## B-20 — Respuestas antiguas pueden sobrescribir un rango nuevo

**Ubicación:**

- `lib/presentation/controllers/order_history_controller.dart:65-91`
- `lib/presentation/controllers/order_report_controller.dart:43-69`

**Problema:**

Cada cambio de fecha llama `load()` sin cancelación ni identificador de solicitud. Si el rango A tarda, después se consulta B y B termina primero, la respuesta tardía de A puede sobrescribir los datos de B mientras la interfaz muestra las fechas de B. `isDisposed` evita notificar tras destruir el controlador, pero no descarta respuestas obsoletas.

**Solución recomendada:**

Incrementar un token por carga y capturar el rango solicitado. Al recibir resultados, aplicarlos solo si el token sigue siendo el más reciente. Repetir el patrón en otras cargas que puedan solaparse.

**Prueba necesaria:** completar dos cargas fuera de orden con `Completer` y verificar que siempre prevalece la última solicitada.

## B-21 — “Ingresos por servicio” no concilia con los demás totales

**Ubicación:**

- `lib/data/local/wash_order_dao.dart:138-171, 173-204`
- `lib/presentation/screens/order_reports_screen.dart:161-162`

**Problema:**

Por servicio se suma `unit_price * quantity`, sin descuento ni impuesto. Resumen, categoría y método de pago suman `wash_orders.total`, que sí los incluye.

Con un servicio de $100 e impuesto del 19%, el total general muestra $119 y el desglose por servicio $100. Con descuento del 100%, el total es $0 y por servicio sigue apareciendo $100. La etiqueta “Ingresos por servicio” no explica esa diferencia.

**Solución recomendada:**

Definir la métrica: prorratear descuento e impuesto por ítem para mostrar ingreso neto conciliable, o renombrar el bloque como ventas brutas antes de descuentos e impuestos y mostrar la distinción en la UI. Añadir pruebas con impuesto y descuento total/parcial.

## B-22 — Errores funcionales menores adicionales

### El total del historial ignora la búsqueda

`OrderHistoryController.total` suma todas las órdenes (`order_history_controller.dart:63`), mientras el contador usa `visibleOrders` (`order_history_screen.dart:100, 140-150`). Al buscar una de dos órdenes, se muestra “1 orden” con el importe de ambas.

**Corrección:** calcular el total mostrado sobre `visibleOrders` o exponer dos totales claramente etiquetados: filtrado y del periodo.

### Una coma decimal se convierte silenciosamente en cero

`new_order_screen.dart:213-226` usa `double.tryParse(value) ?? 0`. En configuraciones latinas, `10,5` no se parsea y el descuento pasa a cero sin error.

**Corrección:** normalizar el separador según locale y validar el campo antes de crear; nunca convertir una entrada inválida en cero. Revisar los demás campos monetarios con el mismo patrón.

### Algunas lecturas SQLite quedan fuera del contrato `Result`

En `StartOrder`, `CancelOrder` y `CompleteOrder`, `_repository.getById(id)` se ejecuta antes del `try` (`start_order.dart:19-30`, `cancel_order.dart:19-30`, `complete_order.dart:36-47`). Una base cerrada/corrupta produce una excepción asíncrona en vez del mensaje controlado.

**Corrección:** incluir lectura y escritura dentro del manejo de errores y añadir pruebas con un repositorio que lance al leer.

## B-23 — La exportación puede lanzar y dejar `_isBusy` activo

**Ubicación:**

- `lib/domain/usecases/export_backup.dart:61-72`
- `lib/presentation/controllers/settings_controller.dart:35-74`

**Problema:**

Después de separar `buildPayload`, `forFormat().encode()` quedó fuera del `try/catch`. Un codec ausente o un valor no codificable lanza en lugar de devolver `Failure`. `SettingsController.exportBackup` tampoco protege todo su ciclo con `try/finally`, por lo que `_isBusy` puede quedar permanentemente en `true`.

**Solución recomendada:**

Capturar errores de selección/codificación dentro del caso de uso y usar `try/finally` alrededor de toda la operación del controlador. Añadir un codec de prueba que lance y comprobar tanto el `Failure` como la recuperación del estado ocupado.

---

## L-01 — Configuración, dependencias y documentación

### `flutter_launcher_icons` (corregido)

**Ubicación original:** `pubspec.yaml:44-62`, `README.md:207-215, 282-294`.

La dependencia estaba anidada dentro de la sección de configuración homónima y no dentro de `dev_dependencies`, por lo que el comando documentado fallaba. Ya se movió a `dev_dependencies` y `flutter pub get` la instaló correctamente.

**Corrección:**

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  flutter_launcher_icons: ^0.14.4

flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/icon/app_icon.png"
  min_sdk_android: 21
```

Después ejecutar `flutter pub get` y validar `dart run flutter_launcher_icons` cuando se quiera regenerar el ícono.

### Dependencia sin uso detectado (corregida)

`cupertino_icons` estaba en `pubspec.yaml:34`, pero no había imports ni referencias a `CupertinoIcons`. Ya se eliminó y `flutter pub get` actualizó el lockfile.

### Código sin consumidores de producción (parcialmente corregido)

Se eliminaron `NewOrderController.increment` y `decrement`, `BusinessSettings.taxFactor` y `Formatters.capitalize`.

Sigue sin uso funcional `BackupFormat.label` (`backup_codec.dart`), que puede aprovecharse en los `ButtonSegment` para no repetir JSON/CSV o retirarse.

`JsonBackupCodec.toMap` solo se usa dentro de la propia clase y puede hacerse privado; no es necesario exponerlo para ejecutar `encode` en un isolate.

### Documentación desactualizada (corregida)

- `README.md` ya indica SQLite versión 1, coherente con `AppConstants.dbVersion`.
- `README.md` ya muestra `schemaVersion: 1`, coherente con `JsonBackupCodec.schemaVersion`.
- `README.md` ya no describe un reemplazo atómico que el flujo SAF actual no garantiza.

Actualizar la documentación después de corregir el comportamiento, no solo los textos.

---

## Riesgo de diseño: SAF no confirma que el archivo ya esté fuera del dispositivo

**Ubicación:** flujo SAF completo y mensajes de `lib/presentation/screens/auto_backup_screen.dart`.

Una escritura SAF exitosa confirma que el `ContentProvider` aceptó el contenido, no necesariamente que Google Drive/OneDrive terminó de subirlo. Un proveedor puede aceptar la escritura sin conexión y sincronizar después. En ese caso `lastBackupAt` se actualiza y el pendiente se limpia aunque la nube todavía no tenga la copia.

**Recomendación:**

- Si se requiere garantía real de recuperación ante destrucción inmediata del teléfono, usar una API del proveedor que confirme la carga remota.
- Si se conserva SAF, documentar que la sincronización depende del proveedor y mostrar “guardado en la carpeta del proveedor” en lugar de afirmar que ya está fuera del dispositivo.
- Probar modo avión, cierre del proceso inmediatamente después de escribir y verificación desde otro dispositivo.

Otro límite pendiente de validar en dispositivo es el permiso persistente: `MainActivity.kt:202-212` ignora `SecurityException` de `takePersistableUriPermission` y aun así devuelve la carpeta como válida. Si un proveedor no concede persistencia, la primera copia puede funcionar y fallar tras reiniciar. La aplicación debería advertir ese estado o rechazar una configuración que no cumpla el requisito.

## Pruebas faltantes recomendadas, en orden

1. **SAF/Android:** renombrado/borrado fallido, duplicados, proceso interrumpido, permiso revocado y restauración por URI.
2. **Transaccionalidad:** rollback en cada punto de importación y exclusión mutua entre restaurar/exportar/borrar.
3. **Reinicios y configuración concurrente:** movimiento antes de persistir pendiente, cambio de carpeta/estado durante una copia y segundo movimiento en curso.
4. **Fechas:** límites de día con milisegundos, cambio de mes/año, fechas UTC importadas y respuestas fuera de orden.
5. **Tickets/CSV:** borrado del mayor consecutivo, limpieza completa, creación concurrente y tickets repetidos en CSV.
6. **Volumen:** más de 1.000 órdenes para detectar límites SQL y medir codificación, mapeo, lectura SAF y restauración.
7. **Historial/reportes:** canceladas, búsqueda con total, impuestos y descuentos por dimensión.
8. **Dispositivo real:** Drive y OneDrive, modo avión, reintento y comprobación del archivo desde otro teléfono o la web.

## Orden sugerido de corrección

1. **B-01, B-02, B-03, B-04, B-06 y B-17:** evitan pérdida directa de datos, restauraciones incorrectas y estados de configuración sobrescritos.
2. **B-05 y B-07:** garantizan que una restauración y un snapshot representen un estado coherente.
3. **B-08, B-09, B-10, B-11 y B-18:** corrigen fechas, identidad de órdenes, integridad relacional y escalabilidad básica.
4. **B-12 a B-16 y B-19 a B-23:** robustez de estados, compatibilidad, rendimiento y funcionalidad visible.
5. **L-01 y pruebas de dispositivo:** limpieza final y validación operativa.

## Nota final

No se modificó el código de producción ni las pruebas durante esta revisión; este documento es el único archivo añadido. Los hallazgos de severidad alta deben reproducirse con pruebas específicas antes y después de su corrección, especialmente los que dependen de proveedores SAF reales.

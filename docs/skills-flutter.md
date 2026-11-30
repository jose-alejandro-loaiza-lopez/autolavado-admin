# Skills de Flutter para el desarrollo asistido

Este proyecto usa el ecosistema de *skills* de agentes para apoyar el desarrollo
del frontend Flutter. Los skills son paquetes de instrucciones que el agente
carga cuando la tarea coincide con su descripción.

## Skills instalados

Todos provienen del repositorio oficial [`flutter/agent-plugins`](https://github.com/flutter/agent-plugins)
y se instalaron a nivel global (usuario) con el CLI de skills:

```bash
npx skills add flutter/agent-plugins@<skill> -g -y
```

| Skill | Qué aporta | Uso en este proyecto |
| --- | --- | --- |
| `flutter-apply-architecture-best-practices` | Arquitectura por capas UI / lógica / datos. | Mantener la separación `presentation` → `domain` → `data` y revisar nuevas pantallas. |
| `flutter-build-responsive-layout` | `LayoutBuilder`, `MediaQuery` y `Expanded/Flexible`. | Adaptar órdenes, historial y reportes a móvil y tablet. |
| `flutter-fix-layout-issues` | Corrección de overflows y restricciones no acotadas. | Errores de `RenderFlex overflowed` en formularios y tablas. |
| `flutter-add-widget-test` | Pruebas de widgets con `WidgetTester`. | Validar renderizado e interacción de pantallas y componentes. |
| `flutter-add-integration-test` | Pruebas de flujo con `integration_test`. | Flujos completos: crear orden → iniciar → cobrar → historial. |
| `flutter-add-widget-preview` | Previews interactivos con `previews.dart`. | Iterar componentes visuales sin ejecutar la app completa. |
| `flutter-setup-declarative-routing` | Navegación declarativa con `go_router`. | Opcional: deep links o historial de navegación si se necesita. |
| `flutter-setup-localization` | `flutter_localizations`, `intl` y `l10n.yaml`. | Opcional: preparar la app para más idiomas además del español. |

Los dos últimos son capacidades disponibles, pero **no se aplicaron todavía**:
la app usa navegación imperativa y textos en español directamente en la interfaz.

## Gestión de los skills

```bash
# Ver los skills instalados
npx skills list -g

# Actualizar todos los skills globales
npx skills update -g

# Buscar otros skills de Flutter
npx skills find flutter
```

OpenCode detecta los skills instalados al iniciar la sesión. Si un skill recién
instalado no aparece en la lista, hay que reiniciar la sesión del agente.

## Criterios de selección

- Se prefirieron los skills oficiales del equipo de Flutter, con decenas de miles
  de instalaciones.
- Se descartaron skills de UI de autores comunitarios con pocas instalaciones
  (menos de 1K), salvo que se requiera una capacidad muy específica.
- Los skills de routing y localización se documentan como opcionales para no
  introducir dependencias que la versión 1.0.0 no necesita.

## Skills evaluados y no instalados

| Skill | Motivo |
| --- | --- |
| `flutter-implement-json-serialization` | La app es offline y no consume APIs JSON. |
| `flutter-use-http-package` | No hay comunicación con servidores. |

La persistencia local ya está resuelta con `sqflite` y DAOs propios, por lo que
no se requieren skills de acceso a datos remotos.

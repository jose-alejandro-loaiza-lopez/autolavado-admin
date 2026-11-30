# Skills móviles para el desarrollo asistido

Este proyecto usa el ecosistema de *skills* de agentes para apoyar el desarrollo
móvil (Flutter y Android). Los skills son paquetes de instrucciones que el agente
carga cuando la tarea coincide con su descripción.

## Alcance: solo este repositorio

Los skills viven **dentro del repositorio**, en `.agents/skills/`, y se registran
en `skills-lock.json`. Ya **no están instalados a nivel global (usuario)**, por
lo que no aparecen en otros proyectos y se versionan junto con este código.

```text
autolavado_admin/
├── .agents/
│   └── skills/
│       ├── flutter-add-integration-test/
│       ├── ...
│       └── mobile-android-design/
└── skills-lock.json
```

OpenCode (y otros agentes compatibles) detectan los skills del proyecto al
iniciar la sesión. Si un skill recién instalado no aparece en la lista, hay que
reiniciar la sesión del agente.

## Skills instalados

| Skill | Fuente | Qué aporta |
| --- | --- | --- |
| `flutter-apply-architecture-best-practices` | `flutter/agent-plugins` | Arquitectura por capas UI / lógica / datos. |
| `flutter-build-responsive-layout` | `flutter/agent-plugins` | `LayoutBuilder`, `MediaQuery` y `Expanded/Flexible`. |
| `flutter-fix-layout-issues` | `flutter/agent-plugins` | Corrección de overflows y restricciones no acotadas. |
| `flutter-add-widget-test` | `flutter/agent-plugins` | Pruebas de widgets con `WidgetTester`. |
| `flutter-add-integration-test` | `flutter/agent-plugins` | Pruebas de flujo con `integration_test`. |
| `flutter-add-widget-preview` | `flutter/agent-plugins` | Previews interactivos con `previews.dart`. |
| `flutter-setup-declarative-routing` | `flutter/agent-plugins` | Navegación declarativa con `go_router` (opcional). |
| `flutter-setup-localization` | `flutter/agent-plugins` | `flutter_localizations`, `intl` y `l10n.yaml` (opcional). |
| `edge-to-edge` | `android/skills` | Soporte edge-to-edge y manejo de insets en Android. |
| `compose-ui` | `new-silvermoon/awesome-android-agent-skills` | Buenas prácticas de Jetpack Compose. |
| `compose-performance-audit` | `new-silvermoon/awesome-android-agent-skills` | Auditoría de rendimiento en Compose. |
| `kotlin-patterns` | `affaan-m/ecc` | Kotlin idiomático y seguridad ante nulos. |
| `kotlin-coroutines-flows` | `affaan-m/ecc` | Corrutinas y Flow en Android/KMP. |
| `kotlin-testing` | `affaan-m/ecc` | Pruebas con Kotest, MockK y cobertura. |
| `mobile-android-design` | `wshobson/agents` | Material Design 3 y patrones de apps Android. |

Los skills de Android/Kotlin/Compose están disponibles para cuando se toque el
lado nativo (`android/`) o se reutilicen patrones de la plataforma. Los de routing
y localización de Flutter son capacidades disponibles, pero **no se aplicaron
todavía**: la app usa navegación imperativa y textos en español directamente en
la interfaz.

## Gestión de los skills

Todos los comandos se ejecutan **desde la raíz del repositorio** y sin `-g`, para
que operen sobre el alcance del proyecto:

```bash
# Ver los skills del proyecto
npx skills list

# Actualizar los skills del proyecto
npx skills update -p

# Agregar un skill al proyecto (repetir -s por cada skill)
npx skills add flutter/agent-plugins -s flutter-add-widget-test -y

# Quitar un skill del proyecto
npx skills remove flutter-add-widget-test -y
```

Al agregar skills se actualizan `.agents/skills/` y `skills-lock.json`; ambos
deben commitearse.

## Criterios de selección

- Se prefirieron los skills oficiales del equipo de Flutter y de Android, más
  paquetes de referencia con muchas instalaciones.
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

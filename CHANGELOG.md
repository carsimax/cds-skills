# Changelog

Todos los cambios relevantes del plugin `cds` se documentan aquí. El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen [SemVer](https://semver.org/lang/es/).

## [0.7.0] - 2026-12-01

### Cambiado

- Cambio incompatible: el modo coordinador está siempre activo y es la única forma de llevar el flujo. Los hooks de `coordinator-guard.sh` van ahora en `hooks/hooks.json`, así que el hilo principal nunca edita: todo cambio, también los pequeños, va a `cds:builder`.
- Excepción: el hilo principal puede editar `.cds/tasks/*.md` (el archivo de tareas), solo directamente en ese directorio y sin `..`; NotebookEdit nunca queda exento.
- `cds:init` delega la escritura de `./CLAUDE.md` en `cds:builder`.
- El output style, `cds:guide`, `cds:orchestrator` y el README describen el modo siempre activo; el bloqueo de Bash ya no es solo una convención.

### Eliminado

- La skill `/cds:coordinator`: ya no hace falta invocarla.

## [0.6.0] - 2026-12-01

### Cambiado

- Modo coordinador: los hooks de `/cds:coordinator` pasan de `prompt` (Haiku) a `command` (`coordinator-guard.sh`). Bloquear Edit, Write y NotebookEdit en el hilo principal es determinista y no cuesta ninguna llamada a un modelo; la detección de Bash es una heurística probada.
- Los tres hooks `SubagentStop` (`cds:builder`, `cds:checker`, `cds:reviewer`) pasan de `prompt` a `command` (`report-check.sh`): comprueban la forma del informe sin modelo. `Stop` y `TaskCompleted` siguen con Haiku.

### Añadido

- `cds-tasks-lint` (en `plugins/cds/bin/`): valida el formato del archivo de tareas (secciones en orden, cobertura `R#`/`T#`, `done when:`, `L1`) y corre como hook `PostToolUse` tras editar `.cds/tasks/*.md`.
- Tests deterministas `test/coordinator.test.sh`, `test/reports.test.sh` y `test/tasks-lint.test.sh`, invocados desde `test/plugin.test.sh`.
- README: sección "Flujo determinista" con diagramas Mermaid.

## [0.5.0] - 2026-12-01

### Cambiado

- `cds:builder`: antes de escribir lista todo lo que el cambio debe alcanzar (llamadores, tests, fixtures, configuración, exports) y eso es el alcance. Elige la primera opción que funcione por completo: no hacerlo, un helper del repo, la librería estándar o la plataforma, una dependencia ya instalada, una línea legible, o el código mínimo. Nunca recorta validación en fronteras de confianza, manejo de errores que evita pérdida de datos, seguridad ni accesibilidad.
- `cds:reviewer`: la lente de legibilidad también señala código que el cambio no necesita (se puede borrar, reimplementa un helper existente o una función estándar, opciones o abstracciones especulativas, duplicados). Todo hallazgo debe nombrar un caso concreto que falla o el coste concreto; sin eso es como mucho una `note`.

## [0.4.0] - 2026-12-01

### Añadido

- `cds:gate`: nueva afirmación "feature or file delivered" que exige tres niveles de evidencia: existe, no es un esqueleto vacío, está conectado.
- Hook `secret-guard.sh` (PreToolUse en Read, Grep y Bash): bloquea leer `.env` y variantes, claves privadas, `.netrc`, `.npmrc`, `.pypirc`, `credentials.json`, `*.p12` y `*.pfx`; permite `.env.example`, `.env.sample`, `.env.template` y `*.pub`. Es una barrera contra lecturas accidentales, no una garantía: los comodines y las indirecciones no se detectan.
- Skills `cds:security` (revisión de seguridad con la tabla de severidades de `cds:review`) y `cds:spike` (solo la invocas tú: responde una pregunta de viabilidad con un experimento desechable fuera del repo).
- `CONTRIBUTING.md`: checklist para añadir o cambiar una skill.

### Cambiado

- Archivo de tareas: antes de construir, cada `R#` debe tener una tarea; una tarea que reduce un `R#` o una decisión fijada en silencio es un bloqueo.
- Output style: en trabajo grande o ambiguo se presenta el enfoque y se espera aprobación antes de escribir; las decisiones aprobadas quedan fijadas en `## Log`.

## [0.3.1] - 2026-12-01

### Corregido

- Las descripciones con `: ` sin comillas hacían que Claude Code ignorara el frontmatter de `coordinator`, `pr`, `tasks` y del output style `cds`; ahora van entre comillas y un test valida el YAML de todo el frontmatter.

## [0.3.0] - 2026-12-01

### Añadido

- Hooks de tipo `command` (scripts de bash, sin coste de modelo) para las compuertas de `git push` y `gh pr create`, y un hook `SessionStart` que, tras compactar, recuerda releer la tarea activa en `.cds/tasks/`.
- `cds-diffstat`, para contar las líneas cambiadas frente al límite de 400 de una revisión.
- Memoria local de `cds:explorer` en `.claude/agent-memory-local/`.
- Comprobación de commit base en `cds:builder-isolated`.
- Licencia MIT.
- Workflow manual de GitHub Actions para ejecutar las evals del plugin.

### Cambiado

- Las compuertas de push y de PR dejan de ser hooks de prompt y pasan a scripts deterministas.

## [0.2.0] - 2026-12-01

### Cambiado

- Todos los agentes usan Sonnet o Haiku (`cds:checker` y los revisores de `/cds:dual-review` pasan de Opus a Sonnet) y la profundidad se ajusta con effort, para que el plugin encaje en el plan Pro.
- Cada lanzamiento de agente muestra `[modelo/effort]` en su descripción.
- Un test falla si algún agente usa otro modelo o si aparece `opus` en el plugin.

## [0.1.0] - 2026-11-30

### Añadido

- Primera versión como plugin de Claude Code (marketplace `cds-skills`, plugin `cds`) con nombres con ámbito (`/cds:init`, `cds:builder`).
- Output style `cds` forzado con el flujo de trabajo completo.
- 18 skills, entre ellas `cds:gate`, `cds:tasks`, `cds:review`, `cds:dual-review`, `cds:guide`, `cds:coordinator`, `cds:init` y `cds:doctor`.
- Agentes `cds:explorer`, `cds:builder`, `cds:builder-isolated`, `cds:checker`, `cds:reviewer` y `cds:orchestrator`.
- Hooks de prompt para la forma de los informes de los agentes, la compuerta de finalización y la de publicación.
- Modo coordinador, que bloquea las ediciones del hilo principal y delega en `cds:builder`.
- Suite de evals para `claude plugin eval` y pruebas de estructura y de hooks.

### Cambiado

- Se instala con `/plugin install cds@cds-skills`; se retiran los instaladores de curl y PowerShell de las versiones previas al plugin. Los nombres de skills y agentes ahora llevan el prefijo `cds:`.

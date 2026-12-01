# Changelog

Todos los cambios relevantes del plugin `cds` se documentan aquí. El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen [SemVer](https://semver.org/lang/es/).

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

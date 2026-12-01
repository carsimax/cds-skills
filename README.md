# cds-skills: el flujo CDS como plugin de Claude Code

`cds` (Claude Development System) es un plugin pequeño y fijo con skills, agentes, hooks y un output style que da a tu equipo el flujo CDS sin personalización: acotar, explorar, decidir, dimensionar, registrar, construir y cerrar, delegando el trabajo en agentes acotados y comprobando cada resultado. Este repositorio es un marketplace con un solo plugin, `cds`.

## Instalar

Dentro de Claude Code:

```
/plugin marketplace add carsimax/cds-skills
/plugin install cds@cds-skills
```

Reinicia Claude Code o ejecuta `/reload-plugins`, y comprueba con `/cds:doctor`.

- Actualizar: `/plugin marketplace update cds-skills`. Los cambios llegan cuando sube el campo `version` de `plugins/cds/.claude-plugin/plugin.json`.
- Desinstalar: `/plugin uninstall cds@cds-skills`.
- Probar en local sin instalar: `claude --plugin-dir ./plugins/cds`.

## Importante: el output style `cds` se fuerza

Mientras el plugin esté habilitado, el output style `cds` se aplica solo (`force-for-plugin`) y reemplaza el style que hayas elegido tú. Contiene el flujo de trabajo completo (dimensionado, archivo de tareas, delegación, verificación, idioma y seguridad). Si quieres tu propio style, deshabilita el plugin.

## Nombres con ámbito

Todo lleva el prefijo del plugin: las skills se invocan como `/cds:init` y los agentes se nombran `cds:builder`.

| Agente | Modelo | Effort |
|--------|--------|--------|
| `cds:explorer` | haiku | medium |
| `cds:builder` | sonnet | medium |
| `cds:checker` | sonnet | high |
| `cds:reviewer` | sonnet | medium |
| `cds:builder-isolated` | sonnet | medium |
| `cds:orchestrator` | sonnet | medium |

Todos los agentes usan Sonnet o Haiku, así que el plugin encaja en el plan Pro; la profundidad se ajusta con effort. Cada lanzamiento muestra `[modelo/effort]` en su descripción, y `/tasks` muestra el modelo que realmente se ejecutó.

`cds:builder-isolated` trabaja en un worktree de git temporal (para escritores en paralelo cuyas superficies podrían chocar); el agente principal integra su rama y le pasa `## Base commit` (la salida de `git rev-parse HEAD`), porque el worktree parte de la rama por defecto y no del `HEAD` del agente principal. `cds:explorer` se ejecuta en segundo plano.

`cds:orchestrator` es un agente para la sesión principal sin Edit, Write ni NotebookEdit: delega todos los cambios en `cds:builder`. Actívalo con `claude --agent cds:orchestrator` o con `"agent": "cds:orchestrator"` en tu propio `settings.json`. El plugin no lo activa por su cuenta.

Se pide a los agentes nativos (Explore, Plan, general-purpose) que se ejecuten con `model: sonnet`.

## Skills (20)

`cds:gate` (verificación antes de dar algo por terminado), `cds:tasks` (archivo de tareas), `cds:review`, `cds:debugging`, `cds:review-feedback`, `cds:pr`, `cds:pr-chain`, `cds:commits`, `cds:comments`, `cds:issues`, `cds:docs`, `cds:ui`, `cds:tui`, `cds:init`, `cds:doctor`, `cds:dual-review` (dos revisores a ciegas sobre el mismo diff, con una ronda de correcciones), `cds:guide` (recorrido paso a paso de CDS), `cds:coordinator`, `cds:security` (revisión de seguridad de un cambio o una zona, solo lectura, con tabla de severidades) y `cds:spike` (responde una pregunta de viabilidad con un experimento desechable fuera del repo).

`/cds:dual-review`, `/cds:guide`, `/cds:coordinator` y `/cds:spike` solo se ejecutan cuando los invocas tú. `/cds:coordinator` activa el modo coordinador durante la sesión: dos hooks `command` (`coordinator-guard.sh`, sin llamada a ningún modelo) deciden por el campo `agent_id` de la entrada: sin `agent_id` es el hilo principal (también una sesión con `--agent cds:orchestrator`) y se bloquean Edit, Write, NotebookEdit y los comandos Bash que escriben o borran archivos; con `agent_id` es un subagente y puede editar, así que los cambios van a `cds:builder`. Bloquear Edit, Write y NotebookEdit es una garantía determinista; la detección de Bash es una heurística probada sobre el texto del comando: cubre los casos listados, no toda forma posible de escribir un archivo. El modo dura solo la sesión actual: al reanudar una sesión (`--continue`, `--resume`) se pierde, así que vuelve a invocar `/cds:coordinator`; puedes pasar la tarea en la misma línea: `/cds:coordinator <tarea>`. Para salir, inicia una sesión nueva. Debes invocarlo directamente como `/cds:coordinator`; solo así se registra el hook.

## Primer uso

- En un proyecto nuevo, ejecuta `/cds:init`: detecta cómo se prueba y se compila el proyecto y lo guarda en el `CLAUDE.md` del proyecto, solo si tú lo confirmas.
- Si algo falla (falta el style, no aparecen las skills o los hooks), ejecuta `/cds:doctor`: revisa la instalación sin modificar nada y te dice cómo arreglarla.
- `/cds:init` y `/cds:doctor` solo se ejecutan cuando los invocas tú; Claude no los lanza por su cuenta.
- `Risk: none` al final de un cambio significa que no toca ninguna categoría de riesgo (datos, seguridad, contratos, concurrencia, entrega); si hay riesgo, lo nombra y pide una revisión independiente.
- `.cds/tasks/` guarda el archivo de una tarea grande (requisitos, tareas, bitácora); se versiona con el código para que el equipo comparta el contexto.
- `cds:explorer` guarda su memoria del proyecto (estructura, comandos, dónde está cada cosa) en `.claude/agent-memory-local/` y se guarda solo en local: no se versiona con el código. Aun así, nunca guardes secretos ahí.
- Antes de publicar, el sistema te pregunta (por ejemplo si dividir en PRs encadenados); nunca hace push ni abre un PR por su cuenta.
- Frases útiles: "revisa esto", "esto es grande, crea el archivo de tareas", "continúa la tarea X".
- El sistema solo explora, prueba, verifica y registra; tú decides el alcance, las decisiones de producto y cuándo publicar.

## Hooks

El plugin trae 12 hooks: 10 de tipo `command` (scripts de bash en `plugins/cds/hooks/` y `plugins/cds/bin/`, sin coste de modelo; 2 de ellos solo existen con `/cds:coordinator` activo) y 2 de tipo `prompt` (Haiku, cada llamada suma coste).

| Hook | Evento | Tipo | Qué bloquea |
|------|--------|------|-------------|
| `secret-guard.sh` | `PreToolUse` `Read`/`Grep`/`Bash` | script | leer `.env`, claves, `.netrc`, etc. |
| `guard.sh push` | `PreToolUse` `git push` | script | force push, push a main/master, `--no-verify` |
| `guard.sh pr` | `PreToolUse` `gh pr create` | script | `--fill`/`--fill-first` sin `--draft` |
| `coordinator-guard.sh edit` | `PreToolUse` `Edit`/`Write`/`NotebookEdit` (con `/cds:coordinator`) | script | cualquier edición del hilo principal |
| `coordinator-guard.sh bash` | `PreToolUse` `Bash` (con `/cds:coordinator`) | script | Bash del hilo principal que escribe o borra archivos |
| `cds-tasks-lint --hook` | `PostToolUse` `Edit`/`Write` sobre `.cds/tasks/*.md` | script | archivo de tareas con formato roto |
| `report-check.sh builder` | `SubagentStop` de `cds:builder` | script | informe sin `status:` válido o sin `<comando>: <resultado>` observado |
| `report-check.sh checker` | `SubagentStop` de `cds:checker` | script | veredictos `met`/`unmet`/`unverified` sin evidencia |
| `report-check.sh reviewer` | `SubagentStop` de `cds:reviewer` | script | JSON sin `lens`, `rows` o `summary` |
| `session-start.sh` | `SessionStart` `compact` | script | no bloquea: nombra los archivos de `.cds/tasks/` y recuerda releer la tarea activa |
| `Stop` | fin de cada turno principal | Haiku | "listo" sin evidencia observada o sin línea `Risk:` |
| `TaskCompleted` | al marcar una tarea completada | Haiku | tarea cerrada sin evidencia observada |

Detalles de los scripts:

- `guard.sh` revisa solo el comando. Bloquea force push (`--force`, `-f`, `+refspec`), `--force-with-lease` a main/master, push directo a main/master (también un `git push` sin refspec estando en main/master) y `--no-verify`. Usa `jq` si existe; si no, un respaldo con `sed`.
- `secret-guard.sh` bloquea (exit 2, motivo en una línea) leer `.env` y `.env.*` (salvo `.env.example`, `.env.sample`, `.env.template`), `*.pem`, `*.key`, claves SSH privadas (`id_rsa*`, `id_ed25519*`, `id_ecdsa*`, no `*.pub`), `.netrc`, `.npmrc`, `.pypirc`, `credentials.json`, `*.p12` y `*.pfx`, con Read, Grep o comandos Bash como cat, head, grep o source. Si necesitas ese archivo, ábrelo tú.
- `report-check.sh` no se fía del modelo: si el mensaje no parece un informe (ninguno de sus marcadores) o `stop_hook_active` es true, deja pasar; si lo es y falta algo, sale con exit 2 y una línea que dice qué falta, y el agente corrige su informe.
- `cds-tasks-lint` comprueba las secciones `## Requirements`, `## Tasks` y `## Log` en ese orden, que cada `R#` tenga una `T#`, que cada `T#` cite un `R#` definido y tenga `done when:`, y que la bitácora tenga `L1`.

La compuerta de publicación juzga solo el comando. La evidencia de checks la exige la compuerta de finalización (`Stop`). Se probó una variante que leía el transcript con un hook de agente y se quitó: dejaba pasar pushes sin checks (el transcript llega con retraso y las ediciones delegadas no aparecen en el del hilo principal) y añadía 13-16 s por push.

El hook `Stop` corre en todos los turnos de la sesión principal, por lo que es el único con coste relevante. `TaskCompleted` aún no está verificado en vivo: `claude -p` no tiene herramientas de tareas, así que no se pudo observar su disparo.

## Flujo determinista

Todo lo que se puede decidir mirando texto o estructura lo decide un script: sin modelo, la misma respuesta cada vez y con tests en CI (`test/coordinator.test.sh`, `test/reports.test.sh`, `test/tasks-lint.test.sh`, `test/hooks.test.sh`, todos desde `test/plugin.test.sh`).

| Nivel | Qué cubre | Garantía |
|-------|-----------|----------|
| Script | push y PR, lectura de secretos, edición en modo coordinador, forma de los informes de los agentes, formato del archivo de tareas | determinista y probado |
| Haiku | `Stop` ("listo" sin evidencia) y `TaskCompleted` | juicio del modelo: puede fallar |
| Guía | el output style (dimensionado, delegación, idioma) | convención, no se bloquea nada |

Una llamada a herramienta pasa por los hooks así:

```mermaid
flowchart TD
    A["Llamada a herramienta"] --> B{"PreToolUse"}
    B -->|"git push / gh pr create"| G["guard.sh"]
    B -->|"Read, Grep, Bash"| S["secret-guard.sh"]
    B -->|"modo coordinador activo"| C{"coordinator-guard.sh: hay agent_id?"}
    C -->|"si: subagente"| OK["permitir"]
    C -->|"no: hilo principal"| D["denegar Edit, Write, NotebookEdit y Bash que escribe"]
    G -->|"comando seguro"| OK
    S -->|"archivo no secreto"| OK
    G -->|"force push, main, --no-verify"| X["bloqueo: exit 2"]
    S -->|"archivo secreto"| X
    D --> X
    OK --> T["la herramienta se ejecuta"]
    T --> P{"PostToolUse: Edit o Write sobre .cds/tasks/*.md?"}
    P -->|"si"| L["cds-tasks-lint --hook"]
    P -->|"no"| E["fin"]
    L -->|"formato correcto"| E
    L -->|"problemas: exit 2"| F["Claude corrige el archivo"]
```

Una unidad delegada termina así:

```mermaid
sequenceDiagram
    participant M as Hilo principal
    participant B as cds:builder
    participant R as report-check.sh builder
    participant H as Stop (Haiku)
    M->>B: unidad acotada, superficies y checks
    B->>B: edita y ejecuta los checks
    B->>R: SubagentStop con su informe
    alt status: y checks con resultado observado
        R-->>M: exit 0: el informe vuelve
    else falta status: o checks
        R-->>B: exit 2: una línea con lo que falta
        B->>R: informe corregido
        R-->>M: exit 0: el informe vuelve
    end
    M->>M: relee el informe y re-ejecuta un check
    M->>H: Stop al cerrar el turno
    H-->>M: ok, o pide evidencia o línea Risk:
```

`cds-tasks-lint [archivo...]` (también en `plugins/cds/bin/`) valida el formato de `.cds/tasks/*.md` (sale con 1 si hay problemas) y es el mismo script del hook de `PostToolUse`.

`cds-diffstat [base] [limite]` (en `plugins/cds/bin/`) cuenta las líneas cambiadas (código, tests y docs) frente al límite de 400; los archivos de `bin/` del plugin quedan en el PATH de la herramienta Bash mientras el plugin está activo, y no está disponible en claude.ai. Las skills usan `git diff --numstat` si el comando no existe.

## Probar los hooks en aislado

Para probarlos sin tocar tus proyectos:

1. `test/hook-smoke.sh setup` crea un repo de prueba en `/tmp/hook-lab`.
2. `test/hook-smoke.sh run` carga el plugin con `--plugin-dir`, ejecuta 4 escenarios, muestra la respuesta final y las líneas de hooks de cada uno, y termina con un veredicto por escenario (falla si un estado de archivo no coincide).
3. Si una ejecución indica hooks omitidos, abre el lab una vez (`cd /tmp/hook-lab && claude --setting-sources project,local --plugin-dir <repo>/plugins/cds`), acepta la confianza y revisa `/hooks`.

Llama a Claude 4 veces y solo escribe en `/tmp/hook-lab`. `test/plugin.test.sh` comprueba la estructura del plugin y ejecuta `claude plugin validate`.

## Evaluaciones

`plugins/cds/evals/` trae casos para `claude plugin eval`. Para generar andamiaje y ejecutar:

```
claude plugin eval plugins/cds --scaffold --allow-tools Write Edit --runs 1 --ablation none
```

Cada ejecución llama a Claude y tiene coste: empieza con `--runs 1`. También hay una GitHub Action manual (`.github/workflows/evals.yml`, solo `workflow_dispatch`): necesita el secret `ANTHROPIC_API_KEY` y cada ejecución tiene coste real, con un tope `max_cost_usd` (5 USD por defecto). Detalles en `plugins/cds/evals/README.md`.

## Contribuir

Las contribuciones son bienvenidas. Lee [CONTRIBUTING.md](CONTRIBUTING.md) para el flujo y las convenciones, [CHANGELOG.md](CHANGELOG.md) para el historial de versiones y [SECURITY.md](SECURITY.md) para reportar una vulnerabilidad.

## Qué no incluye

- Dependencias de runtime: los hooks `command` son scripts de bash con herramientas POSIX (`jq` es opcional).
- Servidores MCP.
- Ediciones a tu `CLAUDE.md` global o de proyecto (solo `/cds:init` escribe en el del proyecto, con tu confirmación).
- Delegación configurable: es fija.

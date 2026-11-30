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
| `cds:checker` | opus | medium |
| `cds:reviewer` | sonnet | medium |

Se pide a los agentes nativos (Explore, Plan, general-purpose) que se ejecuten con `model: sonnet`.

## Skills (15)

`cds:gate` (verificación antes de dar algo por terminado), `cds:tasks` (archivo de tareas), `cds:review`, `cds:debugging`, `cds:review-feedback`, `cds:pr`, `cds:pr-chain`, `cds:commits`, `cds:comments`, `cds:issues`, `cds:docs`, `cds:ui`, `cds:tui`, `cds:init`, `cds:doctor`.

## Primer uso

- En un proyecto nuevo, ejecuta `/cds:init`: detecta cómo se prueba y se compila el proyecto y lo guarda en el `CLAUDE.md` del proyecto, solo si tú lo confirmas.
- Si algo falla (falta el style, no aparecen las skills o los hooks), ejecuta `/cds:doctor`: revisa la instalación sin modificar nada y te dice cómo arreglarla.
- `/cds:init` y `/cds:doctor` solo se ejecutan cuando los invocas tú; Claude no los lanza por su cuenta.
- `Risk: none` al final de un cambio significa que no toca ninguna categoría de riesgo (datos, seguridad, contratos, concurrencia, entrega); si hay riesgo, lo nombra y pide una revisión independiente.
- `.cds/tasks/` guarda el archivo de una tarea grande (requisitos, tareas, bitácora); se versiona con el código para que el equipo comparta el contexto.
- `cds:explorer` guarda su memoria del proyecto (estructura, comandos, dónde está cada cosa) en `.claude/agent-memory*/` y se versiona con el código: revisa su diff antes de hacer commit y nunca guardes secretos ahí.
- Antes de publicar, el sistema te pregunta (por ejemplo si dividir en PRs encadenados); nunca hace push ni abre un PR por su cuenta.
- Frases útiles: "revisa esto", "esto es grande, crea el archivo de tareas", "continúa la tarea X".
- El sistema solo explora, prueba, verifica y registra; tú decides el alcance, las decisiones de producto y cuándo publicar.

## Hooks

El plugin trae 6 hooks de tipo `prompt`, evaluados por un modelo y no por scripts. Cada llamada usa Haiku, así que cada hook suma una pequeña llamada.

| Hook | Cuándo | Qué hace |
|------|--------|----------|
| `SubagentStop` de `cds:builder` | al terminar | exige `status:` y al menos un `<comando>: <resultado>` observado |
| `SubagentStop` de `cds:checker` | al terminar | exige veredictos `met`/`unmet`/`unverified` con evidencia |
| `SubagentStop` de `cds:reviewer` | al terminar | exige el JSON con `lens`, `rows` y `summary` |
| `Stop` (sesión principal) | en cada turno principal | si el mensaje da el trabajo por hecho sin evidencia observada o sin línea `Risk:`, lo devuelve |
| `PreToolUse` `git push` | antes de cada push | bloquea force push, push directo a main/master y `--no-verify` |
| `PreToolUse` `gh pr create` | antes de crear un PR | bloquea `--fill` sin `--draft` |

El hook `Stop` corre en todos los turnos de la sesión principal, por lo que es el de mayor coste. Límite: la puerta de publicación solo ve el comando, no el historial; no puede saber si se ejecutaron los checks.

## Probar los hooks en aislado

Para probarlos sin tocar tus proyectos:

1. `test/hook-smoke.sh setup` crea un repo de prueba en `/tmp/hook-lab`.
2. `test/hook-smoke.sh run` carga el plugin con `--plugin-dir`, ejecuta 4 escenarios, muestra la respuesta final y las líneas de hooks de cada uno, y termina con un veredicto por escenario (falla si un estado de archivo no coincide).
3. Si una ejecución indica hooks omitidos, abre el lab una vez (`cd /tmp/hook-lab && claude --setting-sources project,local --plugin-dir <repo>/plugins/cds`), acepta la confianza y revisa `/hooks`.

Llama a Claude 4 veces y solo escribe en `/tmp/hook-lab`. `test/plugin.test.sh` comprueba la estructura del plugin y ejecuta `claude plugin validate`.

## Qué no incluye

- Scripts: los únicos hooks son de tipo `prompt`.
- Servidores MCP.
- Ediciones a tu `CLAUDE.md` global o de proyecto (solo `/cds:init` escribe en el del proyecto, con tu confirmación).
- Delegación configurable: es fija.

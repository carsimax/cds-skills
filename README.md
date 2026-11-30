# cds-skills: una configuración ligera para Claude Code

`cds` (Claude Development System) es un paquete pequeño y fijo de skills, agentes, reglas y un output style que da a tu equipo el flujo CDS sin ninguna personalización: acotar, explorar, decidir, dimensionar, registrar, construir y cerrar, delegando el trabajo en agentes acotados y comprobando cada resultado. Todo son instrucciones en texto plano y nada de lo que se instala ejecuta código.

## Ruta rápida

```bash
curl -fsSL https://raw.githubusercontent.com/carsimax/cds-skills/main/install.sh | bash
```

1. Ejecuta el comando anterior.
2. Reinicia Claude Code (o abre una sesión nueva).
3. Comprueba que el output style `cds` esté activo (`/output-style`).

Fija una versión con una referencia de git (tag, rama o commit):

```bash
curl -fsSL https://raw.githubusercontent.com/carsimax/cds-skills/main/install.sh | CDS_REF=<tag> bash
```

El instalador necesita `bash`, `curl`, `tar` y coreutils. `jq` es opcional. El repositorio debe ser público: `curl` simple no envía credenciales de GitHub.

Linux: funciona en Debian/Ubuntu y en Alpine con `bash` instalado (basta con los coreutils de BusyBox).

## Windows

PowerShell nativo (Windows PowerShell 5.1 o PowerShell 7), no necesita `jq`:

```powershell
irm https://raw.githubusercontent.com/carsimax/cds-skills/main/install.ps1 | iex
```

Fija una versión definiendo antes `CDS_REF`:

```powershell
$env:CDS_REF = "<tag>"; irm https://raw.githubusercontent.com/carsimax/cds-skills/main/install.ps1 | iex
```

Escribe los mismos archivos que el instalador de bash en `$HOME\.claude` (o `$env:CLAUDE_CONFIG_DIR`) y define `outputStyle` en `settings.json` por sí mismo. Si `settings.json` no es JSON válido, la instalación se detiene antes de cambiar nada. Para desinstalar:

```powershell
& "$HOME\.claude\cds-skills\uninstall.ps1"
```

Alternativa: con Git Bash instalado, ejecuta el comando de bash `curl ... | bash` de arriba y `bash ~/.claude/cds-skills/uninstall.sh`. Usa una sola ruta por máquina, no ambas.

## Qué escribe

El destino es `~/.claude`, o `$CLAUDE_CONFIG_DIR` cuando está definida.

| Path | Contenido |
|------|-----------|
| `skills/cds*` | 14 skills |
| `agents/cds-*.md` | 4 agentes |
| `rules/cds-*.md` | 3 reglas (delegation, checks, tasks) |
| `output-styles/cds.md` | el output style `cds` |
| `CLAUDE.md` | las instrucciones de cds entre `<!-- cds:start -->` y `<!-- cds:end -->`; tu contenido fuera de los marcadores se conserva |
| `CLAUDE.md.cds-backup-<timestamp>` | copia de seguridad hecha antes de cada cambio a `CLAUDE.md` |
| `settings.json` | `"outputStyle": "cds"`, las demás claves no se tocan (ruta bash: solo con `jq`; ruta Windows: siempre, sin necesitar `jq`) |
| `cds-skills/manifest.txt`, `cds-skills/uninstall.sh` (`uninstall.ps1` en Windows) | lo que se instaló y el desinstalador |

- Reinstalar reemplaza el bloque (nunca lo duplica) y elimina los archivos de cds que ya no se distribuyen.
- Ruta bash sin `jq`: `settings.json` no se edita. Ejecuta `/output-style cds` dentro de Claude Code en su lugar. El instalador de Windows edita `settings.json` por sí mismo y nunca necesita `jq`.
- Si `settings.json` no es JSON válido, la instalación se detiene antes de cambiar nada.

## Desinstalar

```bash
bash ~/.claude/cds-skills/uninstall.sh
```

Elimina solo los archivos listados en el manifest, el bloque de marcadores en `CLAUDE.md` (tras hacer una copia de seguridad) y `outputStyle` cuando es igual a `cds`. Ejecutarlo dos veces es seguro.

## Modelos

Cada agente usa el modelo que su trabajo necesita, sin sobrescrituras.

| Agent | Model | Effort |
|-------|-------|--------|
| cds-explorer | haiku | medium |
| cds-builder | sonnet | medium |
| cds-checker | opus | medium |
| cds-reviewer | sonnet | medium |

- `cds-builder`, `cds-checker` y `cds-reviewer` tienen un hook que revisa con Haiku (una llamada pequeña cada vez que uno termina) que su informe final tenga la forma esperada; si falta algo, los devuelve a completarlo.

Se pide a los agentes nativos (Explore, Plan, general-purpose) que se ejecuten con `model: sonnet`.

## Skills

`cds` (el flujo de trabajo), `cds-review`, `cds-debugging`, `cds-review-feedback`, `cds-pr`, `cds-pr-chain`, `cds-commits`, `cds-comments`, `cds-issues`, `cds-docs`, `cds-ui`, `cds-tui`, `cds-init`, `cds-doctor`.

## Primer uso

- En un proyecto nuevo, ejecuta `/cds-init` primero: detecta cómo se prueba y se compila el proyecto y lo guarda en el `CLAUDE.md` del proyecto, solo si tú lo confirmas.
- Si algo falla (falta el estilo, no aparecen las skills), ejecuta `/cds-doctor`: revisa la instalación sin modificar nada y te dice cómo arreglarla.
- `Risk: none` al final de un cambio significa que no toca ninguna categoría de riesgo (datos, seguridad, contratos, concurrencia, entrega); si hay riesgo, lo nombra y pide una revisión independiente.
- `cds-explorer` guarda su memoria del proyecto (estructura, comandos, dónde está cada cosa) en `.claude/agent-memory/cds-explorer/`; se versiona con el código, igual que `.cds/tasks/`.
- `/cds-init` y `/cds-doctor` solo se ejecutan cuando los invocas tú; Claude no los lanza por su cuenta.
- `.cds/tasks/` guarda el archivo de una tarea grande (requisitos, tareas, bitácora); se versiona con el código para que el equipo comparta el contexto.
- Los agentes son cuatro: explorador, constructor, verificador y revisor; el flujo los usa solo cuando conviene.
- Antes de publicar, el sistema te pregunta (por ejemplo si dividir en PRs encadenados); nunca hace push ni abre un PR por su cuenta.
- Frases útiles: "revisa esto", "esto es grande, crea el archivo de tareas", "continúa la tarea X".
- El sistema solo explora, prueba, verifica y registra; tú decides el alcance, las decisiones de producto y cuándo publicar.

## Probar los hooks en aislado

Los agentes llevan hooks de tipo `prompt`. Para probarlos sin tocar tus proyectos:

1. `test/hook-smoke.sh setup` crea un repo de prueba en `/tmp/cds-hook-lab`.
2. Ábrelo una vez: `cd /tmp/cds-hook-lab && claude --setting-sources project,local`, acepta el diálogo de confianza, revisa `/hooks` y sal con `/exit`.
3. `test/hook-smoke.sh run` ejecuta los escenarios y muestra la evidencia de cada uno.

Llama a Claude 4 veces y solo escribe en `/tmp/cds-hook-lab`.

## Qué no incluye

- Hooks que ejecutan scripts: los únicos hooks son de tipo `prompt`, en el frontmatter de los agentes, y los evalúa un modelo.
- Servidores MCP.
- Scripts en tiempo de ejecución.
- Delegación configurable: es fija.

# cds-skills: una configuración ODD ligera para Claude Code

> Extraído de [odd-claude](https://github.com/carsimax/odd-plugin).

`cds` (Claude Development System) es un paquete pequeño y fijo de skills, agentes, reglas y un output style que da a tu equipo el flujo de trabajo Organic Driven Development sin ninguna personalización. Es un port de odd-claude: todo son instrucciones en texto plano y nada de lo que se instala ejecuta código (sin hooks, sin servidores MCP, sin scripts).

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
| `skills/cds*` | 13 skills |
| `agents/cds-*.md` | 9 agentes |
| `rules/cds-*.md` | 3 reglas (delegation, verification, tracking) |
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

Línea económica fija, sin sobrescrituras. Haiku no lleva ajuste de `effort`.

| Agent | Model | Effort |
|-------|-------|--------|
| cds-explore | haiku | none |
| cds-worker | sonnet | medium |
| cds-verify | sonnet | medium |
| cds-jd-fix | sonnet | medium |
| cds-jd-judge | sonnet | medium |
| cds-review-risk, cds-review-resilience, cds-review-readability, cds-review-reliability | haiku | none |

Se pide a los agentes nativos (Explore, Plan, general-purpose) que se ejecuten con `model: sonnet`.

## Skills

`cds` (el flujo de trabajo), `cds-systematic-debugging`, `cds-receiving-review`, `cds-branch-pr`, `cds-chained-pr`, `cds-work-unit-commits`, `cds-comment-writer`, `cds-issue-creation`, `cds-cognitive-doc-design`, `cds-ui-design`, `cds-tui-design`, `cds-4r-review`, `cds-judgment-day`.

## No incluido, a propósito

En comparación con odd-claude, cds no tiene hooks, ni servidores MCP (review, Engram, codegraph), ni scripts de flujo de trabajo, ni CLI de instalación, ni perfiles ni interruptor de Coordinator mode, ni registro de skills, ni skills de setup, doctor, status, stats, retro o scratch. La delegación queda fija en el modo orgánico.

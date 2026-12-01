# Contribuir a cds-skills

Gracias por querer contribuir. Este repositorio es un marketplace de Claude Code con un solo plugin, `cds` (`plugins/cds`).

## Flujo

1. Haz un fork y crea una rama desde `main`.
2. Haz tus cambios y pruébalos en local (abajo).
3. Abre un PR a `main` con la plantilla rellena.
4. Espera a que la CI pase en verde y a la revisión.

`main` está protegida: los PRs necesitan la CI en verde y la aprobación del mantenedor (@carsimax, vía CODEOWNERS), que es quien los fusiona.

Si el cambio es grande o cambia el comportamiento, abre antes un issue con la plantilla de propuesta para acordar el enfoque. Para vulnerabilidades, mira [SECURITY.md](SECURITY.md).

## Probar en local

```
claude --plugin-dir plugins/cds
```

Dentro de la sesión, ejecuta `/cds:doctor` para comprobar que el style, las skills y los hooks cargan.

## Tests

```
bash test/plugin.test.sh
```

Necesita `bash`, `git` y `python3`. Sin `jq` se omiten las comprobaciones de campos de los manifiestos; sin `claude` en el PATH se omite `claude plugin validate`. Si `python3` no tiene el módulo `yaml`, se omite la lectura de los formularios de issue. La CI instala `claude`, así que ahí se ejecuta todo.

Opcionales, con coste porque llaman a Claude:

- `test/hook-smoke.sh`: prueba los hooks en un repo aislado (ver el README).
- Evals (`plugins/cds/evals/`): las ejecuta el mantenedor con la GitHub Action manual `evals`; no hace falta que las corras tú.

## Añadir o cambiar una skill

1. Antes de escribir nada, ejecuta el escenario sin el cambio y anota cómo falla (qué hace el agente y qué debería hacer).
2. Escribe la skill contra ese fallo observado, no contra uno imaginado.
3. Vuelve a ejecutar el escenario y comprueba que el fallo desaparece.
4. La `description` dice qué hace la skill y cuándo usarla ("Use when ..."); nunca cuenta los pasos del flujo, que van en el cuerpo.
5. Respeta los límites de frontmatter que `test/plugin.test.sh` comprueba (ver Convenciones).
6. Si cambia el comportamiento, añade o actualiza una eval en `plugins/cds/evals/`.

## Convenciones

- Commits: [Conventional Commits](https://www.conventionalcommits.org/) con ámbito `cds`, por ejemplo `feat(cds): add cds-diffstat for the review-size count`. Usa `!` si rompe compatibilidad.
- Tamaño: PRs de unas 400 líneas cambiadas (código, tests y docs). Cuéntalas con `plugins/cds/bin/cds-diffstat`.
- Agentes: solo `model: sonnet` o `haiku`. El test falla si aparece `opus` en `plugins/cds`.
- Nombres con ámbito: skills como `/cds:<nombre>` y agentes como `cds:<nombre>`.
- Frontmatter, que el test comprueba: en una skill, `name` es igual al nombre de su directorio y `description` tiene como máximo 1024 caracteres; en un agente, `name` es igual al nombre del archivo y `description` no está vacía.
- Idioma: lo que el plugin genera o consume (skills, agentes, prompts, código, comentarios, mensajes de commit) va en inglés; la documentación para usuarios y contribuidores va en español.
- Versión: si el cambio es visible para los usuarios, sube `version` en `plugins/cds/.claude-plugin/plugin.json` (los usuarios solo reciben cambios cuando sube) y añade una entrada en [CHANGELOG.md](CHANGELOG.md).
- Línea `Risk:` en el PR: `none` o la categoría de riesgo con su motivo; la plantilla las explica.

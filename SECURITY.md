# Política de seguridad

El plugin `cds` ejecuta hooks y scripts de bash (`plugins/cds/hooks/`, `plugins/cds/bin/`) en la máquina de quien lo instala, y sus agentes pueden editar archivos y ejecutar comandos. Por eso una vulnerabilidad puede afectar directamente a los usuarios.

## Cómo reportar

Usa el reporte privado de vulnerabilidades de GitHub: <https://github.com/carsimax/cds-skills/security/advisories/new>.

No abras un issue ni un PR público para una vulnerabilidad, ni la publiques antes de que esté corregida.

Incluye, si puedes:

- la versión del plugin (`plugins/cds/.claude-plugin/plugin.json`) y de Claude Code (`claude --version`)
- el sistema operativo
- qué archivo, hook o skill está afectado
- pasos para reproducirlo y el impacto que le ves
- una propuesta de corrección, si la tienes

Responderemos lo antes posible por el mismo canal.

## Versiones soportadas

Solo la última versión publicada del plugin recibe correcciones de seguridad. Actualiza con `/plugin marketplace update cds-skills`.

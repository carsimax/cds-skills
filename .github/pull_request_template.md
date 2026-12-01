## Qué cambia y por qué

<!-- Una o dos frases. Si el cambio es visible para quien usa el plugin, dilo. -->

## Issue relacionado

<!-- Closes #123, o "ninguno" si es un cambio menor. -->

## Evidencia

Pega la salida de `bash test/plugin.test.sh` y cualquier otra comprobación que hayas hecho, con el formato `<comando>: <resultado>`.

```
bash test/plugin.test.sh: ...
```

## Risk

Escribe una línea `Risk: none` o `Risk: <categoría> (motivo)`. Las categorías son:

- datos que no se pueden reconstruir (migraciones, formatos persistidos)
- seguridad (autenticación, permisos, secretos, sandbox)
- contratos que otros consumen (API pública, flags de CLI, formatos de configuración, exports)
- concurrencia (locks, carreras, orden asíncrono)
- entrega y entorno (instaladores, release, CI, deploy, dependencias)
- cambios que ningún test detectaría

Antes de escribir `none`, comprueba si tu cambio toca ayudantes compartidos que otro comportamiento también usa.

Risk:

## Lista de comprobación

- [ ] `bash test/plugin.test.sh` pasa
- [ ] Si el cambio es visible para los usuarios: he subido `version` en `plugins/cds/.claude-plugin/plugin.json` y he añadido una entrada en `CHANGELOG.md`
- [ ] He actualizado la documentación (README, ayuda, comentarios) que el cambio deja desfasada
- [ ] No uso `opus`: los agentes solo usan `sonnet` o `haiku`

# Protocolo de colaboración — Antigravity (AG) + Claude Code (CC)

Ambos agentes trabajan sobre este mismo repositorio. **No comparten chat**: la
única memoria común son estos archivos y git. Mantenlos cortos (cuestan tokens).

## Al empezar una sesión (AG y CC)

1. Lee `collab/STATE.md` completo.
2. Ejecuta `git status -s` y `git log -n 5 --oneline`.
3. Si hay cambios sin commit que no son tuyos, **no los toques**: pregunta al usuario.

## Al terminar un turno de trabajo

1. Actualiza `collab/STATE.md`: mueve tareas entre Haciendo/Siguiente/Hecho y libera tus locks.
2. Añade UNA línea a `collab/LOG.md` (fecha, agente, qué cambió, commit).
3. Commit pequeño con prefijo `[AG]` o `[CC]` en el mensaje.

## Locks (evitar editar lo mismo a la vez)

- Antes de editar archivos, anótalos en la sección **Locks** de `STATE.md`
  (`ruta — agente — motivo`). Si ya está tomado por el otro, no lo edites.
- Libera el lock al terminar. Locks de más de 24 h sin actividad se consideran caducados.
- Nunca uses `git reset --hard`, `git checkout -- .`, `git stash` ni `git clean`
  sobre cambios que no hiciste tú.

## División de trabajo sugerida

| Área | Dueño por defecto |
|------|-------------------|
| Implementación de features Flutter/API siguiendo `specs/` | CC |
| Revisión, auditoría, investigación, Play Console (API), documentación, verificación con `flutter analyze` | AG |
| Compilar AAB, subir/promover a Play Console | **Solo con autorización explícita del usuario** (ver `CLAUDE.md`) |

El usuario puede reasignar cualquier tarea escribiéndolo en `STATE.md`.

## Reglas heredadas (no negociables)

- No editar `.env`, `google-services.json`, `GoogleService-Info.plist`, `keystore.jks`.
- No ejecutar `upload_to_play_console.py` ni `promote_to_production.py` sin confirmación.
- Idioma: español en respuestas, comentarios y documentación.
- Decisiones importantes: regístralas en **Decisiones** de `STATE.md` (una línea, con motivo).

## Aislamiento opcional (si ambos van a editar código a la vez)

Usar un worktree separado para CC evita choques por completo:

```powershell
git worktree add ..\co-paternidad-cc -b cc/trabajo
```

CC trabaja en `..\co-paternidad-cc`; AG revisa y fusiona con `git merge cc/trabajo`.


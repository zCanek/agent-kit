# Problemas frecuentes

Busca el síntoma y sigue los pasos. Cada falla del agente deja un comentario con el enlace a su ejecución. Abre ese enlace primero.

## Puse `idea` o `bug` y no pasa nada

1. Confirma que la variable `AGENT_ENABLED` vale `true`: `gh variable list`.
2. Confirma que la etiqueta la puso el aprobador o alguien de `contributors`.
3. Quita la etiqueta y vuelve a ponerla. GitHub solo avisa al agente cuando la etiqueta se agrega.

## El agente falló al escribir la propuesta

El comentario incluye el motivo cuando Claude devolvió uno.

- Si el motivo habla del token o de autenticación, genera otro con `claude setup-token` y guárdalo en el secreto `CLAUDE_CODE_OAUTH_TOKEN`. Pégalo en una sola línea.
- Si el motivo es el límite de uso, espera a que se reinicie.
- Si el motivo es `error_max_turns`, divide la idea en issues más pequeños.

Después usa **Re-run jobs** en esa ejecución.

## Comenté `/aprobar` y el agente no lo tomó

El comentario cuenta solo si se cumplen todas estas condiciones:

- Empieza con `/aprobar`.
- Está en el issue, no en un PR.
- Sale de la cuenta de la variable `APPROVER_LOGIN`.
- El issue tiene la etiqueta `proposal`, además de `idea` o `bug`.

Si lo comentó Duet, la entrada `duet_app` debe tener el nombre de su app. Consúltalo con este comando:

```
gh api repos/<owner>/<repo>/issues/<n>/comments --jq '.[-1] | .user.login, .performed_via_github_app.slug'
```

Corrige lo que falte y comenta `/aprobar` de nuevo. El agente no vuelve a leer comentarios anteriores.

## El agente respondió "No se aprobó"

La propuesta no existe o cambió después de tu comentario. Lee la versión actual y comenta `/aprobar` otra vez.

## El issue tiene `approved` y no se construye

Abre la ejecución más reciente del job `implement` y busca la línea `next-work exit`.

| Resultado | Causa | Qué hacer |
| --- | --- | --- |
| `exit 2` | Hay un PR del agente abierto | Fusiona o cierra ese PR |
| `exit 3` con `approved was not added by the agent app` | Alguien puso `approved` a mano | Quita `approved`, pon `proposal` y comenta `/aprobar` |
| `exit 3` con `the proposal changed after it was approved` | La propuesta cambió después de aprobarla | Quita `approved`, pon `proposal` y comenta `/aprobar` |
| `exit 3` sin más detalle | La rama `agent/<id>` ya existe, o el trabajo está marcado como terminado | Sigue [Reintentar un trabajo](#reintentar-un-trabajo) |

Para iniciar la cola sin esperar al horario, ejecuta:

```
gh workflow run agent.yml -f job=implement
```

## Reintentar un trabajo

Borra la rama solo si no necesitas lo que contiene. Al borrarla, GitHub cierra el PR que dependía de ella.

1. Borra la rama: `git push origin --delete agent/P-<n>`. Usa `agent/B-<n>` si es un bug.
2. Quita `needs-attention` del issue.
3. Inicia la cola: `gh workflow run agent.yml -f job=implement`.

## El agente dice que faltan las skills `speckit-*`

Las propuestas de tamaño M y L necesitan Spec Kit dentro del repo. Tenerlo en tu computadora no basta.

1. Agrega `.claude/skills/speckit-*` al repo en un PR. Si no las tienes, instálalas con [Spec Kit](https://github.com/github/spec-kit).
2. Fusiona el PR.
3. Quita `needs-attention` del issue e inicia la cola: `gh workflow run agent.yml -f job=implement`.

## El issue tiene `needs-approval`

El agente se detuvo a propósito. Su comentario explica qué decisión necesita.

Si la propuesta sigue siendo correcta y ya resolviste el bloqueo, sigue [Reintentar un trabajo](#reintentar-un-trabajo). Si la propuesta debe cambiar:

1. Borra la rama `agent/<id>`.
2. Quita las etiquetas `approved` y `needs-approval`.
3. Pon la etiqueta `proposal`.
4. Comenta el cambio que quieres y espera la propuesta corregida.
5. Comenta `/aprobar`.

## El PR del agente tiene `needs-attention`

Mientras ese PR siga abierto, el agente no empieza otro trabajo. Lee el comentario de la revisión y elige una opción:

- **Corregirlo.** Empuja un commit a la rama del PR. La revisión corre otra vez y el PR se fusiona si todo pasa.
- **Fusionarlo tú.** Hazlo si el hallazgo no te importa.
- **Descartarlo.** Cierra el issue como **not planned**, cierra el PR y borra la rama.

Comentar en el PR no sirve para pedir correcciones. El agente solo lee comentarios en issues.

## El merge espera hasta agotar el tiempo

El paso "Merge if every review passed and CI is green" espera hasta 40 minutos a los checks de `required_checks`.

1. Compara cada nombre de `required_checks` con la salida de `gh pr checks <n>`. Deben ser idénticos.
2. Confirma que esos checks corren en todos los PRs. Un workflow con filtro `paths:` no crea el check cuando el PR no toca esas rutas.
3. Confirma que tu `.github/workflows/agent.yml` da permiso de lectura a `contents`, `actions`, `checks`, `statuses` y `pull-requests`.
4. Busca `gh pr checks failed` en el log. Esa línea trae el error de GitHub.

## `kit-sha` falla

El commit de `uses:` y el de `kit_sha` son distintos, o uno de los dos no es un SHA de 40 caracteres. Pon el mismo en ambas líneas, como indica [Actualizar](actualizar.md).

## No me llegan avisos

- En GitHub, confirma que las menciones envían notificaciones push: **GitHub Mobile > Settings > Notifications**.
- Confirma que el repo usa el kit v2.1.7 o posterior. Las versiones anteriores no te mencionan.
- Duet revisa cada pocas horas. Si nunca avisa, revisa que tenga la tarea y las reglas de [Reglas de Duet](duet-rules.md).

## El auditor no abre issues

1. Confirma que la variable `AUDIT_ENABLED` vale `true`.
2. Confirma que `audit_cron` es idéntico a una de las líneas `cron` de `schedule`.
3. Córrelo a mano: `gh workflow run agent.yml -f job=audit`.

Si la ejecución termina bien y no hay issues, el auditor no encontró nada que valiera una propuesta.

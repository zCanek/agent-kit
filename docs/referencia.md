# Referencia

## Entradas del workflow

Van en el bloque `with:` de `.github/workflows/agent.yml` en tu repo.

| Entrada | Valor por omisión | Descripción |
| --- | --- | --- |
| `kit_sha` | obligatoria | SHA del commit del kit. Debe ser igual al de `uses:` |
| `approver` | obligatoria | Usuario de GitHub cuyo `/aprobar` cuenta |
| `gates` | obligatoria | Compuertas de calidad, un comando por línea |
| `agent_bot` | vacío | Usuario bot de tu app, por ejemplo `acme-agent[bot]`. Si está vacío, el agente no construye nada |
| `duet_app` | vacío | Nombre de la app con la que comenta Duet, normalmente `claude`. Si está vacío, solo cuenta el `/aprobar` escrito a mano |
| `contributors` | `[]` | Lista JSON de usuarios que pueden pedir ideas y bugs y corregir propuestas |
| `setup` | vacío | Comando que instala las dependencias |
| `required_checks` | vacío | Checks que deben existir y pasar antes del merge, uno por línea |
| `security_paths` | vacío | Globs que activan la revisión de seguridad, uno por línea |
| `ui_paths` | vacío | Globs que activan la revisión de interfaz, uno por línea |
| `staging_url` | vacío | URL de staging. Si está vacía, no hay revisión de interfaz |
| `audit_tools` | vacío | Comandos sin IA que corren antes del auditor, uno por línea |
| `audit_cron` | vacío | Horario del auditor. Debe ser idéntico a una línea `cron` de `schedule` |
| `audit_enabled` | `false` | Activa el auditor |
| `security_review_enabled` | `true` | Activa la revisión de seguridad |
| `ui_review_enabled` | `false` | Activa la revisión de interfaz |
| `models` | ver [Modelos](#modelos) | JSON con un modelo por papel |
| `node_version_file` | vacío | Archivo con la versión de Node, por ejemplo `.nvmrc`. Si está vacío, no instala Node |
| `python_version` | vacío | Versión de Python, por ejemplo `3.12`. Si está vacía, no instala Python |

En los globs, `*` y `**` también coinciden con `/`.

## Modelos

| Clave | La usan | Valor por omisión |
| --- | --- | --- |
| `spec` | Propuestas, auditor y especificación de tamaño M | `claude-opus-5-5` |
| `spec_l` | Especificación de tamaño L | `claude-opus-5-5` |
| `build` | Construcción y corrección de bugs | `claude-sonnet-5-5` |
| `review` | Las tres revisiones | `claude-sonnet-5-5` |
| `digest` | Resumen | `claude-haiku-5-5` |

Si defines `models`, incluye las cinco claves. El valor que das reemplaza al JSON completo.

## Variables del repositorio

| Variable | Efecto |
| --- | --- |
| `APPROVER_LOGIN` | Usuario de GitHub que aprueba |
| `AGENT_ENABLED` | El agente corre solo si vale `true` |
| `AUDIT_ENABLED` | El auditor semanal corre solo si vale `true` |
| `SECURITY_REVIEW_ENABLED` | La revisión de seguridad corre, salvo que valga `false` |
| `UI_REVIEW_ENABLED` | La revisión de interfaz corre solo si vale `true` y hay `staging_url` |
| `DEPLOY_ENABLED` | Los tags firmados despliegan solo si vale `true` |

## Secretos del repositorio

| Secreto | Necesario para |
| --- | --- |
| `CLAUDE_CODE_OAUTH_TOKEN` | Todos los jobs con Claude |
| `AGENT_APP_ID` | Todos los jobs |
| `AGENT_APP_PRIVATE_KEY` | Todos los jobs |
| `STAGING_BASIC_AUTH` | La revisión de interfaz, si staging pide usuario y contraseña (`usuario:contraseña`) |
| `PROD_SSH_KEY` | `release.yml` |
| `VPS_HOST` | `release.yml` |
| `VPS_KNOWN_HOSTS` | `release.yml` |

## Etiquetas

| Etiqueta | Quién la pone | Significado |
| --- | --- | --- |
| `idea` | Tú, Duet o el auditor | Pide una propuesta |
| `bug` | Tú o Duet | Pide un diagnóstico |
| `proposal` | El agente | La propuesta está lista para `/aprobar` |
| `approved` | El agente | El trabajo está en la cola. Puesta a mano no cuenta |
| `needs-approval` | El agente | El agente se detuvo y necesita una decisión |
| `needs-attention` | El agente | Algo falló y una persona debe revisarlo |
| `agent-implementation` | El agente | PR de implementación |
| `digest` | El agente | Resumen de respaldo |

## Jobs

| Job | Cuándo corre | Límite |
| --- | --- | --- |
| `approve` | Un comentario que empieza con `/aprobar` en un issue | ninguno propio |
| `propose` | La etiqueta `idea` o `bug`, o un comentario en un issue con `proposal` | 30 min |
| `implement` | La etiqueta `approved`, el merge de un PR del agente, cada horario de `schedule`, o a mano | 90 min |
| `review` | Un PR desde `agent/*` o `claude/*` se abre o recibe commits | 60 min |
| `ui-review` | Termina bien el despliegue a staging | 30 min |
| `audit` | El horario de `audit_cron`, o a mano | 45 min |
| `digest` | Solo a mano | 15 min |

Los PRs desde `claude/*` reciben la revisión, pero los fusiona una persona.

Para correr un job a mano, usa `gh workflow run agent.yml -f job=<job>` con `implement`, `audit` o `digest`.

## Archivos que el kit agrega a tu repo

| Archivo | Contenido |
| --- | --- |
| `.github/workflows/agent.yml` | Eventos, horarios y entradas |
| `.github/workflows/kit-sha.yml` | Check que compara `uses:` con `kit_sha` |
| `.github/workflows/release.yml` | Despliegue con tag firmado, si aplica |
| `.github/PULL_REQUEST_TEMPLATE/agent.md` | Plantilla de los PRs del agente |
| `docs/agent/README.md` | Reglas del ciclo y lista cerrada de ese repo |
| `docs/agent/project-map.md` | Cómo se construye, prueba y despliega |
| `docs/agent/backlog.md` | Hallazgos iniciales que lee el auditor |
| `docs/agent/state/<id>.md` | Estado de cada trabajo: `done` o `blocked` |
| `docs/proposals/P-<n>.md` | Propuesta aprobada de cada idea |

## Comandos del aprobador

| Comando | Uso |
| --- | --- |
| `release-sign.sh <repo> [<sha>]` | Firma y empuja un tag `prod-*`. Agrega `--no-push` para no empujarlo |
| `RELEASE_SIGNING_KEY` | Ruta de la llave. Por omisión, `~/.ssh/id_ed25519_release.pub` |
| `SENSITIVE_PATHS` | Rutas, separadas por espacios, que el script destaca si cambian |

# Pasos manuales de la instalación

La skill `/agent-kit:instalar` escribe los archivos y te da esta lista con los valores de tu repo. Haz estos pasos tú. La skill los verifica cuando terminas.

## 1. Crear la app de GitHub

Necesitas una app por cada cuenta que paga. La misma app sirve para todos los repos de esa cuenta.

1. Entra con la cuenta dueña de los repos a **Settings > Developer settings > GitHub Apps > New GitHub App**.
2. Desactiva **Webhook > Active**.
3. Da permiso de lectura y escritura a **Contents**, **Issues**, **Pull requests** y **Commit statuses**. No agregues ningún otro permiso.
4. Crea la app y anota el **App ID**.
5. Genera una llave privada. GitHub descarga un archivo `.pem`.
6. En **Install App**, instálala solo en los repos que va a trabajar.

No des permiso de Actions, Workflows ni Administration. Sin ellos, el agente no puede cambiar su propio workflow.

## 2. Generar el token de Claude

En una computadora con la sesión de la cuenta que paga, ejecuta:

```
claude setup-token
```

Si usas dos cuentas en la misma computadora, da a cada una su carpeta: `CLAUDE_CONFIG_DIR=~/.claude-trabajo claude setup-token`.

## 3. Guardar los secretos

En el repo, abre **Settings > Secrets and variables > Actions > Secrets** y crea:

- `CLAUDE_CODE_OAUTH_TOKEN`: el token del paso 2, en una sola línea.
- `AGENT_APP_ID`: el App ID del paso 1.
- `AGENT_APP_PRIVATE_KEY`: el contenido completo del archivo `.pem`.

Si usas staging con contraseña o despliegue a producción, agrega los demás secretos de la [referencia](referencia.md#secretos-del-repositorio).

Borra el archivo `.pem` de tu computadora después de guardarlo.

## 4. Crear las variables

En la pestaña **Variables** de la misma página, crea:

- `APPROVER_LOGIN`: el usuario de GitHub que aprueba.
- `AGENT_ENABLED`: `true`.

El auditor empieza apagado. Para activarlo, crea `AUDIT_ENABLED` con el valor `true`. Las demás variables están en la [referencia](referencia.md#variables-del-repositorio).

## 5. Fusionar el PR de la instalación

Revisa y fusiona el PR `agent-setup` que abrió la skill. GitHub lee de la rama principal los workflows que responden a issues, así que el agente no contesta antes de ese merge.

## 6. Activar los avisos

1. Instala GitHub Mobile con la cuenta que aprueba.
2. Activa las notificaciones push de menciones.
3. Si usas Claude Duet, copia las [reglas de Duet](duet-rules.md) y crea su tarea recurrente.

## 7. Instalar Renovate

Este paso es opcional. Instala la [app de Renovate](https://github.com/apps/renovate) en el repo para recibir las versiones nuevas del kit. La configuración de `instalar` no abre ningún PR hasta que lo apruebas en el issue "Dependency Dashboard".

## 8. Preparar la firma de producción

Haz este paso solo si `instalar` agregó `release.yml`.

1. En tu computadora, crea una llave con frase de paso: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_release -C release`. No la copies a ningún servidor ni a GitHub.
2. En el servidor, como root, crea `/etc/<proyecto>/allowed_signers` con permisos `644` y una línea: `<tu correo> <contenido de id_ed25519_release.pub>`.
3. Haz que el script de despliegue del servidor ejecute `verify-release.sh` del kit antes de desplegar.
4. Crea la variable `DEPLOY_ENABLED` con el valor `true`.

## 9. Probar el ciclo

La skill hace estas pruebas contigo, con una idea pequeña y real:

- El agente comenta una propuesta que te menciona.
- Un `/aprobar` de una cuenta que no es el aprobador se ignora.
- Un `/aprobar` que Duet comenta a petición tuya aprueba la propuesta.
- La propuesta aprobada termina en un PR fusionado y un issue cerrado, sin que nadie intervenga.
- Un tag sin firma es rechazado por el servidor, si el repo despliega a producción.

Cuando terminen, sigue con la [guía de uso](guia-de-uso.md).

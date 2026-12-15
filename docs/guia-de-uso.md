# Guía de uso

Esta guía cubre el trabajo diario con un repo que ya tiene agent-kit. Si todavía no lo instalas, empieza por el [README](../README.md#instalar).

## Pedir una mejora

1. Abre un issue que diga qué quieres y por qué. No necesitas escribir una especificación.
2. Ponle la etiqueta `idea`.

El agente comenta una propuesta en el mismo issue, la termina con una mención a tu usuario y agrega la etiqueta `proposal`. La propuesta trae el problema, la solución, las alternativas descartadas y los criterios de aceptación.

Solo cuentan las etiquetas que ponen el aprobador y los colaboradores configurados en `contributors`.

## Reportar un bug

1. Abre un issue con los pasos para reproducir el bug, lo que esperabas y lo que pasó.
2. Ponle la etiqueta `bug`.

El agente comenta un diagnóstico: cómo reprodujo el bug, la causa probable y la prueba que va a demostrar la corrección. Los bugs aprobados van antes que las ideas aprobadas.

## Corregir una propuesta

Comenta en el issue lo que quieres cambiar. El agente reescribe su propuesta en el mismo comentario y responde con un resumen del cambio.

Corrige antes de aprobar. Después de `/aprobar`, el agente ya no atiende correcciones en ese issue.

## Aprobar una propuesta

Lee la propuesta y comenta `/aprobar` al inicio de un comentario nuevo. También puedes pedírselo a Duet: "aprueba el issue 12 de mi-repo".

El agente cambia la etiqueta `proposal` por `approved` y empieza a construir si no hay otro PR suyo abierto. El agente construye un cambio a la vez.

## Rechazar una propuesta

Cierra el issue como **not planned**. El agente consulta esos issues antes de proponer y no vuelve a proponer lo mismo.

## Seguir un cambio hasta el merge

El agente abre un PR desde la rama `agent/P-<n>` para una idea o `agent/B-<n>` para un bug, donde `<n>` es el número del issue. El tamaño de la propuesta decide cómo lo construye:

| Trabajo | Cómo lo construye |
| --- | --- |
| Bug | Escribe una prueba que falla, corrige la causa y corre las compuertas |
| Idea `size: S` | Convierte los criterios de aceptación en pruebas y las hace pasar |
| Idea `size: M` o `size: L` | Escribe especificación, plan y tareas con Spec Kit, y después construye |

Las compuertas son los comandos de calidad de tu repo: linters, tipos, pruebas y build.

Cuando el PR se abre, otra sesión de Claude lo revisa y comenta los hallazgos. Comprueba los criterios de aceptación y las reglas del repo, y busca bugs con `/code-review`. Si el PR toca rutas sensibles, corre además `/security-review`. Si tu repo tiene staging, el agente revisa las pantallas después del merge con el detector de [Impeccable](https://github.com/pbakaus/impeccable), y abre un issue solo si encuentra algo grave. El PR se fusiona solo cuando las revisiones aprueban y todos los checks obligatorios pasan. El merge cierra el issue e inicia el siguiente trabajo aprobado.

## Atender lo que el agente te devuelve

Dos etiquetas piden tu intervención:

- `needs-approval` indica que el agente se detuvo y necesita una decisión. Pasa cuando el trabajo creció, toca la lista cerrada o las compuertas fallaron tres veces seguidas.
- `needs-attention` indica que algo falló. El comentario trae el enlace a la ejecución y, si Claude devolvió un error, el motivo.

[Problemas frecuentes](problemas-frecuentes.md) explica cómo continuar en cada caso.

## Pedir cambios de CI

El agente no puede modificar `.github/workflows/`, porque su app de GitHub no tiene ese permiso. Haz tú esos cambios en un PR, o pídelos en una sesión de Claude Code con tu cuenta. El auditor anota los que encuentra en el issue "Backlog de auditoría" con la marca `(manual: .github/workflows)`.

## Recibir propuestas sin pedirlas

1. Crea la variable de repositorio `AUDIT_ENABLED` con el valor `true`.
2. Si quieres la primera auditoría ahora, abre **Actions > agent > Run workflow** y elige `audit`.

El auditor corre los lunes. Ejecuta las herramientas de `audit_tools`, lee el [radar](https://github.com/zCanek/radar) de la semana y abre como máximo tres issues con su propuesta. Los demás hallazgos quedan en un issue "Backlog de auditoría".

## Recibir los avisos

Cada propuesta nueva te menciona, así que GitHub te notifica en ese momento. Instala GitHub Mobile y activa las notificaciones push de menciones para verlas en el teléfono.

Duet revisa GitHub cada pocas horas. Úsalo para el resumen de la mañana y para conversar las propuestas. Configúralo con las [reglas de Duet](duet-rules.md).

## Liberar a producción

Esta sección aplica solo si tu repo tiene `.github/workflows/release.yml`.

En tu computadora, desde una copia del kit, ejecuta:

```
bash scripts/release-sign.sh <ruta-del-repo>
```

El script muestra los commits y los archivos sensibles que cambian. Escribe `firmar` para continuar. El script crea y empuja un tag `prod-AAAAMMDD-HHMM` firmado, y el servidor verifica la firma antes de desplegar.

Para volver a una versión anterior, firma un tag nuevo sobre un commit viejo de `main`:

```
bash scripts/release-sign.sh <ruta-del-repo> <sha>
```

El tag no revierte migraciones ni datos.

## Pausar el agente

Cambia la variable de repositorio `AGENT_ENABLED` a `false`. Los eventos nuevos dejan de iniciar trabajo, pero una ejecución que ya empezó continúa hasta que la canceles en **Actions**.

Para gastar menos sin apagar todo, usa las [variables de cada función](referencia.md#variables-del-repositorio).

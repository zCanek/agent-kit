# agent-kit

agent-kit instala en tu repo un agente de Claude que propone mejoras, construye las que apruebas, las revisa y las fusiona. Tú decides qué se construye y qué llega a producción.

Todo pasa en un issue de GitHub:

1. Abres un issue con la etiqueta `idea` o `bug`. El auditor semanal también abre los suyos.
2. El agente comenta una propuesta y te menciona.
3. Comentas `/aprobar`, o le pides a Claude Duet que lo haga.
4. El agente abre un PR con el código y las pruebas.
5. Otra sesión de Claude revisa el PR. Si la revisión y el CI pasan, el PR se fusiona solo.

El agente corre en GitHub Actions con tu suscripción de Claude. Ningún merge despliega a producción: el kit solo despliega un tag firmado con tu llave.

## Instalar

Necesitas un repo en GitHub, `gh` con sesión iniciada y Claude Code con la cuenta que va a pagar el trabajo del agente. Abre Claude Code dentro del repo y ejecuta:

```
/plugin marketplace add zCanek/agent-kit
/plugin install agent-kit@agent-kit
/agent-kit:instalar
```

La skill sirve para repos nuevos y existentes. Abre un PR con la configuración y te da la lista de [pasos manuales](docs/onboarding.md): la app de GitHub, los secretos y las variables. La skill nunca crea cuentas, apps ni secretos.

## Documentación

| Si quieres | Lee |
| --- | --- |
| Hacer los pasos manuales de la instalación | [Pasos manuales](docs/onboarding.md) |
| Pedir, corregir, aprobar y rechazar trabajo | [Guía de uso](docs/guia-de-uso.md) |
| Arreglar algo que no avanza | [Problemas frecuentes](docs/problemas-frecuentes.md) |
| Consultar entradas, variables, secretos, etiquetas o jobs | [Referencia](docs/referencia.md) |
| Subir un repo a otra versión del kit | [Actualizar](docs/actualizar.md) |
| Configurar Claude Duet | [Reglas de Duet](docs/duet-rules.md) |
| Entender qué protege a tu repo y a producción | [Modelo de confianza](docs/trust.md) |

## Cambiar el kit

- `.github/workflows/agent.yml` es el workflow reutilizable que llama cada repo.
- `plugins/agent-kit/skills/` tiene la skill `instalar` y una skill `agent-*` por cada papel del agente.
- `plugins/agent-kit/templates/` tiene los archivos que `instalar` copia a tu repo.
- `scripts/` tiene los scripts de bash que usa el workflow.

Corre las pruebas con `bash tests/run.sh`. Cada versión es un tag `vX.Y.Z` con su entrada en [CHANGELOG.md](CHANGELOG.md).

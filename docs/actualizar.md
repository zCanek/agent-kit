# Actualizar un repo a otra versión del kit

Tu repo fija el kit con el SHA de un commit en dos líneas de `.github/workflows/agent.yml`: `uses:` y `kit_sha`. Las dos deben cambiar juntas, en un PR que fusiona una persona.

## Con Renovate

Necesitas la app de Renovate instalada en el repo.

1. Abre el issue "Dependency Dashboard" y marca la actualización `agent kit`.
2. Lee en el [CHANGELOG](../CHANGELOG.md) cada versión entre la tuya y la nueva.
3. Haz en ese PR los cambios adicionales que pida el CHANGELOG.
4. Fusiona el PR cuando `kit-sha` y tu CI pasen.

## A mano

1. Lee en el [CHANGELOG](../CHANGELOG.md) cada versión entre la tuya y la nueva.
2. Crea una rama en tu repo.
3. Cambia las dos líneas con estos comandos:

```
TAG=$(gh api repos/zCanek/agent-kit/tags --jq '.[].name' | sort -V | tail -n 1)
SHA=$(gh api "repos/zCanek/agent-kit/commits/$TAG" --jq .sha)
export TAG SHA
perl -pi -e 's/(agent-kit\/\.github\/workflows\/agent\.yml@|kit_sha: )[0-9a-f]{40}( # v[0-9.]+)?/$1$ENV{SHA} # $ENV{TAG}/' .github/workflows/agent.yml
```

4. Confirma que `git diff` muestra el mismo SHA en las dos líneas.
5. Haz los cambios adicionales que pida el CHANGELOG.
6. Abre un PR y fusiónalo cuando `kit-sha` y tu CI pasen.

## Desde la versión 1

La versión 2 cambió el ciclo: las propuestas son comentarios en el issue y ya no son PRs. Sigue "Migrating from v1" en el [CHANGELOG](../CHANGELOG.md), y usa `duet_app` donde esa sección dice `duet_bot`. La versión 2.1.0 cambió el nombre de esa entrada.

## Volver a la versión anterior

Revierte el PR de la actualización. El cambio aplica al siguiente evento. Las ejecuciones en curso terminan con la versión con la que empezaron.

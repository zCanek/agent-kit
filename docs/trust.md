# Modelo de confianza

El kit corre con los secretos de cada repo que lo usa. Este documento explica qué impide que un cambio en el kit, un comentario ajeno o el propio agente haga algo que no aprobaste.

## Nadie cambia el kit por ti

Solo el dueño de `zCanek/agent-kit` cambia el kit. La app del agente no está instalada en ese repo, y las reglas de Duet le prohíben escribir en él. El repo es público para que puedas leer lo que corre, y no contiene secretos.

Tu repo fija el kit con el SHA de un commit. Un tag se puede mover a otro commit, pero un SHA no. Por eso un cambio en el kit no llega a tu repo hasta que fusionas el PR que sube ese SHA. El agente no puede fusionarlo ni escribirlo, porque su app no tiene permiso de Workflows. [Actualizar](actualizar.md) explica cómo hacerlo.

## El agente no cambia sus instrucciones

El workflow lee las skills y los scripts del commit fijado del kit, en la carpeta `.agent-kit/`. Nunca los lee de la rama que está trabajando. Un PR del agente no puede cambiar las reglas con las que se revisa.

La revisión de interfaz usa Impeccable, un proyecto de terceros. El kit también lo fija por SHA, y su lanzador compara el binario que descarga con los checksums de ese commit.

## Solo tú apruebas

Un `/aprobar` cuenta si sale de la cuenta del aprobador, escrito a mano o por medio de la app de `duet_app`. Si la propuesta cambió después del comentario, no cuenta. La etiqueta `approved` solo vale cuando la pone la app del agente.

Duet comenta con tu cuenta. El kit no puede distinguir si se lo pediste: de eso dependen las [reglas de Duet](duet-rules.md). Si un `/aprobar` indebido pasara, el agente construiría y fusionaría ese cambio en `main`, pero no podría desplegarlo a producción con el kit. Deja `duet_app` vacío si no aceptas ese riesgo.

## Producción depende de tu llave

El servidor despliega un tag `prod-*` solo si se cumplen estas condiciones:

- Una llave de `/etc/<proyecto>/allowed_signers` lo firmó.
- Su commit está en `main`.
- Es más nuevo que el último tag desplegado.

Ni la llave ni esa lista están en GitHub. Nadie que solo tenga acceso al repo puede desplegar por esta vía.

Esta protección cubre únicamente los despliegues que pasan por `release.yml`. Si otro servicio publica tu sitio en cada merge a `main`, como Cloudflare Pages o Vercel, cada PR que fusiona el agente se publica sin tu firma.

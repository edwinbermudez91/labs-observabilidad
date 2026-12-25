# 12. Alertmanager y entrega de notificaciones

![12. Alertmanager y entrega de notificaciones](../assets/titulos/guia-12-alertmanager.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 11 · HTTPS TLS](11-https-cert-manager.md) · [13 · Argo CD ➡️](13-argocd.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Enviar alertas de distintas severidades y comprobar el filtrado del receptor.

## Antes de empezar

Requiere Docker y curl. Se ejecuta en local, desde la raíz del repositorio, y no requiere el clúster Kubernetes. El contenedor abre el puerto 19093 únicamente en loopback.

Confirma que Docker acepta conexiones con `docker info`. Revisa `docker ps --filter name=lab12` y limpia una ejecución previa si encuentras contenedores con esos nombres.

## Arquitectura

```mermaid
flowchart LR
    A["Alerta crítica · PagosApiHighErrorRate"] --> C["Alertmanager · 127.0.0.1:19093"]
    B["Alerta warning · PruebaWarning"] --> C
    C -->|"ruta critical"| D["Receptor local"]
    C -.->|"warning silenciado"| E["Sin notificación"]

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
```

Configuración: [alertmanager.yml](../laboratorios/12-alertmanager/alertmanager.yml). Receptor: [receptor.py](../laboratorios/12-alertmanager/receptor.py).

## Paso 1 · Crear Alertmanager y el receptor

```bash
laboratorios/12-alertmanager/ejecutar.sh
```

El script inicia ambos contenedores, espera a que Alertmanager esté listo y envía dos alertas de prueba.

## Resultado esperado

El registro del receptor muestra `PagosApiHighErrorRate`. La línea `PruebaWarning` debe estar ausente. El script devuelve código cero solo si la alerta crítica llegó y el warning quedó filtrado. Si falla, consulta `docker logs lab12-am` y `docker logs lab12-receptor`.

## Limpieza

Elimina los contenedores y la red creados por el ejercicio.

```bash
docker rm -f lab12-am lab12-receptor
docker network rm lab12
```

[Siguiente: Argo CD](13-argocd.md) · [Índice](../README.md)

[Documentación oficial de Alertmanager](https://prometheus.io/docs/alerting/latest/configuration/).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 11 · HTTPS TLS](11-https-cert-manager.md) · [13 · Argo CD ➡️](13-argocd.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

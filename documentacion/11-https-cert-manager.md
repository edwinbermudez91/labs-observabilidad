# 11. HTTPS con cert-manager y Gateway API

![11. HTTPS con cert-manager y Gateway API](../assets/titulos/guia-11-https-cert-manager.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 10 · SLOs SRE](10-sre-slos-burn-rate.md) · [12 · Alertmanager ➡️](12-alertmanager.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Obtener un certificado de una CA de laboratorio y comprobar que Grafana responde por HTTPS a través de Gateway API.

Completa la [preparación del entorno](00-preparacion-entorno.md) y confirma el kubeconfig en cada terminal nueva antes de aplicar recursos.

## Antes de empezar

Completa los labs 04 y 06. Requiere cert-manager 1.21.3 y Gateway API en un clúster de prueba. La CA es efímera y el certificado no es de confianza pública. Ejecuta los comandos desde la raíz del repositorio.

## Arquitectura

```mermaid
flowchart LR
    A["cert-manager"] -->|"emite certificado"| B["Secret TLS en monitoring"]
    B --> C["Listener HTTPS del Gateway"]
    D["pagos-api · verificador"] -->|"SNI grafana.labs.iximiuz"| C
    C -->|"HTTPRoute"| E["Service de Grafana"]
    E -->|"HTTP 200 · salud OK"| D

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
```

## Paso 1 · Instalar el emisor y configurar HTTPS

```bash
laboratorios/11-https-cert-manager/instalar.sh
```

El script instala cert-manager, emite la CA de laboratorio y configura Gateway. Espera a que el certificado esté listo antes de verificar.

## Paso 2 · Verificar nombre, CA y servicio

```bash
laboratorios/11-https-cert-manager/verificar.sh
```

**Resultado esperado** — `Grafana HTTPS OK. CA, nombre TLS y salud de la base de datos verificados.` Un error de certificado suele indicar que el Secret todavía no existe, el nombre TLS no coincide o el certificado fue emitido por otra CA.

Para repetir desde Kind desechable, ejecuta `make smoke-https` tras `make install`.

## Limpieza

Quita el listener `lab11-https` del Gateway, elimina los recursos de Certificate e Issuer del laboratorio y sus Secrets, y borra los archivos locales `lab11.crt` y `lab11.key`. Confirma que el listener HTTP original continúa disponible. La clave privada de la CA debe permanecer local y no compartirse.

[Siguiente: Alertmanager](12-alertmanager.md) · [Índice](../README.md)

[Referencia oficial de Gateway y cert-manager](https://cert-manager.io/docs/usage/gateway/).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 10 · SLOs SRE](10-sre-slos-burn-rate.md) · [12 · Alertmanager ➡️](12-alertmanager.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

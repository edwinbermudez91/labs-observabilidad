# Proyecto integrador A · Plataforma TLS con GitOps

![Proyecto integrador A · Plataforma TLS con GitOps](../assets/titulos/guia-proyecto-integrador-a-plataforma-tls-gitops.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 18 · OpenCost](18-opencost.md) · [Proyecto B · GameDay ➡️](16-gameday.md#gameday-integrado-pedido-fallido-en-checkout) · [Proyecto C · Thanos HA](proyecto-integrador-c-thanos-minio.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Resultado** — Una aplicación se despliega desde Git con Argo CD y Grafana se sirve por HTTPS a través de Gateway API y un certificado de laboratorio.

## Alcance y prerrequisitos

Este proyecto integra los [labs 11](11-https-cert-manager.md) y [13](13-argocd.md). Requiere un clúster de prueba con los labs 02, 04 y 06, cert-manager, Argo CD, Gateway API habilitada y un repositorio Git accesible por Argo CD. El despliegue combinado no está preinstalado por `make install`.

Usa un clúster dedicado. No guardes tokens, claves privadas ni secretos en Git.

## Arquitectura

```mermaid
flowchart LR
    A["Rama de práctica"] -->|"manifiestos declarativos"| B["Argo CD Application"]
    B --> C["Deployment pagos-api"]
    D["cert-manager · Issuer local"] -->|"emite TLS"| E["Secret TLS"]
    E --> F["Gateway API · HTTPS"]
    G["Navegador / verificador"] -->|"SNI grafana.labs.iximiuz"| F
    F --> H["HTTPRoute"]
    H --> I["Grafana"]
    B -.->|"selfHeal"| C

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
    linkStyle 7 stroke:#ec4899,stroke-width:3px
```

## Paso 1 · Publicar una rama de laboratorio

Usa un fork o repositorio de práctica. Asegúrate de que contiene `manifiestos/lab-06-red-metrics`. Crea una rama como `proyecto-a` y confirma que Argo CD puede leerla. Nunca uses la rama protegida principal para editar recursos durante la demostración.

## Paso 2 · Desplegar la base

Sigue los prerrequisitos de los labs 02, 04 y 06. Comprueba dos réplicas de pagos-api, la salud de Grafana y que `monitoring-gateway` esté Programmed.

## Paso 3 · Habilitar HTTPS local

Ejecuta el Lab 11:

```bash
laboratorios/11-https-cert-manager/instalar.sh
laboratorios/11-https-cert-manager/verificar.sh
```

Resultado esperado:

```text
Grafana HTTPS OK. CA, nombre TLS y salud de la base de datos verificados.
```

El certificado está firmado por una CA efímera del laboratorio y solo es confiable dentro del ejercicio.

## Paso 4 · Conectar Argo CD a la rama

Define el URL y la rama de práctica antes de ejecutar el Lab 13:

```bash
export LAB13_REPO='https://github.com/USUARIO/REPOSITORIO.git'
export LAB13_REF='proyecto-a'
laboratorios/13-argocd/instalar.sh
kubectl -n argocd get application lab13-pagos
```

La aplicación debe reconciliarse a `Synced` y `Healthy`. Cambia en Git las réplicas a tres, espera el estado saludable y verifica el Deployment. Escálalo manualmente a una réplica y observa que `selfHeal` restaura las tres.

## Criterios de aceptación

- [ ] HTTPS responde con certificado válido para el nombre del laboratorio y Grafana saludable.
- [ ] Argo CD apunta a la rama del proyecto y muestra `Synced Healthy`.
- [ ] La edición de Git cambia las réplicas deseadas.
- [ ] Una desviación manual se corrige mediante selfHeal.
- [ ] El estudiante explica por qué la CA no es pública y por qué los secretos no viven en Git.

## Evidencia

Registra el resultado del verificador HTTPS, el estado de la Application y la transición de réplicas. Elimina URL privados, tokens y datos de clúster de las capturas.

## Limpieza

Revierte la edición de réplicas en Git. Espera la reconciliación. Elimina la Application sin finalizer en cascada, conserva la base si vas a seguir con otros labs, y retira el listener TLS, Certificate, Issuer y Secrets siguiendo la limpieza del Lab 11.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 18 · OpenCost](18-opencost.md) · [Proyecto B · GameDay ➡️](16-gameday.md#gameday-integrado-pedido-fallido-en-checkout) · [Proyecto C · Thanos HA](proyecto-integrador-c-thanos-minio.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

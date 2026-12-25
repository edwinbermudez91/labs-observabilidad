# 13. GitOps con Argo CD

![13. GitOps con Argo CD](../assets/titulos/guia-13-argocd.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 12 · Alertmanager](12-alertmanager.md) · [14 · Thanos y MinIO ➡️](14-thanos-minio.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Sincronizar un Deployment desde Git y observar la autorreparación de Argo CD.

## Antes de empezar

Requiere Argo CD instalado en el namespace `argocd`, el Lab 06 y un repositorio público o accesible por Argo CD que contenga la carpeta `manifiestos/lab-06-red-metrics`. Haz el ejercicio en un clúster aislado, usa una rama de práctica y no incluyas secretos en Git. El script aplica una Application al clúster actual.

```bash
export LAB13_REPO='https://github.com/USUARIO/REPOSITORIO.git'
export LAB13_REF='rama-de-practica'
printf 'Repositorio %s, revisión %s\n' "$LAB13_REPO" "$LAB13_REF"
```

Reemplaza ambos valores por el URL y la rama que contienen tus manifiestos.

Si la rama requiere autenticación y Argo CD no tiene acceso de solo lectura, configura un repositorio de prueba público para este ejercicio o registra las credenciales en Argo CD según la guía oficial. Nunca introduzcas tokens en la URL, el manifiesto ni el historial de Git.

## Arquitectura

```mermaid
flowchart LR
    A["Rama de práctica en Git"] -->|"source.path"| B["Application · lab13-pagos"]
    B -->|"sincroniza"| C["Deployment · demo-app"]
    D["Cambio manual de réplicas"] --> C
    E["Auto-sync + selfHeal"] -->|"restaura estado de Git"| C

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
```

## Paso 1 · Crear la Application

```bash
laboratorios/13-argocd/instalar.sh
```

El script imprime el estado inicial de sincronización, que puede ser `OutOfSync` durante la reconciliación. Consulta el estado hasta que aparezcan `Synced Healthy`:

```bash
kubectl -n argocd get application lab13-pagos
```

## Paso 2 · Observar la reconciliación

En Git, cambia réplicas a tres y sube ese cambio a la rama elegida. Espera hasta que Argo CD informe `Synced Healthy` y comprueba el Deployment:

```bash
kubectl -n demo-app get deployment pagos-api
```

Escala manualmente a una réplica con `kubectl -n demo-app scale deployment/pagos-api --replicas=1`. Con `selfHeal` activo, Argo CD debe devolverlo a tres. No pases a limpieza hasta completar la restauración.

## Limpieza

Revierte el cambio de tres réplicas en Git y espera a que Argo CD restaure el estado base. Elimina la Application sin finalizer de eliminación en cascada, para conservar el Deployment del Lab 06.

[Siguiente: Thanos](14-thanos-minio.md) · [Índice](../README.md)

[Documentación oficial de sincronización automática](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 12 · Alertmanager](12-alertmanager.md) · [14 · Thanos y MinIO ➡️](14-thanos-minio.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

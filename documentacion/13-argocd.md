# 13. GitOps con Argo CD

Requiere Argo CD en `argocd` y el Lab 06. Publica los manifiestos del laboratorio en un repositorio accesible por Argo CD. Usa una rama de ejercicio y un clúster aislado.

```bash
laboratorios/13-argocd/instalar.sh
```

Espera Synced y Healthy. Cambia las réplicas a tres en Git y verifica la reconciliación. Escala manualmente a una réplica y observa que Argo CD restaura tres. Revierte el cambio en Git al terminar y elimina la Application sin añadir un finalizer de eliminación en cascada.

[Referencia de sincronización](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/).

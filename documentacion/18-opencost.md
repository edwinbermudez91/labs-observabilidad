# 18. FinOps con OpenCost

Requiere Prometheus con métricas de kubelet, kube-state-metrics y node-exporter. En Kind con las políticas del repositorio, permite que los pods de OpenCost consulten Prometheus:

[politica.yaml](../laboratorios/18-opencost/politica.yaml)

El instalador aplica la política, instala OpenCost y abre el port-forward con el endpoint de la pila existente.

```bash
laboratorios/18-opencost/instalar.sh
```

En otra terminal, consulta la API:

```bash
laboratorios/18-opencost/verificar.sh
```

Compara `cpuCost` y `ramCost` por namespace. Si faltan muestras, espera varios ciclos y comprueba en Prometheus que existe `container_cpu_usage_seconds_total`. Los resultados en Kind son estimaciones a partir de precios configurados. Para limpiar ejecuta `helm uninstall lab18 -n opencost` y elimina la política `lab18-opencost`.

[Instalación Helm](https://opencost.io/docs/installation/helm/) · [API de asignación](https://opencost.io/docs/integrations/api/).

# 18. FinOps con OpenCost

Requiere Prometheus con métricas de kubelet, kube-state-metrics y node-exporter. En Kind con las políticas del repositorio, permite que los pods de OpenCost consulten Prometheus:

[politica.yaml](../laboratorios/18-opencost/politica.yaml)

El instalador aplica la política, instala OpenCost 2.5.36 con su ServiceMonitor y abre el port-forward con el endpoint de la pila existente.

```bash
laboratorios/18-opencost/instalar.sh
```

En otra terminal, consulta la API:

```bash
laboratorios/18-opencost/verificar.sh
```

Compara `cpuCost` y `ramCost` por namespace. Si faltan muestras, espera varios ciclos y comprueba en Prometheus que existe `container_cpu_usage_seconds_total`. El instalador usa tarifas simuladas de 0.04 por núcleo-hora y 0.005 por GiB-hora. En un clúster recién instalado espera varios minutos de scraping. Un coste pequeño puede redondearse a cero. Si el nodo no tiene tipo de instancia en Kind, puedes etiquetarlo con `node.kubernetes.io/instance-type=kind-local` para identificar las métricas de precio. Los importes son estimaciones de laboratorio. Para limpiar ejecuta `helm uninstall lab18 -n opencost` y elimina la política `lab18-opencost`.

[Instalación Helm](https://opencost.io/docs/installation/helm/) · [API de asignación](https://opencost.io/docs/integrations/api/).

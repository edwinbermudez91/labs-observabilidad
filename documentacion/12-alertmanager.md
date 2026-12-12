# 12. Alertmanager y entrega de notificaciones

Requiere Docker y curl. Usa una instancia local temporal para practicar agrupación y enrutamiento con un receptor propio. La configuración está versionada junto al receptor.

[alertmanager.yml](../laboratorios/12-alertmanager/alertmanager.yml)

El receptor está en este archivo.

[receptor.py](../laboratorios/12-alertmanager/receptor.py)

Desde la raíz del repositorio ejecuta:

```bash
laboratorios/12-alertmanager/ejecutar.sh
```

Tras dos segundos debe llegar solo PagosApiHighErrorRate. Para limpiar ejecuta `docker rm -f lab12-am lab12-receptor` y `docker network rm lab12`.

[Referencia de configuración](https://prometheus.io/docs/alerting/latest/configuration/).

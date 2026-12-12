# 17. Profiling continuo con Grafana Pyroscope

Requiere Docker y Python en el host. Ejecuta el servidor local y prepara un entorno virtual en un directorio temporal.

```bash
laboratorios/17-pyroscope/instalar.sh
```

La carga de CPU está incluida.

[lab17.py](../laboratorios/17-pyroscope/lab17.py)

Ejecuta `laboratorios/17-pyroscope/perfilar.sh`. En `http://127.0.0.1:14040` selecciona la aplicación y busca `calcular` en el perfil de CPU. Repite cambiando la mitad del tiempo de cómputo por pausas y compara ambos intervalos. Para explorar desde Grafana configura el datasource Pyroscope con una URL alcanzable desde su contenedor. Limpia con `docker stop lab17-pyroscope`.

[SDK Python](https://grafana.com/docs/pyroscope/latest/configure-client/language-sdks/python/) · [Datasource](https://grafana.com/docs/grafana/latest/datasources/pyroscope/configure/).

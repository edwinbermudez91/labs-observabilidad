# 15. Instrumentar Python y Java con OpenTelemetry

Requiere el Lab 08, Python 3.12, JDK 21 y un agente Java de OpenTelemetry descargado desde sus publicaciones oficiales. Abre el Collector en loopback:

```bash
laboratorios/15-otel-python-java/collector.sh
```

En otra terminal arranca el servidor incluido con el [agente Java 2.26.1](https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/tag/v2.26.1).

```bash
OTEL_JAVA_AGENT=/ruta/al/opentelemetry-javaagent.jar laboratorios/15-otel-python-java/servidor.sh
```

En una tercera terminal ejecuta el cliente. El script comprueba HTTP 204 e imprime el ID de la traza. Las dependencias directas de Python están fijadas en el directorio del laboratorio.

```bash
laboratorios/15-otel-python-java/cliente.sh
```

Busca ese ID en Grafana Explore con el datasource Tempo. Comprueba que aparezcan `lab15-python` y `lab15-java` en una única traza. Detén Java y el port-forward al terminar.

[Instrumentación de Python](https://opentelemetry.io/docs/zero-code/python/) · [Agente Java](https://opentelemetry.io/docs/zero-code/java/agent/).

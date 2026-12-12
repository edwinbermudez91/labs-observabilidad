# 15. Instrumentar Python y Java con OpenTelemetry

Requiere el Lab 08, Python 3.12, JDK 21 y un agente Java de OpenTelemetry descargado desde sus publicaciones oficiales. Abre el Collector en loopback:

```bash
laboratorios/15-otel-python-java/collector.sh
```

En otra terminal prepara el entorno Python y genera una traza mediante una llamada HTTP.

```bash
laboratorios/15-otel-python-java/cliente.sh
```

Antes de ejecutar la última llamada, arranca el servidor incluido en otra terminal:

[Lab15.java](../laboratorios/15-otel-python-java/Lab15.java)

```bash
OTEL_JAVA_AGENT=/ruta/al/opentelemetry-javaagent.jar laboratorios/15-otel-python-java/servidor.sh
```

Verifica HTTP 204 y busca en Tempo spans de los dos servicios con un ID de traza común. Detén Java y el port-forward al terminar. Usa un directorio temporal para el agente, la aplicación y el entorno virtual.

[Instrumentación de Python](https://opentelemetry.io/docs/zero-code/python/) · [Agente Java](https://opentelemetry.io/docs/zero-code/java/agent/).

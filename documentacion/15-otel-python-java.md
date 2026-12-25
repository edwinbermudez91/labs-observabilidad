# 15. Instrumentar Python y Java con OpenTelemetry

![15. Instrumentar Python y Java con OpenTelemetry](../assets/titulos/guia-15-otel-python-java.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 14 · Thanos y MinIO](14-thanos-minio.md) · [16 · GameDay ➡️](16-gameday.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Seguir una solicitud desde Python a Java y localizar ambos servicios en una misma traza.

## Antes de empezar

Requiere el Lab 08, Python 3.12, JDK 21 y el agente Java de OpenTelemetry 2.26.1. Se necesitan tres terminales. Ejecuta desde la raíz del repositorio.

Abre las tres terminales desde el clon. Antes de iniciar Collector, confirma el kubeconfig del clúster. En cada terminal anota qué proceso debe permanecer activo y detén el port-forward al cerrar el ejercicio.

## Arquitectura

```mermaid
sequenceDiagram
    participant U as Cliente Python
    participant P as Servidor Python
    participant J as Servidor Java
    participant O as Collector OTLP
    participant T as Tempo
    U->>P: HTTP con contexto de traza
    P->>J: Llamada HTTP instrumentada
    P-->>U: HTTP 204
    P->>O: Exporta spans
    J->>O: Exporta spans
    O->>T: OTLP
```

## Paso 1 · Abrir el Collector

```bash
laboratorios/15-otel-python-java/collector.sh
```

Mantén abierta la primera terminal. En otra terminal, arranca el servidor incluido con el [agente Java 2.26.1](https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/tag/v2.26.1).

```bash
OTEL_JAVA_AGENT=/ruta/al/opentelemetry-javaagent.jar laboratorios/15-otel-python-java/servidor.sh
```

La variable debe apuntar al JAR descargado. En una tercera terminal ejecuta el cliente:

```bash
laboratorios/15-otel-python-java/cliente.sh
```

El cliente debe imprimir `trace_id=` seguido de 32 caracteres hexadecimales. Anota el ID. Busca la traza en Grafana Explore con el datasource Tempo y comprueba que aparecen `lab15-python` y `lab15-java` dentro de la misma traza. Si solo aparece un servicio, comprueba el endpoint OTLP del Collector y los logs de ambos procesos.

## Limpieza

Detén cliente, servidor Java y el port-forward de Collector con Ctrl+C. La ejecución crea un entorno virtual local dentro de la carpeta del lab. Elimínalo al finalizar si ya no lo necesitas.

[Siguiente: GameDay](16-gameday.md) · [Índice](../README.md)

[Instrumentación de Python](https://opentelemetry.io/docs/zero-code/python/) · [Agente Java](https://opentelemetry.io/docs/zero-code/java/agent/).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 14 · Thanos y MinIO](14-thanos-minio.md) · [16 · GameDay ➡️](16-gameday.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

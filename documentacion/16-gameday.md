# 16. Observability GameDay

![16. Observability GameDay](../assets/titulos/guia-16-gameday.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 15 · OTel Python/Java](15-otel-python-java.md) · [17 · Pyroscope ➡️](17-pyroscope.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Diagnosticar tres incidentes con señales distintas, explicar su causa y demostrar recuperación.

## Antes de empezar

Requiere el clúster Kind con los labs 06 a 10. Participan una persona facilitadora y otra que diagnostica. Reserva diez minutos por incidente. La persona facilitadora conserva las causas esperadas. Los escenarios son ejercicios independientes, no un único incidente compuesto.

## Flujo del ejercicio

```mermaid
flowchart LR
    A["Facilitador activa el incidente"] --> B["Estudiante identifica la primera señal"]
    B --> C["Formula hipótesis"]
    C --> D["Contrasta métrica, log, traza o flujo"]
    D --> E{"¿Halló la causa?"}
    E -->|"Sí"| F["Aplica recuperación"]
    F --> G["Verifica señales saludables"]
    E -->|"No"| B

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
```

Registra hora de inicio, señal, hipótesis, evidencia, causa y prueba de recuperación. Inicia sin revelar la columna de recuperación.

## Escenarios

### GameDay integrado: pedido fallido en checkout

[⬅️ Proyecto A · TLS + GitOps](proyecto-integrador-a-plataforma-tls-gitops.md) · [Proyectos integradores](../README.md#proyectos-integradores) · [Proyecto C · Thanos HA ➡️](proyecto-integrador-c-thanos-minio.md)

**Objetivo** — En diez minutos, conectar una alerta de errores con el log de la solicitud y su traza. Una persona facilita y conserva la causa. La persona estudiante no lee la secuencia de pistas hasta solicitarlas.

#### Preparación del facilitador

Confirma el kubeconfig Kind y las señales de los labs 06–08. En una terminal dedicada, genera un lote de errores:

```bash
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
scripts/carga.sh errores
```

El modo de error envía 120 solicitudes y tarda aproximadamente dos minutos. En otra terminal con el mismo kubeconfig, genera además las trazas del checkout:

```bash
kubectl apply -f manifiestos/lab-08-otel-tempo/04-checkout-trace-generator.yaml
kubectl -n demo-app logs -f job/checkout-trace-generator
```

El Job imprime identificadores de solicitudes con `status=500`. Anota uno para encontrar el evento correspondiente. Las solicitudes de `scripts/carga.sh` generan logs, pero no exportan trazas a Tempo. Si el Job de una ejecución anterior sigue presente, espera su eliminación automática o elimina ese Job terminado antes de crearlo nuevamente. Anuncia que se investigan pedidos fallidos.

#### Guion cronometrado para el estudiante

| Tiempo | Tarea | Criterio de avance |
|---|---|---|
| 0–2 min | Encuentra en Prometheus o Grafana la señal que demuestra impacto. | Identifica proporción 5xx creciente o alerta de tasa de errores. |
| 2–5 min | Busca en Loki el identificador de una solicitud fallida del Job. | Observa `status=500`, `msg=db_connection_timeout simulated` y el mismo `trace_id` del Job. |
| 5–8 min | Busca el ID en Tempo y sigue la cascada. | Identifica el span `SELECT orders FROM postgres` con estado de error. |
| 8–10 min | Presenta causa, evidencia y recuperación. | Correlaciona métrica, log y traza, después ejecuta carga normal y espera que baje la señal. |

Consultas para iniciar la investigación:

```promql
sum(rate(pagos_http_requests_total{service="pagos-api",status=~"5.."}[1m]))
/
clamp_min(sum(rate(pagos_http_requests_total{service="pagos-api"}[1m])), 0.001)
```

```logql
{namespace="demo-app", app="pagos-api"} | json | status = 500
```

En Grafana Explore abre Tempo y pega el `trace_id` extraído del log.

#### Notas para el facilitador

La causa simulada aparece literalmente en el log: `db_connection_timeout simulated`. La traza tiene raíz `POST /checkout`, llamada `GET /orders` y span descendiente `SELECT orders FROM postgres`. PostgreSQL es simulado. La alerta de reglas RED puede necesitar la condición `for: 1m` después de ventana de scrape y evaluación. No prometas un tiempo exacto de firing.

**Rúbrica** — 1 punto por cada señal correctamente encontrada, 1 por explicar el `trace_id` compartido, 1 por diferenciar simulación de dependencia real y 1 por comprobar recuperación. Meta: 5/5.

| Escenario | Activación | Diagnóstico | Recuperación |
|---|---|---|---|
| Fallos HTTP | Ejecuta `scripts/carga.sh errores` con el kubeconfig de Kind | Revisa ratio 5xx, alerta RED y registros JSON en Loki | Deja terminar la carga, ejecuta carga normal y espera la resolución de la alerta |
| Latencia alta | Ejecuta `scripts/carga.sh latencia` | Contrasta P95, 5xx y `latency_ms` en los logs | Ejecuta carga normal y comprueba el P95 tras una ventana de cálculo |
| Bloqueo de salida hacia Tempo | Aplica la política temporal de abajo y ejecuta `make smoke` | Contrasta logs presentes con trazas ausentes, reintentos OTLP y descartes en Hubble | Retira la política y repite `make smoke` |

[bloqueo.yaml](../laboratorios/16-gameday/bloqueo.yaml)

Desde la raíz, ejecuta `laboratorios/16-gameday/escenario.sh` con `errores`, `latencia` o `bloquear-tempo`. Para este último, comprueba los flujos `DROPPED` en Hubble. Recupera con `laboratorios/16-gameday/escenario.sh recuperar-tempo` y verifica una traza nueva con `make smoke`.

## Criterio de cierre

- [ ] Se anotó la primera señal en cada incidente.
- [ ] La hipótesis cita una métrica, log, traza o flujo observable.
- [ ] La recuperación tiene una comprobación posterior.
- [ ] El estado final no deja activa la política temporal.

## Limpieza

Ejecuta la recuperación del escenario activo y comprueba que la política temporal ya no existe. Deja terminar las cargas. No limpies el clúster Kind mientras otros estudiantes lo estén usando.

[Siguiente: Pyroscope](17-pyroscope.md) · [Índice](../README.md)

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 15 · OTel Python/Java](15-otel-python-java.md) · [17 · Pyroscope ➡️](17-pyroscope.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

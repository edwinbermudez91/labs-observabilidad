# 16. Observability GameDay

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
```

Registra hora de inicio, señal, hipótesis, evidencia, causa y prueba de recuperación. Inicia sin revelar la columna de recuperación.

## Escenarios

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

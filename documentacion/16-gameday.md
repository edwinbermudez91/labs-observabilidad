# 16. Observability GameDay

Requiere Kind con los labs 06 a 10. Una persona opera el escenario y otra diagnostica. Asigna diez minutos por incidente. Anota la primera señal, la causa y la comprobación de recuperación.

| Escenario | Activación | Diagnóstico | Recuperación |
|---|---|---|---|
| Fallos HTTP | Ejecuta `scripts/carga.sh errores` con el kubeconfig de Kind | Revisa ratio 5xx, alerta RED y registros JSON en Loki | Deja terminar la carga, ejecuta carga normal y espera la resolución de la alerta |
| Latencia alta | Ejecuta `scripts/carga.sh latencia` | Contrasta P95, 5xx y `latency_ms` en los logs | Ejecuta carga normal y comprueba el P95 tras una ventana de cálculo |
| Bloqueo de salida hacia Tempo | Aplica la política temporal de abajo y ejecuta `make smoke` | Contrasta logs presentes con trazas ausentes, reintentos OTLP y descartes en Hubble | Retira la política y repite `make smoke` |

[bloqueo.yaml](../laboratorios/16-gameday/bloqueo.yaml)

Desde la raíz, ejecuta `laboratorios/16-gameday/escenario.sh` con `errores`, `latencia` o `bloquear-tempo`. Usa el flujo `DROPPED` del Lab 09 para observar el bloqueo durante la exportación. Recupera con `laboratorios/16-gameday/escenario.sh recuperar-tempo` y verifica una traza nueva con `make smoke`.

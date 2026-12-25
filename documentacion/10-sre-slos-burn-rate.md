# 10. Ingeniería SRE: `SLIs`, `SLOs`, `Error Budgets` y Alertas *Burn-Rate*

![10. Ingeniería SRE: SLIs, SLOs, Error Budgets y Alertas *Burn-Rate*](../assets/titulos/guia-10-sre-slos-burn-rate.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 09 · eBPF Hubble/Tetragon](09-ebpf-hubble-tetragon.md) · [11 · HTTPS TLS ➡️](11-https-cert-manager.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

Despertar a un ingeniero a las 3:00 a.m. porque "la CPU subió al 85% durante 1 minuto" causa **fatiga de alertas** si los usuarios siguen comprando sin problemas. En la ingeniería **SRE (Site Reliability Engineering)** solo alertamos cuando **el presupuesto mensual de errores del usuario se está quemando peligrosamente rápido**.

---

## 1. Los 4 Conceptos SRE en 1 Diagrama Memorable

> 🧠 **Cómo recordarlo con la analogía de una Batería Mensual:**
> - **SLI (Indicador):** La medición real (`% de peticiones HTTP exitosas`).
> - **SLO (Objetivo):** Tu promesa interna (`99.9%` en 30 días).
> - **Error Budget (Batería de Errores):** Lo que **sí** puedes fallar al mes sin romper el SLO (`100% - 99.9% = 0.1%` → **1 fallo por cada 1000 solicitudes**).
> - **Burn Rate (Velocidad de Descarga):** `1x` agota la batería justo en 30 días; **`14.4x`** quema el 2% del mes en solo 1 hora (¡Emergencia!).

```mermaid
flowchart LR
    classDef sli fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef slo fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef warn fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef crit fill:#ffebee,stroke:#c62828,stroke-width:2px,color:#b71c1c;

    SLI["📏 1️⃣ SLI - Peticiones OK / Totales"]:::sli
    SLO["🎯 2️⃣ SLO: 99.9% (30 días)"]:::slo
    EB["🔋 3️⃣ Error Budget: 0.1% de solicitudes"]:::slo

    FAST["🔥 Fast Burn (14.4x en 1h + 5m) -> Pager / Guardia"]:::crit
    SLOW["⚠️ Slow Burn (6x en 6h + 30m) -> Ticket Jira/GitHub"]:::warn

    SLI --> SLO --> EB
    EB -->|"Quema 2% en 1h"| FAST
    EB -->|"Quema 5% en 6h"| SLOW

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
```

### ¿Por qué usamos **Doble Ventana** (*Multi-Window*, ej. `1h` **Y** `5m`)?
- Si solo miras `1h`, la alerta **tardaría casi una hora en apagarse** después de arreglar el incidente.
- Al exigir `1h > 14.4x` **AND** `5m > 14.4x`, detectas incendios sostenidos sin falsos positivos y **la alerta se resuelve en 5 minutos** apenas reparas el servicio.

---

## 2. Despliegue Paso a Paso

Requiere el Lab 06. Las reglas usan solicitudes de los últimos 30 días. Con menos historial, el presupuesto es parcial. Sin solicitudes no se calcula disponibilidad. Las equivalencias temporales suponen tráfico constante.

### Antes de empezar

Confirma que pagos-api está desplegado y Prometheus recibe métricas. Ejecuta desde la raíz del repositorio con el kubeconfig del clúster de laboratorio.

```bash
# 1. Aplicar Recording Rules y Alertas Multi-Window Burn-Rate
kubectl apply -f manifiestos/lab-10-sre-slos/01-pagos-slo-rules.yaml

# 2. Aprovisionar el Dashboard SRE de SLO y Error Budget en Grafana (GitOps)
kubectl apply -f manifiestos/lab-10-sre-slos/02-slo-grafana-dashboard.yaml
```

Espera a que Prometheus reconozca las reglas:

```bash
kubectl -n monitoring get prometheusrule pagos-api-slo-burn-rate
```

El recurso debe existir y las reglas estar saludables en la vista **Status → Rules** de Prometheus. Si no aparece, comprueba selector `release: prometheus-stack` y las métricas base del Lab 06.

---

## 3. Simulación de Quema de Presupuesto (*Burn-Rate Test*)

Un SLO de `99.9%` permite `0.1%` de errores (`0.001`). Un **Fast Burn de `14.4x`** se activa cuando la tasa de error supera **`1.44%`** (`14.4 * 0.001 = 0.0144`) simultáneamente en las ventanas de `1h` y `5m`:

```bash
# Enviar mezcla de tráfico con ~5% de fallos (1 fallo cada 20 peticiones -> ~50x Burn Rate)
scripts/carga.sh slo
```

La carga utiliza tráfico sintético y puede activar una alerta. Ejecútala solo en el entorno de práctica.

La prueba dura unos cuatro minutos. La alerta exige que ambas ventanas superen el umbral durante 2 minutos. El tráfico sano previo puede diluir los fallos. Con solo el tráfico de prueba, el presupuesto se agota.

Abre en Grafana el tablero **`Lab 10 - SRE SLO 99.9% y Error Budget (Pagos API)`** y observa en vivo:
1. La **Disponibilidad (1h)** bajando por debajo de `99.9%`.
2. El **Error Budget Mensual Restante** descontándose proporcionalmente.
3. La curva de **Burn Rate** superando `14.4x` y activando **`PagosApiSLOFastBurnCritical`**.

La latencia de cálculo usa ventanas temporales. La alerta puede no activarse si el volumen previo de tráfico sano diluye la proporción o si no hay muestras suficientes. Comprueba ambas ventanas y las reglas en Prometheus antes de cambiar los umbrales.

## Limpieza

Detén la generación de carga si sigue activa. En Kind conserva las reglas y dashboard para los labs siguientes. Al finalizar el recorrido completo, `make clean` elimina el clúster. En clúster aislado, elimina el PrometheusRule y ConfigMap del Lab 10 después de guardar evidencias.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 09 · eBPF Hubble/Tetragon](09-ebpf-hubble-tetragon.md) · [11 · HTTPS TLS ➡️](11-https-cert-manager.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

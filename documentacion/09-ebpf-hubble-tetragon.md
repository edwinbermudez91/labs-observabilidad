# 09. Observabilidad Profunda en el Kernel con eBPF: Cilium Hubble y Tetragon

![09. Observabilidad Profunda en el Kernel con eBPF: Cilium Hubble y Tetragon](../assets/titulos/guia-09-ebpf-hubble-tetragon.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 08 · Trazas OTel/Tempo](08-trazas-otel-tempo.md) · [10 · SLOs SRE ➡️](10-sre-slos-burn-rate.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

A diferencia de los sidecars tradicionales (que consumen memoria en cada Pod y pueden ser evadidos), **eBPF** observa lo que ocurre directamente dentro del **Kernel de Linux** sin modificar tus aplicaciones. En este laboratorio combinarás los dos ojos de Cilium: **Hubble** (visibilidad de red L3/L4/L7) y **Tetragon** (seguridad y ejecución en tiempo real).

---

## 1. Hubble vs Tetragon (Cómo Recordarlos al Instante)

> 🧠 **Analogía del Edificio Seguro:**
> - **🔭 Cilium Hubble = Cámaras de Tráfico y Puertas:** Muestra qué Pod habla con qué Pod, latencias DNS/HTTP y qué paquetes fueron bloqueados (`VERDICT: DROPPED`) por tus `CiliumNetworkPolicy`.
> - **🛡️ Cilium Tetragon = Sensores Internos del Kernel:** Detecta qué binario se ejecutó dentro de un contenedor (`execve`), qué archivo sensible intentó abrir (`/etc/shadow`) y qué llamadas al sistema realizó.

```mermaid
flowchart TB
    classDef app fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef ebpf fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef obs fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;

    subgraph Pods ["📦 Espacio de Usuario (Pods en demo-app y monitoring)"]
        P1["🐍 pagos-api"]:::app
        P2["🕵️ Pod Intruso (prueba Zero-Trust)"]:::app
    end

    subgraph Kernel ["🐧 Kernel de Linux — Programas eBPF sin Sidecars"]
        H_EBPF["🔭 Hooks de Red Cilium (Socket / TC / XDP)"]:::ebpf
        T_EBPF["🛡️ Hooks de Seguridad Tetragon (kprobes / tracepoints)"]:::ebpf
    end

    subgraph Salidas ["📊 Visibilidad y Métricas en Tiempo Real"]
        HUI["🗺️ Hubble UI y CLI (Mapa de Servicios + DROPPED)"]:::obs
        TCLI["📜 Eventos JSON Tetragon (proceso, UID, archivo)"]:::obs
        PROM["🔥 Prometheus (:9965 Hubble / :2112 Tetragon)"]:::obs
    end

    P1 & P2 --> H_EBPF
    P1 & P2 --> T_EBPF
    H_EBPF --> HUI & PROM
    T_EBPF --> TCLI & PROM

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
    linkStyle 7 stroke:#ec4899,stroke-width:3px
```

---

## 2. Despliegue Paso a Paso

### Antes de empezar

Completa los labs 04 y 06. Hubble y Tetragon requieren Cilium y acceso a nodos, por eso esta práctica usa un clúster dedicado. Confirma el contexto y usa permisos de laboratorio.

### Paso 1: Activar Hubble UI, Relay y Métricas OpenMetrics en Cilium
```bash
helm repo add cilium https://helm.cilium.io
helm repo update

# Conserva la versión del chart ya instalado
version=$(helm list -n kube-system --filter '^cilium$' -o json | python3 -c 'import json,sys; print(json.load(sys.stdin)[0]["chart"].split("cilium-",1)[1])')
helm upgrade cilium cilium/cilium --version "${version:?Falta la versión instalada}" \
  --namespace kube-system \
  --reuse-values \
  -f manifiestos/lab-09-ebpf-hubble-tetragon/01-cilium-hubble-values.yaml

kubectl rollout status daemonset/cilium -n kube-system
```

### Paso 2: Exponer Hubble UI vía Gateway API (`ReferenceGrant` Cross-Namespace)
Como `monitoring-gateway` vive en `monitoring` y `hubble-ui` vive en `kube-system`, Gateway API exige un `ReferenceGrant` explícito en `kube-system` para autorizar el enrutamiento cruzado:
```bash
kubectl apply -f manifiestos/lab-09-ebpf-hubble-tetragon/02-hubble-ui-route.yaml
```

### Paso 3: Instalar Cilium Tetragon y Aplicar una `TracingPolicyNamespaced`

El chart publica el puerto `metrics` en el Service de Tetragon. Su ServiceMonitor consulta el puerto 2112 cada 15 segundos. Si anteriormente aplicaste el PodMonitor `tetragon-monitor`, retíralo después de verificar el nuevo destino en Prometheus.
```bash
helm upgrade --install tetragon cilium/tetragon --version 1.8.0 \
  -f manifiestos/lab-09-ebpf-hubble-tetragon/04-tetragon-values.yaml \
  --namespace kube-system

kubectl get servicemonitor -n kube-system tetragon
kubectl rollout status daemonset/tetragon -n kube-system
kubectl apply -f manifiestos/lab-09-ebpf-hubble-tetragon/03-tetragon-policy.yaml
```

**Resultado esperado** — El DaemonSet de Cilium está disponible, Hubble UI queda accesible por su ruta y el DaemonSet de Tetragon está listo. El ServiceMonitor de Tetragon debe aparecer en Prometheus después de uno o dos ciclos de scrape. Revisa `kubectl get pods -n kube-system` y las condiciones de la ruta si falta algún componente.

---

## 3. Pruebas Prácticas de Diagnóstico y Seguridad

### A. Ver en Hubble un Bloqueo Zero-Trust (`DROPPED`)
Lanza un Pod no autorizado en `default` intentando leer las métricas internas de Prometheus en `monitoring`:
```bash
kubectl run -n default intruso --rm -it --restart=Never --image=curlimages/curl:8.10.1 -- \
  curl -m 3 http://prometheus-stack-kube-prom-prometheus.monitoring.svc:9090/metrics || true

# Consultar en Hubble Relay los paquetes bloqueados por política:
# Con la CLI de Hubble instalada, deja abierto en otra terminal:
# kubectl port-forward -n kube-system svc/hubble-relay 4245:80
hubble observe --server localhost:4245 --namespace monitoring --verdict DROPPED --last 10
```

### B. Detectar Lectura de Archivos Sensibles en `demo-app` con Tetragon
Simula una lectura de `/etc/passwd` dentro de `pagos-api` y observa el evento capturado en el kernel:
```bash
kubectl exec -n demo-app deploy/pagos-api -- cat /etc/passwd >/dev/null

kubectl logs -n kube-system -l app.kubernetes.io/name=tetragon -c export-stdout --tail=20 | grep "pagos-api"
```

**Resultado esperado** — La salida de Tetragon contiene un evento de apertura de `/etc/passwd` asociado al proceso del Pod. Esta práctica genera telemetría de seguridad en el nodo. No uses un clúster compartido.

## Limpieza

En la pila acumulativa conserva Cilium y Hubble para los labs siguientes. Elimina la TracingPolicy si terminas en clúster independiente. Retira Tetragon solo si no lo usa otra práctica y restaura los valores previos de Cilium cuando corresponda.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 08 · Trazas OTel/Tempo](08-trazas-otel-tempo.md) · [10 · SLOs SRE ➡️](10-sre-slos-burn-rate.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

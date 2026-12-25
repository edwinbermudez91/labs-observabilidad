# 04. Exposición de Servicios mediante Gateway API y Cilium

![04. Exposición de Servicios mediante Gateway API y Cilium](../assets/titulos/guia-04-exposicion-gateway-api.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 03 · Grafana](03-instalacion-grafana.md) · [05 · Prometheus Linux ➡️](../prometheus-linux/README.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

## Antes de empezar

Requiere Cilium con Gateway API habilitada y los servicios del Lab 02. En Kind, `make install` ya configura Gateway API. Para usar otro clúster, sigue la instalación manual al final de esta guía antes de crear rutas. Ejecuta desde la raíz y comprueba el contexto.

Esta guía técnica explica cómo exponer las interfaces web de Prometheus y Grafana de forma segura al exterior del cluster `labs.iximiuz` utilizando la especificación de **Kubernetes Gateway API** integrada con **Cilium CNI**.

---

## 1. ¿Por qué Gateway API en lugar de Ingress?

El recurso tradicional `Ingress` ha quedado obsoleto para arquitecturas modernas debido a varios problemas de diseño estructural:

| Aspecto | Ingress Tradicional | Kubernetes Gateway API |
| :--- | :--- | :--- |
| **Separación de Roles** | Monolítico. Un solo recurso maneja el balanceador, los certificados y las rutas de las aplicaciones. Provoca conflictos entre administradores de sistemas y desarrolladores. | **Orientado a 3 Roles**. Divide responsabilidades en `GatewayClass` (Infraestructura), `Gateway` (Plataforma / Red del cluster) y `HTTPRoute` (Rutas de aplicación). |
| **Portabilidad** | Dependencia extrema de anotaciones específicas del proveedor (ej. `nginx.ingress.kubernetes.io/...`). No portable entre proveedores de la nube. | Expresividad nativa en la especificación Kubernetes. Parámetros como redirecciones, reescrituras de URL o coincidencia de cabeceras son estándar y no requieren anotaciones propietarias. |
| **Extensibilidad** | Limitada. Forzado a soportar solo HTTP/HTTPS sin una base sólida para protocolos modernos como gRPC, TCP raw o UDP. | Diseñado para el futuro. Soporta de forma nativa `HTTPRoute`, `GRPCRoute`, `TCPRoute`, `UDPRoute` y `TLSRoute`. |

---

## 2. La Arquitectura de Gateway API en Cilium (Modelo de 3 Roles)

Dado que el cluster `labs.iximiuz` utiliza **Cilium CNI**, no necesitamos instalar controladores adicionales (como NGINX Ingress Controller o Traefik). Cilium incorpora un controlador de Gateway API de alto rendimiento basado en **Envoy** y acelerado con **eBPF**:

> 🧠 **Cómo recordar Gateway API + Políticas de Red:**
> - **3 Recursos en cascada:** `GatewayClass (cilium)` → `Gateway (puerto :80)` → `HTTPRoute (hostnames)`.
> - **Ojo con los puertos en NetworkPolicies:** El `Service` de Grafana escucha en `:80`, pero el **Pod real de Grafana escucha en `:3000`** (`CiliumNetworkPolicy` siempre filtra el puerto real del Pod).

```mermaid
flowchart LR
    classDef role1 fill:#f3e5f5,stroke:#6a1b9a,stroke-width:2px,color:#4a148c;
    classDef role2 fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef role3 fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef pod fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;

    USER["🌐 Navegador / SRE"]

    subgraph CiliumGW ["🐝 Cilium Gateway API (Envoy + eBPF)"]
        GC["1️⃣ GatewayClass: cilium"]:::role1
        GW["2️⃣ Gateway: monitoring-gateway (:80)"]:::role2
        RG["3️⃣ HTTPRoute: grafana.labs.iximiuz"]:::role3
        RP["3️⃣ HTTPRoute: prometheus.labs.iximiuz"]:::role3
    end

    subgraph MonNS ["🛡️ Namespace: monitoring (Zero-Trust)"]
        GSVC["Service Grafana (:80)"]:::pod
        GPOD["Pod Grafana (:3000)"]:::pod
        PSVC["Service Prometheus (:9090)"]:::pod
        PPOD["Pod Prometheus (:9090)"]:::pod
    end

    GC -.->|"Aprovisiona Envoy"| GW
    USER -->|"HTTP :80"| GW
    GW --> RG
    GW --> RP
    RG --> GSVC -->|"targetPort 3000"| GPOD
    RP --> PSVC -->|"targetPort 9090"| PPOD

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

### ¿Cómo funciona internamente?
1. El administrador define una clase de puerta de enlace o utiliza la preinstalada de Cilium (`cilium`).
2. Al crear un recurso `Gateway`, el operador de Cilium detecta este recurso y despliega automáticamente un conjunto de pods de **Envoy** optimizados y un servicio asociado de tipo `LoadBalancer`.
3. Cuando el desarrollador aplica un `HTTPRoute`, Cilium actualiza dinámicamente la configuración del Envoy Proxy mediante la API xDS de Envoy, aplicando las reglas de enrutamiento al instante.

---

## 3. Estructura de los Manifiestos Utilizados

### A. La Puerta de Enlace (`gateway.yaml`)
El recurso `Gateway` actúa como el punto físico/lógico de entrada en el cluster. Define qué puertos están abiertos para escuchar tráfico.
* **Clase**: `gatewayClassName: cilium`
* **Puertos**: Escucha en el puerto `80` para tráfico HTTP. (En un entorno de producción, configuraríamos el puerto `443` con certificados TLS integrados en el listener utilizando Secrets).
* **Namespace del Listener**: Permitimos explícitamente que las rutas HTTP provengan de cualquier espacio de nombres o específicamente del namespace `monitoring`.

### B. Las Rutas HTTP (`prometheus-route.yaml` y `grafana-route.yaml`)
El recurso `HTTPRoute` define las reglas de enrutamiento a nivel L7 (Capa de Aplicación).
* **parentRefs**: Especifica qué `Gateway` debe procesar esta ruta (enlazándola con la puerta de enlace de Cilium).
* **hostnames**: El nombre de dominio DNS que el usuario escribe en el navegador, por ejemplo `prometheus.labs.iximiuz` y `grafana.labs.iximiuz`.
* **rules**: Define cómo redirigir el tráfico:
  * Coincidencia de ruta: `/` (`PathPrefix`).
  * **backendRefs**: El destino final del tráfico. Apunta al servicio generado por el release `prometheus-stack` para Prometheus (`prometheus-stack-kube-prom-prometheus` en el puerto `9090`) y para Grafana (`prometheus-stack-grafana` en el puerto `80` → Pod `:3000`).

### Ejecutar y comprobar la ruta

Aplica el Gateway y las rutas desde la raíz:

```bash
kubectl apply -f manifiestos/gateway-api/gateway.yaml
kubectl apply -f manifiestos/gateway-api/prometheus-route.yaml
kubectl apply -f manifiestos/gateway-api/grafana-route.yaml
kubectl -n monitoring get gateway,httproute
```

Comprueba las condiciones. El Gateway debe informar `Programmed=True`; las rutas deben informar `Accepted=True` y `ResolvedRefs=True`.

```bash
kubectl -n monitoring describe gateway monitoring-gateway
kubectl -n monitoring describe httproute grafana-route
```

En el entorno Kind del repositorio, `make smoke` comprueba que Prometheus, Grafana y Hubble responden con HTTP 200 a las peticiones enrutadas desde el clúster. Si la ruta no se acepta, revisa hostname, parentRef y Service de destino antes de continuar.

**Limpieza** — Las rutas son parte de la pila del entorno Kind y las necesitan los labs posteriores. No las elimines en el recorrido acumulativo. Al terminar toda la práctica, `make clean` retira el clúster dedicado. Para un clúster independiente, elimina solo los tres manifiestos creados, tras confirmar que ningún otro ejercicio usa esas rutas.

---

## 4. Habilitación de Gateway API en Cilium (Guía de Referencia)

Si configuras el cluster desde cero, recuerda que la Gateway API requiere instalar las definiciones de recursos estándar de Kubernetes (CRDs) antes de que Cilium las pueda procesar. 

El proceso de aprovisionamiento en el cluster es el siguiente:

```bash
# 1. Instalar los CRDs estándar de Gateway API oficiales de Kubernetes (v1.5.1+)
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.1/standard-install.yaml

# 2. Configurar Cilium para habilitar Gateway API (ejemplo mediante Helm Upgrade de Cilium)
# helm upgrade cilium cilium/cilium --version 1.20.5 \
#   --namespace kube-system \
#   --reuse-values \
#   --set gatewayAPI.enabled=true
# kubectl rollout restart deployment/cilium-operator -n kube-system
```

Una vez que Cilium tiene activada la compatibilidad, gestionará de forma transparente los manifiestos que definiremos a continuación en la carpeta de `manifiestos/gateway-api/`.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 03 · Grafana](03-instalacion-grafana.md) · [05 · Prometheus Linux ➡️](../prometheus-linux/README.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

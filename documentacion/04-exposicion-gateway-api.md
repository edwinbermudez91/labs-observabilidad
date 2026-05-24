# 04. Exposición de Servicios mediante Gateway API y Cilium

Esta guía técnica explica cómo exponer las interfaces web de Prometheus y Grafana de forma segura al exterior del cluster `labs.iximuiz` utilizando la especificación de **Kubernetes Gateway API** e integrada con **Cilium CNI**.

---

## 1. ¿Por qué Gateway API en lugar de Ingress?

El recurso tradicional `Ingress` ha quedado obsoleto para arquitecturas modernas debido a varios problemas de diseño estructural:

| Aspecto | Ingress Tradicional | Kubernetes Gateway API |
| :--- | :--- | :--- |
| **Separación de Roles** | Monolítico. Un solo recurso maneja el balanceador, los certificados y las rutas de las aplicaciones. Provoca conflictos entre administradores de sistemas y desarrolladores. | **Orientado a Roles**. Divide responsabilidades en `GatewayClass` (Infraestructura), `Gateway` (Infraestructura de red de red del cluster) y `HTTPRoute` (Rutas de aplicación). |
| **Portabilidad** | Dependencia extrema de anotaciones específicas del proveedor (ej. `nginx.ingress.kubernetes.io/...`). No portable entre proveedores de la nube. | Expresividad nativa en la especificación Kubernetes. Parámetros como redirecciones, reescrituras de URL o coincidencia de cabeceras son estándar y no requieren anotaciones propietarias. |
| **Extensibilidad** | Limitada. Forzado a soportar solo HTTP/HTTPS sin una base sólida para protocolos modernos como gRPC, TCP raw o UDP. | Diseñado para el futuro. Soporta de forma nativa `HTTPRoute`, `GRPCRoute`, `TCPRoute`, `UDPRoute` y `TLSRoute`. |

---

## 2. La Arquitectura de Gateway API en Cilium

Dado que el cluster `labs.iximuiz` utiliza **Cilium CNI**, no necesitamos instalar controladores adicionales (como NGINX Ingress Controller o Traefik). Cilium incorpora un controlador de Gateway API de ultra alto rendimiento basado en **Envoy** y programado nativamente mediante **eBPF**:

```text
[ Tráfico Externo ] ──► [ LoadBalancer Service ] 
                                │
                                ▼ (Cilium L2 Announce / IP Asignada)
                       [ Envoy Proxy Pods ] (Aprovisionado automáticamente por Cilium)
                                │
                                ▼ (eBPF Fast Path Routing - Omite Iptables)
            ┌───────────────────┴───────────────────┐
            ▼                                       ▼
  [ Grafana Service ]                    [ Prometheus Service ]
  (Puerto TCP 80)                         (Puerto TCP 9090)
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
* **hostnames**: El nombre de dominio DNS que el usuario escribe en el navegador, por ejemplo `prometheus.labs.iximuiz` y `grafana.labs.iximuiz`.
* **rules**: Define cómo redirigir el tráfico:
  * Coincidencia de ruta: `/` (todas las subrutas).
  * **backendRefs**: El destino final del tráfico. Apunta al servicio interno de Kubernetes expuesto por Prometheus Operator (`prometheus-operated` en el puerto `9090`) y Grafana (`prometheus-stack-grafana` en el puerto `80`).

---

## 4. Habilitación de Gateway API en Cilium (Guía de Referencia)

Si configuras el cluster desde cero, recuerda que la Gateway API requiere instalar las definiciones de recursos estándar de Kubernetes (CRDs) antes de que Cilium las pueda procesar. 

El proceso de aprovisionamiento en el cluster es el siguiente:

```bash
# 1. Instalar los CRDs estándar de Gateway API oficiales de Kubernetes (v1.0.0+)
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.0.0/standard-install.yaml

# 2. Configurar Cilium para habilitar Gateway API (ejemplo mediante Helm Upgrade de Cilium)
# helm upgrade cilium cilium/cilium \
#   --namespace kube-system \
#   --reuse-values \
#   --set gatewayAPI.enabled=true
```

Una vez que Cilium tiene activada la compatibilidad, gestionará de forma transparente los manifiestos que definiremos a continuación en la carpeta de `manifiestos/gateway-api/`.

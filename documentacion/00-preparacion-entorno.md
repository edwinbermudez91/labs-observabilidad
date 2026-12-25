# Preparar el entorno de laboratorio

![Preparar el entorno de laboratorio](../assets/titulos/guia-00-preparacion-entorno.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [01 · Arquitectura ➡️](01-introduccion-y-arquitectura.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Elegir una ruta, verificar herramientas y asegurarse de que los comandos se ejecutan en el entorno previsto.

## Rutas disponibles

| Ruta | Uso recomendado | Punto de inicio |
|---|---|---|
| Kind local | Recorrido acumulativo 01–04 y 06–10. Instala la pila base en un clúster dedicado. | Desde la raíz del repositorio, ejecutar `make install`. |
| Kubernetes existente | Prácticas compatibles con un clúster y almacenamiento de laboratorio. | Revisar versiones y prerrequisitos del laboratorio. |
| Linux con systemd | Lab 05, aislado de Kubernetes. | Seguir [Lab 05](../prometheus-linux/README.md). |
| Docker local | Labs 12 y 17. | Seguir las guías respectivas. |

## Requisitos para Kind

Docker debe estar activo y tener asignados al menos 8 GiB para la pila completa.

```bash
python3 --version
docker info
kind version
kubectl version --client
helm version
make --version
```

Compara las versiones con [compatibilidad y diagnóstico](compatibilidad-y-diagnostico.md). Si falta una herramienta, instálala desde su documentación oficial antes de continuar.

## Crear y comprobar el clúster dedicado

Desde la raíz del repositorio:

```bash
make install
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
kubectl config current-context
scripts/cluster.sh check
kubectl get nodes
```

El contexto esperado es `kind-labs-observabilidad`. El comando de comprobación sale sin error cuando identifica el clúster que este repositorio creó. `make install` instala también los componentes base y ejecuta una prueba de integración. La preparación puede tardar varios minutos.

En cada terminal nueva, repite la exportación de `KUBECONFIG`. Antes de ejecutar un comando que cambie recursos, verifica el contexto. Si la comprobación falla, detente y revisa qué contexto está activo.

## Continuar

Empieza por [01 · Introducción y arquitectura](01-introduccion-y-arquitectura.md) o elige una práctica independiente en el [README](../README.md).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [01 · Arquitectura ➡️](01-introduccion-y-arquitectura.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

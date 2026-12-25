# 17. Profiling continuo con Grafana Pyroscope

![17. Profiling continuo con Grafana Pyroscope](../assets/titulos/guia-17-pyroscope.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 16 · GameDay](16-gameday.md) · [18 · OpenCost ➡️](18-opencost.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Localizar una función que consume CPU y comparar el perfil antes y después de reducir trabajo activo.

## Antes de empezar

Requiere Docker y Python en el equipo. Se ejecuta localmente desde la raíz del repositorio. Usa dos ventanas de duración similar para comparar perfiles.

Confirma que Docker responde con `docker info`. Revisa si el contenedor `lab17-pyroscope` ya existe antes de iniciar para evitar mezclar resultados de ejecuciones anteriores.

## Arquitectura

```mermaid
flowchart LR
    A["Proceso Python · lab17.py"] -->|"SDK Pyroscope · perfiles CPU"| B["Servidor local · :14040"]
    C["Estudiante"] -->|"Explora funciones calientes"| B
    A -.->|"Repetir con pausas"| D["Segundo intervalo comparable"]

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
```

## Paso 1 · Iniciar el servidor

```bash
laboratorios/17-pyroscope/instalar.sh
```

El script inicia el servidor local efímero y prepara las dependencias Python en un entorno virtual temporal.

## Paso 2 · Enviar perfiles

[lab17.py](../laboratorios/17-pyroscope/lab17.py)

Ejecuta el perfilador:

```bash
laboratorios/17-pyroscope/perfilar.sh
```

## Paso 3 · Interpretar y comparar

Abre `http://127.0.0.1:14040`, selecciona `lab17.cpu` y localiza `calcular` en el perfil de CPU. Repite la prueba sustituyendo parte del cálculo por pausas y compara intervalos de igual duración. La función debe reducir su proporción de CPU. Si no aparece, confirma que el proceso se ejecutó durante el intervalo seleccionado y que Pyroscope está recibiendo perfiles.

Para Grafana, configura el datasource Pyroscope con una dirección accesible desde el contenedor Grafana.

## Limpieza

Detén el proceso Python y el servidor con Ctrl+C o `docker stop lab17-pyroscope`.

[Siguiente: OpenCost](18-opencost.md) · [Índice](../README.md)

[SDK Python](https://grafana.com/docs/pyroscope/latest/configure-client/language-sdks/python/) · [Datasource](https://grafana.com/docs/grafana/latest/datasources/pyroscope/configure/).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 16 · GameDay](16-gameday.md) · [18 · OpenCost ➡️](18-opencost.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>

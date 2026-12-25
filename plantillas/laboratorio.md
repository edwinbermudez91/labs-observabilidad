# NN. Nombre del laboratorio

**Objetivo** — Una frase que describa qué será capaz de hacer el estudiante.

## Antes de empezar

- **Entorno**: Kind / Kubernetes / Linux / Docker.
- **Requisitos**: herramientas y versiones comprobadas.
- **Dependencias**: labs que deben completarse primero.
- **Directorio**: raíz del repositorio u otra ruta.
- **Duración orientativa**: separar ejecución y esperas.
- **Costo y datos**: indicar recursos consumidos, datos simulados y efectos de limpieza.

## Arquitectura

```mermaid
flowchart LR
    A["Paso 1 · Origen"] -->|"Acción"| B["Paso 2 · Componente"]
    B -->|"Resultado"| C["Paso 3 · Verificación"]

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
```

Numera los nodos según el orden de los pasos. Etiqueta las flechas con la acción. Explica qué recorre el diagrama y señala cualquier componente simulado. Incluye texto alternativo en la explicación para que el flujo también se entienda sin color o lector Mermaid.

## Paso 1 · Título de la acción

Explica qué cambia y por qué. Abre una terminal si hace falta y muestra desde qué carpeta ejecutar el comando.

```bash
comando
```

**Resultado esperado**

```text
salida de referencia
```

Describe qué campos pueden variar y qué condición permite continuar. Si falla, muestra una comprobación concreta.

## Paso 2 · Título de la acción

Repite la estructura de comando, resultado e interpretación para cada paso operativo.

## Verificación

Incluye una comprobación de extremo a extremo con el valor o estado esperado y una alternativa de diagnóstico.

## Prueba adicional

Propón una variación segura y explica qué debe observar el estudiante.

## Evidencia y reflexión

- [ ] Registrar la comprobación principal sin credenciales ni datos personales.
- [ ] Explicar qué demuestra el resultado y qué no demuestra.
- [ ] Responder una pregunta de interpretación.

## Limpieza

Indica el comando para retirar solo los recursos creados por este lab, los datos que elimina y cómo confirmar el estado final.

## Requisitos de esta sesión

Explica cómo confirmar el contexto Kubernetes o el contenedor local, y cómo volver a ejecutarlo sin afectar otros entornos.

## Continúa

[Laboratorio anterior](ruta) · [Índice de laboratorios](../README.md) · [Siguiente laboratorio](ruta)

## Referencias

- [Documentación oficial](URL)

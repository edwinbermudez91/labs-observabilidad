"""Validación ligera de estructura y enlaces relativos de la documentación."""
import re
import sys
from html import unescape
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "documentacion"
LABS = [DOCS / f"{n:02d}-{slug}.md" for n, slug in [
    (1, "introduccion-y-arquitectura"), (2, "instalacion-prometheus"),
    (3, "instalacion-grafana"), (4, "exposicion-gateway-api"),
    (6, "instrumentacion-red-alertas"), (7, "logs-loki-alloy"),
    (8, "trazas-otel-tempo"), (9, "ebpf-hubble-tetragon"),
    (10, "sre-slos-burn-rate"), (11, "https-cert-manager"),
    (12, "alertmanager"), (13, "argocd"), (14, "thanos-minio"),
    (15, "otel-python-java"), (16, "gameday"), (17, "pyroscope"),
    (18, "opencost"),
]]


def anclas_markdown(contenido):
    """Recoge IDs explícitos y fragmentos de encabezados al estilo GitHub."""
    contenido = re.sub(r"(?ms)^\s*```.*?^\s*```[^\n]*", "", contenido)
    anclas = set(re.findall(r"""\bid=["']([^"']+)["']""", contenido))
    repetidos = {}
    for linea in contenido.splitlines():
        match = re.match(r"^\s{0,3}#{1,6}\s+(.+?)\s*#*\s*$", linea)
        if not match:
            continue
        titulo = re.sub(r"<[^>]+>", "", match.group(1))
        titulo = unescape(re.sub(r"`([^\x60]*)`", r"\1", titulo)).lower()
        base = re.sub(r"[^\w\- ]", "", titulo, flags=re.UNICODE).replace(" ", "-")
        numero = repetidos.get(base, 0)
        repetidos[base] = numero + 1
        anclas.add(f"{base}-{numero}" if numero else base)
    return anclas


def enlaces():
    fallos = []
    archivos = [ROOT / "README.md", ROOT / "prometheus-linux/README.md",
                ROOT / "CONTRIBUTING.md", *DOCS.glob("*.md"),
                *(ROOT / ".github/ISSUE_TEMPLATE").glob("*.md"),
                *(ROOT / ".github").glob("*template.md"),
                *(ROOT / "plantillas").glob("*.md")]
    for archivo in archivos:
        texto = archivo.read_text(encoding="utf-8")
        for destino in re.findall(r"\]\(([^)]+)\)", texto):
            if destino.startswith(("http://", "https://", "mailto:")) or destino in {"ruta", "URL"}:
                continue
            partes = urlsplit(destino)
            ruta, ancla = unquote(partes.path), unquote(partes.fragment)
            objetivo = (archivo.parent / ruta).resolve() if ruta else archivo
            if not objetivo.exists():
                fallos.append(f"{archivo.relative_to(ROOT)}: destino inexistente {destino}")
            elif ancla and objetivo.is_file():
                contenido = objetivo.read_text(encoding="utf-8")
                if ancla not in anclas_markdown(contenido):
                    fallos.append(f"{archivo.relative_to(ROOT)}: ancla no encontrada {destino}")
    return fallos


def estructura():
    fallos = []
    for archivo in LABS:
        if not archivo.exists():
            fallos.append(f"Falta guía {archivo.relative_to(ROOT)}")
            continue
        texto = archivo.read_text(encoding="utf-8").lower()
        for seccion in ("antes de empezar", "mermaid", "limpieza"):
            if seccion not in texto:
                fallos.append(f"{archivo.relative_to(ROOT)}: falta {seccion}")
    for extra in (
        DOCS / "00-preparacion-entorno.md",
        ROOT / "prometheus-linux/README.md",
        DOCS / "proyecto-integrador-a-plataforma-tls-gitops.md",
        DOCS / "proyecto-integrador-c-thanos-minio.md",
    ):
        if not extra.exists():
            fallos.append(f"Falta guía {extra.relative_to(ROOT)}")
        elif extra.name != "00-preparacion-entorno.md" and "mermaid" not in extra.read_text(encoding="utf-8").lower():
            fallos.append(f"{extra.relative_to(ROOT)}: falta mermaid")
    if "## catálogo" not in (ROOT / "README.md").read_text(encoding="utf-8").lower():
        fallos.append("README.md: falta el catálogo de laboratorios")
    return fallos


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in {"links", "structure"}:
        raise SystemExit("Uso: python3 scripts/docs.py {links|structure}")
    errores = enlaces() if sys.argv[1] == "links" else estructura()
    if errores:
        print("\n".join(errores), file=sys.stderr)
        raise SystemExit(1)
    print(f"documentación {sys.argv[1]}: OK")

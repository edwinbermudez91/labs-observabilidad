"""Prueba funcional para el Kind de laboratorio creado por Make."""
import contextlib
import json
import re
import subprocess
import time
import urllib.parse
import urllib.request
from pathlib import Path

import yaml


def kubectl(*args, data=None):
    return subprocess.check_output(["kubectl", *args], input=data, text=True, timeout=150)


@contextlib.contextmanager
def forward(service, port):
    args = ["kubectl", "-n", "monitoring", "port-forward", "--address", "127.0.0.1",
            "svc/" + service, ":" + str(port)]
    with subprocess.Popen(args, stdout=subprocess.PIPE, text=True) as proc:
        try:
            line = proc.stdout.readline()
            match = re.search(r"127.0.0.1:(\d+)", line)
            if not match:
                raise RuntimeError(f"No se pudo conectar con {service}")
            yield "http://127.0.0.1:" + match[1]
        finally:
            proc.terminate()


def get(url):
    with urllib.request.urlopen(url, timeout=10) as response:
        return json.load(response)


def esperar(nombre, check):
    for _ in range(36):
        try:
            if check():
                print(nombre, "OK", flush=True)
                return
        except OSError as error:
            print(nombre, error, flush=True)
        time.sleep(5)
    raise RuntimeError(nombre)


def targets():
    active = get(prom + "/api/v1/targets?state=active")["data"]["activeTargets"]
    jobs = [target["labels"]["job"] for target in active if target["health"] == "up"]
    down = [target["labels"]["job"] for target in active if target["health"] != "up"]
    print(len(jobs), "activos. Pendientes", down, flush=True)
    return not down and jobs.count("pagos-api") == 2 and {"tetragon", "hubble-metrics"} <= set(jobs)


def reglas():
    groups = get(prom + "/api/v1/rules")["data"]["groups"]
    rules = [r for g in groups if g["name"].startswith("pagos-api.") for r in g["rules"]]
    return len(rules) == 14 and all(rule["health"] == "ok" for rule in rules)


def grafana():
    archivos = {
        "grafana-sc-dashboard": ["pagos-api-red.json", "pagos-api-slo.json"],
        "grafana-sc-datasources": ["loki-datasource.yaml", "tempo-datasource.yaml"],
    }
    for sidecar, nombres in archivos.items():
        kubectl("exec", "-n", "monitoring", "deploy/prometheus-stack-grafana", "-c", sidecar,
                "--", "python3", "-c", """
import os, sys
from pathlib import Path
for nombre in sys.argv[1:]:
    if not (Path(os.environ["FOLDER"]) / nombre).stat().st_size:
        raise ValueError(nombre)
""", *nombres)


def gateway():
    kubectl("exec", "-i", "-n", "demo-app", "deploy/pagos-api", "--", "python3", "-", data="""
import urllib.request
for app, path in [('prometheus','/-/ready'),('grafana','/api/health'),('hubble','/')]:
    req = urllib.request.Request('http://cilium-gateway-monitoring-gateway.monitoring.svc' + path,
                                 headers={'Host': app + '.labs.iximiuz'})
    with urllib.request.urlopen(req, timeout=8) as response:
        if response.status != 200:
            raise RuntimeError(app)
""")


def generar():
    archivo = Path("manifiestos/lab-08-otel-tempo/04-checkout-trace-generator.yaml")
    config, job = yaml.safe_load_all(archivo.read_text())
    kubectl("apply", "-f", "-", data=json.dumps(config))
    job["metadata"]["generateName"] = job["metadata"].pop("name") + "-"
    nombre = kubectl("create", "-f", "-", "-o", "name", data=json.dumps(job)).strip()
    kubectl("wait", "-n", "demo-app", nombre, "--for=condition=complete", "--timeout=120s")
    logs = kubectl("logs", "-n", "demo-app", nombre)
    return re.findall(r"trace_id=([a-f0-9]{32}) status=500", logs)[-1]


if __name__ == "__main__":
    with forward("prometheus-stack-kube-prom-prometheus", 9090) as prom:
        esperar("Scraping", targets)
        esperar("14 reglas RED y SLO", reglas)
    grafana()
    print("Paneles y fuentes de datos de Grafana OK", flush=True)
    gateway()
    print("Gateway HTTP 200 en las tres rutas", flush=True)
    trace_id = generar()
    query = urllib.parse.urlencode({"query": '{namespace="demo-app",app="pagos-api"} |= "' + trace_id + '"'})
    with forward("loki", 3100) as loki:
        esperar("Log de pagos", lambda: get(loki + "/loki/api/v1/query_range?" + query)["data"]["result"])
    with forward("tempo", 3200) as tempo:
        esperar("Traza de pagos", lambda: get(tempo + "/api/traces/" + trace_id)["batches"])

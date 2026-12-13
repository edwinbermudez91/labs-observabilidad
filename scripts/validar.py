"""Pruebas locales de manifiestos, métricas y trazas de los laboratorios."""
import contextlib
import io
import json
import re
import threading
import unittest
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]


def cargar(nombre):
    archivo, = ROOT.glob("manifiestos/lab-*/" + nombre)
    config = next(d for d in yaml.safe_load_all(archivo.read_text()) if d["kind"] == "ConfigMap")
    codigo, = config["data"].values()
    entorno = {"__name__": "prueba"}
    exec(compile(codigo, str(archivo), "exec"), entorno)
    return entorno


@contextlib.contextmanager
def servidor(handler):
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as http:
        hilo = threading.Thread(target=http.serve_forever)
        hilo.start()
        try:
            yield f"http://127.0.0.1:{http.server_port}"
        finally:
            http.shutdown()
            hilo.join()


class Laboratorios(unittest.TestCase):
    def test_lab06_red_y_scrape(self):
        """Comprueba el contrato declarativo del laboratorio de métricas RED."""
        base = ROOT / "manifiestos/lab-06-red-metrics"
        docs = {}
        for ruta in sorted(base.glob("*.yaml")):
            for documento in yaml.safe_load_all(ruta.read_text()):
                if documento:
                    docs[documento["kind"]] = documento

        deployment = docs["Deployment"]
        container = deployment["spec"]["template"]["spec"]["containers"][0]
        self.assertTrue(deployment["spec"]["replicas"] >= 2)
        self.assertTrue(container["securityContext"]["readOnlyRootFilesystem"])
        self.assertFalse(container["securityContext"]["allowPrivilegeEscalation"])
        self.assertEqual(container["ports"][0]["name"], "http-metrics")

        monitor = docs["ServiceMonitor"]["spec"]
        self.assertEqual(monitor["namespaceSelector"]["matchNames"], ["demo-app"])
        self.assertEqual(monitor["endpoints"][0]["path"], "/metrics")
        self.assertEqual(monitor["endpoints"][0]["interval"], "15s")

        rules = docs["PrometheusRule"]["spec"]["groups"]
        recording = {rule["record"] for group in rules for rule in group["rules"] if "record" in rule}
        self.assertEqual(recording, {
            "service:pagos_http_requests:rate1m",
            "service:pagos_http_errors:ratio_rate1m",
            "service:pagos_http_duration:p95_1m",
        })
        alerts = {rule["alert"] for group in rules for rule in group["rules"] if "alert" in rule}
        self.assertEqual(alerts, {"PagosApiHighErrorRate", "PagosApiHighLatencyP95"})

    def test_lab07_logs_y_correlacion(self):
        """Comprueba retención, recolección y enlace Loki -> Tempo."""
        loki = yaml.safe_load((ROOT / "manifiestos/lab-07-loki-alloy/01-loki-values.yaml").read_text())
        self.assertEqual(loki["deploymentMode"], "SingleBinary")
        self.assertEqual(loki["loki"]["schemaConfig"]["configs"][0]["schema"], "v13")
        self.assertEqual(loki["loki"]["limits_config"]["retention_period"], "168h")
        self.assertTrue(loki["singleBinary"]["persistence"]["enabled"])

        alloy = yaml.safe_load((ROOT / "manifiestos/lab-07-loki-alloy/02-alloy-values.yaml").read_text())
        config = alloy["alloy"]["configMap"]["content"]
        self.assertIn('names = ["demo-app"]', config)
        self.assertIn('url = "http://loki.monitoring.svc.cluster.local:3100/loki/api/v1/push"', config)
        for label in ("namespace", "app", "container", "pod"):
            self.assertIn(f'target_label  = "{label}"', config)
        self.assertNotIn("__meta_kubernetes_pod_uid", config)

        datasource = yaml.safe_load((ROOT / "manifiestos/lab-07-loki-alloy/03-grafana-loki-datasource.yaml").read_text())
        derived = datasource["data"]["loki-datasource.yaml"]
        self.assertIn("datasourceUid: tempo", derived)
        self.assertIn("trace_id", derived)

    def test_manifiestos(self):
        for ruta in (ROOT / "manifiestos").rglob("*.yaml"):
            with self.subTest(ruta=ruta):
                for doc in yaml.safe_load_all(ruta.read_text()):
                    self.assertIsInstance(doc, dict)
                    if doc.get("kind") == "ConfigMap":
                        for clave, valor in doc["data"].items():
                            if clave.endswith(".json"):
                                self.assertTrue(json.loads(valor)["panels"])
                            elif clave.endswith(".yaml"):
                                self.assertIsInstance(yaml.safe_load(valor), dict)

    def test_enlaces(self):
        for ruta in [ROOT / "README.md", ROOT / "prometheus-linux/README.md",
                     *(ROOT / "documentacion").glob("*.md")]:
            for url in re.findall(r'\]\(([^)]+)\)', ruta.read_text()):
                if "://" not in url:
                    self.assertTrue((ruta.parent / url.split("#")[0]).exists(), (ruta, url))

    def test_pagos_y_trazas(self):
        recibidas = []

        class Collector(BaseHTTPRequestHandler):
            def do_POST(self):
                datos = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                recibidas.append(datos["resourceSpans"])
                self.send_response(200)
                self.end_headers()

        api = cargar("01-pagos-api.yaml")
        job = cargar("04-checkout-trace-generator.yaml")
        salida = io.StringIO()
        with servidor(api["Handler"]) as pagos, servidor(Collector) as otel:
            job.update(PAGOS_URL=pagos + "/orders", OTEL_URL=otel + "/v1/traces")
            with contextlib.redirect_stdout(salida):
                job["send_trace"]()
                job["send_trace"](fail=True)
            with urllib.request.urlopen(pagos + "/metrics", timeout=5) as resp:
                metricas = resp.read().decode()
        eventos = [json.loads(s) for s in salida.getvalue().splitlines() if s.startswith("{")]
        self.assertEqual([e["status"] for e in eventos], [200, 500])
        self.assertEqual(len(recibidas), 2)
        for evento, recursos in zip(eventos, recibidas):
            raiz, pedido, db = [s for r in recursos for s in r["scopeSpans"][0]["spans"]]
            self.assertEqual(pedido["parentSpanId"], raiz["spanId"])
            self.assertEqual(db["parentSpanId"], pedido["spanId"])
            for span in (raiz, pedido, db):
                self.assertEqual(span["traceId"], evento["trace_id"])
                self.assertEqual(span["status"]["code"], 2 if evento["status"] == 500 else 1)
            self.assertIn('status="%s"} 1\n' % evento["status"], metricas)
        self.assertIn('le="+Inf"} 2\n', metricas)
        self.assertRegex(metricas, r'pagos_http_request_duration_seconds_count\{[^}]+\} 2\n')


if __name__ == "__main__":
    unittest.main()

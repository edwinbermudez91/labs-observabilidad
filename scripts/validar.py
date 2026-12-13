"""Pruebas locales de manifiestos, métricas y trazas de los laboratorios."""
import contextlib
import io
import json
import os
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

    def test_lab08_otel_tempo(self):
        """Comprueba el pipeline OTLP, persistencia y enlace de trazas."""
        base = ROOT / "manifiestos/lab-08-otel-tempo"
        tempo = yaml.safe_load((base / "01-tempo-values.yaml").read_text())
        self.assertEqual(tempo["tempo"]["retention"], "72h")
        self.assertTrue(tempo["persistence"]["enabled"])
        self.assertEqual(set(tempo["tempo"]["receivers"]["otlp"]["protocols"]), {"grpc", "http"})

        documents = list(yaml.safe_load_all((base / "02-otel-collector.yaml").read_text()))
        config = documents[0]["data"]["otel-collector.yaml"]
        self.assertIn("memory_limiter", config)
        self.assertIn("batch", config)
        self.assertIn("otlp/tempo", config)
        service = next(doc for doc in documents if doc["kind"] == "Service")
        self.assertEqual({port["port"] for port in service["spec"]["ports"]}, {4317, 4318, 8888})

        datasource = yaml.safe_load((base / "03-grafana-tempo-datasource.yaml").read_text())
        content = datasource["data"]["tempo-datasource.yaml"]
        self.assertIn("datasourceUid: loki", content)
        self.assertIn("filterByTraceID: true", content)

    def test_lab09_ebpf_y_hubble(self):
        """Comprueba las métricas Hubble y la política de detección sensible."""
        hubble = yaml.safe_load((ROOT / "manifiestos/lab-09-ebpf-hubble-tetragon/01-cilium-hubble-values.yaml").read_text())
        self.assertTrue(hubble["hubble"]["enabled"])
        self.assertTrue(hubble["hubble"]["relay"]["enabled"])
        self.assertTrue(hubble["hubble"]["metrics"]["serviceMonitor"]["enabled"])
        policy = yaml.safe_load((ROOT / "manifiestos/lab-09-ebpf-hubble-tetragon/03-tetragon-policy.yaml").read_text())
        self.assertEqual(policy["kind"], "TracingPolicyNamespaced")
        values = policy["spec"]["kprobes"][0]["selectors"][0]["matchArgs"][0]["values"]
        self.assertEqual(set(values), {"/etc/passwd", "/etc/shadow"})
        route = list(yaml.safe_load_all((ROOT / "manifiestos/lab-09-ebpf-hubble-tetragon/02-hubble-ui-route.yaml").read_text()))
        self.assertEqual(route[0]["kind"], "ReferenceGrant")
        self.assertEqual(route[1]["kind"], "HTTPRoute")

    def test_lab10_slo_burn_rate(self):
        """Comprueba el SLO 99.9%, presupuesto y ventanas de burn rate."""
        base = ROOT / "manifiestos/lab-10-sre-slos"
        documents = list(yaml.safe_load_all((base / "01-pagos-slo-rules.yaml").read_text()))
        groups = documents[0]["spec"]["groups"]
        recording = {rule["record"] for group in groups for rule in group["rules"] if "record" in rule}
        self.assertIn("slo:pagos_api:error_budget_remaining_ratio", recording)
        expressions = [rule["expr"] for group in groups for rule in group["rules"] if "alert" in rule]
        self.assertTrue(any("14.4" in expr for expr in expressions))
        self.assertTrue(any("6 * 0.001" in expr for expr in expressions))
        alerts = {rule["alert"] for group in groups for rule in group["rules"] if "alert" in rule}
        self.assertEqual(alerts, {"PagosApiSLOFastBurnCritical", "PagosApiSLOSlowBurnWarning"})
        dashboard = yaml.safe_load((base / "02-slo-grafana-dashboard.yaml").read_text())
        self.assertIn("pagos-api-slo.json", dashboard["data"])
        self.assertIn("99.9%", dashboard["data"]["pagos-api-slo.json"])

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
        opener_previo = urllib.request._opener
        urllib.request.install_opener(urllib.request.build_opener(urllib.request.ProxyHandler({})))
        try:
            with servidor(api["Handler"]) as pagos, servidor(Collector) as otel:
                job.update(PAGOS_URL=pagos + "/orders", OTEL_URL=otel + "/v1/traces")
                with contextlib.redirect_stdout(salida):
                    job["send_trace"]()
                    job["send_trace"](fail=True)
                with urllib.request.urlopen(pagos + "/metrics", timeout=5) as resp:
                    metricas = resp.read().decode()
        finally:
            urllib.request.install_opener(opener_previo)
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

    def test_laboratorios_avanzados(self):
        """Comprueba sintaxis YAML y Python de los laboratorios avanzados (11-18)."""
        base = ROOT / "laboratorios"
        yamls = [
            p for p in sorted(base.rglob("*"))
            if p.suffix in {".yaml", ".yml"} and ".venv" not in p.parts
        ]
        self.assertTrue(yamls)
        for ruta in yamls:
            with self.subTest(ruta=ruta):
                docs = [d for d in yaml.safe_load_all(ruta.read_text(encoding="utf-8")) if d is not None]
                self.assertTrue(docs)
                for doc in docs:
                    self.assertIsInstance(doc, dict)

        scripts_py = [
            p for p in sorted(base.rglob("*.py"))
            if ".venv" not in p.parts
        ]
        self.assertTrue(scripts_py)
        for ruta in scripts_py:
            with self.subTest(ruta=ruta):
                compile(ruta.read_text(encoding="utf-8"), str(ruta), "exec")


if __name__ == "__main__":
    unittest.main()

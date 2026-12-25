.DEFAULT_GOAL := help
.PHONY: help validate lint docs-lint docs-links test schemas charts secrets install smoke smoke-https clean doctor clean-artifacts

help:
	@echo "validate: pruebas y charts | docs-lint: estructura documental | docs-links: enlaces locales | doctor: revisar herramientas | install: crear Kind | smoke: probar Kind | clean: eliminar ese Kind"

validate: lint docs-lint docs-links test schemas charts secrets

docs-lint:
	python3 scripts/docs.py structure

docs-links:
	python3 scripts/docs.py links
	python3 -m unittest discover -s tests -p 'test_navegacion.py'

lint:
	shellcheck scripts/*.sh prometheus-linux/install.sh laboratorios/*/*.sh
	yamllint -s manifiestos prometheus-linux tests .github laboratorios
	git diff --check

test:
	python3 scripts/validar.py -v
	promtool check config prometheus-linux/prometheus.yml
	python3 scripts/reglas.py

schemas:
	find manifiestos laboratorios -path '*/.venv' -prune -o -type f -name '*.yaml' ! -name '*values.yaml' -print0 | xargs -0 kubeconform -strict -summary -kubernetes-version 1.34.0 -skip CiliumNetworkPolicy,Gateway,HTTPRoute,ReferenceGrant,TracingPolicyNamespaced,ServiceMonitor,PrometheusRule

charts:
	scripts/charts.sh render

secrets:
	gitleaks dir --redact --no-banner .
	gitleaks git --redact --no-banner .

install:
	scripts/cluster.sh create
	scripts/charts.sh install
	$(MAKE) smoke

smoke:
	scripts/cluster.sh check
	KUBECONFIG="$(CURDIR)/.lab-kind/kubeconfig" python3 scripts/smoke.py

smoke-https:
	scripts/https-kind.sh

clean:
	scripts/cluster.sh delete

doctor:
	@for cmd in python3 docker kind kubectl helm shellcheck yamllint kubeconform gitleaks promtool; do \
		if command -v $$cmd >/dev/null 2>&1; then \
			echo "[OK]   $$cmd"; \
		else \
			echo "[MISS] $$cmd"; \
		fi; \
	done

clean-artifacts:
	rm -rf .lab-kind laboratorios/15-otel-python-java/.venv laboratorios/11-https-cert-manager/lab11.crt

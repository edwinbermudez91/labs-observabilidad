# 11. HTTPS con cert-manager y Gateway API

Requiere el Lab 04 y cert-manager con sus CRD instalados. Usa el dominio de Grafana y una CA local efímera para practicar sin DNS público.

```bash
laboratorios/11-https-cert-manager/instalar.sh
```

En una terminal ejecuta `kubectl -n monitoring port-forward svc/cilium-gateway-monitoring-gateway 8443:443`. Verifica la cadena y el nombre con:

```bash
laboratorios/11-https-cert-manager/verificar.sh
```

Para limpiar, retira solo el listener `lab11-https` con `kubectl -n monitoring edit gateway monitoring-gateway`. Elimina Certificate, Issuer y ambos Secrets del lab. Borra los archivos locales una vez terminada la práctica. El listener HTTP original sigue sirviendo el ejercicio base.

[Referencia de Gateway y cert-manager](https://cert-manager.io/docs/usage/gateway/).

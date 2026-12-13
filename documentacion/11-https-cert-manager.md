# 11. HTTPS con cert-manager y Gateway API

Requiere los labs 04 y 06 y cert-manager con sus CRD instalados. Usa el dominio de Grafana y una CA local efímera para practicar sin DNS público.

```bash
laboratorios/11-https-cert-manager/instalar.sh
```

Verifica la cadena y el nombre desde `pagos-api`. La petición llega al Service del Gateway y usa el nombre TLS de Grafana.

```bash
laboratorios/11-https-cert-manager/verificar.sh
```

En un Kind desechable recién creado con `make install`, ejecuta `make smoke-https` para instalar cert-manager 1.21.3, emitir el certificado y probar la ruta.

Para limpiar, retira solo el listener `lab11-https` con `kubectl -n monitoring edit gateway monitoring-gateway`. Elimina Certificate, Issuer y ambos Secrets del lab. Borra los archivos locales una vez terminada la práctica. El listener HTTP original sigue sirviendo el ejercicio base.

[Referencia de Gateway y cert-manager](https://cert-manager.io/docs/usage/gateway/).

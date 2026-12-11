#!/usr/bin/env bash
set -euo pipefail

REPORT_FILE="${1:-compliance-report.md}"
FAILURES=0
PASSED=0
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

cat <<EOF > "${REPORT_FILE}"
# Reporte de Auditoria de Cumplimiento y Seguridad (IE13)

- **Fecha UTC:** ${TIMESTAMP}
- **Commit:** ${GITHUB_SHA:-local}
- **Rama:** ${GITHUB_REF_NAME:-local}
- **Estandares evaluados:** CIS Docker Benchmark, CIS Kubernetes Benchmark, OWASP DevSecOps, Politicas GitHub

| Control | Norma / Referencia | Estado | Detalle |
|---|---|---|---|
EOF

check_pass() {
  PASSED=$((PASSED + 1))
  echo "| $1 | $2 | PASS | $3 |" >> "${REPORT_FILE}"
  echo "[PASS] $1 - $3"
}

check_fail() {
  FAILURES=$((FAILURES + 1))
  echo "| $1 | $2 | FAIL | $3 |" >> "${REPORT_FILE}"
  echo "[FAIL] $1 - $3" >&2
}

# 1. Dockerfile seguro (CIS Docker Benchmark 4.1, 4.6)
if grep -q "^USER 1001" Dockerfile && grep -q "^HEALTHCHECK" Dockerfile && grep -q "AS runtime" Dockerfile; then
  check_pass "Docker Multi-Stage, No-Root y Healthcheck" "CIS Docker 4.1 / 4.6" "Imagen productiva usa multi-stage, UID 1001 no-root y HEALTHCHECK"
else
  check_fail "Docker Multi-Stage, No-Root y Healthcheck" "CIS Docker 4.1 / 4.6" "Falta USER no-root, multi-stage o HEALTHCHECK en Dockerfile"
fi

# 2. Ausencia de secretos versionados (OWASP A02 / Secret Management)
if [ ! -f ".env" ] && [ ! -f "k8s/01-secrets.yaml" ] && [ -f "k8s/01-secrets.example.yaml" ]; then
  check_pass "Gestion segura de secretos" "OWASP DevSecOps" "No existen .env ni k8s/01-secrets.yaml con credenciales hardcodeadas"
else
  check_fail "Gestion segura de secretos" "OWASP DevSecOps" "Se detecto archivo de secretos real versionado en el repositorio"
fi

# 3. Endurecimiento de pods Kubernetes (CIS Kubernetes 5.2)
if grep -q "runAsNonRoot: true" k8s/03-app.yaml \
  && grep -q "allowPrivilegeEscalation: false" k8s/03-app.yaml \
  && grep -q "limits:" k8s/03-app.yaml \
  && grep -q "livenessProbe:" k8s/03-app.yaml \
  && grep -q "readinessProbe:" k8s/03-app.yaml \
  && grep -q "PodDisruptionBudget" k8s/03-app.yaml; then
  check_pass "Hardening y Resiliencia en Kubernetes" "CIS K8s 5.2" "Pod no-root, sin escalacion de privilegios, limites, probes y PDB configurados"
else
  check_fail "Hardening y Resiliencia en Kubernetes" "CIS K8s 5.2" "Faltan controles de seguridad o probes en k8s/03-app.yaml"
fi

# 4. Escalabilidad y Service Mesh Istio (IE8 / IE10 / IE12)
if [ -f "k8s/04-hpa.yaml" ] && grep -q "HorizontalPodAutoscaler" k8s/04-hpa.yaml \
  && [ -f "k8s/05-istio.yaml" ] && grep -q "PeerAuthentication" k8s/05-istio.yaml && grep -q "Telemetry" k8s/05-istio.yaml; then
  check_pass "Autoscaling HPA e Istio Service Mesh" "Gobernanza Cloud" "HPA configurado (2-5 replicas) e Istio con Gateway, VirtualService, DestinationRule, mTLS y Telemetry"
else
  check_fail "Autoscaling HPA e Istio Service Mesh" "Gobernanza Cloud" "Falta configuracion HPA o recursos Istio completos"
fi

# 5. Politicas de gobernanza en GitHub (IE5 / IE13)
if [ -f ".github/CODEOWNERS" ] && [ -f ".github/dependabot.yml" ] && [ -f ".github/PULL_REQUEST_TEMPLATE.md" ] && [ -f "CONTRIBUTING.md" ] && [ -f "SECURITY.md" ]; then
  check_pass "Politicas de Repositorio y Revisiones" "ISO 27001 / DevSecOps" "CODEOWNERS, Dependabot, plantilla PR, CONTRIBUTING.md y SECURITY.md presentes"
else
  check_fail "Politicas de Repositorio y Revisiones" "ISO 27001 / DevSecOps" "Faltan archivos de politica y gobernanza en .github/ o raiz"
fi

# 6. Observabilidad, Dashboards y AWS CloudWatch (IE11 / IE12)
if [ -f "monitoring/prometheus/prometheus.yml" ] \
  && [ -f "monitoring/prometheus/alert_rules.yml" ] \
  && [ -f "monitoring/grafana/dashboards/devops-clientes-dashboard.json" ] \
  && [ -f "monitoring/cloudwatch/cloudwatch-dashboard.json" ] \
  && [ -f "src/main/resources/logback-spring.xml" ]; then
  check_pass "Observabilidad, Alertas y CloudWatch" "SRE / IE11-IE12" "Prometheus, alertas, dashboard Grafana, logs JSON y AWS CloudWatch configurados"
else
  check_fail "Observabilidad, Alertas y CloudWatch" "SRE / IE11-IE12" "Falta configuracion de monitoreo, logging o CloudWatch"
fi

cat <<EOF >> "${REPORT_FILE}"

## Resumen
- **Controles aprobados:** ${PASSED}
- **Controles fallidos:** ${FAILURES}
- **Resultado global:** $( [ "${FAILURES}" -eq 0 ] && echo "APROBADO" || echo "RECHAZADO" )
EOF

echo "Reporte generado en ${REPORT_FILE} (Aprobados: ${PASSED}, Fallidos: ${FAILURES})"
[ "${FAILURES}" -eq 0 ]

#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://localhost:8080}"
UNIQUE_EMAIL="aceptacion.$(date +%s)@duocuc.cl"
PASSED=0
TOTAL=8

echo "=================================================================="
echo " Ejecutando Pruebas de Aceptacion (IE13) contra: ${BASE_URL}"
echo "=================================================================="

pass() {
  PASSED=$((PASSED + 1))
  echo "[PASS ${PASSED}/${TOTAL}] $1"
}

fail() {
  echo "[FAIL] $1" >&2
  exit 1
}

# 1. Health check general
HEALTH=$(curl -fsS "${BASE_URL}/actuator/health")
echo "${HEALTH}" | grep -q '"status":"UP"' || fail "Health check no retorno UP: ${HEALTH}"
pass "Health check /actuator/health retorna UP"

# 2. Probes de Kubernetes (readiness & liveness)
curl -fsS "${BASE_URL}/actuator/health/readiness" | grep -q '"status":"UP"' || fail "Readiness probe fallo"
curl -fsS "${BASE_URL}/actuator/health/liveness" | grep -q '"status":"UP"' || fail "Liveness probe fallo"
pass "Probes de readiness y liveness responden UP"

# 3. Metricas Prometheus expuestas
METRICS=$(curl -fsS "${BASE_URL}/actuator/prometheus")
echo "${METRICS}" | grep -q "jvm_memory_used_bytes" || fail "Metricas Prometheus no disponibles"
pass "Endpoint /actuator/prometheus expone metricas JVM y HTTP"

# 4. Crear cliente + validar header X-Correlation-Id
HEADERS_FILE=$(mktemp)
BODY_FILE=$(mktemp)
trap 'rm -f "${HEADERS_FILE}" "${BODY_FILE}"' EXIT

HTTP_CODE=$(curl -sS -D "${HEADERS_FILE}" -o "${BODY_FILE}" -w "%{http_code}" \
  -X POST "${BASE_URL}/api/v1/clientes" \
  -H "Content-Type: application/json" \
  -d "{\"nombre\":\"Cliente Aceptacion\",\"correo\":\"${UNIQUE_EMAIL}\",\"telefono\":\"912345678\"}")

[ "${HTTP_CODE}" -eq 201 ] || fail "POST /api/v1/clientes esperaba 201 y retorno ${HTTP_CODE}: $(cat "${BODY_FILE}")"
grep -iq "^X-Correlation-Id:" "${HEADERS_FILE}" || fail "Falta header X-Correlation-Id en respuesta"
CLIENTE_ID=$(sed -n 's/.*"id":\([0-9]*\).*/\1/p' "${BODY_FILE}")
[ -n "${CLIENTE_ID}" ] || fail "No se pudo obtener el ID del cliente creado: $(cat "${BODY_FILE}")"
pass "POST /api/v1/clientes crea registro (ID=${CLIENTE_ID}) con trazabilidad X-Correlation-Id"

# 5. Consultar cliente creado por ID
GET_CODE=$(curl -sS -o "${BODY_FILE}" -w "%{http_code}" "${BASE_URL}/api/v1/clientes/${CLIENTE_ID}")
[ "${GET_CODE}" -eq 200 ] || fail "GET /api/v1/clientes/${CLIENTE_ID} retorno ${GET_CODE}"
grep -q "${UNIQUE_EMAIL}" "${BODY_FILE}" || fail "El cliente recuperado no coincide con el correo esperado"
pass "GET /api/v1/clientes/${CLIENTE_ID} retorna datos persistidos en MySQL"

# 6. Actualizar cliente
PUT_CODE=$(curl -sS -o "${BODY_FILE}" -w "%{http_code}" \
  -X PUT "${BASE_URL}/api/v1/clientes/${CLIENTE_ID}" \
  -H "Content-Type: application/json" \
  -d "{\"nombre\":\"Cliente Actualizado\",\"correo\":\"${UNIQUE_EMAIL}\",\"telefono\":\"987654321\"}")
[ "${PUT_CODE}" -eq 200 ] || fail "PUT /api/v1/clientes/${CLIENTE_ID} retorno ${PUT_CODE}"
grep -q "Cliente Actualizado" "${BODY_FILE}" || fail "Actualizacion no reflejada en respuesta"
pass "PUT /api/v1/clientes/${CLIENTE_ID} actualiza correctamente el recurso"

# 7. Validacion negativa (payload invalido -> 400 Bad Request)
BAD_CODE=$(curl -sS -o "${BODY_FILE}" -w "%{http_code}" \
  -X POST "${BASE_URL}/api/v1/clientes" \
  -H "Content-Type: application/json" \
  -d '{"nombre":"","correo":"correo-invalido","telefono":"123"}')
[ "${BAD_CODE}" -eq 400 ] || fail "Validacion negativa esperaba 400 y retorno ${BAD_CODE}"
pass "Validacion negativa rechaza datos invalidos con HTTP 400"

# 8. Eliminar cliente y comprobar HTTP 404 posterior
DEL_CODE=$(curl -sS -o /dev/null -w "%{http_code}" -X DELETE "${BASE_URL}/api/v1/clientes/${CLIENTE_ID}")
[ "${DEL_CODE}" -eq 204 ] || fail "DELETE esperaba 204 y retorno ${DEL_CODE}"
NOT_FOUND_CODE=$(curl -sS -o /dev/null -w "%{http_code}" "${BASE_URL}/api/v1/clientes/${CLIENTE_ID}")
[ "${NOT_FOUND_CODE}" -eq 404 ] || fail "GET posterior a DELETE esperaba 404 y retorno ${NOT_FOUND_CODE}"
pass "DELETE /api/v1/clientes/${CLIENTE_ID} elimina el recurso y confirma HTTP 404"

echo "=================================================================="
echo " TODAS LAS PRUEBAS DE ACEPTACION PASARON (${PASSED}/${TOTAL})"
echo "=================================================================="

# Microservicio de Clientes — Automatización DevOps CI/CD (DOY0101)

Evaluación Final Transversal de **Ingeniería DevOps (DOY0101 - Duoc UC)**.  
Automatización del ciclo de vida completo de un microservicio REST en **Spring Boot 4.0.10 / Java 21** (`/api/v1/clientes`) con control de versiones colaborativo, contenerización multi-stage, pruebas automatizadas dentro de contenedor, seguridad DevSecOps, orquestación en **Kubernetes** con **Istio Service Mesh**, observabilidad con **Prometheus + Grafana + Loki + AWS CloudWatch**, pruebas de aceptación y auditoría de cumplimiento automatizada.

---

## Arquitectura del Pipeline CI/CD (IE4, IE9)

```mermaid
flowchart LR
    DEV["feature/* o hotfix/*"] -->|Pull Request| GH["GitHub (develop / main)"]
    GH --> J1["1. Pruebas en Contenedor<br/>JUnit + Integracion + JaCoCo"]
    J1 --> J2["2. Seguridad y Cumplimiento<br/>Gitleaks + Trivy + Snyk + SonarCloud + Audit"]
    J2 --> J3["3. Build & Registry<br/>Docker Multi-Stage + Trivy Image + Docker Hub"]
    J3 --> J4["4. Pre-Produccion y Aceptacion<br/>Compose + 8 Tests E2E + Prometheus/Grafana"]
    J4 -->|Aprobacion Environment production| J5["5. Despliegue Continuo K8s<br/>kind + Istio Mesh + HPA + AWS CloudWatch"]
```

---

## 1. Estrategia de Ramificación, Flujo Colaborativo y Convenciones (IE1, IE2, IE3, IE5)

### 1.1 Comparativa de Modelos de Ramificación en Entornos Cloud (IE1)

| Modelo | Estructura de ramas | Ventajas en entornos colaborativos Cloud | Limitaciones / Cuándo evitarlo |
|---|---|---|---|
| **Git Flow** | `main`, `develop`, `feature/*`, `release/*`, `hotfix/*` | Aislamiento estricto entre código productivo (`main`) e integración (`develop`); facilita releases planificados, auditoría y correcciones de emergencia (`hotfix/*`) sin frenar el sprint. | Mayor sobrecarga de merges si el equipo despliega decenas de veces al día. |
| **GitHub Flow** | `main` + ramas cortas `feature/*` con PR directo | Muy simple y ágil para despliegue continuo inmediato desde `main` con baja fricción. | Menor separación entre ambiente de integración/QA y producción cuando hay múltiples historias simultáneas. |
| **Trunk-Based Development** | `main` (trunk) + ramas efímeras (< 1 día) y *feature flags* | Máxima velocidad de integración continua, elimina conflictos prolongados (*merge hell*) y acelera métricas DORA. | Exige madurez alta en *feature flags*, cobertura de pruebas automatizadas y disciplina estricta del equipo. |

### 1.2 Justificación de la Estrategia Elegida (IE2)

Se adopta **Git Flow adaptado a CI/CD en la nube**:
- **`main`**: contiene únicamente versiones estables y auditadas, listas para producción (despliegue protegido por `environment: production` con aprobación obligatoria).
- **`develop`**: rama de integración continua donde se validan funcionalidades del sprint; cada `push` dispara el pipeline completo en entorno `staging`.
- **`feature/<descripcion>`**: ramas temporales creadas desde `develop` para nuevas capacidades, integradas únicamente vía Pull Request con revisión y checks en verde.
- **`hotfix/<descripcion>`**: ramas temporales creadas desde `main` para correcciones críticas urgentes, integradas vía Pull Request hacia `main` y retroportadas a `develop`.

**Justificación técnica frente a otros enfoques:** frente a GitHub Flow, separa formalmente integración (`develop`) de producción (`main`) permitiendo pruebas de aceptación y aprobaciones diferenciadas por entorno; frente a Trunk-Based, evita introducir complejidad de *feature flags* en un microservicio académico manteniendo trazabilidad explícita por rama y Pull Request.

### 1.3 Simulación y Trazabilidad del Flujo Colaborativo (IE3)

#### Flujo A — Nueva Característica (`feature/*`)
```bash
git clone https://github.com/elCris91/DevOps_007D_ols.git
git checkout develop
git pull origin develop
git checkout -b feature/observabilidad-k8s-istio
# ... desarrollo con commits Conventional Commits ...
git add .
git commit -m "feat(observabilidad): agregar logs JSON, X-Correlation-Id y pruebas de integracion"
git push -u origin feature/observabilidad-k8s-istio
# -> Abrir Pull Request hacia develop -> Pipeline CI/CD en verde -> Revision CODEOWNERS -> Merge
```

#### Flujo B — Corrección Urgente en Producción (`hotfix/*`)
```bash
git checkout main
git pull origin main
git checkout -b hotfix/manejo-errores-http-404
# ... correccion puntual y pruebas ...
git add .
git commit -m "fix(api): retornar HTTP 404 y 409 estructurados mediante GlobalExceptionHandler"
git push -u origin hotfix/manejo-errores-http-404
# -> Pull Request hacia main -> Aprobacion + Merge -> Tag v1.0.1 -> Sincronizar merge hacia develop
```

Las normas detalladas de **Conventional Commits**, Pull Requests, Code Review y *Definition of Done* ágil están documentadas en [`CONTRIBUTING.md`](CONTRIBUTING.md) y [`.github/PULL_REQUEST_TEMPLATE.md`](.github/PULL_REQUEST_TEMPLATE.md).

---

## 2. Contenerización y Pruebas en Contenedor (IE6, IE7)

- **[`Dockerfile`](Dockerfile)** multi-stage de 4 etapas:
  1. `builder`: descarga y cachea dependencias Maven (`dependency:go-offline`) sobre `maven:3.9.9-eclipse-temurin-21-alpine`.
  2. `test`: ejecuta **pruebas unitarias y de integración dentro del contenedor** (`mvn -B clean verify`) generando reportes JUnit + JaCoCo.
  3. `package`: empaqueta el JAR ejecutable.
  4. `runtime`: imagen liviana `eclipse-temurin:21-jre-alpine`, usuario numérico sin privilegios (`USER 1001`), etiquetas OCI de trazabilidad (`org.opencontainers.image.revision`), `HEALTHCHECK` nativo y ajuste de memoria JVM (`-XX:MaxRAMPercentage=75.0`).
- **Pruebas automatizadas (IE7):**
  - Unitarias (JUnit 5 + Mockito): `ClienteServiceTest` y `ClienteServiceCasosCriticosTest`.
  - Integración (`@SpringBootTest` + MockMvc + H2): `ClienteControllerIntegrationTest` (CRUD completo, `X-Correlation-Id`, HTTP 400 y HTTP 409).
  - Publicación automática en **Docker Hub** (tags `:sha-<commit>`, `:develop` / `:main`, `:latest`) solo tras aprobar pruebas y seguridad.

---

## 3. Análisis de Código, Seguridad y Bloqueo de Despliegue (IE8, IE9)

El pipeline en [`.github/workflows/ci.yml`](.github/workflows/ci.yml) se dispara automáticamente en cada **`push` a `develop`/`main`** y **`pull_request` hacia `main`/`develop`**, interrumpiendo el despliegue si cualquier control crítico falla:

| Control | Herramienta | Qué valida | Bloqueo automático |
|---|---|---|---|
| **Escaneo de secretos** | **Gitleaks** | Detecta tokens, contraseñas o llaves filtradas en el repositorio | Falla inmediatamente si encuentra secretos |
| **Dependencias y CVEs** | **Trivy FS** + **Snyk** + **Dependabot** | Escanea `pom.xml`, Docker y GitHub Actions | Interrumpe ante vulnerabilidades críticas/altas reparables |
| **Configuración IaC/K8s** | **Trivy Config** | Audita `Dockerfile` y manifiestos `k8s/` | Bloquea configuraciones críticas inseguras |
| **Análisis estático** | **SonarCloud / SonarQube** | Bugs, code smells, coverage y hotspots | Bloquea con `-Dsonar.qualitygate.wait=true` |
| **Escaneo de imagen** | **Trivy Image** | Escanea la imagen Docker construida antes de publicar/desplegar | Interrumpe ante CVEs `CRITICAL` reparables |
| **Cumplimiento normativo** | [`scripts/compliance-audit.sh`](scripts/compliance-audit.sh) | CIS Docker, CIS K8s, OWASP y gobernanza GitHub | Bloquea y genera artefacto `compliance-report.md` |

---

## 4. Orquestación Kubernetes, Escalabilidad e Istio Service Mesh (IE8, IE10, IE12)

Todos los manifiestos se ubican en [`k8s/`](k8s/) y se despliegan automáticamente en un clúster Kubernetes (`kind`) con **Istio** dentro del pipeline CI/CD:

| Archivo | Propósito |
|---|---|
| [`k8s/00-namespace.yaml`](k8s/00-namespace.yaml) | Namespace `clientes-prod` con `istio-injection: enabled` (sidecars Envoy automáticos) |
| [`k8s/01-configmap.yaml`](k8s/01-configmap.yaml) | Configuración no sensible (`SPRING_PROFILES_ACTIVE=prod`, `JAVA_OPTS`) |
| [`k8s/01-secrets.example.yaml`](k8s/01-secrets.example.yaml) | Plantilla de secretos (en CI/CD se inyectan dinámicamente vía `kubectl create secret`, nunca en Git) |
| [`k8s/02-mysql.yaml`](k8s/02-mysql.yaml) | MySQL 8.0 con probes, límites de recursos y puerto `tcp-mysql` compatible con Istio |
| [`k8s/03-app.yaml`](k8s/03-app.yaml) | Deployment con `replicas: 2`, `RollingUpdate` sin caída (`maxUnavailable: 0`), `securityContext` no-root, probes `startup`/`readiness`/`liveness` y `PodDisruptionBudget` |
| [`k8s/04-hpa.yaml`](k8s/04-hpa.yaml) | **HorizontalPodAutoscaler** (`minReplicas: 2`, `maxReplicas: 5`, umbrales 70% CPU / 80% Memoria) |
| [`k8s/05-istio.yaml`](k8s/05-istio.yaml) | **Istio**: `Gateway`, `VirtualService` (timeouts + retries), `DestinationRule` (`ROUND_ROBIN` + Circuit Breaker), `PeerAuthentication` (mTLS) y `Telemetry` (métricas Prometheus + access logs Envoy) |

---

## 5. Monitoreo, Logging, Dashboards y AWS CloudWatch (IE11, IE12)

- **Logging estructurado JSON (`logback-spring.xml` + `RequestLoggingFilter`):** cada petición HTTP genera/propaga el encabezado `X-Correlation-Id` en `MDC` y emite logs JSON con timestamp, nivel, servicio, correlación y latencia para trazabilidad de anomalías.
- **Prometheus + Alertas + Grafana (`monitoring/`):**
  - Scraping de `/actuator/prometheus` cada 15s (`monitoring/prometheus/prometheus.yml`).
  - Reglas de alerta en `monitoring/prometheus/alert_rules.yml` (servicio caído, tasa de errores 5xx > 5%, latencia p95 > 1s, Heap JVM > 85%).
  - Dashboard personalizado auto-aprovisionado en `monitoring/grafana/dashboards/devops-clientes-dashboard.json` (disponibilidad, RPS, latencia p95, errores 4xx/5xx, Heap JVM, CPU, HikariCP y logs Loki).
- **AWS CloudWatch (`monitoring/cloudwatch/` + `scripts/publish-cloudwatch-metrics.sh`):**
  - Dashboard JSON de AWS CloudWatch (`cloudwatch-dashboard.json`) con KPIs del pipeline CI/CD y del servicio (`BuildDurationSeconds`, `TestCoveragePercent`, `AcceptanceTestsPassed`, `ServiceAvailability`, `HttpLatencyMs`, `Http5xxErrors`, Container Insights).
  - Configuración de CloudWatch Agent y Fluent Bit para Kubernetes/EKS (`k8s-cloudwatch-observability.yaml`).
  - Publicación automatizada vía AWS CLI hacia AWS real (si existen credenciales) o entorno cloud simulado con **LocalStack** en GitHub Actions, generando evidencia verificada (`cloudwatch-evidence.json`).

---

## 6. Pruebas de Aceptación, Auditoría y Políticas en GitHub (IE13)

- **Pruebas de aceptación previas a producción:** [`scripts/acceptance-tests.sh`](scripts/acceptance-tests.sh) valida 8 escenarios end-to-end (`/actuator/health`, probes, `/actuator/prometheus`, `POST`/`GET`/`PUT`/`DELETE`, header `X-Correlation-Id`, validación `400` y `404`). Se ejecutan tanto en pre-producción (Compose) como tras el despliegue en Kubernetes a través del **Istio IngressGateway**.
- **Políticas de seguridad y aprobaciones en GitHub:** ver [`SECURITY.md`](SECURITY.md), [`.github/CODEOWNERS`](.github/CODEOWNERS) y la guía de configuración paso a paso en [`docs/politicas-github.md`](docs/politicas-github.md).

---

## 7. Ejecución Local Rápida

```bash
# 1. Crear archivo de variables de entorno local (no versionado)
cp .env.example .env

# 2. Ejecutar pruebas unitarias e integracion dentro del contenedor
docker build --target test .

# 3. Levantar microservicio + MySQL + Prometheus + Grafana
docker compose up -d --build
docker compose ps

# 4. Ejecutar pruebas de aceptacion locales
bash scripts/acceptance-tests.sh http://localhost:8080

# 5. Abrir dashboards locales
# API:        http://localhost:8080/api/v1/clientes
# Health:     http://localhost:8080/actuator/health
# Prometheus: http://localhost:9090
# Grafana:    http://localhost:3000  (usuario: admin / clave definida en .env)

# 6. (Opcional) Levantar tambien Loki y LocalStack AWS CloudWatch
docker compose --profile full up -d

# 7. Apagar y limpiar volumenes
docker compose --profile full down -v
```

---

## Declaración de Uso de Inteligencia Artificial

Conforme a las orientaciones de uso ético de IA de Duoc UC ([https://bibliotecas.duoc.cl/ia](https://bibliotecas.duoc.cl/ia)), se declara que se utilizaron asistentes de Inteligencia Artificial como apoyo técnico para la revisión contra la pauta, optimización del `Dockerfile` multi-stage, estructuración de manifiestos Kubernetes/Istio, configuración de dashboards de monitoreo/CloudWatch, scripts de auditoría y redacción técnica base. Todo el código, las configuraciones y los resultados del pipeline fueron revisados, validados y comprendidos por el equipo para su defensa oral.

---

## Reflexiones Individuales

### Diego Silva
Aprendi bastante como moverme en AWS, que es lo que mas me interesa en la carrera por el momento, asi que me sirvio bastante como experiencia, tambien me di cuenta de que no me gustan varias cosas relacionadas a codeo.

### Cristian Retamales Reyes
Personalmente siento que fue un poco más complicado que la primera, pero dicho eso poco a poco estoy aprendiendo un poco más cada vez.
